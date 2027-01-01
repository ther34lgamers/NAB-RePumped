/*=============================================================================
	NabNatives.cpp: the four natives that Nerf Arena Blast's own Core.dll added
	and the OldUnreal 469 engine does not have (Core.Object, indices 737..740).

	  737 SetTrace(Topic, Depth, Dynamic)            debug trace filter  -> accepted and ignored
	  738 GetTrace(out Topic, out Depth, out Dynamic)                    -> reports "no filter"
	  739 SetConfigString(Section, Key, Value, Filename)
	  740 GetConfigString(Section, Key, Filename) -> string

	The script declarations stay exactly as NAB's compiled packages expect them
	(final static functions of Object), so NAB's unmodified bytecode keeps working;
	GNatives[] is global, hence the functions can live in any module the engine loads.

	Config file names: 469e's FConfigCache already translates "User.ini" and
	"System.ini". NAB's own system ini was called "Nerf.ini", so that name (and an
	empty name) is mapped to System.ini too.
=============================================================================*/

#include <stdio.h>
#include "Core.h"
#include "GamepadBackend.h"
#include "MacStaticModule.h"

// The mesh lighting curve (classic or soft, src/native/common/NabMeshLight.h; Linux and Android), its settings in
// Engine.NabMatTable (bSoftMeshLight, MeshLightSoftness, MeshLightFill: Options > Graphics). Installed once Render.so is
// there: from the gamepad poll (every client frame) and the per-map materials call.
#define NABML_ENGINE 469
#include "NabMeshLight.h"
static void NabMeshLightInstall() { NabMeshLightInstall469( TEXT("NabMatTable") ); }

IMPLEMENT_PACKAGE(NabCompat);

// A host for the member-function pointers (never instantiated; the engine calls the
// natives on whatever object is current, like for any static native). It is declared as a
// native class (script side: NabCompat/Classes/NabNatives.uc) because the engine refuses to
// bind a native module whose package has no native class.
class UNabNatives : public UObject
{
public:
	DECLARE_CLASS(UNabNatives,UObject,0,NabCompat)
	NO_DEFAULT_CONSTRUCTOR(UNabNatives)
	void execSetTrace( FFrame& Stack, RESULT_DECL );
	void execGetTrace( FFrame& Stack, RESULT_DECL );
	void execSetConfigString( FFrame& Stack, RESULT_DECL );
	void execGetConfigString( FFrame& Stack, RESULT_DECL );
	void execNabGamepadPoll( FFrame& Stack, RESULT_DECL );
	void execNabGamepadRumble( FFrame& Stack, RESULT_DECL );
	void execNabGamepadName( FFrame& Stack, RESULT_DECL );
	void execNabApplyMaterials( FFrame& Stack, RESULT_DECL );
};

IMPLEMENT_CLASS(UNabNatives);
MAC_MODULE_CLASS(UNabNatives);

static FString NabConfigFile( const FString& Name )
{
	if( Name.Len()==0 || Name==TEXT("Nerf.ini") || Name==TEXT("Nerf") || Name==TEXT("System") )
		return FString(TEXT("System.ini"));
	return Name;
}

void UNabNatives::execSetTrace( FFrame& Stack, RESULT_DECL )
{
	P_GET_STR(Topic);
	P_GET_INT(Depth);
	P_GET_INT(Dynamic);
	P_FINISH;
	// NAB used this for its UnrealScript trace filter; there is nothing to configure here.
	// NAB RePumped: the topic NabTextInput is the menu saying that an edit box has the keyboard focus (Depth 1) or lost it (0), and
	// where the box ends on the screen (Dynamic, thousandths of its height): WindowConsole.NabTextInput. Where NAB_TEXT_FILE is set
	// (the Android app), it is written there as "<0|1> <thousandths>", and the app shows or hides the on-screen keyboard.
	if( Topic==TEXT("NabTextInput") )
	{
		const char* Path = getenv("NAB_TEXT_FILE");
		if( Path && *Path )
		{
			char Tmp[1024]; snprintf( Tmp, sizeof(Tmp), "%s.tmp", Path );
			FILE* F = fopen( Tmp, "w" );
			if( F ) { fprintf( F, "%d %d\n", Depth ? 1 : 0, Dynamic ); fclose( F ); rename( Tmp, Path ); }
		}
	}
}
IMPLEMENT_FUNCTION( UNabNatives, 737, execSetTrace );

