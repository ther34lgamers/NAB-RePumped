//=============================================================================
// MapsListItem.
//=============================================================================
class MapsListItem expands UWindowListBoxItem;

var string DisplayName, FullMapName, MapClassName;

function int Compare(UWindowList T, UWindowList B)
{
	if(Caps(MapsListItem(T).DisplayName) < Caps(MapsListItem(B).DisplayName))
		return -1;

	return 1;
}

// Call only on sentinel
function MapsListItem FindMap(string FindMapName)
{
	local MapsListItem MLI;

	for(MLI = MapsListItem(Next); MLI != None; MLI = MapsListItem(MLI.Next))
		if(MLI.FullMapName ~= FindMapName)
			return MLI;

	return None;
}
