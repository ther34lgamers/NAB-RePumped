//=============================================================================
// MutatorListItem.
//=============================================================================
class MutatorListItem expands UWindowListBoxItem;

var string MutatorName, MutatorDesc, MutatorClassName;
var bool bFound;

function bool ShowThisItem()
{
	return bFound;
}

function int Compare(UWindowList T, UWindowList B)
{
	if(Caps(MutatorListItem(T).MutatorName) < Caps(MutatorListItem(B).MutatorName))
		return -1;

	return 1;
}

// Call only on sentinel
function MutatorListItem FindMutator(string FindMutatorClass)
{
	local MutatorListItem MLI;

	for(MLI = MutatorListItem(Next); MLI != None; MLI = MutatorListItem(MLI.Next))
		if(MLI.MutatorClassName ~= FindMutatorClass)
			return MLI;

	return None;
}
