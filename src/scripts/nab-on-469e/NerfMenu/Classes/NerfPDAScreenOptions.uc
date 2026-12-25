class NerfPDAScreenOptions extends NerfWindow;

var int ButtonLeft[4], ButtonTop, ButtonWidth, ButtonHeight;
var int ScreenTop;

//
// Controls
//

// General Options button
var NerfButtonControl GeneralButton;
var localized string GeneralButtonText;
var localized string GeneralButtonHelp;

// Weapon Options button
var NerfButtonControl WeaponButton;
var localized string WeaponButtonText;
var localized string WeaponButtonHelp;

// Gameplay Options button
var NerfButtonControl AdvButton;
var localized string AdvButtonText;
var localized string AdvButtonHelp;

// Graphics Options button (NAB RePumped: light intensity, materials, anti-aliasing)
var NerfButtonControl GraphicsButton;
var localized string GraphicsButtonText;
var localized string GraphicsButtonHelp;
//
// Screens
//
var NerfPDAScreenWeapon WeaponScreen;
var NerfPDAScreenGeneral GeneralScreen;
var NerfPDAScreenGameplay GameplayScreen;
var NerfPDAScreenGraphics GraphicsScreen;

function Created() 
{
	local Color TextColor;

	Super.Created();

	TextColor.R = 255;
	TextColor.G = 255;
	TextColor.B = 255;

	//
	// Create components.
	//
	if (NerfRootWindow(Root).bPDALowRes)
	{
		// low-res version
		ButtonLeft[0]	= 20;
		ButtonLeft[1]	= 76;
		ButtonLeft[2]   = 132;
		ButtonLeft[3]   = 188;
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
		ButtonLeft[2]   = 132;
		ButtonLeft[3]   = 188;
		ButtonTop		= 1;
		ButtonWidth		= 54;
		ButtonHeight	= 24;
		ScreenTop		= 44;
	}

	GeneralButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[0], ButtonTop, ButtonWidth, ButtonHeight));
	GeneralButton.UpTexture   = texture'NerfRes.ButtonOff';
	GeneralButton.OverTexture = texture'NerfRes.ButtonOver';
	GeneralButton.DownTexture = texture'NerfRes.ButtonDown';
	GeneralButton.bIgnoreLDoubleclick = True;
	GeneralButton.SetText(GeneralButtonText);
	GeneralButton.SetHelpText(GeneralButtonHelp);
	GeneralButton.SetFont(F_Normal);
	GeneralButton.SetTextColor(TextColor);
	GeneralButton.bStretched = False;

	WeaponButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[1], ButtonTop, ButtonWidth, ButtonHeight));
	WeaponButton.UpTexture   = texture'NerfRes.ButtonOff';
	WeaponButton.OverTexture = texture'NerfRes.ButtonOver';
	WeaponButton.DownTexture = texture'NerfRes.ButtonDown';
	WeaponButton.bIgnoreLDoubleclick = True;
	WeaponButton.SetText(WeaponButtonText);
	WeaponButton.SetHelpText(WeaponButtonHelp);
	WeaponButton.SetFont(F_Normal);
	WeaponButton.SetTextColor(TextColor);
	WeaponButton.bStretched = False;
	
	AdvButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[2], ButtonTop, ButtonWidth, ButtonHeight));
	AdvButton.UpTexture   = texture'NerfRes.ButtonOff';
	AdvButton.OverTexture = texture'NerfRes.ButtonOver';
	AdvButton.DownTexture = texture'NerfRes.ButtonDown';
	AdvButton.bIgnoreLDoubleclick = True;
	AdvButton.SetText(AdvButtonText);
	AdvButton.SetHelpText(AdvButtonHelp);
	AdvButton.SetFont(F_Normal);
	AdvButton.SetTextColor(TextColor);
	AdvButton.bStretched = False;

	GraphicsButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ButtonLeft[3], ButtonTop, ButtonWidth, ButtonHeight));
	GraphicsButton.UpTexture   = texture'NerfRes.ButtonOff';
	GraphicsButton.OverTexture = texture'NerfRes.ButtonOver';
	GraphicsButton.DownTexture = texture'NerfRes.ButtonDown';
	GraphicsButton.bIgnoreLDoubleclick = True;
	GraphicsButton.SetText(GraphicsButtonText);
	GraphicsButton.SetHelpText(GraphicsButtonHelp);
	GraphicsButton.SetFont(F_Normal);
	GraphicsButton.SetTextColor(TextColor);
	GraphicsButton.bStretched = False;

	// General Options screen
	GeneralScreen = NerfPDAScreenGeneral(CreateWindow(class'NerfPDAScreenGeneral', 1, ScreenTop, WinWidth, WinHeight - 44, self));
}

function ShowGeneralScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().OptionsButtonText $ " - " $ GeneralButtonText);

	GeneralButton.UpTexture = texture'NerfRes.ButtonOver';
	WeaponButton.UpTexture = texture'NerfRes.ButtonOff';
	AdvButton.UpTexture = texture'NerfRes.ButtonOff';

	if (WeaponScreen != None)
		HideChildWindow(WeaponScreen);
	if (GameplayScreen != None)
		HideChildWindow(GameplayScreen);

	GraphicsButton.UpTexture = texture'NerfRes.ButtonOff';
	if (GraphicsScreen != None)
		HideChildWindow(GraphicsScreen);
	ShowChildWindow(GeneralScreen);
}

function ShowWeaponScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().OptionsButtonText $ " - " $ WeaponButtonText);

	WeaponButton.UpTexture = texture'NerfRes.ButtonOver';
	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	AdvButton.UpTexture = texture'NerfRes.ButtonOff';
	
	HideChildWindow(GeneralScreen);
	if (GameplayScreen != None)
		HideChildWindow(GameplayScreen);

	if (WeaponScreen == None)
		WeaponScreen = NerfPDAScreenWeapon(CreateWindow(class'NerfPDAScreenWeapon', 1, ScreenTop, WinWidth, WinHeight - 44, self));

	GraphicsButton.UpTexture = texture'NerfRes.ButtonOff';
	if (GraphicsScreen != None)
		HideChildWindow(GraphicsScreen);
	ShowChildWindow(WeaponScreen);
}

function ShowGameplayScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().OptionsButtonText $ " - " $ AdvButtonText);

	AdvButton.UpTexture = texture'NerfRes.ButtonOver';
	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	WeaponButton.UpTexture = texture'NerfRes.ButtonOff';
	
	HideChildWindow(GeneralScreen);
	if (WeaponScreen != None)
		HideChildWindow(WeaponScreen);

	if (GameplayScreen == None)
		GameplayScreen = NerfPDAScreenGameplay(CreateWindow(class'NerfPDAScreenGameplay', 1, ScreenTop, WinWidth, WinHeight - 44, self));

	GraphicsButton.UpTexture = texture'NerfRes.ButtonOff';
	if (GraphicsScreen != None)
		HideChildWindow(GraphicsScreen);
	ShowChildWindow(GameplayScreen);
}
function ShowGraphicsScreen()
{
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(NerfRootWindow(Root).PDAMainWindow().OptionsButtonText $ " - " $ GraphicsButtonText);

	GraphicsButton.UpTexture = texture'NerfRes.ButtonOver';
	GeneralButton.UpTexture = texture'NerfRes.ButtonOff';
	WeaponButton.UpTexture = texture'NerfRes.ButtonOff';
	AdvButton.UpTexture = texture'NerfRes.ButtonOff';

	HideChildWindow(GeneralScreen);
	if (WeaponScreen != None)
		HideChildWindow(WeaponScreen);
	if (GameplayScreen != None)
		HideChildWindow(GameplayScreen);

	if (GraphicsScreen == None)
		GraphicsScreen = NerfPDAScreenGraphics(CreateWindow(class'NerfPDAScreenGraphics', 1, ScreenTop, WinWidth, WinHeight - 44, self));

	ShowChildWindow(GraphicsScreen);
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

		case WeaponButton:
			ShowWeaponScreen();
			break;
			
		case AdvButton:
			ShowGameplayScreen();
			break;

		case GraphicsButton:
			ShowGraphicsScreen();
			break;
		}
		break;
	}
}

defaultproperties
{
      GeneralButtonText="General"
      GeneralButtonHelp="Display"
      WeaponButtonText="Blasters"
      WeaponButtonHelp="Display"
      GraphicsButtonText="Graphics"
      GraphicsButtonHelp="Light intensity, surface materials, anti-aliasing, menu and HUD size"
}