void UNabNatives::execGetTrace( FFrame& Stack, RESULT_DECL )
{
	P_GET_STR_REF(Topic);
	P_GET_INT_REF(Depth);
	P_GET_INT_REF(Dynamic);
	P_FINISH;
	*Topic = TEXT("");
	*Depth = 0;
	*Dynamic = 0;
}
IMPLEMENT_FUNCTION( UNabNatives, 738, execGetTrace );

void UNabNatives::execSetConfigString( FFrame& Stack, RESULT_DECL )
{
	P_GET_STR(Section);
	P_GET_STR(Key);
	P_GET_STR(Value);
	P_GET_STR(Filename);
	P_FINISH;
	if( GConfig && Section.Len() && Key.Len() )
	{
		FString File = NabConfigFile( Filename );
		GConfig->SetString( *Section, *Key, *Value, *File );
		GConfig->Flush( 0, *File );
	}
}
IMPLEMENT_FUNCTION( UNabNatives, 739, execSetConfigString );

void UNabNatives::execGetConfigString( FFrame& Stack, RESULT_DECL )
{
	P_GET_STR(Section);
	P_GET_STR(Key);
	P_GET_STR(Filename);
	P_FINISH;
	FString Value;
	if( GConfig && Section.Len() && Key.Len() )
	{
		FString File = NabConfigFile( Filename );
		if( !GConfig->GetString( *Section, *Key, Value, *File ) )
			Value = TEXT("");
	}
	*(FString*)Result = Value;
}
IMPLEMENT_FUNCTION( UNabNatives, 740, execGetConfigString );

/*-----------------------------------------------------------------------------
	NAB RePumped gamepad natives (indices 741..743), implemented by GamepadSDL.cpp.
	  741 NabGamepadPoll(out LX, out LY, out RX, out RY, out LT, out RT, out Buttons) -> bool connected
	  742 NabGamepadRumble(Low, High, Seconds)
	  743 NabGamepadName() -> string
-----------------------------------------------------------------------------*/
void UNabNatives::execNabGamepadPoll( FFrame& Stack, RESULT_DECL )
{
	NabMeshLightInstall();
	P_GET_FLOAT_REF(LX);
	P_GET_FLOAT_REF(LY);
	P_GET_FLOAT_REF(RX);
	P_GET_FLOAT_REF(RY);
	P_GET_FLOAT_REF(LT);
	P_GET_FLOAT_REF(RT);
	P_GET_INT_REF(Buttons);
	P_FINISH;
	NabPadState S;
	NabPadPoll( &S );
	*LX = S.Axis[0]; *LY = S.Axis[1]; *RX = S.Axis[2]; *RY = S.Axis[3]; *LT = S.Axis[4]; *RT = S.Axis[5];
	*Buttons = S.Buttons;
	*(DWORD*)Result = S.Connected ? 1 : 0;
}
IMPLEMENT_FUNCTION( UNabNatives, 741, execNabGamepadPoll );

void UNabNatives::execNabGamepadRumble( FFrame& Stack, RESULT_DECL )
{
	P_GET_FLOAT(Low);
	P_GET_FLOAT(High);
	P_GET_FLOAT(Seconds);
	P_FINISH;
	NabPadRumble( Low, High, Seconds );
}
IMPLEMENT_FUNCTION( UNabNatives, 742, execNabGamepadRumble );

void UNabNatives::execNabGamepadName( FFrame& Stack, RESULT_DECL )
{
	P_FINISH;
	*(FString*)Result = FString( appFromAnsi( NabPadName() ) );
}
IMPLEMENT_FUNCTION( UNabNatives, 743, execNabGamepadName );


