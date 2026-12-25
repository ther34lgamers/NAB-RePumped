class NerfMeshActor extends Info;

var NerfPlayerMeshClient NotifyClient;

function AnimEnd()
{
	NotifyClient.AnimEnd(Self);
}

defaultproperties
{
      bHidden=False
      Physics=5
      RemoteRole=0
      DrawType=2
      DrawScale=0.100000
      AmbientGlow=255
      bUnlit=True
      bOnlyOwnerSee=True
      bAlwaysTick=True
      CollisionRadius=0.000000
      CollisionHeight=0.000000
}
