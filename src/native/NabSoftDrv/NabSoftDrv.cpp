/*=============================================================================
	NabSoftDrv: an in-engine software RenderDevice for the OldUnreal 469e engine (x86-64 and ARM64 Linux, Android).

	This is the interim software renderer: a z-buffered, perspective-correct polygon rasteriser that implements the URenderDevice
	interface the way the OpenGL driver does (SpanBased=0: the engine hands over camera-space polygons and the device does the rest).
	It owns its framebuffer (BGRA32) and presents it through a "frame sink": a PPM dump + FPS log for development
	(NAB_SOFT_FRAME_DIR), and the shared-memory display bridge on Android. The long-term plan is a port of the original SoftDrv.dll
	(docs/MODERNIZATION_PLAN.md row 61); this device keeps the same package-level contract so the two are interchangeable.

	Pipeline: DrawComplexSurface (BSP: diffuse * lightmap * macro, + fogmap), DrawGouraudPolygon (meshes, vertex light + fog),
	DrawTile (HUD, fonts, sprites), Draw2DLine/Point, flashes. Blend modes follow the OpenGL driver's SetBlend().
=============================================================================*/

#include <stddef.h>      // offsetof (the SDK headers use it without including it; clang needs this first)
#include "Core.h"
#include "Engine.h"
#include "UnRender.h"
#include "../common/NabTexDecode.h"
#include "../common/NabFrameSink.h"
#include "../common/NabVideoModes.h"

#include <math.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unordered_map>
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
#include <sys/stat.h>

extern "C" { void autoInitializeRegistrantsNabSoftDrv(void); }
#define AUTO_INITIALIZE_REGISTRANTS_NABSOFTDRV autoInitializeRegistrantsNabSoftDrv();

IMPLEMENT_PACKAGE(NabSoftDrv);

/*-----------------------------------------------------------------------------
	Small helpers.
-----------------------------------------------------------------------------*/

static inline INT FloorI(FLOAT f) { return (INT)floorf(f); }
static inline INT CeilI(FLOAT f) { return (INT)ceilf(f); }
static inline INT ClampI(INT v, INT lo, INT hi) { return v < lo ? lo : (v > hi ? hi : v); }
static inline BYTE ToByte(FLOAT f) { INT v = (INT)(f * 255.f + 0.5f); return (BYTE)(v < 0 ? 0 : (v > 255 ? 255 : v)); }

/*-----------------------------------------------------------------------------
	The device.
-----------------------------------------------------------------------------*/

class UNabSoftRenderDevice : public URenderDeviceOldUnreal469
{
	DECLARE_CLASS(UNabSoftRenderDevice, URenderDeviceOldUnreal469, CLASS_Config, NabSoftDrv)

	// A decoded texture: BGRA8 mips. Lightmaps keep their raw 0..127 channels (flag IsLightMap).
	struct FTex
	{
		INT NumMips; INT W[12], H[12]; DWORD* Pix[12]; UBOOL IsLightMap; UBOOL HasAlpha;
		FTex() : NumMips(0), IsLightMap(0), HasAlpha(0) { for (INT i = 0; i < 12; i++) Pix[i] = NULL; }
		~FTex() { for (INT i = 0; i < 12; i++) delete[] Pix[i]; }
	};
	typedef std::unordered_map<QWORD, FTex*> FTexMap;

	// Framebuffer.
	INT W, H;
	DWORD* Color;
	FLOAT* Depth;
	FTexMap Textures;

	// Per-lock state.
	FPlane FlashScale, FlashFog;
	INT LockCount;

	// Finished frames go here (display bridge, FPS log, frame dump, mouse pointer).
	FNabFrameSink Sink;

	// Options.
	UBOOL NoFiltering;
	UBOOL UseMips;

	UNabSoftRenderDevice() : W(0), H(0), Color(NULL), Depth(NULL), LockCount(0) {}

	void StaticConstructor()
	{
		guard(UNabSoftRenderDevice::StaticConstructor);
		new(GetClass(), TEXT("NoFiltering"), RF_Public) UBoolProperty(CPP_PROPERTY(NoFiltering), TEXT("Options"), CPF_Config);
		new(GetClass(), TEXT("UseMips"), RF_Public) UBoolProperty(CPP_PROPERTY(UseMips), TEXT("Options"), CPF_Config);
		SpanBased = 0; FullscreenOnly = 0; SupportsFogMaps = 1; SupportsDistanceFog = 0; VolumetricLighting = 0; ShinySurfaces = 0;
		Coronas = 0; HighDetailActors = 1; SupportsLazyTextures = 0; PrefersDeferredLoad = 0; DetailTextures = 0; SupportsTC = 0;
		UseMips = 1; NoFiltering = 0;
		NeedsMaskedFonts = 0; UseLightmapAtlas = 0; SupportsUpdateTextureRect = 0; SupportsStaticBsp = 0; SupportsDrawTileList = 0; UseAmbientlessLightmaps = 0; MaxTextureSize = 4096;
		unguard;
	}

	/*-------------------------------------------------------------------------
		Lifetime.
	-------------------------------------------------------------------------*/

	void FreeBuffers() { delete[] Color; delete[] Depth; Color = NULL; Depth = NULL; }
	void FreeTextures() { for (FTexMap::iterator i = Textures.begin(); i != Textures.end(); ++i) delete i->second; Textures.clear(); }

