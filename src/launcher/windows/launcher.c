/*
 * "Nerf Arena Blast.exe": the double-click launcher of the Windows release package (scripts/package-release.sh). The package
 * holds our files only (payload\, Kit\), none of OldUnreal's and none of NAB's.
 *
 * The first start (packaging/setup/ousetup.c, OuEnsure) asks for the player's own Nerf Arena Blast folder (the one with System, Maps,
 * Sounds, Textures and Help; a folder browser, remembered in %LOCALAPPDATA%\NAB-RePumped), downloads OldUnreal's 469e patch from
 * github.com/OldUnreal, checks its SHA-256, unpacks it into <that folder>\RePumped (UnrealTournament.exe as NAB-RePumped.exe), lays
 * payload\ over it, runs Kit\tools\ou_patch.py (the Engine delta, 469e's packages NAB has too out, NAB's text merged in) and deletes the
 * download, in a window that shows each step. Then it
 *   1. on the first start, creates the settings files RePumped\Nerf469.ini / User469.ini from the shipped templates (or carries
 *      them, the mod settings and the saved games over from NextGen\, the folder of the releases before the project became
 *      NAB RePumped), and on every start copies the player's mod settings (System\<Mod>.ini) into RePumped\ when they are not
 *      there yet and adds the template sections a settings file from an earlier release lacks;
 *   2. starts RePumped\NAB-RePumped.exe (the OldUnreal 469e engine) in the Amateur Arena lobby and waits for it;
 *   3. starts it again when the player picked another renderer in Options > General (the menu saves the choice, sets
 *      [NabRePumped.Video] Relaunch=True and quits).
 * Extra command-line arguments are passed on to the engine (a map or URL replaces the lobby), except the launcher's own:
 *   --game-dir=<folder>     the player's Nerf Arena Blast folder, instead of asking
 *   --prepare [--accept-download]     RecompLauncher's setup step (recomplauncher.json): steps "first start" and 1 without a window or a
 *                           question, printing "progress 0.4 text" lines; then it ends. The engine is only downloaded with --accept-download.
 * Under RecompLauncher (RECOMPLAUNCHER_DATA) nothing is written into the player's game folder or %LOCALAPPDATA%: the install is
 * <data>\game (packaging/setup/ousetup.c links the player's files into it), and the player profiles, with the career progress and high
 * scores, are <data>\profile\User469.ini, the same place as on Linux, which its backups and cloud saves copy.
 *
 * Build: clang-cl + lld-link with packaging/setup/ousetup.c (scripts/package-release.sh).
 */
#define WIN32_LEAN_AND_MEAN
#ifndef UNICODE
#define UNICODE
#endif
#ifndef _UNICODE
#define _UNICODE
#endif
#include <windows.h>
#include <shellapi.h>
#include <wchar.h>
#include <string.h>
#include "ousetup.h"
#include "ou-manifest.h"
#ifndef PORT_ID
#define PORT_ID L"dev"
#endif

#define TITLE L"Nerf Arena Blast"

static WCHAR Root[MAX_PATH], Sys[MAX_PATH], Ini[MAX_PATH], UserIni[MAX_PATH];

static void Join(WCHAR* Out, const WCHAR* A, const WCHAR* B) { _snwprintf(Out, MAX_PATH, L"%s\\%s", A, B); Out[MAX_PATH - 1] = 0; }
static BOOL Exists(const WCHAR* Dir, const WCHAR* Name)
{
	WCHAR P[MAX_PATH]; Join(P, Dir, Name);
	return GetFileAttributesW(P) != INVALID_FILE_ATTRIBUTES;
}
static BOOL Preparing;            /* --prepare: messages are printed */
static int Fail(const WCHAR* Text) { if (Preparing) { OuPrint(Text); return 1; } MessageBoxW(NULL, Text, TITLE, MB_OK | MB_ICONEXCLAMATION); return 1; }

/* NAB's game types and mutators keep their settings in their own ini files (CTF.ini, KingOfTheHill.ini, the arena
 * mutators' inis, ...: config(<Name>) classes). The engine reads those from its own folder, not from System, so they are
 * copied there when missing; an existing copy (the player's changes) is never overwritten. The engine's and NAB's main
 * settings files are not mod settings and stay where they are. */
