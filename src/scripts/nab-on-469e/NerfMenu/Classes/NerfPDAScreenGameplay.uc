//=============================================================================
// NerfPDAScreenGameplay.
//=============================================================================
class NerfPDAScreenGameplay expands NerfWindow;

// NAB RePumped: load the texture packages before the defaults below are parsed
#exec OBJ LOAD FILE=..\Textures\NewXHairs.utx PACKAGE=NewXHairs

var bool Initialized;
var bool Changed;

// Weapon based crosshairs
var bool bWCross;
var UWindowLabelControl WCLabel;
var localized string WCLabelText;

var NerfButtonControl WCOnButton;
var localized string WCOnButtonText;
var localized string WCOnButtonHelp;

var NerfButtonControl WCOffButton;
var localized string WCOffButtonText;
var localized string WCOffButtonHelp;

// Crosshair color
var NerfSliderControl ColorRSlider;
var localized string ColorRText;
var NerfSliderControl ColorGSlider;
var localized string ColorGText;
var NerfSliderControl ColorBSlider;
var localized string ColorBText;
var localized string ColorHelp;

var color CrossColor;

var int ControlHeight;

var Canvas C;

var int CurXHair;
var() texture XHIndex[32];

// Crosshair choose
var UWindowLabelControl XHLabel;
var localized string CrosshairText;
var NerfButtonControl XHLButton;
var localized string XHLButtonHelp;

var NerfButtonControl XHRButton;
var localized string XHRButtonHelp;

// Handedness
var NerfSelectorControl HandSelector;
var localized string HandText;
var localized string HandHelp;
var localized string Hands[4];

// FOV
var NerfSliderControl FOVSlider;
var localized string FOVSliderText;
var localized string FOVSliderHelp;

var string FOVString;

// Weapon Stay
var config bool WeaponStay;
var UWindowLabelControl WeaponStayLabel;
var localized string WeaponStayText;

var NerfButtonControl WeaponStayOnButton;
var localized string WeaponStayOnText;
var localized string WeaponStayOnHelp;

var NerfButtonControl WeaponStayOffButton;
var localized string WeaponStayOffText;
var localized string WeaponStayOffHelp;

// Classic, HardCore, Megaspeed, Turbo modes
var NerfSelectorControl ModeSelector;
var localized string ModeText;
var localized string ModeHelp;
var localized string Modes[4];

// Arachnophobia
var UWindowLabelControl ArachLabel;
var localized string ArachLabelText;

var NerfButtonControl ArachOnButton;
var localized string ArachOnButtonText;
var localized string ArachOnButtonHelp;

var NerfButtonControl ArachOffButton;
var localized string ArachOffButtonText;
var localized string ArachOffButtonHelp;