	UBOOL Init(UViewport* InViewport, INT NewX, INT NewY, INT NewColorBytes, UBOOL Fullscreen)
	{
		guard(UNabSoftRenderDevice::Init);
		debugf(TEXT("Initializing NabSoftDrv (software renderer)..."));
		Viewport = InViewport;
		Sink.Open("NabSoftDrv");
		if (!SetRes(NewX, NewY, NewColorBytes, Fullscreen)) return 0;
		return 1;
		unguard;
	}

	UBOOL SetRes(INT NewX, INT NewY, INT NewColorBytes, UBOOL Fullscreen)
	{
		guard(UNabSoftRenderDevice::SetRes);
		if (!Viewport->ResizeViewport(Fullscreen ? BLIT_Fullscreen : BLIT_HardwarePaint, NewX, NewY, 4)) return 0;
		W = Viewport->SizeX; H = Viewport->SizeY;
		FreeBuffers();
		Color = new DWORD[(size_t)W * H]; Depth = new FLOAT[(size_t)W * H];
		memset(Color, 0, sizeof(DWORD) * (size_t)W * H); memset(Depth, 0, sizeof(FLOAT) * (size_t)W * H);
		debugf(TEXT("NabSoftDrv: %dx%d BGRA32 framebuffer"), W, H);
		return 1;
		unguard;
	}

	void Exit() { FreeBuffers(); FreeTextures(); Sink.Close(); }
	void Flush(UBOOL AllowPrecache) { FreeTextures(); }
	// GETRES on Android (see NabVideoModes.h): the SDL client hands the device the rest of the command, an empty string.
	UBOOL Exec(const TCHAR* Cmd, FOutputDevice& Ar)
	{
		int SW, SH;
		if ((ParseCommand(&Cmd, TEXT("GETRES")) || !*Cmd) && NabScreenSize(SW, SH))
		{
			char List[1024];
			NabResolutionList(List, sizeof List, W, H, FNabFrameSink::CAP_W, FNabFrameSink::CAP_H);
			Ar.Log(ANSI_TO_TCHAR(List));
			return 1;
		}
		return URenderDevice::Exec(Cmd, Ar);
	}
	void GetStats(TCHAR* Result) { Result[0] = 0; }
	void PushHit(const BYTE* Data, INT Count) {}
	void PopHit(INT Count, UBOOL bForce) {}
	void ReadPixels(FColor* Pixels)
	{
		// B,G,R,A bytes, as the engine's screenshot writer takes them (see SoftDrv's ReadPixels)
		for (INT i = 0; i < W * H; i++) { DWORD c = Color[i]; Pixels[i] = FColor((BYTE)c, (BYTE)(c >> 8), (BYTE)(c >> 16), 255); }
	}

	/*-------------------------------------------------------------------------
		Frame start/end.
	-------------------------------------------------------------------------*/

	void Lock(FPlane InFlashScale, FPlane InFlashFog, FPlane ScreenClear, DWORD RenderLockFlags, BYTE* HitData, INT* HitSize)
	{
		guard(UNabSoftRenderDevice::Lock);
		LockCount++;
		FlashScale = InFlashScale; FlashFog = InFlashFog;
		if (HitSize) *HitSize = 0;
		if (RenderLockFlags & LOCKR_ClearScreen)
		{
			DWORD c = 0xFF000000u | ((DWORD)ToByte(ScreenClear.X) << 16) | ((DWORD)ToByte(ScreenClear.Y) << 8) | ToByte(ScreenClear.Z);
			for (INT i = 0; i < W * H; i++) Color[i] = c;
		}
		memset(Depth, 0, sizeof(FLOAT) * (size_t)W * H);
		unguard;
	}

	// Full-screen flash: out = dst * 2*FlashScale + FlashFog (same as the GL driver's premultiplied-alpha quad).
	void EndFlash()
	{
		guard(UNabSoftRenderDevice::EndFlash);
		if (FlashScale == FPlane(0.5f, 0.5f, 0.5f, 0) && FlashFog == FPlane(0, 0, 0, 0)) return;
		const INT sr = (INT)(FlashScale.X * 2.f * 256.f), sg = (INT)(FlashScale.Y * 2.f * 256.f), sb = (INT)(FlashScale.Z * 2.f * 256.f);
		const INT fr = ToByte(FlashFog.X), fg = ToByte(FlashFog.Y), fb = ToByte(FlashFog.Z);
		for (INT i = 0; i < W * H; i++)
		{
			DWORD c = Color[i];
			INT r = ((((c >> 16) & 255) * sr) >> 8) + fr, g = ((((c >> 8) & 255) * sg) >> 8) + fg, b = (((c & 255) * sb) >> 8) + fb;
			Color[i] = 0xFF000000u | ((DWORD)ClampI(r, 0, 255) << 16) | ((DWORD)ClampI(g, 0, 255) << 8) | (DWORD)ClampI(b, 0, 255);
		}
		unguard;
	}

	void Unlock(UBOOL Blit)
	{
		guard(UNabSoftRenderDevice::Unlock);
		LockCount--;
		if (!Blit) return;
		Sink.Present(Color, W, H, Viewport);
		unguard;
	}

	void ClearZ(FSceneNode* Frame) { memset(Depth, 0, sizeof(FLOAT) * (size_t)W * H); }

