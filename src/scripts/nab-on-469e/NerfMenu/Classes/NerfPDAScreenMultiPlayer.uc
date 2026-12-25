class NerfPDAScreenMultiPlayer extends NerfWindow;

var int ButtonLeft[4], ButtonTop, ButtonWidth, ButtonHeight;
var int ScreenTop;

//
// Controls
//

// Join Game Button
var NerfButtonControl JoinGameButton;
var localized string JoinGameButtonText;
var localized string JoinGameButtonHelp;

// Setup Server Button
var NerfButtonControl SetupServerButton;
var localized string SetupServerButtonText;
var localized string SetupServerButtonHelp;

// PlayerSetup Button
var NerfButtonControl MultiplayerSetupButton;
var localized string MultiplayerSetupButtonText;
var localized string MultiplayerSetupButtonHelp;

// Mutators Button
var NerfButtonControl MutatorsButton;
var localized string MutatorsButtonText;
var localized string MutatorsButtonHelp;

//
// Screens
//
var NerfPDAScreenJoinGame JoinGameScreen;
var NerfPDAScreenSetupServer SetupServerScreen;
var NerfPDAScreenMultiplayerSetup MultiplayerSetupScreen;
var NerfPDAScreenMutatorsServer MutatorsScreen;


function Created() 
{
	local Color TextColor;

	Super.Created();

	TextColor.R = 255;
	TextColor.G = 255;
	TextColor.B = 255;

	if (NerfRootWindow(Root).bPDALowRes)
	{
		// low-res version
		ButtonLeft[0]	= 20;
		ButtonLeft[1]	= 72;
		ButtonLeft[2]	= 122;
		ButtonLeft[3]	= 168;
		ButtonTop		= 10;
		ButtonWidth		= 56;
		ButtonHeight	= 16;
		ScreenTop		= 30;
	}
	else
	{
		// high-res version
		ButtonLeft[0]	= 20;
		ButtonLeft[1]	= 76;
		ButtonLeft[2]	= 138;
		ButtonLeft[3]	= 186;
		ButtonTop		= 1;
		ButtonWidth		= 58;
		ButtonHeight	= 24;
		ScreenTop		= 30;
	}

	//
	// Create components.
	//
	JoinGameButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl',  ButtonLeft[0], ButtonTop, ButtonWidth-4, ButtonHeight));
	JoinGameButton.UpTexture   = texture'NerfRes.ButtonOff';
	JoinGameButton.OverTexture = texture'NerfRes.ButtonOver';
	JoinGameButton.DownTexture = texture'NerfRes.ButtonDown';
	JoinGameButton.bIgnoreLDoubleclick = True;
	JoinGameButton.SetText(JoinGameButtonText);
	JoinGameButton.SetHelpText(JoinGameButtonHelp);
	JoinGameButton.SetFont(F_Normal);
	JoinGameButton.SetTextColor(TextColor);


	SetupServerButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl',  ButtonLeft[1], ButtonTop, ButtonWidth+2, ButtonHeight));
	SetupServerButton.UpTexture   = texture'NerfRes.ButtonOff';
	SetupServerButton.OverTexture = texture'NerfRes.ButtonOver';
	SetupServerButton.DownTexture = texture'NerfRes.ButtonDown';
	SetupServerButton.bIgnoreLDoubleclick = True;
	SetupServerButton.SetText(SetupServerButtonText);
	SetupServerButton.SetHelpText(SetupServerButtonHelp);
	SetupServerButton.SetFont(F_Normal);
	SetupServerButton.SetTextColor(TextColor);
	
	
	MutatorsButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl',  ButtonLeft[2], ButtonTop, ButtonWidth-12, ButtonHeight));
	MutatorsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MutatorsButton.OverTexture = texture'NerfRes.ButtonOver';
	MutatorsButton.DownTexture = texture'NerfRes.ButtonDown';
	MutatorsButton.bIgnoreLDoubleclick = True;
	MutatorsButton.SetText(MutatorsButtonText);
	MutatorsButton.SetHelpText(MutatorsButtonHelp);
	MutatorsButton.SetFont(F_Normal);
	MutatorsButton.SetTextColor(TextColor);


	MultiplayerSetupButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl',  ButtonLeft[3], ButtonTop, ButtonWidth, ButtonHeight));
	MultiplayerSetupButton.UpTexture   = texture'NerfRes.ButtonOff';
	MultiplayerSetupButton.OverTexture = texture'NerfRes.ButtonOver';
	MultiplayerSetupButton.DownTexture = texture'NerfRes.ButtonDown';
	MultiplayerSetupButton.bIgnoreLDoubleclick = True;
	MultiplayerSetupButton.SetText(MultiplayerSetupButtonText);
	MultiplayerSetupButton.SetHelpText(MultiplayerSetupButtonHelp);
	MultiplayerSetupButton.SetFont(F_Normal);
	MultiplayerSetupButton.SetTextColor(TextColor);


	//
	// create 'screens'
	//

	// NOTE: the screens are only created when requested since creation is so slow
}

function Notify(UWindowDialogControl C, byte E)
{

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case JoinGameButton:
			ShowJoinGameScreen();
			break;

		case SetupServerButton:
			ShowSetupServerScreen();
			break;
			
		case MutatorsButton:
			ShowMutatorsScreen();
			break;

		case MultiplayerSetupButton:
			ShowMulitplayerSetupScreen();
			break;
		}
		break;
	}
}

function ShowJoinGameScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MultiplayerButtonText $ " - " $ JoinGameButtonText);
	NerfRootWindow(Root).PDAMainWindow().ShowStatusWindow(True);

	if (SetupServerScreen != None)
		SetupServerScreen.Close();
	if (MultiplayerSetupScreen != None)
		MultiplayerSetupScreen.Close();
	if (MutatorsScreen != None)
		MutatorsScreen.Close();

	JoinGameButton.UpTexture = texture'NerfRes.ButtonOver';
	SetupServerButton.UpTexture = texture'NerfRes.ButtonOff';
	MultiplayerSetupButton.UpTexture = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture = texture'NerfRes.ButtonOff';

	if (JoinGameScreen == None)
		JoinGameScreen = NerfPDAScreenJoinGame(CreateWindow(class'NerfPDAScreenJoinGame', 1, 30, WinWidth, WinHeight - 44, self));
	ShowChildWindow(JoinGameScreen);
	JoinGameScreen.ShowBrowserWindow();
}

function ShowSetupServerScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MultiplayerButtonText $ " - " $ SetupServerButtonText);
	NerfRootWindow(Root).PDAMainWindow().ShowStatusWindow(False);

	if (JoinGameScreen != None)
		JoinGameScreen.Close();
	if (MultiplayerSetupScreen != None)
		MultiplayerSetupScreen.Close();
	if (MutatorsScreen != None)
		MutatorsScreen.Close();

	JoinGameButton.UpTexture = texture'NerfRes.ButtonOff';
	SetupServerButton.UpTexture = texture'NerfRes.ButtonOver';
	MultiplayerSetupButton.UpTexture = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture = texture'NerfRes.ButtonOff';
	
	if(MutatorsScreen == none)
	MutatorsScreen = NerfPDAScreenMutatorsServer(CreateWindow(class'NerfPDAScreenMutatorsServer', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	HideChildWindow(MutatorsScreen);
	if (SetupServerScreen == None)
		SetupServerScreen = NerfPDAScreenSetupServer(CreateWindow(class'NerfPDAScreenSetupServer', 1, 30, WinWidth, WinHeight - 44, self));
	ShowChildWindow(SetupServerScreen);
	if(!MutatorsScreen.bKeepMutators)
		MutatorsScreen.SavedMutatorList = "";
	else
		MutatorsScreen.SavedMutatorList = GetConfigString("NerfMenu.NerfPDAScreenMutatorsServer", "SavedMutatorList", "Nerf.ini");
	MutatorsScreen.SaveMutConfig();

}

function ShowMutatorsScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MultiplayerButtonText $ " - " $ MutatorsButtonText);
	NerfRootWindow(Root).PDAMainWindow().ShowStatusWindow(False);

	if (JoinGameScreen != None)
		JoinGameScreen.Close();
	if (MultiplayerSetupScreen != None)
		MultiplayerSetupScreen.Close();
	if (SetupServerScreen != None)
		SetupServerScreen.Close();

	JoinGameButton.UpTexture = texture'NerfRes.ButtonOff';
	SetupServerButton.UpTexture = texture'NerfRes.ButtonOff';
	MultiplayerSetupButton.UpTexture = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture = texture'NerfRes.ButtonOver';

	if (SetupServerScreen == None)
		SetupServerScreen = NerfPDAScreenSetupServer(CreateWindow(class'NerfPDAScreenSetupServer', 1, 30, WinWidth, WinHeight - 44, self));
	HideChildWindow(SetupServerScreen);
	if (MutatorsScreen == None)
		MutatorsScreen = NerfPDAScreenMutatorsServer(CreateWindow(class'NerfPDAScreenMutatorsServer', 1, 30, WinWidth, WinHeight - 44, self));
	ShowChildWindow(MutatorsScreen);
	if(!MutatorsScreen.bKeepMutators)
		MutatorsScreen.SavedMutatorList = "";
	else
		MutatorsScreen.SavedMutatorList = GetConfigString("NerfMenu.NerfPDAScreenMutatorsServer", "SavedMutatorList", "Nerf.ini");
	MutatorsScreen.SaveMutConfig();

}

function ShowMulitplayerSetupScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MultiplayerButtonText $ " - " $ MultiplayerSetupButtonText);
	NerfRootWindow(Root).PDAMainWindow().ShowStatusWindow(False);

	if (JoinGameScreen != None)
		JoinGameScreen.Close();
	if (SetupServerScreen != None)
		SetupServerScreen.Close();
	if (MutatorsScreen != None)
		MutatorsScreen.Close();

	JoinGameButton.UpTexture = texture'NerfRes.ButtonOff';
	SetupServerButton.UpTexture = texture'NerfRes.ButtonOff';
	MultiplayerSetupButton.UpTexture = texture'NerfRes.ButtonOver';
	MutatorsButton.UpTexture = texture'NerfRes.ButtonOff';

	if (MultiplayerSetupScreen == None)
		MultiplayerSetupScreen = NerfPDAScreenMultiplayerSetup(CreateWindow(class'NerfPDAScreenMultiplayerSetup', 1, 30, WinWidth, WinHeight - 44, self));
	ShowChildWindow(MultiplayerSetupScreen);
}

defaultproperties
{
      JoinGameButtonText="Find"
      JoinGameButtonHelp="Join"
      SetupServerButtonText="Setup"
      SetupServerButtonHelp="Start"
      MultiplayerSetupButtonText="Setup"
      MultiplayerSetupButtonHelp="Setup"
}
