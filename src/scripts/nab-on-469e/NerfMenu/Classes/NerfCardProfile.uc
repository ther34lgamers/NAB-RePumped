class NerfCardProfile extends NerfCard;

var NerfPlayerProfile pp;

var NerfMessageBox ConfirmDelete;
var localized string ConfirmDeleteTitle;
var localized string ConfirmDeleteText;

var NerfMessageBox ConfirmNewGame;
var localized string ConfirmNewGameTitle;
var localized string ConfirmNewGameText;

//var NerfMessageBox ConfirmNewPlayer;
//var localized string ConfirmNewPlayerTitle;
//var localized string ConfirmNewPlayerText;

var bool bNCPDisabled;

// Profile info
var UWindowLabelControl ProfileNameLabel;
//var UWindowLabelControl ProfileRankLabel;
var UWindowLabelControl ProfilePointsLabel;
var UWindowLabelControl ProfileLevelLabel;
var UWindowLabelControl ProfileEventsLabel;
var localized String NameLabelText;
//var localized String RankLabelText;
var localized String PointsLabelText;
var localized String EventsLabelText;

var int		ControlLeft;
var int		ControlHeight;

//
// Controls
//

// Previous Player Profile Button
var NerfButtonControl PrevButton;
var localized string PrevButtonText;
var localized string PrevButtonHelp;

// Next Player Profile Button
var NerfButtonControl NextButton;
var localized string NextButtonText;
var localized string NextButtonHelp;

// New Game Button
var NerfButtonControl NewGameButton;
var localized string NewGameButtonText;
var localized string NewGameButtonHelp;

// New Player Button
var NerfButtonControl NewPlayerButton;
var localized string NewPlayerButtonText;
var localized string NewPlayerButtonHelp;

// Delete Player Button
var NerfButtonControl DeletePlayerButton;
var localized string DeletePlayerButtonText;
var localized string DeletePlayerButtonHelp;