	/*-------------------------------------------------------------------------
		Textures.
	-------------------------------------------------------------------------*/

	// Decode a texture's mip chain to BGRA8. Masked P8 textures get a transparent index 0 (as the GL driver does with Palette[0]).
	FTex* GetTexture(FTextureInfo& Info, UBOOL Masked)
	{
		QWORD Key = Info.CacheID ^ (Masked ? 0x8000000000000000ull : 0ull);
		if (!Info.bRealtimeChanged)
		{
			FTexMap::iterator it = Textures.find(Key);
			if (it != Textures.end()) return it->second;
		}
		else { FTexMap::iterator it = Textures.find(Key); if (it != Textures.end()) { delete it->second; Textures.erase(it); } }

		FTex* T = new FTex();
		T->IsLightMap = (Info.Format == TEXF_BGRA8_LM);
		T->NumMips = Min<INT>(Info.NumMips, 12);
		for (INT m = 0; m < T->NumMips; m++)
		{
			FMipmapBase* Mip = Info.Mips[m];
			if (!Mip || !Mip->DataPtr) { T->NumMips = m; break; }
			INT w = Mip->USize, h = Mip->VSize; T->W[m] = w; T->H[m] = h;
			DWORD* P = new DWORD[(size_t)w * h]; T->Pix[m] = P;
			const BYTE* S = Mip->DataPtr; INT N = w * h;
			NabDecodeMip(Info, Masked, S, w, h, P, T->HasAlpha);
		}
		if (T->NumMips == 0) { delete T; return NULL; }
		Textures[Key] = T;
		return T;
	}

	// Bilinear (or point) sample of mip M at texel coordinates (tx, ty) (texel centres at +0.5). Wraps (sizes are powers of two).
	static inline DWORD Sample(const FTex* T, INT M, FLOAT tx, FLOAT ty, UBOOL Point)
	{
		const INT w = T->W[M], h = T->H[M]; const DWORD* P = T->Pix[M];
		if (Point) return P[((FloorI(ty)) & (h - 1)) * w + ((FloorI(tx)) & (w - 1))];
		tx -= 0.5f; ty -= 0.5f;
		INT x0 = FloorI(tx), y0 = FloorI(ty); INT fx = (INT)((tx - x0) * 256.f), fy = (INT)((ty - y0) * 256.f);
		INT x1 = (x0 + 1) & (w - 1), y1 = (y0 + 1) & (h - 1); x0 &= (w - 1); y0 &= (h - 1);
		DWORD a = P[y0 * w + x0], b = P[y0 * w + x1], c = P[y1 * w + x0], d = P[y1 * w + x1];
		const INT w00 = (256 - fx) * (256 - fy), w10 = fx * (256 - fy), w01 = (256 - fx) * fy, w11 = fx * fy;
		DWORD out = 0;
		for (INT s = 0; s < 32; s += 8)
			out |= (DWORD)((((a >> s) & 255) * w00 + ((b >> s) & 255) * w10 + ((c >> s) & 255) * w01 + ((d >> s) & 255) * w11) >> 16) << s;
		return out;
	}

	static inline INT PickMip(const FTex* T, FLOAT TexelsPerPixel, UBOOL Enabled)
	{
		if (!Enabled || T->NumMips <= 1 || TexelsPerPixel <= 1.f) return 0;
		INT m = 0; FLOAT s = 1.f; while (s * 2.f <= TexelsPerPixel && m < T->NumMips - 1) { s *= 2.f; m++; }
		return m;
	}

	/*-------------------------------------------------------------------------
		The rasteriser: a convex polygon with N linear attributes, perspective-correct, depth-tested, per-pixel callback.
	-------------------------------------------------------------------------*/

	enum { MAXV = 24, NA = 12 };
	struct FVtx { FLOAT P[3]; FLOAT A[NA]; };        // camera-space point and linear attributes
	struct FRect { INT X0, Y0, X1, Y1; };

	FRect FrameRect(const FSceneNode* Frame) const
	{
		FRect R = { ClampI(Frame->XB, 0, W), ClampI(Frame->YB, 0, H), ClampI(Frame->XB + Frame->X, 0, W), ClampI(Frame->YB + Frame->Y, 0, H) };
		return R;
	}

	// Clip a convex polygon against the near plane z = Near, interpolating the attributes.
	static INT ClipNear(const FVtx* In, INT n, FVtx* Out, INT na, FLOAT Near)
	{
		INT m = 0;
		for (INT i = 0; i < n && m < MAXV - 1; i++)
		{
			const FVtx& a = In[i]; const FVtx& b = In[(i + 1) % n];
			UBOOL ain = a.P[2] >= Near, bin = b.P[2] >= Near;
			if (ain) Out[m++] = a;
			if (ain != bin)
			{
				FLOAT t = (Near - a.P[2]) / (b.P[2] - a.P[2]); FVtx& o = Out[m++];
				for (INT k = 0; k < 3; k++) o.P[k] = a.P[k] + (b.P[k] - a.P[k]) * t;
				for (INT k = 0; k < na; k++) o.A[k] = a.A[k] + (b.A[k] - a.A[k]) * t;
			}
		}
		return m;
	}

	struct FPlaneEq { FLOAT F0, FX, FY; };