/*-----------------------------------------------------------------------------
	NAB RePumped materials layer (index 744).
	  744 NabApplyMaterials() -> int : for every texture currently loaded, assign the normal map named in NabMaterials.txt
	      (System\NabMaterials.txt, generated by tools/gen_materials.py: one "Package.Group.Texture=Package.Group.Map;spec;gloss;metal"
	      line each: diffuse = normal map and its reflection parameters) to its BumpMap slot, loading the normal map on demand, and
	      stores the reflection parameters in the normal map's Specular (strength), Diffuse (gloss/16) and Alpha (1-metal) properties,
	      which the patched XOpenGLDrv reads (they are otherwise unused on a bump map). An optional fifth field names a contour-smoothed
	      2x copy of the texture in the same palette (logos and emblems): its mips are copied into the texture's CompMips with
	      CompFormat P8 and bHasComp set. UTexture::Lock then serves the 2x mips and scales UScale by Mips(0).USize/CompMips(0).USize,
	      so surfaces keep their mapping. Returns the number of textures changed.
	      NabApplyMaterials(true) removes them again (normal maps unassigned, 2x mips dropped, textures flagged as changed so the render
	      device re-uploads them): the original rendering, for the Materials option in the video settings.
	      Call once per map after the level's textures are loaded (PlayerPawn.NabApplyMaterials -> NabMatTable.ApplyMaterials).
-----------------------------------------------------------------------------*/
// diffuse texture path -> normal map path (case-insensitive: a hash of the key is compared first, then the strings)
static TArray<DWORD>   GNabHashes;
static TArray<FString> GNabKeys;
static TArray<FString> GNabVals;
static UBOOL GNabMaterialsLoaded = 0;
static INT GNabHDCount = 0;

// Engine's FMipmap (UnTex.h): FMipmapBase { BYTE* DataPtr; INT USize, VSize; BYTE UBits, VBits; } + TLazyArray<BYTE> DataArray.
// Mirrored here with Core types only; the layout is checked against the texture's USize/VSize properties before use.
struct FNabMip
{
	BYTE* DataPtr;
	INT USize, VSize;
	BYTE UBits, VBits;
	TLazyArray<BYTE> DataArray;
	FNabMip() : DataPtr(NULL), USize(0), VSize(0), UBits(0), VBits(0) {}
};

// Texture properties the materials layer writes, found by name (see execNabApplyMaterials).
struct FNabTexProps
{
	UArrayProperty* Mips = NULL; UArrayProperty* CompMips = NULL; UBoolProperty* HasComp = NULL; UBoolProperty* RealtimeChanged = NULL;
	UByteProperty* CompFormat = NULL; UIntProperty* USize = NULL; UIntProperty* VSize = NULL;
	UBOOL Ok = 0;
};
static const FNabTexProps& NabTexProps( UClass* TexClass )
{
	static FNabTexProps P; static UBOOL Init = 0;
	if( !Init )
	{
		Init = 1;
		P.Mips = FindObject<UArrayProperty>( TexClass, TEXT("Mips") );
		P.CompMips = FindObject<UArrayProperty>( TexClass, TEXT("CompMips") );
		P.HasComp = FindObject<UBoolProperty>( TexClass, TEXT("bHasComp") );
		P.RealtimeChanged = FindObject<UBoolProperty>( TexClass, TEXT("bRealtimeChanged") );
		P.CompFormat = FindObject<UByteProperty>( TexClass, TEXT("CompFormat") );
		UClass* BitmapClass = TexClass->GetSuperClass();
		P.USize = BitmapClass ? FindObject<UIntProperty>( BitmapClass, TEXT("USize") ) : NULL;
		P.VSize = BitmapClass ? FindObject<UIntProperty>( BitmapClass, TEXT("VSize") ) : NULL;
		P.Ok = P.Mips && P.CompMips && P.HasComp && P.RealtimeChanged && P.CompFormat && P.USize && P.VSize;
		if( !P.Ok )
			debugf( TEXT("NabCompat: Texture mip properties not found; 2x textures disabled") );
	}
	return P;
}
static void NabSetBool( UObject* O, UBoolProperty* B, UBOOL V )
{
	BITFIELD& F = *(BITFIELD*)( (BYTE*)O + B->Offset );
	if( V ) F |= B->BitMask; else F &= ~B->BitMask;
}

