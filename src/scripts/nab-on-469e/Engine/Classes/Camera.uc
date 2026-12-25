//=============================================================================
// A camera, used in UnrealEd.
//=============================================================================
class Camera extends PlayerPawn
	native;

// NAB RePumped: Camera is native and has no script properties of its own, so the engine would keep the C++
// class size (2800 bytes) while PlayerPawn is larger here (NAB variables are appended to it). A property of its
// own makes the engine recompute the size from the script layout.
var byte NabLayoutPad;

// Sprite.
#exec Texture Import File=Textures\S_Camera.pcx Name=S_Camera Mips=Off Flags=2

defaultproperties
{
      Location=(X=-500.000000,Y=-300.000000,Z=300.000000)
      Texture=Texture'Engine.S_Camera'
      CollisionRadius=16.000000
      CollisionHeight=39.000000
      LightBrightness=100
      LightRadius=16
      CarcassType=None
}
