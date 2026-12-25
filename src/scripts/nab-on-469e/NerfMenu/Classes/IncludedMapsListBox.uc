//=============================================================================
// IncludedMapsListBox.
//=============================================================================
class IncludedMapsListBox expands UWindowListBox;

function Created()
{
	bCanDrag=True;
	bCanDragExternal=True;
    bAcceptExternalDragDrop=True;
	ListClass=class'NerfMenu.MapsListItem';
	Super.Created();
}

function bool ExternalDragOver(UWindowDialogControl ExternalControl, float X, float Y)
{
	if(ExternalControl.OwnerWindow != OwnerWindow || ExcludedMapsListBox(ExternalControl) == None)
		return False;
		
	return Super.ExternalDragOver(ExternalControl, X, Y);
}

function ReceiveDoubleClickItem(UWindowListBox L, UWindowListBoxItem I)
{
	Super.ReceiveDoubleClickItem(L, I);
	MakeSelectedVisible();
}

function bool CountMaps()
{
	local MapsListItem MLI;
	local int MaxCount, j, IncludeCount;
	
	MLI = MapsListItem(Items.Next);
	IncludeCount = ArrayCount(NerfPDAScreenMaplist(ParentWindow).GameClass.Default.MapListType.Default.Maps);
	
	for(j=0;j<IncludeCount;j++)
	{
		if(MLI != none)
		{
			MaxCount++;
			MLI = MapsListItem(MLI.Next);
		}
	}
	
	if( MaxCount >= IncludeCount)
		return false;
	else
		return true;
}

function DrawItem(Canvas C, UWindowList Item, float X, float Y, float W, float H)
{
	local float TextW, TextH;

	if(MapsListItem(Item).bSelected)
	{
		C.DrawColor.r = 0;
		C.DrawColor.g = 0;
		C.DrawColor.b = 128;
		DrawStretchedTexture(C, X, Y, W, H, Texture'UWindow.WhiteTexture');
		C.DrawColor.r = 255;
		C.DrawColor.g = 255;
		C.DrawColor.b = 255;
	}
	else
	{
		C.DrawColor.r = 0;
		C.DrawColor.g = 0;
		C.DrawColor.b = 0;
	}

	C.Font = Root.Fonts[F_Normal];

	ClipText(C, X+1, Y, MapsListItem(Item).DisplayName);
}

function Notify(byte E)
{
Super.Notify(E);

	switch(E)
	{
		case DE_Change:
			if(NerfPDAScreenMaplist(ParentWindow) != none)
				NerfPDAScreenMaplist(ParentWindow).SaveMapConfig();	
		break;
	}
}
