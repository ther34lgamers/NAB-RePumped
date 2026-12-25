//=============================================================================
// ExcludedMutatorsListBox.
//=============================================================================
class ExcludedMutatorsListBox expands UWindowListBox;

var() class<actor> MutatorClassParent;

var localized string ExcludeMutatorsHelp;

function Created()
{
	local string MutatorClassName, MutatorDescription;
	local int MutatorNum, k, i;
	local MutatorListItem MLI;
	local PlayerPawn P;
	
	ListClass = class'NerfMenu.MutatorListItem';

	Super.Created();

	SetHelpText(ExcludeMutatorsHelp);

	P = GetPlayerOwner();
	
	// Load mutators into the list
	MutatorNum = 0;
		for (i = 0; i < 999; i++)
	{

		P.GetNextIntDesc(string(MutatorClassParent), i, MutatorClassName, MutatorDescription);
		if(MutatorClassName != "" && MutatorNum < 999)
		{
			MLI = MutatorListItem(Items.Append(ListClass));
			MLI.MutatorName = MutatorClassName;
		}
		MutatorNum++;
	}
	MutatorNum = 0;
	P.GetNextIntDesc(string(MutatorClassParent), 0, MutatorClassName, MutatorDescription);
	while (MutatorClassName != "" && MutatorNum < 999)
	{
		for (MLI = MutatorListItem(Items.Next); MLI != None; MLI = MutatorListItem(MLI.Next))
		{
			MLI.MutatorName = MutatorClassName;
			MLI.MutatorClassName = MutatorClassName;
				
			// Get description
			k = InStr(MutatorDescription, ":");
			if(k == -1)
			{
				MLI.MutatorName = MutatorDescription;
				MLI.MutatorDesc = "";
			}
			else
			{
				MLI.MutatorName = Left(MutatorDescription, k);
				MLI.MutatorDesc = Mid(MutatorDescription, k+1);
			}
			MLI.bFound = True;
			
			//P.BroadcastMessage(string(Items));
			//P.BroadcastMessage(MLI.MutatorName);
			
			MutatorNum++;
			P.GetNextIntDesc(string(MutatorClassParent), MutatorNum, MutatorClassName, MutatorDescription);
		}
	}
	Sort();
}
function bool ExternalDragOver(UWindowDialogControl ExternalControl, float X, float Y)
{
	if(ExternalControl.OwnerWindow != OwnerWindow || IncludedMUtatorsListBox(ExternalControl) == None)
		return False;
	
	if(Super.ExternalDragOver(ExternalControl, X, Y))
	{
		Sort();
		return True;
	}

	return False;
}

function ReceiveDoubleClickItem(UWindowListBox L, UWindowListBoxItem I)
{
	Super.ReceiveDoubleClickItem(L, I);
	Sort();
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
		}	}
	if(NerfPDAScreenMutatorsBotmatch(ParentWindow) != none)
	NerfPDAScreenMutatorsBotmatch(ParentWindow).SaveMutConfig();
	else if(NerfPDAScreenMutatorsServer(ParentWindow) != none)
	NerfPDAScreenMutatorsServer(ParentWindow).SaveMutConfig();
}

defaultproperties
{
      MutatorClassParent=Class'Engine.Mutator'
}
