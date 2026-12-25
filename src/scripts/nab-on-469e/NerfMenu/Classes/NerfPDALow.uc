//
//
//	NerfPDALow
//
//	Resolution-dependant subclass of NerfPDA main menu
//  Low resolution version.
//
//	All resolution-dependencies (control placement, painting, etc.) should go here
//
//
class NerfPDALow extends NerfPDA
	config;

// Background
var texture Background[2];
var() string BackgroundName[2];


function Created()
{
	Super.Created();

	//
	// Load the background.
	//
// DSL EuroPDA 
//	Background[0] = Texture(DynamicLoadObject(BackgroundName[0], Class'Engine.Texture'));
	Background[0] = Texture(DynamicLoadObject("PDAL.Mainback11", Class'Engine.Texture'));
	Background[1] = Texture(DynamicLoadObject(BackgroundName[1], Class'Engine.Texture'));

	//
	// Create components.
	//

	// status and help windows
	StatusWindow = NerfStatusWindow(CreateWindow(class'NerfStatusWindow', ScreenLeft, ScreenHeight-30, ScreenWidth, 24));
	HelpWindow = NerfHelpWindow(CreateWindow(class'NerfHelpWindow', ScreenLeft, ScreenHeight-17, ScreenWidth, 24));
//	StatusWindow = NerfStatusWindow(Root.CreateWindow(class'NerfStatusWindow', ScreenLeft, NerfRootWindow(Root).ScreenHeight-40, ScreenWidth, 24));
//	HelpWindow = NerfHelpWindow(Root.CreateWindow(class'NerfHelpWindow', ScreenLeft, NerfRootWindow(Root).ScreenHeight-24, ScreenWidth, 24));


	// Buttons
	StatsButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 63, 51, 17));
	OptionsButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 81, 51, 17));
	ControlsButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 98, 51, 17));
	MultiPlayerButton	= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 116, 51, 17));
	PlayButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 189, 55, 51));
	NewGameButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 136, 51, 17));
	ExitEventButton		= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 155, 51, 17));
	QuitButton			= NerfButtonControl(CreateControl(class'NerfButtonControl', 0, 171, 51, 17));

	SetButtonPix();		// associate appropriate graphics
	EnableButtons();	// make 'em go live

	// Screen Title
	ScreenTitleLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ScreenLeft+50, 0, 180, 20));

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
//			StatsButton.UpTexture = texture'LOW_Stats';
//			OptionsButton.UpTexture = texture'LOW_OptionsOver';
//			ControlsButton.UpTexture = texture'LOW_Controls';
// end of DSL EuroPDA
//			MultiPlayerButton.UpTexture   = texture'LOW_MultiPlayer';
//			MultiPlayerButton.OverTexture = texture'LOW_MultiPlayerOver';
//			MultiPlayerButton.DownTexture = texture'LOW_MultiPlayerDown';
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
//			StatsButton.UpTexture = texture'LOW_Stats';
//			OptionsButton.UpTexture = texture'LOW_Options';
//			ControlsButton.UpTexture = texture'LOW_ControlsOver';
// end of DSL EuroPDA
//			MultiPlayerButton.UpTexture   = texture'LOW_MultiPlayer';
//			MultiPlayerButton.OverTexture = texture'LOW_MultiPlayerOver';
//			MultiPlayerButton.DownTexture = texture'LOW_MultiPlayerDown';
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
	HideChildWindow(MainScreen);
	HideChildWindow(ControlsScreen);
	HideChildWindow(OptionsScreen);
	ShowChildWindow(MultiPlayerScreen);
	MultiPlayerScreen.ShowJoinGameScreen();
//	StatsButton.UpTexture = texture'LOW_Stats';
	StatsButton.bDisabled = True;

// DSL EuroPDA eliminating redundant statements
//	OptionsButton.UpTexture = texture'LOW_Options';
//	ControlsButton.UpTexture = texture'LOW_Controls';
//
//	MultiPlayerButton.UpTexture   = texture'LOW_SinglePlayer';
//	MultiPlayerButton.OverTexture = texture'LOW_SinglePlayerOver';
//	MultiPlayerButton.DownTexture = texture'LOW_SinglePlayerDown';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDAL.Single", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDAL.SingleDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDAL.SingleOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDAL.SingleDisabled", class'Engine.Texture'));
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
	MultiplayerScreenShown = False;
