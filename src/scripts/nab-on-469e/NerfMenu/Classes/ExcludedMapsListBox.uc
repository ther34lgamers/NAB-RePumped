//=============================================================================
// ExcludedMapsListBox.
//=============================================================================
class ExcludedMapsListBox expands UWindowListBox;

function Created()
{
	bCanDragExternal=True;
    bAcceptExternalDragDrop=True;
	ListClass=class'NerfMenu.MapsListItem';
	Super.Created();
}

function UWindowDialogControl CheckExternalDrag(float X, float Y)
{
	local float RootX, RootY;
	local float ExtX, ExtY;
	local UWindowWindow W;
	local UWindowDialogControl C;

	WindowToGlobal(X, Y, RootX, RootY);
	W = Root.FindWindowUnder(RootX, RootY);
	C = UWindowDialogControl(W);

	if(IncludedMapsListBox(W).CountMaps() && W != Self && C != None && C.bAcceptExternalDragDrop)
	{
		W.GlobalToWindow(RootX, RootY, ExtX, ExtY);
		if(C.ExternalDragOver(Self, ExtX, ExtY))
			return C;
	}

	return None;
}

function bool ExternalDragOver(UWindowDialogControl ExternalControl, float X, float Y)
{
	if(ExternalControl.OwnerWindow != OwnerWindow || IncludedMapsListBox(ExternalControl) == None)
		return False;
	
	if(Super.ExternalDragOver(ExternalControl, X, Y))
	{
		Sort();
		
		if(NerfPDAScreenMaplist(ParentWindow) != none)
			if(!NerfPDAScreenMaplist(ParentWindow).bBusy)
				NerfPDAScreenMaplist(ParentWindow).SaveMapConfig();
			
		return True;
	}

	return False;
}

function DoubleClickItem(UWindowListBoxItem I)
{
	if(IncludedMapsListBox(DoubleClickList).CountMaps() && DoubleClickList != None && I != None)
		DoubleClickList.ReceiveDoubleClickItem(Self, I);
}

function ReceiveDoubleClickItem(UWindowListBox L, UWindowListBoxItem I)
{
	Super.ReceiveDoubleClickItem(L, I);
	if(NerfPDAScreenMaplist(ParentWindow) != none)
		if(!NerfPDAScreenMaplist(ParentWindow).bBusy)
		{	
			Sort();
			MakeSelectedVisible();
			NerfPDAScreenMaplist(ParentWindow).SaveMapConfig();	
		}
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

function int SeekItemIndex(string Value)
{
	local MapsListItem MLI;
	local int Count;

	MLI = MapsListItem(Items.Next);
	Count = 0;
		
	while(MLI != None)
	{
		if(left(MLI.DisplayName, 1) ~= Value) return Count;

		Count++;
		MLI = MapsListItem(MLI.Next);
	}

	return -1;
}