function Created()
{
	local int ControlWidth, ControlLeft;
	local int ControlTop;
	local int HandSel;
	local bool ModeSel1,ModeSel2;
	
	Initialized = False;

	Super.Created();

	if (NerfRootWindow(Root).bPDALowRes)
		ControlWidth = WinWidth - 20;
	else
		ControlWidth = WinWidth - 10;
		
	ControlLeft = 5;
	ControlTop = 0;
	ControlHeight = 15;

	//
	// Create components.
	//

	//
	// Weapon based crosshairs
	//

	// label
	WCLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	WCLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	WCLabel.SetText(WCLabelText);
	WCLabel.SetFont(F_Normal);

	// Weapon based crosshairs ON button
	WCOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	WCOnButton.bIgnoreLDoubleclick = True;
	WCOnButton.SetText(WCOnButtonText);
	WCOnButton.SetHelpText(WCOnButtonHelp);
	WCOnButton.SetFont(F_Normal);
	WCOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Weapon based crosshairs OFF button
	WCOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	WCOffButton.bIgnoreLDoubleclick = True;
	WCOffButton.SetText(WCOffButtonText);
	WCOffButton.SetHelpText(WCOffButtonHelp);
	WCOffButton.SetFont(F_Normal);
	WCOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetWeaponCrosshairs(NerfHUD(GetPlayerOwner().myHUD).bAllowCustomCrosshairs);
	ControlTop += ControlHeight+5;	
	
	// Crosshair sliders
	CrossColor = NerfHUD(GetPlayerOwner().myHUD).CrosshairColor;
	ColorRSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	ColorRSlider.bNoSlidingNotify = False;
	ColorRSlider.SetRange(0, 255, 1);
	ColorRSlider.SetValue(CrossColor.R);
	ColorRSlider.SetText(ColorRText $int(ColorRSlider.GetValue()));
	ColorRSlider.SetHelpText(ColorHelp);
	ColorRSlider.SetFont(F_Normal);
	ColorRSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
	
	ColorGSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	ColorGSlider.bNoSlidingNotify = False;
	ColorGSlider.SetRange(0, 255, 1);
	ColorGSlider.SetValue(CrossColor.G);
	ColorGSlider.SetText(ColorGText $int(ColorGSlider.GetValue()));
	ColorGSlider.SetHelpText(ColorHelp);
	ColorGSlider.SetFont(F_Normal);
	ColorGSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
	
	ColorBSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	ColorBSlider.bNoSlidingNotify = False;
	ColorBSlider.SetRange(0, 255, 1);
	ColorBSlider.SetValue(CrossColor.B);
	ColorBSlider.SetText(ColorBText $int(ColorBSlider.GetValue()));
	ColorBSlider.SetHelpText(ColorHelp);
	ColorBSlider.SetFont(F_Normal);
	ColorBSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
	
	// XHair stuff
	//CurXHair = GetPlayerOwner().myHUD.CrossHair;
	//DrawStretchedTexture(C, (WinWidth/2 + 37), 60, 24, 32,Texture'NerfWeapon2.FlatBlack');
	//C.Drawcolor = CrossColor;
	//DrawStretchedTexture(C, (WinWidth/2 + 37), 40, 32, 24,XHIndex[CurXHair]);

	XHLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 15, ControlWidth/2, 20));
	XHLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	XHLabel.SetText(CrosshairText);
	XHLabel.SetFont(F_Normal);
	
	// Crosshair left button
	XHLButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ((WinWidth /16) * 8) , ControlTop, 30, 32));
	XHLButton.bIgnoreLDoubleclick = True;
	XHLButton.SetHelpText(XHLButtonHelp);
	XHLButton.SetFont(F_Normal);
	XHLButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	XHLButton.UpTexture   = texture'NerfWeapon2.NewMenu.XHLeft';
	XHLButton.OverTexture = texture'NerfWeapon2.NewMenu.XHLeft';
	XHLButton.DownTexture = texture'NerfWeapon2.NewMenu.XHLeftD';
	// I'd like to make these translucent, or a better quality mask
	
	// Crosshair right button
	XHRButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', ((WinWidth /16) * 12), ControlTop, 30, 32));
	XHRButton.bIgnoreLDoubleclick = True;
	XHRButton.SetHelpText(XHRButtonHelp);
	XHRButton.SetFont(F_Normal);
	XHRButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	XHRButton.UpTexture   = texture'NerfWeapon2.NewMenu.XHRight';
	XHRButton.OverTexture = texture'NerfWeapon2.NewMenu.XHRight';
	XHRButton.DownTexture = texture'NerfWeapon2.NewMenu.XHRightD';
	ControlTop += ControlHeight*2 + 10;	
	
	// Handedness
	HandSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth-5, ControlHeight));
	HandSelector.SetText(HandText);
	HandSelector.SetHelpText(HandHelp);
	HandSelector.SetFont(F_Normal);
	HandSelector.SetEditable(False);
	HandSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight+5;
	
	// The display names are localized.
	HandSelector.AddItem(Hands[0], "Right");
	HandSelector.AddItem(Hands[1], "Left");
	HandSelector.AddItem(Hands[2], "Center");
	HandSelector.AddItem(Hands[3], "Hidden");
	HandSel = GetPlayerOwner().Handedness;
	if(HandSel == -1.0)
	HandSel = 0;
	else if(HandSel == 0.0)
	HandSel = 2;
	else if(HandSel == 1.0)
	HandSel = 1;
	else
	HandSel = 3;
	HandSelector.SetSelectedIndex(HandSel);
	

	
	//
	// FOV
	//
	FOVSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	FOVSlider.bNoSlidingNotify = False;
	FOVSlider.SetRange(60, 120, 5);
	FOVSlider.SetValue(GetPlayerOwner().DefaultFOV);
	FOVString = string(FOVSlider.GetValue());
	ReplaceText(FOVString,".000000","");
	FOVSlider.SetText(FOVSliderText $FOVString);
	FOVSlider.SetHelpText(FOVSliderHelp);
	FOVSlider.SetFont(F_Normal);
	FOVSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
	
	//
	// Weapons Stay
	//
	WeaponStayLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, ControlHeight));
	WeaponStayLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	WeaponStayLabel.SetText(WeaponStayText);
	WeaponStayLabel.SetFont(F_Normal);

	// Weapons Stay ON button
	WeaponStayOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, ControlHeight));
	WeaponStayOnButton.bIgnoreLDoubleclick = True;
	WeaponStayOnButton.SetText(WeaponStayOnText);
	WeaponStayOnButton.SetHelpText(WeaponStayOnHelp);
	WeaponStayOnButton.SetFont(F_Normal);
	WeaponStayOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Weapons Stay OFF button
	WeaponStayOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, ControlHeight));
	WeaponStayOffButton.bIgnoreLDoubleclick = True;
	WeaponStayOffButton.SetText(WeaponStayOffText);
	WeaponStayOffButton.SetHelpText(WeaponStayOffHelp);
	WeaponStayOffButton.SetFont(F_Normal);
	WeaponStayOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	WeaponStay = (bool(GetConfigString("NerfI.DeathMatchGame","bCoopWeaponMode","Nerf.ini")));
	if(WeaponStay == False)
	{
	ButtonDown(WeaponStayOffButton);
	ButtonUp(WeaponStayOnButton);
	}
	else
	{
	ButtonUp(WeaponStayOffButton);
	ButtonDown(WeaponStayOnButton);
	}
	
	ControlTop += ControlHeight + 5;
	
	// Modes
	ModeSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft + 3, ControlTop, ControlWidth-7, ControlHeight));
	ModeSelector.SetText(ModeText);
	ModeSelector.SetHelpText(ModeHelp);
	ModeSelector.SetFont(F_Normal);
	ModeSelector.SetEditable(False);
	ModeSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight+5;
	
	// The display names are localized.
	ModeSelector.AddItem(Modes[0], "Classic");
	ModeSelector.AddItem(Modes[1], "Megaspeed");
	ModeSelector.AddItem(Modes[2], "Hardcore");
	ModeSelector.AddItem(Modes[3], "Turbo");
	
	ModeSel1 = bool(GetConfigString("NerfI.DeathMatchGame","bMegaSpeed","Nerf.ini")); // Megaspeed
	ModeSel2 = bool(GetConfigString("NerfI.DeathMatchGame","bHardCoreMode","Nerf.ini"));  // Hardcore
	
	if((ModeSel1 == False) && (ModeSel2 == False))
		ModeSelector.SetSelectedIndex(0);
	if((ModeSel1 == True) && (ModeSel2 == False))
		ModeSelector.SetSelectedIndex(1);
	if((ModeSel1 == False) && (ModeSel2 == True))
		ModeSelector.SetSelectedIndex(2);
	if((ModeSel1 == True) && (ModeSel2 == True))
		ModeSelector.SetSelectedIndex(3);
	
	// label
	ArachLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	ArachLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ArachLabel.SetText(ArachLabelText);
	ArachLabel.SetFont(F_Normal);
	
	// Arachnophobia ON button
	ArachOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	ArachOnButton.bIgnoreLDoubleclick = True;
	ArachOnButton.SetText(ArachOnButtonText);
	ArachOnButton.SetHelpText(ArachOnButtonHelp);
	ArachOnButton.SetFont(F_Normal);
	ArachOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Arachnophobia OFF button
	ArachOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	ArachOffButton.bIgnoreLDoubleclick = True;
	ArachOffButton.SetText(ArachOffButtonText);
	ArachOffButton.SetHelpText(ArachOffButtonHelp);
	ArachOffButton.SetFont(F_Normal);
	ArachOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetArachnophobia(bool(GetConfigString("Engine.PlayerPawn", "bArachnophobic", "User.ini")));
	ControlTop += ControlHeight+5;	


	Initialized = True;
}