	template <class Shader>
	void FillPolygon(const FSceneNode* Frame, const FVtx* In, INT n, INT na, const FRect& Clip, Shader& Shade, FLOAT ProjZ)
	{
		FVtx V[MAXV];
		if (n < 3) return;
		n = ClipNear(In, n, V, na, 0.05f);
		if (n < 3) return;
		FLOAT sx[MAXV], sy[MAXV], iz[MAXV];
		const FLOAT cx = Frame->FX15 + Frame->XB, cy = Frame->FY15 + Frame->YB;
		FLOAT minY = 1e30f, maxY = -1e30f;
		for (INT i = 0; i < n; i++)
		{
			FLOAT rz = 1.f / V[i].P[2]; iz[i] = rz;
			sx[i] = V[i].P[0] * rz * ProjZ + cx; sy[i] = V[i].P[1] * rz * ProjZ + cy;
			minY = Min(minY, sy[i]); maxY = Max(maxY, sy[i]);
		}
		// Choose the triangle of largest area for the gradients.
		INT bi = 0, bj = 1, bk = 2; FLOAT best = 0.f;
		for (INT i = 0; i < n; i++) for (INT j = i + 1; j < n; j++) for (INT k = j + 1; k < n; k++)
		{
			FLOAT a = fabsf((sx[j] - sx[i]) * (sy[k] - sy[i]) - (sx[k] - sx[i]) * (sy[j] - sy[i]));
			if (a > best) { best = a; bi = i; bj = j; bk = k; }
		}
		if (best < 1e-6f) return;
		const FLOAT dx1 = sx[bj] - sx[bi], dy1 = sy[bj] - sy[bi], dx2 = sx[bk] - sx[bi], dy2 = sy[bk] - sy[bi], rdet = 1.f / (dx1 * dy2 - dx2 * dy1);
		FPlaneEq Z, Pl[NA];
		auto Solve = [&](FLOAT f0, FLOAT f1, FLOAT f2, FPlaneEq& E)
		{
			FLOAT d1 = f1 - f0, d2 = f2 - f0; E.F0 = f0; E.FX = (d1 * dy2 - d2 * dy1) * rdet; E.FY = (d2 * dx1 - d1 * dx2) * rdet;
		};
		Solve(iz[bi], iz[bj], iz[bk], Z);
		for (INT a = 0; a < na; a++) Solve(V[bi].A[a] * iz[bi], V[bj].A[a] * iz[bj], V[bk].A[a] * iz[bk], Pl[a]);
		const FLOAT ox = sx[bi], oy = sy[bi];

		const INT yStart = Max(Clip.Y0, CeilI(minY - 0.5f)), yEnd = Min(Clip.Y1 - 1, CeilI(maxY - 0.5f) - 1);
		for (INT y = yStart; y <= yEnd; y++)
		{
			const FLOAT yc = y + 0.5f; FLOAT xl = 1e30f, xr = -1e30f;
			for (INT i = 0, j = n - 1; i < n; j = i++)
			{
				FLOAT y0 = sy[j], y1 = sy[i];
				if ((y0 <= yc && y1 > yc) || (y1 <= yc && y0 > yc))
				{
					FLOAT x = sx[j] + (sx[i] - sx[j]) * (yc - y0) / (y1 - y0); xl = Min(xl, x); xr = Max(xr, x);
				}
			}
			if (xl > xr) continue;
			const INT xs = Max(Clip.X0, CeilI(xl - 0.5f)), xe = Min(Clip.X1 - 1, CeilI(xr - 0.5f) - 1);
			DWORD* Row = Color + (size_t)y * W; FLOAT* DRow = Depth + (size_t)y * W;
			for (INT x = xs; x <= xe; x++)
			{
				const FLOAT dxp = x + 0.5f - ox, dyp = yc - oy;
				const FLOAT pz = Z.F0 + Z.FX * dxp + Z.FY * dyp;
				if (pz <= 0.f) continue;
				const FLOAT rz = 1.f / pz; FLOAT at[NA];
				for (INT a = 0; a < na; a++) at[a] = (Pl[a].F0 + Pl[a].FX * dxp + Pl[a].FY * dyp) * rz;
				Shade(x, y, pz, at, Row[x], DRow[x]);
			}
		}
	}

	// Footprint (texels per screen pixel) of attribute pair (au, av) at the polygon: from the plane gradients of a/z at the polygon centroid.
	static FLOAT Footprint(const FVtx* In, INT n, INT au, FLOAT ProjZ)
	{
		// Approximate with the first and a far vertex: texels per unit of camera-space distance, divided by pixels per unit at that depth.
		FLOAT best = 0.f;
		for (INT i = 0; i < n; i++) for (INT j = i + 1; j < n; j++)
		{
			FLOAT dz = (In[i].P[2] + In[j].P[2]) * 0.5f; if (dz < 0.05f) continue;
			FLOAT dx = In[i].P[0] - In[j].P[0], dy = In[i].P[1] - In[j].P[1], dzz = In[i].P[2] - In[j].P[2];
			FLOAT dist = sqrtf(dx * dx + dy * dy + dzz * dzz); if (dist < 1e-3f) continue;
			FLOAT du = In[i].A[au] - In[j].A[au], dv = In[i].A[au + 1] - In[j].A[au + 1];
			FLOAT texels = sqrtf(du * du + dv * dv);
			FLOAT pixels = dist * ProjZ / dz;                        // upper bound of the on-screen length (ignores foreshortening)
			if (pixels > 0.5f) best = Max(best, texels / pixels);
		}
		return best;
	}