// Install HD's mips as T's CompMips (P8, same palette). Returns 1 when done.
static UBOOL NabInstallHD( UObject* T, UObject* HD, UClass* TexClass )
{
	const FNabTexProps& P = NabTexProps( TexClass );
	if( !P.Ok || !HD->IsA(TexClass) )
		return 0;
	UArrayProperty* MipsProp = P.Mips; UArrayProperty* CompProp = P.CompMips; UBoolProperty* HasCompProp = P.HasComp;
	UByteProperty* CompFmtProp = P.CompFormat; UIntProperty* USizeProp = P.USize; UIntProperty* VSizeProp = P.VSize;
	TArray<FNabMip>& Src  = *(TArray<FNabMip>*)( (BYTE*)HD + MipsProp->Offset );
	TArray<FNabMip>& Dst  = *(TArray<FNabMip>*)( (BYTE*)T + CompProp->Offset );
	TArray<FNabMip>& Base = *(TArray<FNabMip>*)( (BYTE*)T + MipsProp->Offset );
	BITFIELD& Flags = *(BITFIELD*)( (BYTE*)T + HasCompProp->Offset );
	if( (Flags & HasCompProp->BitMask) || Dst.Num() || !Src.Num() || !Base.Num() )
		return 0;
	INT TU = *(INT*)( (BYTE*)T + USizeProp->Offset ), TV = *(INT*)( (BYTE*)T + VSizeProp->Offset );
	INT HU = *(INT*)( (BYTE*)HD + USizeProp->Offset ), HV = *(INT*)( (BYTE*)HD + VSizeProp->Offset );
	// layout check: the mirrored struct must read the sizes the properties hold, and HD must be exactly 2x T
	if( Src(0).USize!=HU || Src(0).VSize!=HV || Base(0).USize!=TU || Base(0).VSize!=TV || HU!=2*TU || HV!=2*TV )
	{
		static INT Warned = 0;
		if( Warned++ < 3 )
			debugf( TEXT("NabCompat: 2x texture %s skipped (sizes %ix%i/%ix%i, mips %ix%i/%ix%i)"), HD->GetPathName(), HU, HV, TU, TV, Src(0).USize, Src(0).VSize, Base(0).USize, Base(0).VSize );
		return 0;
	}
	for( INT i=0; i<Src.Num(); i++ )
	{
		FNabMip& S = Src(i);
		S.DataArray.Load();
		if( S.DataArray.Num() != S.USize*S.VSize )
			break;
		FNabMip* M = new(Dst) FNabMip;
		M->USize = S.USize; M->VSize = S.VSize; M->UBits = S.UBits; M->VBits = S.VBits;
		M->DataArray.Add( S.DataArray.Num() );
		appMemcpy( &M->DataArray(0), &S.DataArray(0), S.DataArray.Num() );
		M->DataPtr = &M->DataArray(0);
	}
	if( !Dst.Num() )
		return 0;
	*( (BYTE*)T + CompFmtProp->Offset ) = 0;              // TEXF_P8: T's own palette
	Flags |= HasCompProp->BitMask;
	NabSetBool( T, P.RealtimeChanged, 1 );                // render devices that already uploaded T re-upload it
	return 1;
}

// Undo NabInstallHD: drop T's 2x mips (back to its own), so every renderer shows the original texture again.
static UBOOL NabRemoveHD( UObject* T, UClass* TexClass )
{
	const FNabTexProps& P = NabTexProps( TexClass );
	if( !P.Ok )
		return 0;
	TArray<FNabMip>& Comp = *(TArray<FNabMip>*)( (BYTE*)T + P.CompMips->Offset );
	BITFIELD& Flags = *(BITFIELD*)( (BYTE*)T + P.HasComp->Offset );
	if( !(Flags & P.HasComp->BitMask) || *( (BYTE*)T + P.CompFormat->Offset ) != 0 || !Comp.Num() )
		return 0;
	Flags &= ~P.HasComp->BitMask;
	Comp.Empty();
	NabSetBool( T, P.RealtimeChanged, 1 );
	return 1;
}

