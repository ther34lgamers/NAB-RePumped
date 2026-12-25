//
//
//	NerfPDAMed
//
//	Resolution-dependant subclass of NerfPDA main menu
//  Medium (&High) resolution version.
//
//	All resolution-dependencies (control placement, painting, etc.) should go here
//
//
class NerfPDAMed extends NerfPDA
	config(user);

// Background
var texture Background[4];
var() string BackgroundName[4];


function Created()
{
	local Color MiscColor;

	Super.Created();

	//
	// Load the background.
	//
	Background[0] = Texture(DynamicLoadObject(BackgroundName[0], Class'Engine.Texture'));
	Background[1] = Texture(DynamicLoadObject(BackgroundName[1], Class'Engine.Texture'));
	Background[2] = Texture(DynamicLoadObject(BackgroundName[2], Class'Engine.Texture'));
	Background[3] = Texture(DynamicLoadObject(BackgroundName[3], Class'Engine.Texture'));

	//
	// Create components.
	//
	// status and help windows
	StatusWindow = NerfStatusWindow(CreateWindow(class'NerfStatusWindow', 155, 300, 305, 32));
	HelpWindow = NerfHelpWindow(CreateWindow(class'NerfHelpWindow', 155, 325, 305, 32));

	// Buttons
	StatsButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', 45, 164, 55, 25));
	OptionsButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 35, 194, 65, 25));
	ControlsButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 30, 226, 72, 26));
	MultiPlayerButton	= NerfButtonControl(CreateControl(class'NerfButtonControl', 24, 257, 86, 26));
	PlayButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', 42, 299, 128, 88));

	NewGameButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', BtnMS_X, 197, BtnMS_W, 32));
	ExitEventButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', BtnMS_X, 238, BtnMS_W, 32));
	QuitButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', BtnMS_X, 280, BtnMS_W, 32));

	SetButtonPix();		// associate appropriate graphics
	EnableButtons();	// make 'em go live

	ScreenTitleLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', 205, 29, 180, 20));

	ScreenLeft = ScreenLeft - WinLeft;

	AfterCreated();
}

function Notify(UWindowDialogControl C, byte E)
{
	local int PlayerPDAindex;
	
	if (!WindowEnabled)		// DSL
		return;

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case StatsButton:
			if ( StatsButton.bDisabled != True )
				ShowCharInfo();
			break;
					
		case OptionsButton:
			HideChildWindow(MainScreen);
			HideChildWindow(ControlsScreen);
			HideChildWindow(MultiPlayerScreen);
			ShowChildWindow(OptionsScreen);
			OptionsScreen.ShowGeneralScreen();

// DSL EuroPDA eliminating redundant statements
//			StatsButton.UpTexture = texture'Stats';
//			OptionsButton.UpTexture = texture'OptionsOver';
//			ControlsButton.UpTexture = texture'Controls';
// end of DSL EuroPDA
//			MultiPlayerButton.UpTexture   = texture'MultiPlayer';
//			MultiPlayerButton.OverTexture = texture'MultiPlayerOver';
//			MultiPlayerButton.DownTexture = texture'MultiPlayerDown';
			MainScreenTitle = OptionsButtonText;
			MultiplayerScreenShown = False;
			ShowStatusWindow(False);
			break;

		case ControlsButton:
			HideChildWindow(MainScreen);
			HideChildWindow(OptionsScreen);
			HideChildWindow(MultiPlayerScreen);
			ShowChildWindow(ControlsScreen);
			ControlsScreen.ShowGeneralScreen();
// DSL EuroPDA eliminating redundant statements
//			StatsButton.UpTexture = texture'Stats';
//			OptionsButton.UpTexture = texture'Options';
//			ControlsButton.UpTexture = texture'ControlsOver';
// end of DSL EuroPDA
//			MultiPlayerButton.UpTexture   = texture'MultiPlayer';
//			MultiPlayerButton.OverTexture = texture'MultiPlayerOver';
//			MultiPlayerButton.DownTexture = texture'MultiPlayerDown';
			MainScreenTitle = ControlsButtonText;
			MultiplayerScreenShown = False;
			ShowStatusWindow(False);
			break;

		case MultiPlayerButton:
// reawakening singleplayer pda
			if ( bMultiplayerMode )
			{
				PlayerProfile.StoreCurrentProfile();			// 0 to 0.ix -- presumably 5
				PlayerProfile.ReadProfile(GetPreviousOwner());
				DeactivateMultiplayerScreen();
				ShowCharInfo();		
			}
			else
// reawakening multiplayer pda
			{

//##nerf WES
// Save the profile before we get into multiplayer.
				PlayerPDAindex = int(GetConfigString("DefaultPlayer", "Index", "User.ini"));
				PlayerProfile.SaveOneProfile(PlayerPDAIndex);

				PlayerProfile.StoreCurrentProfile();			// 0 to 0.ix
				PlayerProfile.ReadProfile(5);					// where we keep multiplayer identity
				ActivateMultiplayerScreen();
			}
			break;

		case ExitEventButton:
			bMustTravel = True;
			PlayerProfile.StoreCurrentProfile();			// 0 to 0.ix
			if ( bMultiplayerMode )
				DeactivateMultiplayerScreen();
			Play(ReadyRooms[GetPlayerOwner().ArenaAccessLevel]);		// go to last readyroom
			break;

		case PlayButton:
			Play();
			break;

		case NewGameButton:
			SetPreviousOwner();
			ShowProfileCard();
			break;

		case QuitButton:
			ExitGame();
			break;
		}
		break;
	}
}