	/*-------------------------------------------------------------------------
		Blending.
	-------------------------------------------------------------------------*/

	static inline void Write(DWORD& Dst, FLOAT& Z, FLOAT iz, INT r, INT g, INT b, INT a, DWORD Flags, UBOOL WriteDepth)
	{
		r = ClampI(r, 0, 255); g = ClampI(g, 0, 255); b = ClampI(b, 0, 255);
		if (Flags & PF_Translucent)
		{
			INT dr = (Dst >> 16) & 255, dg = (Dst >> 8) & 255, db = Dst & 255;     // out = src + dst * (1 - src)
			r = r + ((dr * (255 - r)) >> 8); g = g + ((dg * (255 - g)) >> 8); b = b + ((db * (255 - b)) >> 8);
			WriteDepth = 0;
		}
		else if (Flags & PF_Modulated)
		{
			INT dr = (Dst >> 16) & 255, dg = (Dst >> 8) & 255, db = Dst & 255;     // out = 2 * src * dst
			r = (dr * r) >> 7; g = (dg * g) >> 7; b = (db * b) >> 7; WriteDepth = 0;
		}
		else if (Flags & PF_Highlighted)
		{
			INT dr = (Dst >> 16) & 255, dg = (Dst >> 8) & 255, db = Dst & 255;     // premultiplied alpha: out = src + dst * (1 - a)
			r = r + ((dr * (255 - a)) >> 8); g = g + ((dg * (255 - a)) >> 8); b = b + ((db * (255 - a)) >> 8);
		}
		Dst = 0xFF000000u | ((DWORD)ClampI(r, 0, 255) << 16) | ((DWORD)ClampI(g, 0, 255) << 8) | (DWORD)ClampI(b, 0, 255);
		if (WriteDepth) Z = iz;
	}

	// Precedence for the blend and the masked discard only. Textures are converted with the flags as given (a masked P8 texture
	// gets a transparent index 0 also when drawn translucent), as 469's OpenGLDrv does: otherwise index 0 shows, e.g. NAB's score
	// popups (NerfI.Skins.WPS_*, translucent sprites) were magenta squares.
	static inline DWORD AdjustFlags(DWORD F)
	{
		if (!(F & (PF_Translucent | PF_Modulated))) F |= PF_Occlude; else if (F & PF_Translucent) F &= ~PF_Masked;
		return F;
	}

	/*-------------------------------------------------------------------------
		BSP surfaces.
	-------------------------------------------------------------------------*/

