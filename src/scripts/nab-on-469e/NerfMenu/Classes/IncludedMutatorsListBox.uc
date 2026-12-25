//=============================================================================
// IncludedMutatorsListBox.
//=============================================================================
class IncludedMutatorsListBox expands UWindowListBox;

function Created()
{
	local MutatorListItem MLI;
	
	bCanDrag=true;
	ListClass = class'NerfMenu.MutatorListItem';
	
	Super.Created();

	//MLI = MutatorListItem(Items.Append(ListClass));
}

function bool ExternalDragOver(UWindowDialogControl ExternalControl, float X, float Y)
{
	if(ExternalControl.OwnerWindow != OwnerWindow || ExcludedMutatorsListBox(ExternalControl) == None)
		return False;
	
	return Super.ExternalDragOver(ExternalControl, X, Y);
}

function ReceiveDoubleClickItem(UWindowListBox L, UWindowListBoxItem I)
{
	Super.ReceiveDoubleClickItem(L, I);
	MakeSelectedVisible();
	if(NerfPDAScreenMutatorsBotmatch(ParentWindow) != none)
	NerfPDAScreenMutatorsBotmatch(ParentWindow).SaveMutConfig();
	else if(NerfPDAScreenMutatorsServer(ParentWindow) != none)
	NerfPDAScreenMutatorsServer(ParentWindow).SaveMutConfig();	
}

function DrawItem(Canvas C, UWindowList Item, float X, float Y, float W, float H)
{
	local float TextW, TextH;

	if(MutatorListItem(Item).bSelected)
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

	ClipText(C, X+1, Y, MutatorListItem(Item).MutatorName);
}
function LMouseDown(float X, float Y)
{
	local MutatorListItem MLI;
	
	Super.LMouseDown(X, Y);

	MLI = MutatorListItem(SelectedItem);
	if (MLI != None)
	{
		if(NerfPDAScreenMutatorsBotmatch(ParentWindow) != none)
		{
			NerfPDAScreenMutatorsBotmatch(ParentWindow).MutDescription.Clear();	
			NerfPDAScreenMutatorsBotmatch(ParentWindow).MutDescription.AddText("<b>" $ MLI.MutatorName $ "</b>: " $ MLI.MutatorDesc);
		}
		else if(NerfPDAScreenMutatorsServer(ParentWindow) != none)
		{
			NerfPDAScreenMutatorsServer(ParentWindow).MutDescription.Clear();	
			NerfPDAScreenMutatorsServer(ParentWindow).MutDescription.AddText("<b>" $ MLI.MutatorName $ "</b>: " $ MLI.MutatorDesc);
		}

	}
	if(NerfPDAScreenMutatorsBotmatch(ParentWindow) != none)
	NerfPDAScreenMutatorsBotmatch(ParentWindow).SaveMutConfig();
	else if(NerfPDAScreenMutatorsServer(ParentWindow) != none)
	NerfPDAScreenMutatorsServer(ParentWindow).SaveMutConfig();
}
