class NerfPDAScreenControls extends NerfWindow;

var int ButtonLeft[5], ButtonTop, ButtonWidth, ButtonHeight;
var int ScreenTop;

//
// Controls
//

// Controls Button
var NerfButtonControl GeneralButton;
var localized string GeneralButtonText;
var localized string GeneralButtonHelp;

// Movement Controls Button
var NerfButtonControl MovementButton;
var localized string MovementButtonText;
var localized string MovementButtonHelp;

// 'Other' Controls Button
var NerfButtonControl OtherButton;
var localized string OtherButtonText;
var localized string OtherButtonHelp;

// Gamepad Controls Button (NAB RePumped)
var NerfButtonControl GamepadButton;
var string GamepadButtonText;
var string GamepadButtonHelp;

// 'Misc' Controls Button
var NerfButtonControl MiscButton;
var localized string MiscButtonText;
var localized string MiscButtonHelp;


//
// Screens
//
var NerfPDAScreenControlsGeneral GeneralControlsScreen;
var NerfPDAScreenControlsMovement MovementControlsScreen;
var NerfPDAScreenControlsOther OtherControlsScreen;
var NerfPDAScreenControlsMisc MiscControlsScreen;
var NerfPDAScreenControlsGamepad GamepadControlsScreen;


function Created() 
{
	local Color TextColor;
	local int I;

	Super.Created();

	TextColor.R = 255;
	TextColor.G = 255;
	TextColor.B = 255;

	if (NerfRootWindow(Root).bPDALowRes)
	{
		// low-res version
		ButtonLeft[0]	= 20;
		ButtonLeft[1]	= 76;
		ButtonLeft[2]	= 132;
		ButtonLeft[3]	= 188;
		ButtonTop		= 10;
		ButtonWidth		= 54;
		ButtonHeight	= 16;
		ScreenTop		= 30;
	}
	else
	{
		// high-res version
		ButtonLeft[0]	= 20;
		ButtonLeft[1]	= 76;
		ButtonLeft[2]	= 132;
		ButtonLeft[3]	= 188;
		ButtonTop		= 1;
		ButtonWidth		= 54;
		ButtonHeight	= 24;
		ScreenTop		= 30;
	}

	// NAB RePumped: five buttons share the row (the original layout had four)
	ButtonWidth = (WinWidth - 2 * ButtonLeft[0]) / 5 - 2;
	for (I = 0; I < 5; I++)
		ButtonLeft[I] = ButtonLeft[0] + I * (ButtonWidth + 2);

	//
	// Create components.
	//
	GeneralButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[0], ButtonTop, ButtonWidth, ButtonHeight));
	GeneralButton.UpTexture   = texture'NerfRes.ButtonOff';
	GeneralButton.OverTexture = texture'NerfRes.ButtonOver';
	GeneralButton.DownTexture = texture'NerfRes.ButtonDown';
	GeneralButton.bIgnoreLDoubleclick = True;
	GeneralButton.SetText(GeneralButtonText);
	GeneralButton.SetHelpText(GeneralButtonHelp);
	GeneralButton.SetFont(F_Normal);
	GeneralButton.SetTextColor(TextColor);
	GeneralButton.bStretched = false;

	MovementButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[1], ButtonTop, ButtonWidth, ButtonHeight));
	MovementButton.UpTexture   = texture'NerfRes.ButtonOff';
	MovementButton.OverTexture = texture'NerfRes.ButtonOver';
	MovementButton.DownTexture = texture'NerfRes.ButtonDown';
	MovementButton.bIgnoreLDoubleclick = True;
	MovementButton.SetText(MovementButtonText);
	MovementButton.SetHelpText(MovementButtonHelp);
	MovementButton.SetFont(F_Normal);
	MovementButton.SetTextColor(TextColor);
	MovementButton.bStretched = false;
	
	MiscButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[2], ButtonTop, ButtonWidth, ButtonHeight));
	MiscButton.UpTexture   = texture'NerfRes.ButtonOff';
	MiscButton.OverTexture = texture'NerfRes.ButtonOver';
	MiscButton.DownTexture = texture'NerfRes.ButtonDown';
	MiscButton.bIgnoreLDoubleclick = True;
	MiscButton.SetText(MiscButtonText);
	MiscButton.SetHelpText(MiscButtonHelp);
	MiscButton.SetFont(F_Normal);
	MiscButton.SetTextColor(TextColor);
	MiscButton.bStretched = false;
	
	OtherButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[3], ButtonTop, ButtonWidth, ButtonHeight));
	OtherButton.UpTexture   = texture'NerfRes.ButtonOff';
	OtherButton.OverTexture = texture'NerfRes.ButtonOver';
	OtherButton.DownTexture = texture'NerfRes.ButtonDown';
	OtherButton.bIgnoreLDoubleclick = True;
	OtherButton.SetText(OtherButtonText);
	OtherButton.SetHelpText(OtherButtonHelp);
	OtherButton.SetFont(F_Normal);
	OtherButton.SetTextColor(TextColor);
	OtherButton.bStretched = false;

	GamepadButtonText = "Gamepad";
	GamepadButtonHelp = "Gamepad sticks, aim assist and button mapping";
	GamepadButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[4], ButtonTop, ButtonWidth, ButtonHeight));
	GamepadButton.UpTexture   = texture'NerfRes.ButtonOff';
	GamepadButton.OverTexture = texture'NerfRes.ButtonOver';
	GamepadButton.DownTexture = texture'NerfRes.ButtonDown';
	GamepadButton.bIgnoreLDoubleclick = True;
	GamepadButton.SetText(GamepadButtonText);
	GamepadButton.SetHelpText(GamepadButtonHelp);
	GamepadButton.SetFont(F_Normal);
	GamepadButton.SetTextColor(TextColor);
	GamepadButton.bStretched = false;
}

function ShowGamepadScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().ControlsButtonText $ " - " $ GamepadButtonText);

	if (GeneralControlsScreen != None)
		HideChildWindow(GeneralControlsScreen);
	if (MovementControlsScreen != None)
		HideChildWindow(MovementControlsScreen);
	if (OtherControlsScreen != None)
		HideChildWindow(OtherControlsScreen);
	if (MiscControlsScreen != None)
		HideChildWindow(MiscControlsScreen);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	MovementButton.UpTexture = texture'NerfRes.ButtonOff';
	OtherButton.UpTexture = texture'NerfRes.ButtonOff';
	MiscButton.UpTexture = texture'NerfRes.ButtonOff';
	GamepadButton.UpTexture = texture'NerfRes.ButtonOver';

	if (GamepadControlsScreen == None)
		GamepadControlsScreen = NerfPDAScreenControlsGamepad(CreateWindow(class'NerfPDAScreenControlsGamepad', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(GamepadControlsScreen);
}

// the original screens: hide the gamepad panel and un-highlight its button
function HideGamepadScreen()
{
	if (GamepadControlsScreen != None)
		HideChildWindow(GamepadControlsScreen);
	if (GamepadButton != None)
		GamepadButton.UpTexture = texture'NerfRes.ButtonOff';
}

function ShowMovementScreen()
{
	HideGamepadScreen();
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().ControlsButtonText $ " - " $ MovementButtonText);

	if (GeneralControlsScreen != None)
		HideChildWindow(GeneralControlsScreen);
	if (OtherControlsScreen != None)
		HideChildWindow(OtherControlsScreen);
	if (MiscControlsScreen != None)
		HideChildWindow(MiscControlsScreen);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	MovementButton.UpTexture = texture'NerfRes.ButtonOver';
	OtherButton.UpTexture = texture'NerfRes.ButtonOff';
	MiscButton.UpTexture = texture'NerfRes.ButtonOff';

	if (MovementControlsScreen == None)
		MovementControlsScreen = NerfPDAScreenControlsMovement(CreateWindow(class'NerfPDAScreenControlsMovement', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(MovementControlsScreen);
}

function ShowGeneralScreen()
{
	HideGamepadScreen();
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().ControlsButtonText $ " - " $ GeneralButtonText);

	if (MovementControlsScreen != None)
		HideChildWindow(MovementControlsScreen);
	if (OtherControlsScreen != None)
		HideChildWindow(OtherControlsScreen);
	if (MiscControlsScreen != None)
		HideChildWindow(MiscControlsScreen);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOver';
	MovementButton.UpTexture = texture'NerfRes.ButtonOff';
	OtherButton.UpTexture = texture'NerfRes.ButtonOff';
	MiscButton.UpTexture = texture'NerfRes.ButtonOff';

	if (GeneralControlsScreen == None)
		GeneralControlsScreen = NerfPDAScreenControlsGeneral(CreateWindow(class'NerfPDAScreenControlsGeneral', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(GeneralControlsScreen);
}

function ShowOtherScreen()
{
	HideGamepadScreen();
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MainScreenTitle $ " - " $ OtherButtonText);

	if (GeneralControlsScreen != None)
		HideChildWindow(GeneralControlsScreen);
	if (MovementControlsScreen != None)
		HideChildWindow(MovementControlsScreen);
	if (MiscControlsScreen != None)
		HideChildWindow(MiscControlsScreen);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	MovementButton.UpTexture = texture'NerfRes.ButtonOff';
	OtherButton.UpTexture = texture'NerfRes.ButtonOver';
	MiscButton.UpTexture = texture'NerfRes.ButtonOff';

	if (OtherControlsScreen == None)
		OtherControlsScreen = NerfPDAScreenControlsOther(CreateWindow(class'NerfPDAScreenControlsOther', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(OtherControlsScreen);
}

function ShowMiscScreen()
{
	HideGamepadScreen();
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().MainScreenTitle $ " - " $ MiscButtonText);

	if (GeneralControlsScreen != None)
		HideChildWindow(GeneralControlsScreen);
	if (MovementControlsScreen != None)
		HideChildWindow(MovementControlsScreen);
	if (OtherControlsScreen != None)
		HideChildWindow(OtherControlsScreen);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	MovementButton.UpTexture = texture'NerfRes.ButtonOff';
	MiscButton.UpTexture = texture'NerfRes.ButtonOff';
	MiscButton.UpTexture = texture'NerfRes.ButtonOver';

	if (MiscControlsScreen == None)
		MiscControlsScreen = NerfPDAScreenControlsMisc(CreateWindow(class'NerfPDAScreenControlsMisc', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(MiscControlsScreen);
}

function Notify(UWindowDialogControl C, byte E)
{

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case GeneralButton:
			ShowGeneralScreen();
			break;

		case MovementButton:
			ShowMovementScreen();
			break;

		case OtherButton:
			ShowOtherScreen();
			break;
			
		case MiscButton:
			ShowMiscScreen();
			break;

		case GamepadButton:
			ShowGamepadScreen();
			break;
		}
		break;
	}
}

defaultproperties
{
      GeneralButtonText="General"
      GeneralButtonHelp="Adjust"
      MovementButtonText="Movement"
      MovementButtonHelp="Adjust"
      OtherButtonText="Other"
      OtherButtonHelp="Adjust"
}