	void DrawComplexSurface(FSceneNode* Frame, FSurfaceInfo& Surface, FSurfaceFacet& Facet)
	{
		guard(UNabSoftRenderDevice::DrawComplexSurface);
		if (!Surface.Texture || (Surface.PolyFlags & PF_Invisible)) return;
		DWORD Flags = AdjustFlags(Surface.PolyFlags & ~PF_RenderFog);
		const UBOOL Masked = (Flags & PF_Masked) != 0, Point = (Flags & PF_NoSmooth) != 0 || NoFiltering;
		FTex* Tex = GetTexture(*Surface.Texture, (Surface.PolyFlags & PF_Masked) != 0); if (!Tex) return;   // (AdjustFlags)
		FTex* Lm = Surface.LightMap ? GetTexture(*Surface.LightMap, 0) : NULL;
		FTex* Mc = Surface.MacroTexture ? GetTexture(*Surface.MacroTexture, 0) : NULL;
		FTex* Fg = Surface.FogMap ? GetTexture(*Surface.FogMap, 0) : NULL;
		const FLOAT ProjZ = Frame->Proj.Z; const FRect Clip = FrameRect(Frame);
		const FLOAT UDot = Facet.MapCoords.XAxis | Facet.MapCoords.Origin, VDot = Facet.MapCoords.YAxis | Facet.MapCoords.Origin;
		FTextureInfo* Ti = Surface.Texture;
		const FLOAT rUS = 1.f / Ti->UScale, rVS = 1.f / Ti->VScale;
		auto Pan = [&](FTextureInfo* I, FLOAT Bias, FLOAT& pu, FLOAT& pv) { pu = I->Pan.X + Bias * I->UScale; pv = I->Pan.Y + Bias * I->VScale; };
		FLOAT tpu, tpv, lpu = 0, lpv = 0, mpu = 0, mpv = 0, fpu = 0, fpv = 0;
		Pan(Ti, 0.f, tpu, tpv);
		if (Surface.LightMap) Pan(Surface.LightMap, -0.5f, lpu, lpv);
		if (Surface.MacroTexture) Pan(Surface.MacroTexture, -0.5f, mpu, mpv);
		if (Surface.FogMap) Pan(Surface.FogMap, -0.5f, fpu, fpv);
		const UBOOL WriteDepth = (Flags & PF_Occlude) != 0;

		for (FSavedPoly* Poly = Facet.Polys; Poly; Poly = Poly->Next)
		{
			const INT n = Min<INT>(Poly->NumPts, MAXV - 2);
			FVtx V[MAXV];
			for (INT i = 0; i < n; i++)
			{
				const FVector& P = Poly->Pts[i]->Point; V[i].P[0] = P.X; V[i].P[1] = P.Y; V[i].P[2] = P.Z;
				const FLOAT U = (Facet.MapCoords.XAxis | P) - UDot, Vv = (Facet.MapCoords.YAxis | P) - VDot;
				V[i].A[0] = (U - tpu) * rUS; V[i].A[1] = (Vv - tpv) * rVS;                                                     // diffuse, texels
				if (Lm) { V[i].A[2] = (U - lpu) / Surface.LightMap->UScale; V[i].A[3] = (Vv - lpv) / Surface.LightMap->VScale; }
				if (Mc) { V[i].A[4] = (U - mpu) / Surface.MacroTexture->UScale; V[i].A[5] = (Vv - mpv) / Surface.MacroTexture->VScale; }
				if (Fg) { V[i].A[6] = (U - fpu) / Surface.FogMap->UScale; V[i].A[7] = (Vv - fpv) / Surface.FogMap->VScale; }
			}
			const INT mipT = PickMip(Tex, Footprint(V, n, 0, ProjZ), UseMips), mipL = Lm ? PickMip(Lm, Footprint(V, n, 2, ProjZ), UseMips) : 0;
			const INT mipM = Mc ? PickMip(Mc, Footprint(V, n, 4, ProjZ), UseMips) : 0, mipF = Fg ? PickMip(Fg, Footprint(V, n, 6, ProjZ), UseMips) : 0;
			const FLOAT sT = 1.f / (1 << mipT), sL = 1.f / (1 << mipL), sM = 1.f / (1 << mipM), sF = 1.f / (1 << mipF);
			auto Shade = [&](INT x, INT y, FLOAT iz, const FLOAT* a, DWORD& Dst, FLOAT& Z)
			{
				if (iz < Z) return;                                                                                        // depth: larger 1/z is nearer
				DWORD t = Sample(Tex, mipT, a[0] * sT, a[1] * sT, Point);
				if (Masked && (t >> 24) < 128) return;
				INT r = (t >> 16) & 255, g = (t >> 8) & 255, b = t & 255, al = t >> 24;
				if (Mc) { DWORD m = Sample(Mc, mipM, a[4] * sM, a[5] * sM, 0); r = (r * ((m >> 16) & 255)) >> 7; g = (g * ((m >> 8) & 255)) >> 7; b = (b * (m & 255)) >> 7; }
				if (Lm)
				{
					DWORD l = Sample(Lm, mipL, a[2] * sL, a[3] * sL, 0);                                                   // 0..127 per channel = 0..2.0
					r = (r * (INT)((l >> 16) & 127) * 2) / 127; g = (g * (INT)((l >> 8) & 127) * 2) / 127; b = (b * (INT)(l & 127) * 2) / 127;
				}
				if (Fg) { DWORD f = Sample(Fg, mipF, a[6] * sF, a[7] * sF, 0); r += (INT)(((f >> 16) & 127) * 2); g += (INT)(((f >> 8) & 127) * 2); b += (INT)((f & 127) * 2); }
				Write(Dst, Z, iz, r, g, b, al, Flags, WriteDepth);
			};
			FillPolygon(Frame, V, n, Fg ? 8 : (Mc ? 6 : (Lm ? 4 : 2)), Clip, Shade, ProjZ);
		}
		unguard;
	}

	/*-------------------------------------------------------------------------
		Meshes (Gouraud triangles/polygons).
	-------------------------------------------------------------------------*/

	void DrawGouraudPolygon(FSceneNode* Frame, FTextureInfo& Info, FTransTexture** Pts, INT NumPts, DWORD PolyFlags, FSpanBuffer* Span)
	{
		guard(UNabSoftRenderDevice::DrawGouraudPolygon);
		if (NumPts < 3 || (PolyFlags & PF_Invisible)) return;
		DWORD Flags = AdjustFlags(PolyFlags);
		if (Info.Palette && Info.Palette[128].A != 255 && !(Flags & PF_Translucent)) Flags |= PF_Highlighted;
		const UBOOL Masked = (Flags & PF_Masked) != 0, Point = (Flags & PF_NoSmooth) != 0 || NoFiltering, Lit = !(Flags & PF_Modulated);
		FTex* Tex = GetTexture(Info, (PolyFlags & PF_Masked) != 0); if (!Tex) return;   // (AdjustFlags)
		const FLOAT ProjZ = Frame->Proj.Z; const FRect Clip = FrameRect(Frame);
		const UBOOL Fog = ((Flags & (PF_RenderFog | PF_Translucent | PF_Modulated)) == PF_RenderFog);
		const UBOOL WriteDepth = (Flags & PF_Occlude) != 0;
		FVtx V[MAXV]; const INT n = Min<INT>(NumPts, MAXV - 2);
		for (INT i = 0; i < n; i++)
		{
			const FTransTexture* P = Pts[i];
			V[i].P[0] = P->Point.X; V[i].P[1] = P->Point.Y; V[i].P[2] = P->Point.Z;
			V[i].A[0] = P->U / Info.UScale; V[i].A[1] = P->V / Info.VScale;
			V[i].A[2] = P->Light.X; V[i].A[3] = P->Light.Y; V[i].A[4] = P->Light.Z;
			V[i].A[5] = P->Fog.X; V[i].A[6] = P->Fog.Y; V[i].A[7] = P->Fog.Z; V[i].A[8] = P->Fog.W;
		}
		const INT mip = PickMip(Tex, Footprint(V, n, 0, ProjZ), UseMips); const FLOAT sT = 1.f / (1 << mip);
		auto Shade = [&](INT x, INT y, FLOAT iz, const FLOAT* a, DWORD& Dst, FLOAT& Z)
		{
			if (iz < Z) return;
			DWORD t = Sample(Tex, mip, a[0] * sT, a[1] * sT, Point);
			if (Masked && (t >> 24) < 128) return;
			FLOAT lr = 1.f, lg = 1.f, lb = 1.f;
			if (Lit) { lr = a[2]; lg = a[3]; lb = a[4]; }
			FLOAT r = ((t >> 16) & 255) * lr, g = ((t >> 8) & 255) * lg, b = (t & 255) * lb;
			if (Fog) { FLOAT k = 1.f - a[8]; r = r * k + a[5] * 255.f; g = g * k + a[6] * 255.f; b = b * k + a[7] * 255.f; }
			Write(Dst, Z, iz, (INT)r, (INT)g, (INT)b, t >> 24, Flags, WriteDepth);
		};
		FillPolygon(Frame, V, n, 9, Clip, Shade, ProjZ);
		unguard;
	}