static void CopyModInis(const WCHAR* From, const WCHAR* To)
{
	static const WCHAR* Skip[] = { L"Nerf.ini", L"User.ini", L"Default.ini", L"DefUser.ini", L"Detected.ini", L"Running.ini",
		L"Launch.ini", L"Manifest.ini", L"VNerf.ini", L"OpenGlDrv.ini", L"Nerf469.ini", L"User469.ini",
		L"RePumpedDefault.ini", L"RePumpedDefUser.ini", L"NextGenDefault.ini", L"NextGenDefUser.ini" };
	WCHAR Pat[MAX_PATH], Src[MAX_PATH], Dst[MAX_PATH];
	WIN32_FIND_DATAW F; HANDLE H; size_t i;
	Join(Pat, From, L"*.ini");
	if ((H = FindFirstFileW(Pat, &F)) == INVALID_HANDLE_VALUE) return;
	do {
		BOOL Skipped = (F.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0;
		for (i = 0; i < sizeof(Skip) / sizeof(Skip[0]) && !Skipped; i++) Skipped = _wcsicmp(F.cFileName, Skip[i]) == 0;
		if (Skipped) continue;
		Join(Src, From, F.cFileName); Join(Dst, To, F.cFileName);
		CopyFileW(Src, Dst, TRUE);                 /* TRUE: fails (keeps the existing file) when it is already there */
	} while (FindNextFileW(H, &F));
	FindClose(H);
}

/* Copies a settings file, replacing text on the way (ASCII, so the file's own encoding does not matter); never overwrites. */
static BOOL CopyReplacing(const WCHAR* Src, const WCHAR* Dst, const char* const* Pairs, int NPairs)
{
	HANDLE H = CreateFileW(Src, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING, 0, NULL);
	DWORD Len, Got, Done; char *In, *Out; size_t o = 0, i = 0; int k; BOOL Ok;
	if (H == INVALID_HANDLE_VALUE) return FALSE;
	Len = GetFileSize(H, NULL);
	In = (char*)HeapAlloc(GetProcessHeap(), 0, Len + 1); Out = (char*)HeapAlloc(GetProcessHeap(), 0, (size_t)Len * 2 + 64);
	Ok = In && Out && ReadFile(H, In, Len, &Got, NULL) && Got == Len;
	CloseHandle(H);
	if (Ok)
	{
		while (i < Len)
		{
			for (k = 0; k < NPairs; k += 2)
			{
				size_t n = strlen(Pairs[k]);
				if (i + n <= Len && memcmp(In + i, Pairs[k], n) == 0) { size_t m = strlen(Pairs[k + 1]); memcpy(Out + o, Pairs[k + 1], m); o += m; i += n; break; }
			}
			if (k >= NPairs) Out[o++] = In[i++];
		}
		H = CreateFileW(Dst, GENERIC_WRITE, 0, NULL, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, NULL);
		Ok = H != INVALID_HANDLE_VALUE && WriteFile(H, Out, (DWORD)o, &Done, NULL) && Done == o;
		if (H != INVALID_HANDLE_VALUE) CloseHandle(H);
	}
	if (In) HeapFree(GetProcessHeap(), 0, In);
	if (Out) HeapFree(GetProcessHeap(), 0, Out);
	return Ok;
}

/* The releases before the project became NAB RePumped kept their engine, settings and saved games in NextGen\. When this
 * install has no settings yet and that folder has, they are carried over once (paths and the menu's section renamed). */
static void CarryOverOldInstall(void)
{
	static const char* const Pairs[] = { "NextGen\\", "RePumped\\", "[NabNextGen.Video]", "[NabRePumped.Video]" };
	WCHAR Old[MAX_PATH], Src[MAX_PATH], Dst[MAX_PATH], Pat[MAX_PATH];
	WIN32_FIND_DATAW F; HANDLE H;
	Join(Old, Root, L"NextGen");
	if (Exists(Sys, L"Nerf469.ini") || !Exists(Old, L"Nerf469.ini")) return;
	Join(Src, Old, L"Nerf469.ini"); Join(Dst, Sys, L"Nerf469.ini"); CopyReplacing(Src, Dst, Pairs, 4);
	Join(Src, Old, L"User469.ini"); Join(Dst, Sys, L"User469.ini"); CopyReplacing(Src, Dst, Pairs, 4);
	CopyModInis(Old, Sys);
	Join(Src, Old, L"Save"); Join(Dst, Sys, L"Save"); CreateDirectoryW(Dst, NULL);
	Join(Pat, Src, L"*");
	if ((H = FindFirstFileW(Pat, &F)) != INVALID_HANDLE_VALUE)
	{
		do {
			WCHAR A[MAX_PATH], B[MAX_PATH];
			if (F.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) continue;
			Join(A, Src, F.cFileName); Join(B, Dst, F.cFileName); CopyFileW(A, B, TRUE);
		} while (FindNextFileW(H, &F));
		FindClose(H);
	}
}

/* Settings a newer package's template has and this install's settings file lacks (a section added in a later release, e.g. the
 * PDA Botmatch screen's TimeLimit that lobby matches use): those whole sections are copied from the template. Sections the file
 * already has are never touched, so the player's settings stay; the profile functions compare section names without case, as
 * the engine does. */
static void AddMissingSections(const WCHAR* Templ, const WCHAR* File)
{
	static WCHAR Names[65536], Have[65536], Body[32768];
	const WCHAR* N;
	if (!GetPrivateProfileSectionNamesW(Names, 65536, Templ)) return;
	GetPrivateProfileSectionNamesW(Have, 65536, File);
	for (N = Names; *N; N += wcslen(N) + 1)
	{
		const WCHAR* H; BOOL Found = FALSE;
		for (H = Have; *H && !Found; H += wcslen(H) + 1) Found = _wcsicmp(H, N) == 0;
		if (Found) continue;
		Body[0] = Body[1] = 0;
		GetPrivateProfileSectionW(N, Body, 32768, Templ);         /* key=value strings, each NUL-terminated, a NUL at the end */
		WritePrivateProfileSectionW(N, Body, File);
	}
}

/* the player's own Nerf Arena Blast: System\NerfI.u, Maps\RR-Amateur.nrf, Textures, Sounds and Help\Logo.bmp (469e's exe stops without its splash) */
static BOOL IsGameFolder(const WCHAR* Dir)
{
	WCHAR S[MAX_PATH];
	OuJoin(S, Dir, L"System");
	return S[0] && OuExists(S, L"NerfI.u") && OuExists(Dir, L"Maps\\RR-Amateur.nrf") && OuExists(Dir, L"Textures") && OuExists(Dir, L"Sounds") && OuExists(Dir, L"Help\\Logo.bmp");
}

static BOOL StartsWithI(const WCHAR* S, const WCHAR* P) { return !_wcsnicmp(S, P, lstrlenW(P)); }

/* What of the patch is unpacked and where: System\* -> RePumped\* (the engine and its packages together; the executable as NAB-RePumped.exe;
 * not 469e's settings templates), SystemLocalized\* -> RePumped\SystemLocalized\*. Not 469e's Help, Textures, Web or release notes: the
 * player's own Nerf Arena Blast has the first two (NAB's own), the rest is not needed. */
static const WCHAR* MapEntry(const WCHAR* Name, void* User, WCHAR* Buf)
{
	(void)User;
	if (!_wcsicmp(Name, L"System/UnrealTournament.exe")) { lstrcpyW(Buf, L"RePumped/NAB-RePumped.exe"); return Buf; }
	if (StartsWithI(Name, L"System/"))
	{
		const WCHAR* B = Name + 7;
		if (!_wcsicmp(B, L"Default.ini") || !_wcsicmp(B, L"DefUser.ini") || StartsWithI(B, L"editorres/")) return NULL;
		lstrcpyW(Buf, L"RePumped/"); lstrcatW(Buf, B); return Buf;
	}
	if (StartsWithI(Name, L"SystemLocalized/")) { lstrcpyW(Buf, L"RePumped/"); lstrcatW(Buf, Name); return Buf; }
	return NULL;
}

static void PatchLine(const char* L, void* U)
{
	char* Last = (char*)U;
	if (!strncmp(L, "== ", 3)) return;
	lstrcpynA(Last, L, 400);
}
/* after the engine and our files: Kit\tools\ou_patch.py with the Kit's own Python */
static BOOL Patch(const WCHAR* Target, WCHAR* Err)
{
	static WCHAR Cmd[3000]; WCHAR Self[MAX_PATH]; char Last[400]; int Code;
	Last[0] = 0;
	if (!OuSelfDir(Self)) return FALSE;
	_snwprintf(Cmd, 3000, L"\"%s\\Kit\\python\\python.exe\" -I \"%s\\Kit\\tools\\ou_patch.py\" windows-x86 \"%s\\RePumped\" \"%s\"", Self, Self, Target, Target);
	OuUiProgress(-1, NULL);
	Code = OuRun(Cmd, Self, PatchLine, Last);
	if (Code != 0)
	{
		WCHAR W[400]; MultiByteToWideChar(CP_UTF8, 0, Last, -1, W, 400);
		_snwprintf(Err, 500, L"Changing the engine's files failed (code %d): %s", Code, W);
		return FALSE;
	}
	return TRUE;
}

/* The command line after the program name, as typed (passed on to the engine), without the launcher's own arguments: the engine would
 * take --game-dir=... for the map to start. */
static const WCHAR* CommandTail(void)
{
	const WCHAR* C = GetCommandLineW();
	if (*C == L'"') { C++; while (*C && *C != L'"') C++; if (*C) C++; }
	else while (*C && *C != L' ' && *C != L'\t') C++;
	while (*C == L' ' || *C == L'\t') C++;
	return C;
}

static BOOL OwnArg(const WCHAR* A) { return !wcsncmp(A, L"--game-dir=", 11) || !wcscmp(A, L"--prepare") || !wcscmp(A, L"--accept-download"); }
static BOOL HasArg(const WCHAR* Name)
{
	int N = 0, I; BOOL Has = FALSE; WCHAR** A = CommandLineToArgvW(GetCommandLineW(), &N);
	for (I = 1; A && I < N; I++) if (!wcscmp(A[I], Name)) Has = TRUE;
	if (A) LocalFree(A);
	return Has;
}
static const WCHAR* ExtraArgs(void)
{
	static WCHAR Out[4096]; WCHAR One[4096]; const WCHAR* C = CommandTail(); size_t O = 0;
	while (*C)
	{
		const WCHAR* S = C; size_t N = 0; BOOL Q = FALSE;
		for (; *C && (Q || (*C != L' ' && *C != L'\t')); C++) { if (*C == L'"') Q = !Q; else if (N < 4095) One[N++] = *C; }
		One[N] = 0;
		if (!OwnArg(One) && O + (size_t)(C - S) + 2 < 4096) { if (O) Out[O++] = L' '; wmemcpy(Out + O, S, C - S); O += C - S; }
		while (*C == L' ' || *C == L'\t') C++;
	}
	Out[O] = 0;
	return Out;
}

int WINAPI wWinMain(HINSTANCE Inst, HINSTANCE Prev, LPWSTR CmdLine, int Show)
{
	WCHAR Templ[MAX_PATH], Exe[MAX_PATH], Data[MAX_PATH], Cmd[4096], Flag[32];
	WCHAR Rl[MAX_PATH], Done[MAX_PATH]; const WCHAR* UserArg = L"User469.ini";
	static const WCHAR* const LinkDirs[] = { L"System", L"Maps", L"Sounds", L"Textures", L"Help", L"Music", NULL };
	const WCHAR* Args = ExtraArgs();
	OuGame G;
	(void)Inst; (void)Prev; (void)CmdLine; (void)Show;
	if (HasArg(L"--prepare"))
	{
		Preparing = TRUE; OuPlain(HasArg(L"--accept-download"));
		if (!OuLauncherData(Rl)) return Fail(L"--prepare is RecompLauncher's setup step: it needs RECOMPLAUNCHER_DATA.");
	}

	/* the player's NAB folder, the engine downloaded into its RePumped\ folder, our files laid over it */
	ZeroMemory(&G, sizeof(G));
	G.AppName = TITLE; G.AppId = L"NAB-RePumped"; G.Engine = OuFind(L"469e-windows-x86"); G.EngineWhat = L"OldUnreal's Unreal Tournament patch 469e";
	G.Map = MapEntry; G.OwnFolder = FALSE; G.IsGameFolder = IsGameFolder; G.GameHint = L"the one with System, Maps, Sounds, Textures and Help";
	G.LinkDirs = LinkDirs; G.DoneFile = L"setup-done.txt";
	G.PayloadDir = L"payload"; G.PayloadId = PORT_ID; G.Patch = Patch; G.StampFile = L"OldUnreal-port-setup.txt";
	if (!G.Engine) return Fail(L"This program has no download for 469e.");
	if (!OuEnsure(&G, Root)) return 1;
	Join(Sys, Root, L"RePumped");
	Join(Exe, Sys, L"NAB-RePumped.exe");
	if (GetFileAttributesW(Exe) == INVALID_FILE_ATTRIBUTES)
		return Fail(L"RePumped\\NAB-RePumped.exe is missing in the game folder. Delete OldUnreal-port-setup.txt in it and start again to set it up again.");
	Join(Data, Root, L"System");

	/* first start: the settings files from an earlier install, else from the templates (never overwritten afterwards) */
	CarryOverOldInstall();
	Join(Ini, Sys, L"Nerf469.ini");
	Join(UserIni, Sys, L"User469.ini");
	if (OuLauncherData(Rl))
	{
		WCHAR Profile[MAX_PATH];
		Join(Profile, Rl, L"profile"); OuMakeDirs(Profile); Join(UserIni, Profile, L"User469.ini");
		UserArg = L"..\\..\\profile\\User469.ini";            /* (from <data>\game\RePumped; relative: the engine takes no quotes here) */
	}
	Join(Templ, Sys, L"RePumpedDefault.ini");
	if (GetFileAttributesW(Ini) == INVALID_FILE_ATTRIBUTES && !CopyFileW(Templ, Ini, TRUE))
		return Fail(L"Could not create the settings file RePumped\\Nerf469.ini.\n\nIs the game folder writable?");
	if (Preparing)        /* the profile is made at the first start: RecompLauncher brings a cloud save back only where there is none yet */
	{
		Join(Done, Root, L"setup-done.txt");
		if (GetFileAttributesW(Done) != INVALID_FILE_ATTRIBUTES) { OuPrint(L"progress 1 Already built"); return 0; }
		if (!OuWriteText(Done, "Set up by RecompLauncher's setup step.")) return Fail(L"Could not write setup-done.txt (is the disk full?).");
		OuPrint(L"progress 1 Ready"); return 0;
	}
	Join(Templ, Sys, L"RePumpedDefUser.ini");
	if (GetFileAttributesW(UserIni) == INVALID_FILE_ATTRIBUTES && !CopyFileW(Templ, UserIni, TRUE))
		return Fail(L"Could not create the settings file RePumped\\User469.ini.\n\nIs the game folder writable?");
	Join(Templ, Sys, L"RePumpedDefault.ini");
	AddMissingSections(Templ, Ini);
	CopyModInis(Data, Sys);

	for (;;)
	{
		STARTUPINFOW Si; PROCESS_INFORMATION Pi;
		WritePrivateProfileStringW(L"NabRePumped.Video", L"Relaunch", L"False", Ini);
		_snwprintf(Cmd, 4096, L"\"%s\" %s ini=Nerf469.ini userini=%s", Exe, *Args ? Args : L"RR-Amateur", UserArg);
		Cmd[4095] = 0;
		ZeroMemory(&Si, sizeof(Si)); Si.cb = sizeof(Si);
		if (!CreateProcessW(Exe, Cmd, NULL, NULL, FALSE, 0, NULL, Sys, &Si, &Pi))
			return Fail(L"Could not start RePumped\\NAB-RePumped.exe.");
		WaitForSingleObject(Pi.hProcess, INFINITE);
		CloseHandle(Pi.hThread); CloseHandle(Pi.hProcess);
		GetPrivateProfileStringW(L"NabRePumped.Video", L"Relaunch", L"False", Flag, 32, Ini);
		if (_wcsicmp(Flag, L"True") != 0) break;
		Args = L"";                         /* a renderer change restarts in the lobby */
	}
	return 0;
}
