//=============================================================================
// SuitDeath.
//=============================================================================
class SuitDeath expands Effects;

var texture AnimTex[20];
var int ixAni;
var int ixMax;
var bool bOnceOnly;
var int tcount;

//This could be the palette for the Effect.
//#exec TEXTURE IMPORT NAME=ExplosionPal2 FILE=textures\exppal.pcx GROUP=Effects
#exec TEXTURE IMPORT NAME=TrHit00 FILE=NabAssets\Transit.TrHit00.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit01 FILE=NabAssets\Transit.TrHit01.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit02 FILE=NabAssets\Transit.TrHit02.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit03 FILE=NabAssets\Transit.TrHit03.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit04 FILE=NabAssets\Transit.TrHit04.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit05 FILE=NabAssets\Transit.TrHit05.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit06 FILE=NabAssets\Transit.TrHit06.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit07 FILE=NabAssets\Transit.TrHit07.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit08 FILE=NabAssets\Transit.TrHit08.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit09 FILE=NabAssets\Transit.TrHit09.pcx GROUP=Transit
#exec TEXTURE IMPORT NAME=TrHit10 FILE=NabAssets\Transit.TrHit10.pcx GROUP=Transit

simulated function PreBeginPlay()
{
    ixAni = 0;              // current texture is first one
    tcount = 10;
    SetTimer( (1/15), true );
    Super.PreBeginPlay();   // since we overrode, we need to call
}

simulated function Timer()
{
    ScaleGlow = (Lifespan/Default.Lifespan);
    AmbientGlow = ScaleGlow * 255;
    Texture = AnimTex[ixAni];
    ixAni++;
    if ( ixAni > ixMax )
        Destroy();
}

defaultproperties
{
      AnimTex=Texture'Engine.Transit.TrHit00'
      AnimTex(1)=Texture'Engine.Transit.TrHit01'
      AnimTex(2)=Texture'Engine.Transit.TrHit02'
      AnimTex(3)=Texture'Engine.Transit.TrHit03'
      AnimTex(4)=Texture'Engine.Transit.TrHit04'
      AnimTex(5)=Texture'Engine.Transit.TrHit05'
      AnimTex(6)=Texture'Engine.Transit.TrHit06'
      AnimTex(7)=Texture'Engine.Transit.TrHit07'
      AnimTex(8)=Texture'Engine.Transit.TrHit08'
      AnimTex(9)=Texture'Engine.Transit.TrHit09'
      AnimTex(10)=Texture'Engine.Transit.TrHit10'
      ixMax=10
      RemoteRole=2
      LifeSpan=0.700000
      DrawType=1
      Style=3
      Texture=Texture'Engine.Transit.TrHit00'
      DrawScale=0.500000
      bUnlit=True
      bCorona=True
}
