//=============================================================================
// LocationID - marks and names an area in a zone
//=============================================================================
class LocationID extends KeyPoint
	native;

var() localized string LocationName;	// Name of the area
var() float Radius;						// Extent of the area (radius of a sphere)
var LocationID NextLocation;
var() byte Priority;					// If two LocationIDs share part of the same area within their radii, the one with the highest numeric priority will win. If there is no difference in priority, the engine will just take the most recent one.
var() bool bLowPriority, bNoOverride;	// bLowPriority True means the LocationID will not take priority over any zone name except the zone it is in within its extent
										// bNoOverride True means that the LocationID will only take priority over zones with no ZoneName within its extent
										
var() vector AdvancedRadius;            // if not 0, will use these values for seperate axis' radii

function PostBeginPlay()
{
	local LocationID L;
	Super.PostBeginPlay();

	// add self to zone list
	if ( Region.Zone.LocationID == None )
	{
		Region.Zone.LocationID = self;
		return;
	}

	for ( L=Region.Zone.LocationID; L!=None; L=L.NextLocation )
		if ( L.NextLocation == None )
		{
			L.NextLocation = self;
			return;
		}
}

defaultproperties
{
      LocationName=""
      Radius=0.000000
      NextLocation=None
}