function Paint(Canvas C, float X, float Y) 
{
	CurXHair = GetPlayerOwner().myHUD.CrossHair;	
	DrawStretchedTexture(C, (WinWidth/2 + 37), 66, 32, 32,Texture'NerfWeapon2.FlatBlack');
	C.Drawcolor = CrossColor;
	DrawStretchedTexture(C, (WinWidth/2 + 37), 66, 32, 32,XHIndex[CurXHair]);
}
function Notify(UWindowDialogControl C, byte E)
{
	local string HandL,ModeL;
	
	if (!Initialized)
		return;

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
			case WCOnButton:
			SetWeaponCrosshairs(True);
			break;
			
			case WCOffButton:
			SetWeaponCrosshairs(False);
			break;
			
			case XHLButton:
			ChangeX(-1);
			break;
			
			case XHRButton:
			ChangeX(1);
			break;
			
			case WeaponStayOnButton:
			SetWeaponStay(True);
			break;

			case WeaponStayOffButton:
			SetWeaponStay(False);
			break;
			
			case ArachOnButton:
			SetArachnophobia(true);
			break;
			
			case ArachOffButton:
			SetArachnophobia(false);
			break;

		}
		break;
	case DE_Change:
		switch (C)
		{
			case ColorRSlider:
			CrossColor.R = ColorRSlider.GetValue();
			NerfHUD(GetPlayerOwner().myHUD).CrossHairColor.R = CrossColor.R;
			ColorRSlider.SetText(ColorRText $int(ColorRSlider.GetValue()));
			Changed = True;
			break;
			
			case ColorGSlider:
			CrossColor.G = ColorGSlider.GetValue();
			NerfHUD(GetPlayerOwner().myHUD).CrossHairColor.G = CrossColor.G;
			ColorGSlider.SetText(ColorGText $int(ColorGSlider.GetValue()));
			Changed = True;
			break;
			
			case ColorBSlider:
			CrossColor.B = ColorBSlider.GetValue();
			NerfHUD(GetPlayerOwner().myHUD).CrossHairColor.B = CrossColor.B;
			ColorBSlider.SetText(ColorBText $int(ColorBSlider.GetValue()));
			Changed = True;
			break;
			
			case HandSelector:
			HandL = HandSelector.GetValue2();
			ParseHand(HandL);
			break;
						
			case FOVSlider:
			GetPlayerOwner().DefaultFOV = FOVSlider.Value;
			GetPlayerOwner().DesiredFOV = FOVSlider.Value;
			FOVString = string(FOVSlider.GetValue());
			ReplaceText(FOVString,".000000","");
			FOVSlider.SetText(FOVSliderText $FOVString);			
			Changed = True;
			break;
			
			case ModeSelector:
			ModeL = ModeSelector.GetValue2();
			
			
			if(ModeL == "Classic")
			{
				SetConfigString("NerfI.DeathMatchGame","bMegaSpeed","False","Nerf.ini");
				SetConfigString("NerfI.DeathMatchGame","bHardCoreMode","False","Nerf.ini");
			}
			else if(ModeL == "Megaspeed")
			{
				SetConfigString("NerfI.DeathMatchGame","bMegaSpeed","True","Nerf.ini");
				SetConfigString("NerfI.DeathMatchGame","bHardCoreMode","False","Nerf.ini");
			}
			else if(ModeL == "Hardcore")
			{
				SetConfigString("NerfI.DeathMatchGame","bMegaSpeed","False","Nerf.ini");
				SetConfigString("NerfI.DeathMatchGame","bHardCoreMode","True","Nerf.ini");
			}
			else if(ModeL == "Turbo")
			{
				SetConfigString("NerfI.DeathMatchGame","bMegaSpeed","True","Nerf.ini");
				SetConfigString("NerfI.DeathMatchGame","bHardCoreMode","True","Nerf.ini");
			}
			else if(ModeL == "")
			{
				SetConfigString("NerfI.DeathMatchGame","bMegaSpeed","False","Nerf.ini");
				SetConfigString("NerfI.DeathMatchGame","bHardCoreMode","False","Nerf.ini");
			}
			Changed = True;
			break;

		}

	if (Initialized && Changed)
	{
		SaveConfig();
		GetPlayerOwner().SaveConfig();
		GetPlayerOwner().myHUD.SaveConfig();
		NerfHUD(GetPlayerOwner().myHUD).SaveConfig();
		GetPlayerOwner().Level.SaveConfig();
		GetPlayerOwner().Level.Game.SaveConfig();
		DeathMatchGame(GetPlayerOwner().Level.Game).SaveConfig();
	}
	break;
	}
}
function SetWeaponStay(bool yn)
{
	if (Initialized && yn == WeaponStay)
		return;

	if (yn)
	{
		ButtonDown(WeaponStayOnButton);
		ButtonUp(WeaponStayOffButton);
	}
	else
	{
		ButtonDown(WeaponStayOffButton);
		ButtonUp(WeaponStayOnButton);
	}

	WeaponStay = yn;
	SetConfigString("NerfI.DeathMatchGame","bCoopWeaponMode",WeaponStay,"Nerf.ini");
	if (Initialized)
		Changed = True;
		SaveConfig();
		GetPlayerOwner().SaveConfig();
		GetPlayerOwner().myHUD.SaveConfig();
		NerfHUD(GetPlayerOwner().myHUD).SaveConfig();
		GetPlayerOwner().Level.SaveConfig();
		GetPlayerOwner().Level.Game.SaveConfig();
		DeathMatchGame(GetPlayerOwner().Level.Game).SaveConfig();
}