/*-----------------------------------------------------------------------------
	The larger textures (NAB-RePumped-4x; tools/gen_hd.py, docs/HD_TEXTURES.md). NabHD.txt, beside NabMaterials.txt:
	"Package.Group.Name=NabHD_Package.Group.Name;masked", each a texture whose CompMips hold the picture 4 (or 2) times larger as BC1,
	or BC3 where the original is masked. Each loaded texture the table names gets those CompMips as its own, with their format and
	bHasComp: UTexture::Lock then serves them in place of the P8 mips and scales by Mips(0).USize / CompMips(0).USize, so every
	surface and mesh keeps its mapping (The Fallen's DS9HD.h, here through properties as NabInstallHD). A texture with a larger
	picture gets no 2x logo: the larger picture replaces it (a logo already installed is taken off first).
	Follows the Materials setting (NabApplyMaterials(true) switches them off); NAB_HD=0 in the environment: never on.
	Off only clears bHasComp and keeps the CompMips (The Fallen, 2026-11-30: something keeps a locked FTextureInfo of a mesh skin
	across frames that points into the mip entries; emptying them there left pointers into freed memory). On again sets it back.
-----------------------------------------------------------------------------*/
static TArray<FString> GNabHDKeys, GNabHDPics;
static TArray<BYTE> GNabHDFailed;
static TMap<DWORD, INT> GNabHDFirst;                           // hash -> first entry; GNabHDNext chains entries of the same hash
static TArray<INT> GNabHDNext;
static UBOOL GNabHDLoaded = 0;

static void NabLoadHDTable()
{
	GNabHDLoaded = 1;
	const TCHAR* E = appFromAnsi( getenv("NAB_HD") ? getenv("NAB_HD") : "1" );
	if( appAtoi( E )==0 ) { debugf( TEXT("NabCompat: larger textures off (NAB_HD=0)") ); return; }
	FString Text, Base = appBaseDir();
	if( !appLoadFileToString( Text, *(Base + TEXT("NabHD.txt")) ) && !appLoadFileToString( Text, *(Base + TEXT("../System/NabHD.txt")) )
	 && !appLoadFileToString( Text, *(Base + TEXT("../../System/NabHD.txt")) ) )
		return;
	for( const TCHAR* P=*Text; *P; )
	{
		const TCHAR* L = P; while( *L && *L!='\n' && *L!='\r' ) L++;
		TCHAR Buf[512]; INT N = Min<INT>( L - P, 511 ); appMemcpy( Buf, P, N * sizeof(TCHAR) ); Buf[N] = 0;
		P = L; while( *P=='\n' || *P=='\r' ) P++;
		FString Line( Buf ); INT Eq = Line.InStr( TEXT("=") ); if( Eq<=0 || Buf[0]=='#' ) continue;
		FString Rest = Line.Mid( Eq + 1 ); INT S = Rest.InStr( TEXT(";") );
		INT i = GNabHDKeys.Num(); new(GNabHDKeys) FString( Line.Left( Eq ) ); new(GNabHDPics) FString( S>=0 ? Rest.Left( S ) : Rest );
		GNabHDFailed.AddItem( 0 );
		DWORD H = appStrihash( *GNabHDKeys(i) ); INT* First = GNabHDFirst.Find( H );
		GNabHDNext.AddItem( First ? *First : INDEX_NONE ); GNabHDFirst.Set( H, i );
	}
	debugf( TEXT("NabCompat: %i larger textures in NabHD.txt"), GNabHDKeys.Num() );
}

static INT NabHDFind( const FString& Path )
{
	INT* First = GNabHDFirst.Find( appStrihash( *Path ) );
	for( INT i = First ? *First : INDEX_NONE; i!=INDEX_NONE; i = GNabHDNext(i) )
		if( appStricmp( *GNabHDKeys(i), *Path )==0 ) return i;
	return INDEX_NONE;
}