function Created() 
{
	local Color TextColor;
	local int ControlTop;
	local int BtnWidth;
	local int BtnXPos;

	Super.Created();

	pp = NerfRootWindow(Root).PDAMainWindow().PlayerProfile;

	TextColor.R = 0;
	TextColor.G = 0;
	TextColor.B = 0;

	//
	// Create components.
	//
	ControlTop = 87;
	BtnWidth = NerfRootWindow(Root).PDAMainWindow().BtnProfile_W;
	BtnXPos = NerfRootWindow(Root).PDAMainWindow().BtnProfile_X;

	// Name
	ProfileNameLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	ProfileNameLabel.SetTextColor(TextColor);
	ProfileNameLabel.SetText(NameLabelText);
	ProfileNameLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

	// Rank
/*
	ProfileRankLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	ProfileRankLabel.SetTextColor(TextColor);
	ProfileRankLabel.SetText(RankLabelText);
	ProfileRankLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	
*/

	// Points
	ProfilePointsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl',ControlLeft, ControlTop, 150, 20));
	ProfilePointsLabel.SetTextColor(TextColor);
	ProfilePointsLabel.SetText(PointsLabelText);
	ProfilePointsLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

	// Level
	ProfileLevelLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	ProfileLevelLabel.SetTextColor(TextColor);
	ProfileLevelLabel.SetText("");
	ProfileLevelLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

	// Events
	ProfileEventsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	ProfileEventsLabel.SetTextColor(TextColor);
	ProfileEventsLabel.SetText(EventsLabelText);
	ProfileEventsLabel.SetFont(F_Normal);

	// Previous Profile Button
	PrevButton = NerfButtonControl(CreateControl(class'NerfButtonControl', 1, 150, 32, 24));
	PrevButton.UpTexture   = texture'NerfRes.Previous';
	PrevButton.OverTexture = texture'NerfRes.PreviousOver';
	PrevButton.DownTexture = texture'NerfRes.PreviousDown';
	PrevButton.bIgnoreLDoubleclick = True;

	// Next Profile Button
	NextButton = NerfButtonControl(CreateControl(class'NerfButtonControl', 200, 150, 32, 24));
	NextButton.UpTexture   = texture'NerfRes.Next';
	NextButton.OverTexture = texture'NerfRes.NextOver';
	NextButton.DownTexture = texture'NerfRes.NextDown';
	NextButton.bIgnoreLDoubleclick = True;

// DSL EuroPDA - three buttons
	// New Game Button
	NewGameButton = NerfButtonControl(CreateControl(class'NerfButtonControl', BtnXPos, 50, BtnWidth, 32));
	NewGameButton.bIgnoreLDoubleclick = True;

//	NewGameButton.UpTexture   = texture'NewGame2';
//	NewGameButton.OverTexture = texture'NewGameOver2';
//	NewGameButton.DownTexture = texture'NewGameDown2';
	NewGameButton.UpTexture   = texture(DynamicLoadObject("PDA.NewGame", class'Engine.Texture'));
	NewGameButton.OverTexture = texture(DynamicLoadObject("PDA.NewGameOver", class'Engine.Texture'));
	NewGameButton.DownTexture = texture(DynamicLoadObject("PDA.NewGameDown", class'Engine.Texture'));
// DSL Euro - new
	NewGameButton.DisabledTexture = texture(DynamicLoadObject("PDA.NewGameDisabled", class'Engine.Texture'));

	// New Player Button
	NewPlayerButton = NerfButtonControl(CreateControl(class'NerfButtonControl', BtnXPos, 85, BtnWidth, 32));
	NewPlayerButton.bIgnoreLDoubleclick = True;

//	NewPlayerButton.UpTexture   = texture'NewPlayer';
//	NewPlayerButton.OverTexture = texture'NewPlayerOver';
//	NewPlayerButton.DownTexture = texture'NewPlayerDown';
	NewPlayerButton.UpTexture   = texture(DynamicLoadObject("PDA.NewPlayer", class'Engine.Texture'));
	NewPlayerButton.OverTexture = texture(DynamicLoadObject("PDA.NewPlayerOver", class'Engine.Texture'));
	NewPlayerButton.DownTexture = texture(DynamicLoadObject("PDA.NewPlayerDown", class'Engine.Texture'));
// DSL Euro - new
	NewPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDA.NewPlayerDisabl", class'Engine.Texture'));

	// Delete Player Button
	DeletePlayerButton = NerfButtonControl(CreateControl(class'NerfButtonControl', BtnXPos, 120, BtnWidth, 32));
	DeletePlayerButton.bIgnoreLDoubleclick = True;

//	DeletePlayerButton.UpTexture   = texture'DeletePlayer';
//	DeletePlayerButton.OverTexture = texture'DeletePlayerOver';
//	DeletePlayerButton.DownTexture = texture'DeletePlayerDown';
	DeletePlayerButton.UpTexture   = texture(DynamicLoadObject("PDA.DeletePlayer", class'Engine.Texture'));
	DeletePlayerButton.OverTexture = texture(DynamicLoadObject("PDA.DeletePlayerOve", class'Engine.Texture'));
	DeletePlayerButton.DownTexture = texture(DynamicLoadObject("PDA.DeletePlayerDow", class'Engine.Texture'));
// DSL Euro - new
	DeletePlayerButton.DisabledTexture = texture(DynamicLoadObject("PDA.DeletePlayerDis", class'Engine.Texture'));
// end of DSL EuroPDA

/*
 *	in case we ever want to internationalize...
 *
	PrevButton.SetText(PrevButtonText);
	PrevButton.SetHelpText(PrevButtonHelp);
	PrevButton.SetFont(F_Normal);
	PrevButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	NextButton.SetText(NextButtonText);
	NextButton.SetHelpText(NextButtonHelp);
	NextButton.SetFont(F_Normal);
	NextButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	NewGameButton.SetText(NewGameButtonText);
	NewGameButton.SetHelpText(NewGameButtonHelp);
	NewGameButton.SetFont(F_Normal);
	NewGameButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	NewPlayerButton.SetText(NewPlayerButtonText);
	NewPlayerButton.SetHelpText(NewPlayerButtonHelp);
	NewPlayerButton.SetFont(F_Normal);
	NewPlayerButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	DeletePlayerButton.SetText(DeletePlayerButtonText);
	DeletePlayerButton.SetHelpText(DeletePlayerButtonHelp);
	DeletePlayerButton.SetFont(F_Normal);
	DeletePlayerButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
*/

// load card with first profile
	pp.StoreCurrentProfile();
	bNCPDisabled = False;		// yes, you can click on me
	ShowProfileInfo();
}

function NCPButtonCtrl( bool bFlag )
{
	PrevButton.bDisabled = bFlag;
	GoButton.bDisabled = bFlag;
	NextButton.bDisabled = bFlag;
	NewGameButton.bDisabled = bFlag;
	NewPlayerButton.bDisabled = bFlag;
	DeletePlayerButton.bDisabled = bFlag;
	bNCPDisabled = bFlag;
	bAlwaysBehind = bFlag;
}