function SetArachnophobia(bool bOn)
{
	if(bOn)
	{
		ButtonDown(ArachOnButton);
		ButtonUp(ArachOffButton);
	}
	else
	{
		ButtonDown(ArachOffButton);
		ButtonUp(ArachOnButton);
	}
	
	SetConfigString("Engine.PlayerPawn","bArachnophobic",bOn,"User.ini");
}

function ParseHand(string Hand)
{
	if(Hand == "Right")
		GetPlayerOwner().ConsoleCommand("sethand right");
	else if(Hand == "Left")
		GetPlayerOwner().ConsoleCommand("sethand left");
	else if(Hand == "Center")
		GetPlayerOwner().ConsoleCommand("sethand center");
	else
		GetPlayerOwner().ConsoleCommand("sethand hidden");
		
	GetPlayerOwner().SaveConfig();
	SaveConfig();
}
function ChangeX(int Value)
{
	if(GetPlayerOwner().myHUD.CrossHair + Value < 0)
	GetPlayerOwner().myHUD.CrossHair = 19;
	
	else if(GetPlayerOwner().myHUD.CrossHair + Value > 19)
	GetPlayerOwner().myHUD.CrossHair = 0;
	
	else
	GetPlayerOwner().myHUD.CrossHair += Value;
	
	GetPlayerOwner().myHUD.SaveConfig();
}
function SetWeaponCrosshairs(bool yn)
{
	if (Initialized && yn == bWCross)
		return;

	if (yn)
	{
		ButtonDown(WCOnButton);
		ButtonUp(WCOffButton);
	}
	else
	{
		ButtonDown(WCOffButton);
		ButtonUp(WCOnButton);
	}

	bWCross = yn;
	if (Initialized)
	{
		NerfHUD(GetPlayerOwner().myHUD).bAllowCustomCrosshairs = bWCross;
		Changed = True;
	}
}