function ActivateMultiplayerScreen()
{
//log( "Activating MP" );
	HideChildWindow(MainScreen);
	HideChildWindow(ControlsScreen);
	HideChildWindow(OptionsScreen);
	ShowChildWindow(MultiPlayerScreen);
	MultiPlayerScreen.ShowJoinGameScreen();
//	StatsButton.UpTexture = texture'Stats';
	StatsButton.bDisabled = True;
// DSL EuroPDA added this line
	NewGameButton.bDisabled = True;

// DSL EuroPDA eliminating redundant statements
//	OptionsButton.UpTexture = texture'Options';
//	ControlsButton.UpTexture = texture'Controls';
//	MultiPlayerButton.UpTexture   = texture'SinglePlayer';
//	MultiPlayerButton.OverTexture = texture'SinglePlayerOver';
//	MultiPlayerButton.DownTexture = texture'SinglePlayerDown';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDA.Single", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDA.SingleDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDA.SingleOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDA.SingleDisabled", class'Engine.Texture'));
// end of DSL EuroPDA

	MainScreenTitle = MultiPlayerButtonText;
	MultiplayerScreenShown = True;
	bMultiplayerMode = True;
	PlayerProfile.MPIndex = int(GetConfigString("NerfI.NerfIPlayer", "DefaultMPIndex", "user.ini"));
	if ( PlayerProfile.MPIndex < 0 || PlayerProfile.MPIndex > 31 )
		 PlayerProfile.MPIndex = 29;
	PlayerProfile.StoreCurrentProfile();
//	PlayerProfile.SaveProfiles();
	PlayerProfile.ReadProfile(5);
	UpdatePlayer();
//log( "Activating MP - player's name is now "$GetPlayerOwner().PlayerReplicationInfo.PlayerName );

	SetCharPicture(PlayerProfile.GetPKidName(0));
	ShowStatusWindow(True);
}

function DeactivateMultiplayerScreen()
{
	local int ix;

//log( "Deactivating MP" );
	HideChildWindow(MultiPlayerScreen);
	bMultiplayerMode = False;
	ShowStatusWindow(False);
	StatsButton.bDisabled = False;
// DSL EuroPDA added this line
	NewGameButton.bDisabled = False;
	MultiplayerScreenShown = False;
// DSL EuroPDA
//	MultiPlayerButton.UpTexture   = texture'MultiPlayer';
//	MultiPlayerButton.OverTexture = texture'MultiPlayerOver';
//	MultiPlayerButton.DownTexture = texture'MultiPlayerDown';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDA.Multi", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDA.MultiDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDA.MultiOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDA.MultiDisabled", class'Engine.Texture'));
// end of DSL EuroPDA

	bMustTravel = True;
	PlayerProfile.StoreCurrentProfile();
	ix = int(GetConfigString("NerfI.NerfIPlayer", "DefaultSPIndex", "user.ini"));
	if ( ix < 1 || ix > 4 ) ix = 1;
	PlayerProfile.ReadProfile(ix);
	UpdatePlayer();
	SetCharInfo();
}


function Paint(Canvas C, float X, float Y)
{
	Super.Paint(C, X, Y);

	// draw background tiled
	C.bNoSmooth = !BackgroundSmooth;			// note: false causes tiling artifacts (gaps)
	C.Style = 2;								// ERenderStyle.STY_Masked;

	C.SetPos(0,0);
	C.DrawIcon(Background[0], 1.0);
	C.SetPos(255,0);
	C.DrawIcon(Background[1], 1.0);
	C.SetPos(0,255);
	C.DrawIcon(Background[2], 1.0);
	C.SetPos(255,255);
	C.DrawIcon(Background[3], 1.0);

	if (!ShowPic)
		return;

	// draw character picture
	C.bNoSmooth = True;
	C.Style = 2;								// ERenderStyle.STY_Masked;
	C.SetPos(14,19);
	C.DrawIcon(PDACharPic, 1.0);
}

