//=============================================================================
// NerfPDAScreenMutatorsBotmatch.
//=============================================================================
class NerfPDAScreenMutatorsBotmatch expands NerfWindow;

var UWindowCheckbox KeepCheck;
var localized string KeepText;
var localized string KeepHelp;

var ExcludedMutatorsListBox Exclude;
var IncludedMutatorsListBox Include;

var localized string ExcludeCaption;
var localized string IncludeCaption;

var UWindowHTMLTextArea MutDescription;
var localized string MutDescriptionText;

var config bool bKeepMutators;
var config string SavedMutatorList;

// Clear all
var NerfButtonControl ClearAllButton;
var localized string ClearAllButtonText;
var localized string ClearAllButtonHelp;


var bool bBusy;

function Created() 
{
	local string MutatorClassName, MutatorDescription;
	local string MutatorList;
	local int j;
	local MutatorListItem MLI;

	Super.Created();
	
	if(!bKeepMutators)
		MutatorList = "";
	else
		MutatorList = SavedMutatorList;
	//SaveMutConfig();
	
	//
	// Create components.
	//
	
	// Checkbox
	KeepCheck = UWindowCheckbox(CreateControl(class'UWindow.UWindowCheckbox', 2, 2, 120, 1));
	KeepCheck.SetText(KeepText);
	KeepCheck.SetHelpText(KeepHelp);
	KeepCheck.SetFont(F_Normal);
	KeepCheck.bChecked = bKeepMutators;
	KeepCheck.Align = TA_Right;
	
	ClearAllButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 155, 2, 50, 13));
	ClearAllButton.UpTexture   = texture'NerfRes.ButtonOff';
	ClearAllButton.OverTexture = texture'NerfRes.ButtonOver';
	ClearAllButton.DownTexture = texture'NerfRes.ButtonDown';
	ClearAllButton.bIgnoreLDoubleclick = True;
	ClearAllButton.SetText(ClearAllButtonText);
	ClearAllButton.SetHelpText(ClearAllButtonHelp);
	ClearAllButton.SetFont(F_Normal);
	ClearAllButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Mutator list areas
	Exclude = ExcludedMutatorsListBox(CreateControl(class'ExcludedMutatorsListBox', 2, 40, (winwidth/2)-4, 130));
	Exclude.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	Include = IncludedMutatorsListBox(CreateControl(class'IncludedMutatorsListBox', (winwidth/2)+2, 40, (winwidth/2)-4, 130));
	Include.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	Include.DoubleClickList = Exclude;
	Exclude.DoubleClickList = Include;

	// Mutator description field
	MutDescription = UWindowHTMLTextArea(CreateControl(class'NerfHTMLTextArea', 2, 172, WinWidth-4, WinHeight-172));
	MutDescription.Clear();
	MutDescription.AddText("Click a mutator above to view its details.");
	//MutDescription.bTopCentric = True;
	MutDescription.bVCenter = False;
	MutDescription.bAutoScrollbar = True;
	MutDescription.SetFont(F_Normal);
	MutDescription.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MutDescription.LinkColor.R = 255;
	MutDescription.LinkColor.G = 128;
	MutDescription.LinkColor.B = 0;

	MutDescription.ALinkColor.R = 255;
	MutDescription.ALinkColor.G = 255;
	MutDescription.ALinkColor.B = 0;

	while(MutatorList != "")
	{
		j = InStr(MutatorList, ",");
		if(j == -1)
		{
			MutatorClassName = MutatorList;
			MutatorList = "";
		}
		else
		{
			MutatorClassName = Left(MutatorList, j);
			MutatorList = Mid(MutatorList, j+1);
		}
		
		MLI = MutatorListItem(Exclude.Items).FindMutator(MutatorClassName);
		
		if(MLI != None)
		{
			MLI.Remove();
			Include.Items.AppendItem(MLI);
		}
		else
			Log("Unknown mutator in mutator list: " $ MutatorClassName);
			
	}
	
	Include.SetSelectedItem(UWindowListBoxItem(Include.Items.Sentinel.Next));
	Include.MakeSelectedVisible();
	Exclude.SetSelectedItem(UWindowListBoxItem(Exclude.Items.Sentinel.Next));
	Exclude.MakeSelectedVisible();
}
function SaveMutConfig()
{
	local MutatorListItem MLI;
	local string MutatorList;
	local GameEngine GE;
	
	for(MLI = MutatorListItem(Include.Items.Next); MLI != None; MLI = MutatorListItem(MLI.Next))
	{
		if(MLI != none)
		{
			if(MutatorList == "")
				MutatorList = MLI.MutatorClassName;
			else
				MutatorList = MutatorList $ "," $ MLI.MutatorClassName;
		}

	}

	SavedMutatorList = MutatorList;
	SaveConfig();
}
function Paint(Canvas C, float X, float Y)
{
	Super.Paint(C, X, Y);
	
	DrawUpBevel( C,2,2,125,14, GetLookAndFeelTexture());
	C.DrawColor.R = 50;
	C.DrawColor.G = 150;
	C.DrawColor.B = 100;
	DrawUpBevel( C, 2, 18, (WinWidth-4)/2, 20, GetLookAndFeelTexture());
	DrawUpBevel( C, WinWidth/2, 18, (WinWidth-4)/2, 20, GetLookAndFeelTexture());
	C.DrawColor.R = 255;
	C.DrawColor.G = 255;
	C.DrawColor.B = 0;
	ClipText(C, 10, 23, ExcludeCaption, True);
	C.DrawColor.R = 0;
	C.DrawColor.G = 255;
	C.DrawColor.B = 0;
	ClipText(C, WinWidth/2 + 10, 23, IncludeCaption, True);
	C.DrawColor.R = 255;
	C.DrawColor.G = 255;
	C.DrawColor.B = 255;
	DrawUpBevel( C, 2, 40, (winwidth/2)-4, 130, texture'MenuUpdate.WhiteBack');
	DrawUpBevel( C, (winwidth/2)+2, 40, (winwidth/2)-4, 130, texture'MenuUpdate.WhiteBack');
	C.DrawColor.R = 50;
	C.DrawColor.G = 150;
	C.DrawColor.B = 100;
	DrawUpBevel( C, 2, 172, WinWidth-4, WinHeight-171, GetLookAndFeelTexture());
	C.DrawColor.R = 0;
	C.DrawColor.G = 0;
	C.DrawColor.B = 0;
}

function Notify(UWindowDialogControl C, byte E)
{
Super.Notify(C, E);

	switch(E)
	{
	
	case DE_Click:
		
		switch (C)
		{
			case ClearAllButton:
				ClearAllMutators();
				break;
		}
		break;
	
	case DE_Change:
		switch(C)
		{
		case KeepCheck:
			bKeepMutators = KeepCheck.bChecked;
			SaveConfig();
			SaveMutConfig();
			break;
		}
		break;
	}
}

function ClearAllMutators()
{
	local MutatorListItem MLI, MLIN;

	bBusy = true;
	MLI = MutatorListItem(Include.Items.Next);

	while(MLI != none)
	{
		MLIN = MutatorListItem(MLI.Next);
		
		if(MLI != none)
		{
			if(MLIN == none)
				bBusy = false;	
			Exclude.ReceiveDoubleClickItem(Include, MLI);
		}
		
		MLI = MLIN;
	}
	
	Exclude.MakeSelectedVisible();
}

defaultproperties
{
      bKeepMutators=True
}