defaultproperties
{
      XHIndex(1)=Texture'NewXHairs.NewXHair00'
      XHIndex(2)=Texture'NewXHairs.NewXHair01'
      XHIndex(3)=Texture'NewXHairs.NewXHair02'
      XHIndex(4)=Texture'NewXHairs.NewXHair03'
      XHIndex(5)=Texture'NewXHairs.NewXHair04'
      XHIndex(6)=Texture'NewXHairs.NewXHair05'
      XHIndex(7)=Texture'NewXHairs.NewXHair06'
      XHIndex(8)=Texture'NewXHairs.NewXHair07'
      XHIndex(9)=Texture'NewXHairs.NewXHair14'
      XHIndex(10)=Texture'NewXHairs.NewXHair15'
      XHIndex(11)=Texture'NewXHairs.NewXHair16'
      XHIndex(12)=Texture'NewXHairs.NewXHair19'
      XHIndex(13)=Texture'NewXHairs.NewXHair21'
      XHIndex(14)=Texture'NewXHairs.NewXHair22'
      XHIndex(15)=Texture'NewXHairs.NewXHair23'
      XHIndex(16)=Texture'NewXHairs.NewXHair24'
      XHIndex(17)=Texture'NewXHairs.NewXHair25'
      XHIndex(18)=Texture'NewXHairs.NewXHair26'
      XHIndex(19)=Texture'NewXHairs.NewXHair28'
}