// HD's CompMips (BC1/BC3, k = 2..8 times T's size) copied to T's. 1 when done.
static UBOOL NabInstallLarger( UObject* T, UObject* HD, UClass* TexClass )
{
	const FNabTexProps& P = NabTexProps( TexClass );
	if( !P.Ok || !HD->IsA(TexClass) ) return 0;
	BITFIELD& Flags = *(BITFIELD*)( (BYTE*)T + P.HasComp->Offset ); BITFIELD HDFlags = *(BITFIELD*)( (BYTE*)HD + P.HasComp->Offset );
	TArray<FNabMip>& Src  = *(TArray<FNabMip>*)( (BYTE*)HD + P.CompMips->Offset );
	TArray<FNabMip>& Dst  = *(TArray<FNabMip>*)( (BYTE*)T + P.CompMips->Offset );
	TArray<FNabMip>& Base = *(TArray<FNabMip>*)( (BYTE*)T + P.Mips->Offset );
	if( (Flags & P.HasComp->BitMask) || Dst.Num() || !(HDFlags & P.HasComp->BitMask) || !Src.Num() || !Base.Num() ) return 0;
	INT TU = Base(0).USize, TV = Base(0).VSize, HU = Src(0).USize, HV = Src(0).VSize;
	if( TU!=*(INT*)( (BYTE*)T + P.USize->Offset ) || TV!=*(INT*)( (BYTE*)T + P.VSize->Offset )             // the mirrored layout reads the sizes
	 || TU<=0 || TV<=0 || HU % TU || HV % TV || HU / TU != HV / TV || HU / TU < 2 || HU / TU > 8 )
	{
		static INT Warned = 0;
		if( Warned++ < 5 ) debugf( TEXT("NabCompat: larger texture %s skipped (%ix%i for %ix%i)"), HD->GetPathName(), HU, HV, TU, TV );
		return 0;
	}
	Dst.Empty( Src.Num() );                                     // room for all at once: the entries must never move
	for( INT i=0; i<Src.Num(); i++ )
	{
		FNabMip& S = Src(i); S.DataArray.Load(); if( !S.DataArray.Num() ) break;
		FNabMip* M = new(Dst) FNabMip;
		M->USize = S.USize; M->VSize = S.VSize; M->UBits = S.UBits; M->VBits = S.VBits;
		M->DataArray.Add( S.DataArray.Num() ); appMemcpy( &M->DataArray(0), &S.DataArray(0), S.DataArray.Num() );
		M->DataPtr = &M->DataArray(0);
	}
	if( !Dst.Num() ) return 0;
	*( (BYTE*)T + P.CompFormat->Offset ) = *( (BYTE*)HD + P.CompFormat->Offset );
	Flags |= P.HasComp->BitMask; NabSetBool( T, P.RealtimeChanged, 1 );
	return 1;
}

// Every loaded texture the table names: its larger picture on (bOff=0) or off. Returns the number changed; Bytes: what was copied.
static INT NabApplyLarger( UClass* TexClass, UBOOL bOff, QWORD& Bytes )
{
	if( !GNabHDLoaded ) NabLoadHDTable();
	const FNabTexProps& P = NabTexProps( TexClass );
	if( !GNabHDKeys.Num() || !P.Ok ) return 0;
	INT Changed = 0;
	for( FObjectIterator It; It; ++It )
	{
		UObject* T = *It;
		if( !T || !T->IsA(TexClass) || T->GetOuter() && appStrnicmp( T->GetOuter()->GetName(), TEXT("NabHD_"), 6 )==0 ) continue;
		BITFIELD& Flags = *(BITFIELD*)( (BYTE*)T + P.HasComp->Offset ); UBOOL Has = (Flags & P.HasComp->BitMask) != 0;
		TArray<FNabMip>& Comp = *(TArray<FNabMip>*)( (BYTE*)T + P.CompMips->Offset ); TArray<FNabMip>& Own = *(TArray<FNabMip>*)( (BYTE*)T + P.Mips->Offset );
		BYTE Fmt = *( (BYTE*)T + P.CompFormat->Offset );
		UBOOL Ours = Comp.Num() && Own.Num() && Fmt!=0 && Comp(0).USize > Own(0).USize;          // BC CompMips larger than its own: ours
		if( bOff )
		{
			if( Has && Ours && NabHDFind( T->GetPathName() )!=INDEX_NONE ) { Flags &= ~P.HasComp->BitMask; NabSetBool( T, P.RealtimeChanged, 1 ); Changed++; }
			continue;
		}
		if( Has && Fmt!=0 ) continue;                                                   // ours already, or the package's own compressed mips
		INT i = NabHDFind( T->GetPathName() ); if( i==INDEX_NONE || GNabHDFailed(i) ) continue;
		if( Ours ) { Flags |= P.HasComp->BitMask; NabSetBool( T, P.RealtimeChanged, 1 ); Changed++; continue; }       // switched off before: on again
		if( Has ) NabRemoveHD( T, TexClass );                                           // a 2x logo (P8): the larger picture replaces it
		UObject* HD = UObject::StaticLoadObject( TexClass, NULL, *GNabHDPics(i), NULL, LOAD_NoWarn|LOAD_Quiet, NULL );
		if( HD && NabInstallLarger( T, HD, TexClass ) )
		{
			Changed++;
			for( INT m=0; m<Comp.Num(); m++ ) Bytes += Comp(m).DataArray.Num();
		}
		else GNabHDFailed(i) = 1;                                                       // its package missing or a size that does not fit: not tried again
	}
	return Changed;
}