function ShowProfileInfo()
{
	local string ProfClass;

	// picture
	ProfClass = NerfRootWindow(Root).PDAMainWindow().ClassToPic(pp.GetPClass(0));
log( "DSL showprofileinfo for "$ProfClass );
	if (ProfClass != string(None))
		SetCharPicture(ProfClass);
	else
		CharacterPicture = None;

	ProfileNameLabel.SetText(NameLabelText $ pp.GetPName(0));
	ProfileLevelLabel.SetText(NerfRootWindow(Root).PDAMainWindow().LevelDescriptions[pp.GetPDifficulty(0)]);
	ProfilePointsLabel.SetText(PointsLabelText $ pp.GetPTotalScore(0));

	ProfileEventsLabel.SetText(EventsLabelText $ pp.GetCompletions());
}

function Notify(UWindowDialogControl C, byte E)
{
	if ( bNCPDisabled )
		return;

	Super.Notify(C, E);

	switch (E)
	{
	case DE_EnterPressed:
		bEscapeClose = False;
		Close();
		break;

	case DE_Click:
		switch (C)
		{
		case PrevButton:
			pp.FindPrevProfile();
			ShowProfileInfo();
			break;

		case NextButton:
			pp.FindNextProfile();
			ShowProfileInfo();
			break;
/*
		case NewGameButton:
			pp.RestartPlayerProfile();
			ShowProfileInfo();
			break;
*/
		case NewGameButton:
			NCPButtonCtrl( True );		// turn 'em off
			ConfirmNewGame = NerfMessageBox(ConfirmNewGameTitle, ConfirmNewGameText, MB_YesNo, MR_No);
			break;

		case NewPlayerButton:
			NewPlayerProfile();
			break;
/*
		case NewPlayerButton:
			NCPButtonCtrl( True );		// turn 'em off
			ConfirmNewPlayer = NerfMessageBox(ConfirmNewPlayerTitle, ConfirmNewPlayerText, MB_YesNo, MR_No);
			break;
*/

		case DeletePlayerButton:
			NCPButtonCtrl( True );		// turn 'em off
			ConfirmDelete = NerfMessageBox(ConfirmDeleteTitle, ConfirmDeleteText, MB_YesNo, MR_No);
			break;

		case GoButton:
			NerfRootWindow(Root).PDAMainWindow().bMustTravel = True;
			bEscapeClose = False;
			Close();
			break;
		}
		break;
	}
}

function Close(optional bool bByParent)
{
	NerfRootWindow(Root).PDAMainWindow().CardProfileClosed();
	Super.Close(bByParent);
}

// this version to change name only
function NewPlayerProfile()
{
	Super.Close();
	NerfRootWindow(Root).PDAMainWindow().ShowNewNameCard();
}

/*
// this version to change magilla
function NewPlayerProfile()
{
	Super.Close();
	pp.RestartPlayerProfile();
	pp.StoreCurrentProfile();
	NerfRootWindow(Root).PDAMainWindow().ShowNameCard();
}
*/

function NerfMessageBoxDone(NerfMessageBox W, MessageBoxResult Result)
{
	if (W == ConfirmDelete)
	{
		NCPButtonCtrl( False );		// turn 'em back on
		ConfirmDelete = None;
		if (Result == MR_Yes)
			pp.KiboshCurrentProfile();
		Super.Close();
		NerfRootWindow(Root).PDAMainWindow().ShowProfileCard();
	}
	else if ( W == ConfirmNewGame )
	{
		NCPButtonCtrl( False );		// turn 'em back on
		ConfirmNewGame = None;
		if (Result == MR_Yes)
			pp.RestartPlayerProfile();
		Super.Close();
		NerfRootWindow(Root).PDAMainWindow().ShowProfileCard();
	}
}

defaultproperties
{
      ControlLeft=120
      ControlHeight=12
      BackgroundSmooth=True
      ConfirmDeleteTitle="Delete Player"
      ConfirmDeleteText="This will delete the <br>currently selected player.  Are you sure you want to do this?"
      ConfirmNewGameTitle="Start Game Over"
      ConfirmNewGameText="This will restart the <br>currently selected player.  Are you sure you want to do this?"
      NameLabelText="Name: "
      PointsLabelText="Points: "
      EventsLabelText="Events: "
      PrevButtonHelp="Previous Card"
      NextButtonHelp="Next Card"
      Title="Pick Your Card"
}
