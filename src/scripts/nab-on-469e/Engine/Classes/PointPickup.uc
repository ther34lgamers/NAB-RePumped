//=============================================================================
// PointPickup.
//=============================================================================
class PointPickup extends Pickup;

// The 400point mesh exists only inside NAB's compiled Engine.u; the build regenerates its .3d import
// files from there (tools/uepkg_mesh.py) into NabAssets.
#exec MESH IMPORT MESH=400point ANIVFILE=NabAssets\400point_a.3d DATAFILE=NabAssets\400point_d.3d X=0 Y=0 Z=0
#exec MESH ORIGIN MESH=400point X=0 Y=0 Z=0

#exec MESH SEQUENCE MESH=400point SEQ=All                      STARTFRAME=0 NUMFRAMES=10

#exec MESHMAP NEW   MESHMAP=400point MESH=400point
#exec MESHMAP SCALE MESHMAP=400point X=0.065 Y=0.065 Z=0.13

#exec TEXTURE IMPORT NAME=S_1000point FILE=NabAssets\Skins.S_1000point.pcx GROUP=Skins FLAGS=2	//Material #1
#exec TEXTURE IMPORT NAME=S_750point FILE=NabAssets\Skins.S_750point.pcx GROUP=Skins FLAGS=2	//Material #1
#exec TEXTURE IMPORT NAME=S_500point FILE=NabAssets\Skins.S_500point.pcx GROUP=Skins FLAGS=2	//Material #1
#exec TEXTURE IMPORT NAME=S_250point FILE=NabAssets\Skins.S_250point.pcx GROUP=Skins FLAGS=2	//Material #1

// (MESHMAP SETTEXTURE for 400point is in LevelInfo.uc: DefaultTexture is imported there, after this class is parsed)

// Audio sound effects
#exec AUDIO IMPORT FILE="NabAssets\Lozenge.PP1000S.wav" NAME="PP1000S" GROUP="Lozenge"
#exec AUDIO IMPORT FILE="NabAssets\Lozenge.PP750S.wav" NAME="PP750S" GROUP="Lozenge"
#exec AUDIO IMPORT FILE="NabAssets\Lozenge.PP500S.wav" NAME="PP500S" GROUP="Lozenge"
#exec AUDIO IMPORT FILE="NabAssets\Lozenge.PP250S.wav" NAME="PP250S" GROUP="Lozenge"

var()			int	Points;

event float BotDesireability(Pawn Bot)
{
	return 1.0;
}

auto state Pickup
{	
	function Touch( actor Other )
	{
		local Inventory Copy;
	
		if (( Pawn(Other)!=None ) && (Pawn(Other).Health > 0))
		{
    		Pawn(Other).PlayerReplicationInfo.Score += Points;
			Pawn(Other).ClientMessage(PickupMessage, 'Pickup');	// add to inventory and run pickupfunction	
			PlaySound(PickupSound,,2.0);	
			Destroy();
		}
	}

}

defaultproperties
{
      Points=250
      bRotatingPickup=True
      PlayerViewMesh=LodMesh'Engine.400point'
      PickupViewMesh=LodMesh'Engine.400point'
      MaxDesireability=1.000000
      PickupSound=Sound'Engine.Lozenge.PP250S'
      Skin=Texture'Engine.Skins.S_250point'
      Mesh=LodMesh'Engine.400point'
      CollisionRadius=22.000000
      CollisionHeight=26.000000
      bCollideWorld=True
      LightType=1
      LightEffect=13
      LightBrightness=156
      LightHue=28
      LightSaturation=64
      LightRadius=6
}