// A table value: normal map path, then optional ";spec;gloss;metal[;2x texture]".
static void NabParseValue( const FString& Val, FString& MapPath, FLOAT* Par, FString& HDPath )
{
	MapPath = Val; HDPath = TEXT(""); Par[0] = 0.f; Par[1] = 16.f; Par[2] = 0.f;
	INT Semi = Val.InStr( TEXT(";") );
	if( Semi<0 )
		return;
	MapPath = Val.Left( Semi );
	FString Rest = Val.Mid( Semi+1 );
	for( INT k=0; k<3 && Rest.Len(); k++ )
	{
		INT S2 = Rest.InStr( TEXT(";") );
		FString Num = S2>=0 ? Rest.Left(S2) : Rest;
		Par[k] = appAtof( *Num );
		Rest = S2>=0 ? Rest.Mid(S2+1) : FString();
	}
	HDPath = Rest;
}

static void NabLoadMaterialTable()
{
	GNabMaterialsLoaded = 1;
	FString Text;
	FString Base = appBaseDir();
	if( !appLoadFileToString( Text, *(Base + TEXT("NabMaterials.txt")) )
	 && !appLoadFileToString( Text, *(Base + TEXT("../System/NabMaterials.txt")) )
	 && !appLoadFileToString( Text, *(Base + TEXT("../../System/NabMaterials.txt")) ) )	// release layout: the player's own System folder
	{
		debugf( TEXT("NabCompat: no NabMaterials.txt (materials layer inactive)") );
		return;
	}
	INT Lines = 0, Added = 0;
	const TCHAR* P = *Text;
	while( *P )
	{
		const TCHAR* E = P;
		while( *E && *E!='\n' && *E!='\r' ) E++;
		TCHAR Buf[1024]; INT L = Min<INT>( E-P, 1023 );
		appMemcpy( Buf, P, L*sizeof(TCHAR) ); Buf[L] = 0;
		FString Line( Buf );
		INT Eq = Line.InStr( TEXT("=") );
		Lines++;
		if( Eq>0 && Line.Left(1)!=TEXT("#") )
		{
			FString Key = Line.Left(Eq);
			GNabHashes.AddItem( appStrihash( *Key ) );
			new(GNabKeys) FString( Key );
			new(GNabVals) FString( Line.Mid(Eq+1) );
			Added++;
		}
		P = E;
		while( *P=='\n' || *P=='\r' ) P++;
	}
	debugf( TEXT("NabCompat: %i material entries loaded (%i lines)"), GNabKeys.Num(), Lines );
}