	/*-------------------------------------------------------------------------
		Tiles (HUD, fonts, sprites).
	-------------------------------------------------------------------------*/

	void DrawTile(FSceneNode* Frame, FTextureInfo& Info, FLOAT X, FLOAT Y, FLOAT XL, FLOAT YL, FLOAT U, FLOAT V, FLOAT UL, FLOAT VL, FSpanBuffer* Span, FLOAT Z, FPlane Col, FPlane Fog, DWORD PolyFlags)
	{
		guard(UNabSoftRenderDevice::DrawTile);
		if (PolyFlags & PF_Invisible) return;
		DWORD Flags = AdjustFlags(PolyFlags);
		if (Info.Palette && Info.Palette[128].A != 255 && !(Flags & PF_Translucent)) Flags |= PF_Highlighted;
		const UBOOL Masked = (Flags & PF_Masked) != 0, Point = (Flags & PF_NoSmooth) != 0 || NoFiltering;
		FTex* Tex = GetTexture(Info, (PolyFlags & PF_Masked) != 0); if (!Tex) return;   // (AdjustFlags)
		static const UBOOL DebugTiles = getenv("NAB_SOFT_DEBUG_TILES") != NULL;
		if (DebugTiles && XL <= 40.f && YL <= 40.f)
		{
			static QWORD Seen[64]; static INT NumSeen = 0; UBOOL Known = 0; for (INT i = 0; i < NumSeen; i++) if (Seen[i] == Info.CacheID) Known = 1;
			if (!Known && NumSeen < 64)
			{
				Seen[NumSeen++] = Info.CacheID;
				if (Info.Texture && appStrstr(Info.Texture->GetName(), TEXT("Cursor")) && Info.Format == TEXF_P8 && Info.Mips[0] && Info.Mips[0]->DataPtr)
				{
					INT Hist[256] = {0}; for (INT i = 0; i < Info.USize * Info.VSize; i++) Hist[Info.Mips[0]->DataPtr[i]]++;
					for (INT y = 0; y < Info.VSize && y < 32; y++) { TCHAR Line[40]; for (INT x = 0; x < Info.USize && x < 32; x++) Line[x] = TEXT('0') + Info.Mips[0]->DataPtr[y * Info.USize + x]; Line[Min<INT>(Info.USize, 32)] = 0; debugf(TEXT("NABCURSOR row %02d %s"), y, Line); }
					for (INT i = 0; i < 256; i++) if (Hist[i]) debugf(TEXT("NABCURSOR index %d: %d px, palette %02x%02x%02x a=%d"), i, Hist[i], Info.Palette[i].R, Info.Palette[i].G, Info.Palette[i].B, Info.Palette[i].A);
				}
				debugf(TEXT("NABTILE %s fmt=%d %dx%d flags=0x%x(masked=%d hl=%d trans=%d mod=%d) pal0=%08x pal128a=%d tile=%.0fx%.0f col=%.2f,%.2f,%.2f"),
					Info.Texture ? Info.Texture->GetName() : TEXT("(none)"), (INT)Info.Format, Info.USize, Info.VSize, PolyFlags, (PolyFlags & PF_Masked) != 0, (PolyFlags & PF_Highlighted) != 0,
					(PolyFlags & PF_Translucent) != 0, (PolyFlags & PF_Modulated) != 0, Info.Palette ? *(DWORD*)&Info.Palette[0] : 0, Info.Palette ? Info.Palette[128].A : -1, XL, YL, Col.X, Col.Y, Col.Z);
			}
		}
		const FRect C = FrameRect(Frame);
		const INT x0 = Max(C.X0, Frame->XB + CeilI(X - 0.5f)), x1 = Min(C.X1, Frame->XB + CeilI(X + XL - 0.5f));
		const INT y0 = Max(C.Y0, Frame->YB + CeilI(Y - 0.5f)), y1 = Min(C.Y1, Frame->YB + CeilI(Y + YL - 0.5f));
		if (x0 >= x1 || y0 >= y1) return;
		const FLOAT iz = Z > 0.f ? 1.f / Z : 1e6f; const UBOOL WriteDepth = (Flags & PF_Occlude) != 0;
		const UBOOL Mod = (Flags & PF_Modulated) != 0;
		const INT cr = Mod ? 255 : ToByte(Col.X), cg = Mod ? 255 : ToByte(Col.Y), cb = Mod ? 255 : ToByte(Col.Z);
		const FLOAT du = UL / XL / Info.UScale, dv = VL / YL / Info.VScale;
		const FLOAT u0 = U / Info.UScale, v0 = V / Info.VScale;
		const INT mip = (!Point) ? PickMip(Tex, Max(fabsf(du), fabsf(dv)), UseMips) : 0; const FLOAT sT = 1.f / (1 << mip);
		for (INT y = y0; y < y1; y++)
		{
			const FLOAT ty = (v0 + (y + 0.5f - Frame->YB - Y) * dv) * sT;
			DWORD* Row = Color + (size_t)y * W; FLOAT* DRow = Depth + (size_t)y * W;
			for (INT x = x0; x < x1; x++)
			{
				if (iz < DRow[x]) continue;
				const FLOAT tx = (u0 + (x + 0.5f - Frame->XB - X) * du) * sT;
				DWORD t = Sample(Tex, mip, tx, ty, Point);
				if (Masked && (t >> 24) < 128) continue;
				Write(Row[x], DRow[x], iz, (((t >> 16) & 255) * cr) / 255, (((t >> 8) & 255) * cg) / 255, ((t & 255) * cb) / 255, t >> 24, Flags, WriteDepth);
			}
		}
		unguard;
	}