function SetButtonPix()
{
// DSL EuroPDA
//	StatsButton.UpTexture = texture'Stats';
//	StatsButton.OverTexture = texture'StatsOver';
//	StatsButton.DownTexture = texture'StatsDown';
//	StatsButton.DisabledTexture = texture'StatsDisabled';
	StatsButton.UpTexture       = texture(DynamicLoadObject("PDA.Stats", class'Engine.Texture'));
	StatsButton.OverTexture     = texture(DynamicLoadObject("PDA.StatsOver", class'Engine.Texture'));
	StatsButton.DownTexture     = texture(DynamicLoadObject("PDA.StatsDown", class'Engine.Texture'));
	StatsButton.DisabledTexture = texture(DynamicLoadObject("PDA.StatsDisabled", class'Engine.Texture'));

//	OptionsButton.UpTexture = texture'Options';
//	OptionsButton.OverTexture = texture'OptionsOver';
//	OptionsButton.DownTexture = texture'OptionsDown';
//	OptionsButton.DisabledTexture = texture'OptionsDisabled';
	OptionsButton.UpTexture       = texture(DynamicLoadObject("PDA.Options", class'Engine.Texture'));
	OptionsButton.DownTexture     = texture(DynamicLoadObject("PDA.OptionsDown", class'Engine.Texture'));
	OptionsButton.OverTexture     = texture(DynamicLoadObject("PDA.OptionsOver", class'Engine.Texture'));
	OptionsButton.DisabledTexture = texture(DynamicLoadObject("PDA.OptionsDisabled", class'Engine.Texture'));

//	ControlsButton.UpTexture = texture'Controls';
//	ControlsButton.OverTexture = texture'ControlsOver';
//	ControlsButton.DownTexture = texture'ControlsDown';
//	ControlsButton.DisabledTexture = texture'ControlsDisabled';
	ControlsButton.UpTexture       = texture(DynamicLoadObject("PDA.Controls", class'Engine.Texture'));
	ControlsButton.DownTexture     = texture(DynamicLoadObject("PDA.ControlsDown", class'Engine.Texture'));
	ControlsButton.OverTexture     = texture(DynamicLoadObject("PDA.ControlsOver", class'Engine.Texture'));
	ControlsButton.DisabledTexture = texture(DynamicLoadObject("PDA.ControlsDisable", class'Engine.Texture'));

//	MultiPlayerButton.UpTexture = texture'MultiPlayer';
//	MultiPlayerButton.OverTexture = texture'MultiPlayerOver';
//	MultiPlayerButton.DownTexture = texture'MultiPlayerDown';
//	MultiPlayerButton.DisabledTexture = texture'MultiPlayerDisabled';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDA.Multi", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDA.MultiDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDA.MultiOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDA.MultiDisabled", class'Engine.Texture'));

//	PlayButton.UpTexture = texture'Play';
//	PlayButton.OverTexture = texture'PlayOver';
//	PlayButton.DownTexture = texture'PlayDown';
//	PlayButton.DisabledTexture = texture'PlayDisabled';
	PlayButton.UpTexture       = texture(DynamicLoadObject("PDA.Play", class'Engine.Texture'));
	PlayButton.DownTexture     = texture(DynamicLoadObject("PDA.PlayDown", class'Engine.Texture'));
	PlayButton.OverTexture     = texture(DynamicLoadObject("PDA.PlayOver", class'Engine.Texture'));
	PlayButton.DisabledTexture = texture(DynamicLoadObject("PDA.PlayDisabled", class'Engine.Texture'));

//	NewGameButton.UpTexture   = texture'NewGame';
//	NewGameButton.OverTexture = texture'NewGameOver';
//	NewGameButton.DownTexture = texture'NewGameDown';
//	NewGameButton.DisabledTexture = texture'NewGameDisabled';
	NewGameButton.UpTexture       = texture(DynamicLoadObject("PDA.MainScrNew", class'Engine.Texture'));
	NewGameButton.DownTexture     = texture(DynamicLoadObject("PDA.MainScrNewDown", class'Engine.Texture'));
	NewGameButton.OverTexture     = texture(DynamicLoadObject("PDA.MainScrNewOver", class'Engine.Texture'));
	NewGameButton.DisabledTexture = texture(DynamicLoadObject("PDA.MainScrNewDisab", class'Engine.Texture'));

//	ExitEventButton.UpTexture   = texture'ExitEvent';
//	ExitEventButton.OverTexture = texture'ExitEventOver';
//	ExitEventButton.DownTexture = texture'ExitEventDown';
//	ExitEventButton.DisabledTexture = texture'ExitEventDisabled';
	ExitEventButton.UpTexture       = texture(DynamicLoadObject("PDA.MainScrEvent", class'Engine.Texture'));
	ExitEventButton.DownTexture     = texture(DynamicLoadObject("PDA.MainScrEventDow", class'Engine.Texture'));
	ExitEventButton.OverTexture     = texture(DynamicLoadObject("PDA.MainScrEventOve", class'Engine.Texture'));
	ExitEventButton.DisabledTexture = texture(DynamicLoadObject("PDA.MainScrEventDis", class'Engine.Texture'));

//	QuitButton.UpTexture   = texture'Quit';
//	QuitButton.OverTexture = texture'QuitOver';
//	QuitButton.DownTexture = texture'QuitDown';
//	QuitButton.DisabledTexture = texture'QuitDisabled';
	QuitButton.UpTexture       = texture(DynamicLoadObject("PDA.Quit", class'Engine.Texture'));
	QuitButton.DownTexture     = texture(DynamicLoadObject("PDA.QuitDown", class'Engine.Texture'));
	QuitButton.OverTexture     = texture(DynamicLoadObject("PDA.QuitOver", class'Engine.Texture'));
	QuitButton.DisabledTexture = texture(DynamicLoadObject("PDA.QuitDisabled", class'Engine.Texture'));
// end of DSL EuroPDA
}