void UNabNatives::execNabApplyMaterials( FFrame& Stack, RESULT_DECL )
{
	NabMeshLightInstall();
	P_GET_UBOOL_OPTX( bRemove, 0 );
	P_FINISH;
	if( !GNabMaterialsLoaded )
		NabLoadMaterialTable();
	INT Changed = 0;
	// Engine's headers are not needed (and not portable to every compiler): find the Texture class and its BumpMap property by name
	// and write through the property offset, so the code follows whatever layout the loaded Engine package defines.
	UClass* TexClass = FindObject<UClass>( ANY_PACKAGE, TEXT("Texture") );
	UObjectProperty* BumpProp = TexClass ? FindObject<UObjectProperty>( TexClass, TEXT("BumpMap") ) : NULL;
	UFloatProperty* SpecProp = TexClass ? FindObject<UFloatProperty>( TexClass, TEXT("Specular") ) : NULL;
	UFloatProperty* DiffProp = TexClass ? FindObject<UFloatProperty>( TexClass, TEXT("Diffuse") ) : NULL;
	UFloatProperty* AlphaProp = TexClass ? FindObject<UFloatProperty>( TexClass, TEXT("Alpha") ) : NULL;
	QWORD LargerBytes = 0;                                     // the larger textures first: a texture that gets one gets no 2x logo below
	INT Larger = TexClass ? NabApplyLarger( TexClass, bRemove, LargerBytes ) : 0;
	if( GNabKeys.Num() && TexClass && BumpProp )
	{
		for( FObjectIterator It; It; ++It )
		{
			UObject* T = *It;
			if( !T || !T->IsA(TexClass) )
				continue;
			UObject** Slot = (UObject**)( (BYTE*)T + BumpProp->Offset );
			if( *Slot && !bRemove )
				continue;
			if( !*Slot && bRemove && !( NabTexProps(TexClass).Ok && ( *(BITFIELD*)( (BYTE*)T + NabTexProps(TexClass).HasComp->Offset ) & NabTexProps(TexClass).HasComp->BitMask ) ) )
				continue;
			FString Path = T->GetPathName();
			DWORD H = appStrihash( *Path );
			INT Hit = INDEX_NONE;
			for( INT i=0; i<GNabHashes.Num(); i++ )
				if( GNabHashes(i)==H && appStricmp( *GNabKeys(i), *Path )==0 )
				{
					Hit = i;
					break;
				}
			if( Hit==INDEX_NONE )
				continue;
			FString MapPath, HDPath; FLOAT Par[3];
			NabParseValue( GNabVals(Hit), MapPath, Par, HDPath );
			if( bRemove )                                      // materials off: back to the original texture (no normal map, own mips)
			{
				UBOOL Did = 0;
				if( *Slot && appStricmp( (*Slot)->GetPathName(), *MapPath )==0 ) { *Slot = NULL; Did = 1; }
				if( HDPath.Len() && NabRemoveHD( T, TexClass ) ) Did = 1;
				if( Did ) Changed++;
				continue;
			}
			UObject* B = UObject::StaticLoadObject( TexClass, NULL, *MapPath, NULL, LOAD_NoWarn|LOAD_Quiet, NULL );
			if( B )
			{
				*Slot = B;
				if( SpecProp && DiffProp && AlphaProp )
				{
					*(FLOAT*)( (BYTE*)B + SpecProp->Offset ) = Par[0];
					*(FLOAT*)( (BYTE*)B + DiffProp->Offset ) = Max( Par[1], 1.f ) / 16.f;
					*(FLOAT*)( (BYTE*)B + AlphaProp->Offset ) = Max( 1.f - Par[2], 0.001f );
				}
				INT Lg = HDPath.Len() ? NabHDFind( Path ) : INDEX_NONE;
				if( HDPath.Len() && ( Lg==INDEX_NONE || GNabHDFailed(Lg) ) )
				{
					UObject* HD = UObject::StaticLoadObject( TexClass, NULL, *HDPath, NULL, LOAD_NoWarn|LOAD_Quiet, NULL );
					if( HD && NabInstallHD( T, HD, TexClass ) )
						GNabHDCount++;
				}
				Changed++;
			}
		}
	}
	if( Larger )
		debugf( TEXT("NabCompat: %i textures %s their larger pictures (%i MB copied)"), Larger, bRemove ? TEXT("lost") : TEXT("got"), (INT)(LargerBytes >> 20) );
	Changed += Larger;
	if( bRemove )
		debugf( TEXT("NabCompat: materials removed from %i textures"), Changed );
	else if( Changed )
		debugf( TEXT("NabCompat: materials applied to %i textures (%i with 2x mips so far)"), Changed, GNabHDCount );
	*(INT*)Result = Changed;
}
IMPLEMENT_FUNCTION( UNabNatives, 744, execNabApplyMaterials );
