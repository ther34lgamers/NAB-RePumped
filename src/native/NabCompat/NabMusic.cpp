/*=============================================================================
	NabMusic.cpp: CD music for Nerf Arena Blast on 469 (native 747).

	NAB has no music packages: every map's LevelInfo names a CD audio track
	(CdTrack 1..6, Song=None) and NAB's Galaxy audio played that track from the
	game CD (Galaxy's UseCDMusic / TrackSeconds1..6). 469's ALAudio has no CD
	audio at all, so NAB is silent apart from sound effects.

	ALAudio does play Ogg Vorbis music held in a Music object. This native turns
	a ripped track file into such an object at runtime:

	  native(747) final function Music NabCDMusic(int Track);   (PlayerPawn)

	It looks for CDTrack<NN>.ogg (NN = the map's CdTrack, two digits) in every
	directory of [Core.System] Paths that holds *.umx, i.e. NAB's Music folder,
	and returns a transient Music object with the file's bytes (None when there is
	no such file). PlayerPawn.ClientSetMusic calls it when a map asks for a CD
	track and has no Song. ALAudio loops Ogg music, as Galaxy looped CD tracks.
=============================================================================*/

#include <stddef.h>   // offsetof, used by Engine headers
#include "Core.h"
#include "Engine.h"

class FNabMusicHost : public UObject
{
public:
	void execNabCDMusic( FFrame& Stack, RESULT_DECL );
};

// NabCompat links against Core only (see build-native.sh), so Engine's UMusic class is looked up by name and the
// object made with StaticConstructObject; the member layout comes from the SDK's UnAudio.h.
static UMusic* NabFindTrack( INT Track )
{
	static UClass* MusicClass = NULL;
	if( !MusicClass )
		MusicClass = FindObject<UClass>( ANY_PACKAGE, TEXT("Music") );
	if( !MusicClass )
		return NULL;
	const FString Name = FString::Printf( TEXT("NabCDTrack%02i"), Track );
	if( UObject* Old = UObject::StaticFindObject( MusicClass, UObject::GetTransientPackage(), *Name ) )
		return (UMusic*)Old;
	const FString File = FString::Printf( TEXT("CDTrack%02i.ogg"), Track );
	for( INT i=0; i<GSys->Paths.Num(); i++ )
	{
		FString P = GSys->Paths(i);
		INT Star = P.InStr( TEXT("*.umx") );
		if( Star<0 )
			Star = P.InStr( TEXT("*.UMX") );
		if( Star<0 )
			continue;
		FString Path = P.Left( Star ) + File;
#if !_WIN32
		for( TCHAR* c=(TCHAR*)*Path; *c; c++ )
			if( *c=='\\' )
				*c = '/';
#endif
		TArray<BYTE> Bytes;
		if( GFileManager->FileSize( *Path )<=512 || !appLoadFileToArray( Bytes, *Path ) )
			continue;
		if( Bytes.Num()<4 || appMemcmp( &Bytes(0), "OggS", 4 )!=0 )
		{
			debugf( NAME_Warning, TEXT("NabCompat: %s is not an Ogg Vorbis file; CD music needs .ogg"), *Path );
			continue;
		}
		UMusic* M = (UMusic*)UObject::StaticConstructObject( MusicClass, UObject::GetTransientPackage(), FName( *Name ), RF_Transient );
		M->FileType = FName( TEXT("ogg") );
		M->OriginalSize = Bytes.Num();
		M->Data.Add( Bytes.Num() );
		appMemcpy( &M->Data(0), &Bytes(0), Bytes.Num() );
		debugf( TEXT("NabCompat: CD track %i from %s (%i KB)"), Track, *Path, Bytes.Num()/1024 );
		return M;
	}
	static DWORD Missing = 0;   // log each missing track once
	if( Track<32 && !(Missing & (1u<<Track)) )
	{
		Missing |= 1u<<Track;
		debugf( TEXT("NabCompat: no %s in the Music folders (the map plays CD track %i)"), *File, Track );
	}
	return NULL;
}

void FNabMusicHost::execNabCDMusic( FFrame& Stack, RESULT_DECL )
{
	P_GET_INT( Track );
	P_FINISH;
	*(UMusic**)Result = ( Track>0 && Track<255 && GSys ) ? NabFindTrack( Track ) : NULL;
}

static BYTE GNabRegCDMusic = GRegisterNative( 747, (Native)&FNabMusicHost::execNabCDMusic );