	/*-------------------------------------------------------------------------
		Lines and points.
	-------------------------------------------------------------------------*/

	void PutPixel(INT x, INT y, DWORD c, UBOOL Occlude, FLOAT iz)
	{
		if ((DWORD)x >= (DWORD)W || (DWORD)y >= (DWORD)H) return;
		if (iz > 0.f && iz < Depth[(size_t)y * W + x]) return;
		Color[(size_t)y * W + x] = c;
	}

	void Draw2DLine(FSceneNode* Frame, FPlane Col, DWORD LineFlags, FVector P1, FVector P2)
	{
		guard(UNabSoftRenderDevice::Draw2DLine);
		static const UBOOL DebugLn = getenv("NAB_SOFT_DEBUG_TILES") != NULL; static INT NLn = 0;
		if (DebugLn && NLn < 12) { NLn++; debugf(TEXT("NABLINE %.0f,%.0f - %.0f,%.0f col=%.2f,%.2f,%.2f flags=0x%x"), P1.X, P1.Y, P2.X, P2.Y, Col.X, Col.Y, Col.Z, LineFlags); }
		const DWORD c = 0xFF000000u | ((DWORD)ToByte(Col.X) << 16) | ((DWORD)ToByte(Col.Y) << 8) | ToByte(Col.Z);
		FLOAT x0 = P1.X + Frame->XB, y0 = P1.Y + Frame->YB, x1 = P2.X + Frame->XB, y1 = P2.Y + Frame->YB;
		INT steps = (INT)Max(fabsf(x1 - x0), fabsf(y1 - y0)); if (steps < 1) steps = 1; if (steps > 8192) return;
		const FLOAT iz = P1.Z > 0.f ? 1.f / P1.Z : 0.f;
		for (INT i = 0; i <= steps; i++) PutPixel(FloorI(x0 + (x1 - x0) * i / steps), FloorI(y0 + (y1 - y0) * i / steps), c, 0, iz);
		unguard;
	}

	void Draw2DPoint(FSceneNode* Frame, FPlane Col, DWORD LineFlags, FLOAT X1, FLOAT Y1, FLOAT X2, FLOAT Y2, FLOAT Z)
	{
		guard(UNabSoftRenderDevice::Draw2DPoint);
		static const UBOOL DebugPts = getenv("NAB_SOFT_DEBUG_TILES") != NULL; static INT NPts = 0;
		if (DebugPts && NPts < 40 && (X2 - X1) > 2.f) { NPts++; debugf(TEXT("NABPOINT rect %.0f,%.0f - %.0f,%.0f z=%.2f col=%.2f,%.2f,%.2f flags=0x%x"), X1, Y1, X2, Y2, Z, Col.X, Col.Y, Col.Z, LineFlags); }
		const DWORD c = 0xFF000000u | ((DWORD)ToByte(Col.X) << 16) | ((DWORD)ToByte(Col.Y) << 8) | ToByte(Col.Z);
		const FLOAT iz = Z > 0.f ? 1.f / Z : 0.f;
		for (INT y = FloorI(Y1 + Frame->YB); y <= FloorI(Y2 + Frame->YB); y++) for (INT x = FloorI(X1 + Frame->XB); x <= FloorI(X2 + Frame->XB); x++) PutPixel(x, y, c, 0, iz);
		unguard;
	}
};

IMPLEMENT_CLASS(UNabSoftRenderDevice);

// Called by the engine when it loads the package: registers the device class.
void autoInitializeRegistrantsNabSoftDrv(void)
{
	UClass* C = UNabSoftRenderDevice::StaticClass();
	debugf(TEXT("NabSoftDrv: registered class %s (outer %s)"), *C->GetFullName(), C->GetOuter() ? C->GetOuter()->GetName() : TEXT("none"));
}