// DSL EuroPDA
//	MultiPlayerButton.UpTexture   = texture'LOW_MultiPlayer';
//	MultiPlayerButton.OverTexture = texture'LOW_MultiPlayerOver';
//	MultiPlayerButton.DownTexture = texture'LOW_MultiPlayerDown';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDAL.Multi", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDAL.MultiDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDAL.MultiOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDAL.MultiDisabled", class'Engine.Texture'));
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

	if (!ShowPic)
		return;

	// draw character picture
	C.bNoSmooth = True;
	C.Style = 2;								// ERenderStyle.STY_Masked;
	C.SetPos(0,0);
	C.DrawIcon(PDACharPic, 1.0);
}

function SetButtonPix()
{
// DSL EuroPDA
//	StatsButton.UpTexture = texture'LOW_Stats';
//	StatsButton.OverTexture = texture'LOW_StatsOver';
//	StatsButton.DownTexture = texture'LOW_StatsDown';
//	StatsButton.DisabledTexture = texture'LOW_StatsDisabled';
	StatsButton.UpTexture       = texture(DynamicLoadObject("PDAL.Stats", class'Engine.Texture'));
	StatsButton.OverTexture     = texture(DynamicLoadObject("PDAL.StatsOver", class'Engine.Texture'));
	StatsButton.DownTexture     = texture(DynamicLoadObject("PDAL.StatsDown", class'Engine.Texture'));
	StatsButton.DisabledTexture = texture(DynamicLoadObject("PDAL.StatsDisabled", class'Engine.Texture'));

//	OptionsButton.UpTexture = texture'LOW_Options';
//	OptionsButton.OverTexture = texture'LOW_OptionsOver';
//	OptionsButton.DownTexture = texture'LOW_OptionsDown';
//	OptionsButton.DisabledTexture = texture'LOW_OptionsDisabled';
	OptionsButton.UpTexture       = texture(DynamicLoadObject("PDAL.Options", class'Engine.Texture'));
	OptionsButton.DownTexture     = texture(DynamicLoadObject("PDAL.OptionsDown", class'Engine.Texture'));
	OptionsButton.OverTexture     = texture(DynamicLoadObject("PDAL.OptionsOver", class'Engine.Texture'));
	OptionsButton.DisabledTexture = texture(DynamicLoadObject("PDAL.OptionsDisabled", class'Engine.Texture'));

//	ControlsButton.UpTexture = texture'LOW_Controls';
//	ControlsButton.OverTexture = texture'LOW_ControlsOver';
//	ControlsButton.DownTexture = texture'LOW_ControlsDown';
//	ControlsButton.DisabledTexture = texture'LOW_ControlsDisabled';
	ControlsButton.UpTexture       = texture(DynamicLoadObject("PDAL.Controls", class'Engine.Texture'));
	ControlsButton.DownTexture     = texture(DynamicLoadObject("PDAL.ControlsDown", class'Engine.Texture'));
	ControlsButton.OverTexture     = texture(DynamicLoadObject("PDAL.ControlsOver", class'Engine.Texture'));
	ControlsButton.DisabledTexture = texture(DynamicLoadObject("PDAL.ControlsDisable", class'Engine.Texture'));

//	MultiPlayerButton.UpTexture = texture'LOW_MultiPlayer';
//	MultiPlayerButton.OverTexture = texture'LOW_MultiPlayerOver';
//	MultiPlayerButton.DownTexture = texture'LOW_MultiPlayerDown';
//	MultiPlayerButton.DisabledTexture = texture'LOW_MultiPlayerDisabled';
	MultiPlayerButton.UpTexture       = texture(DynamicLoadObject("PDAL.Multi", class'Engine.Texture'));
	MultiPlayerButton.DownTexture     = texture(DynamicLoadObject("PDAL.MultiDown", class'Engine.Texture'));
	MultiPlayerButton.OverTexture     = texture(DynamicLoadObject("PDAL.MultiOver", class'Engine.Texture'));
	MultiPlayerButton.DisabledTexture = texture(DynamicLoadObject("PDAL.MultiDisabled", class'Engine.Texture'));

//	PlayButton.UpTexture = texture'LOW_Play';
//	PlayButton.OverTexture = texture'LOW_PlayOver';
//	PlayButton.DownTexture = texture'LOW_PlayDown';
//	PlayButton.DisabledTexture = texture'LOW_PlayDisabled';
	PlayButton.UpTexture       = texture(DynamicLoadObject("PDAL.Play", class'Engine.Texture'));
	PlayButton.DownTexture     = texture(DynamicLoadObject("PDAL.PlayDown", class'Engine.Texture'));
	PlayButton.OverTexture     = texture(DynamicLoadObject("PDAL.PlayOver", class'Engine.Texture'));
	PlayButton.DisabledTexture = texture(DynamicLoadObject("PDAL.PlayDisabled", class'Engine.Texture'));

//	NewGameButton.UpTexture   = texture'LOW_NewGame';
//	NewGameButton.OverTexture = texture'LOW_NewGameOver';
//	NewGameButton.DownTexture = texture'LOW_NewGameDown';
//	NewGameButton.DisabledTexture = texture'LOW_NewGameDisabled';
	NewGameButton.UpTexture       = texture(DynamicLoadObject("PDAL.NewGame", class'Engine.Texture'));
	NewGameButton.DownTexture     = texture(DynamicLoadObject("PDAL.NewGameDown", class'Engine.Texture'));
	NewGameButton.OverTexture     = texture(DynamicLoadObject("PDAL.NewGameOver", class'Engine.Texture'));
	NewGameButton.DisabledTexture = texture(DynamicLoadObject("PDAL.NewGameDisabled", class'Engine.Texture'));

//	ExitEventButton.UpTexture   = texture'LOW_ExitEvent';
//	ExitEventButton.OverTexture = texture'LOW_ExitEventOver';
//	ExitEventButton.DownTexture = texture'LOW_ExitEventDown';
//	ExitEventButton.DisabledTexture = texture'LOW_ExitEventDisabled';
	ExitEventButton.UpTexture       = texture(DynamicLoadObject("PDAL.MainScrEvent", class'Engine.Texture'));
	ExitEventButton.DownTexture     = texture(DynamicLoadObject("PDAL.MainScrEventDow", class'Engine.Texture'));
	ExitEventButton.OverTexture     = texture(DynamicLoadObject("PDAL.MainScrEventOve", class'Engine.Texture'));
	ExitEventButton.DisabledTexture = texture(DynamicLoadObject("PDAL.MainScrEventDis", class'Engine.Texture'));

//	QuitButton.UpTexture   = texture'LOW_Quit';
//	QuitButton.OverTexture = texture'LOW_QuitOver';
//	QuitButton.DownTexture = texture'LOW_QuitDown';
//	QuitButton.DisabledTexture = texture'LOW_QuitDisabled';
	QuitButton.UpTexture       = texture(DynamicLoadObject("PDAL.Quit", class'Engine.Texture'));
	QuitButton.DownTexture     = texture(DynamicLoadObject("PDAL.QuitDown", class'Engine.Texture'));
	QuitButton.OverTexture     = texture(DynamicLoadObject("PDAL.QuitOver", class'Engine.Texture'));
	QuitButton.DisabledTexture = texture(DynamicLoadObject("PDAL.QuitDisabled", class'Engine.Texture'));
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
		EnableButtons();
		ShowCharInfo();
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
	StatsButton.UpTexture = texture'LOW_StatsOver';
	StatsButton.OverTexture = texture'LOW_StatsOver';
	StatsButton.DownTexture = texture'LOW_StatsOver';
	OptionsButton.UpTexture = texture'LOW_Options';
	ControlsButton.UpTexture = texture'LOW_Controls';
	MultiPlayerButton.UpTexture = texture'LOW_MultiPlayer';

	Super.ShowCharInfo();
}
*/

function SetCharPicture(string PicName)
{
	local string PicClassName;
	
	if((PicName == "Frazier") || (PicName == "Sam") || (PicName == "frazier") || (PicName == "sam"))
	PicClassName = "NerfWeapon2.PDAL_New_" $ PicName;

	else
	PicClassName = "NerfRes.PDA_LOW_" $ PicName;
	PDACharPic = Texture(DynamicLoadObject(PicClassName, Class'Engine.Texture'));

	// precaution to avoid infinite accessed nones in log
	if (PDACharPic == None)
		ShowPic = False;
	else
		ShowPic = True;
}

defaultproperties
{
      BackgroundName="NerfRes.LOW_MainBack11"
      BackgroundName(1)="NerfRes.LOW_MainBack12"
      PDAWidth=320
      PDAHeight=240
      ScreenLeft=63
      ScreenWidth=250
      ScreenHeight=240
}