function EnableButtons()
{
	StatsButton.bDisabled = false;
	OptionsButton.bDisabled = false;
	ControlsButton.bDisabled = false;
	MultiPlayerButton.bDisabled = false;
	PlayButton.bDisabled = false;
	NewGameButton.bDisabled = false;
	ExitEventButton.bDisabled = false;
	QuitButton.bDisabled = false;
}

function DisableButtons()
{
	StatsButton.bDisabled = true;
	OptionsButton.bDisabled = true;
	ControlsButton.bDisabled = true;
	MultiPlayerButton.bDisabled = true;
	PlayButton.bDisabled = true;
	NewGameButton.bDisabled = true;
	ExitEventButton.bDisabled = true;
	QuitButton.bDisabled = true;
}

function bool EnablePDA(bool bEnable)
{
	if (!Super.EnablePDA(bEnable))
		return False;

	// we're being enabled/disabled
	if (bEnable)
	{
		// enable
		ShowPic = True;
		SetScreenTitle(ScreenTitleSave);
		ShowCharInfo();
		EnableButtons();
	}
	else
	{
		// disable
		ShowPic = False;
		ScreenTitleSave = ScreenTitleLabel.Text;
		SetScreenTitle("");
		DisableButtons();
		HideChildWindow(MainScreen);
		HideChildWindow(ControlsScreen);
		HideChildWindow(MultiPlayerScreen);
		HideChildWindow(OptionsScreen);
	}

	return true;
}

/*
function ShowCharInfo()
{
	// Sync buttons to screen
	StatsButton.UpTexture = texture'StatsOver';
	StatsButton.OverTexture = texture'StatsOver';
	StatsButton.DownTexture = texture'StatsOver';
	OptionsButton.UpTexture = texture'Options';
	ControlsButton.UpTexture = texture'Controls';
	MultiPlayerButton.UpTexture = texture'MultiPlayer';

	Super.ShowCharInfo();
}
*/

function SetCharPicture(string PicName)
{
	local string PicClassName;

	if((PicName == "Frazier") || (PicName == "Sam") || (PicName == "frazier") || (PicName == "sam"))
	PicClassName = "NerfWeapon2.PDA_New_" $ PicName;

	else
	PicClassName = "NerfRes.PDA_" $ PicName;
	PDACharPic = Texture(DynamicLoadObject(PicClassName, Class'Engine.Texture'));

	// precaution to avoid infinite accessed nones in log
	if (PDACharPic == None)
		ShowPic = False;
	else
		ShowPic = True;
}

defaultproperties
{
      BackgroundName="NerfRes.MainBack11"
      BackgroundName(1)="NerfRes.MainBack12"
      BackgroundName(2)="NerfRes.MainBack21"
      BackgroundName(3)="NerfRes.MainBack22"
      PDAWidth=512
      PDAHeight=384
      ScreenLeft=150
      ScreenTop=60
      ScreenWidth=310
      ScreenHeight=275
}
