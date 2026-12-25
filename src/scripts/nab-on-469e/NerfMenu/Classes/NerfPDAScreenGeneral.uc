class NerfPDAScreenGeneral extends NerfWindow;

var bool Initialized;
var bool Changed;
var bool DontToggle;
var bool DontAsk;

//
// Components
//

// Video Driver
var UWindowLabelControl VideoLabel;
var localized string VideoLabelText;


var NerfMessageBox ConfirmSettings;
var localized string ConfirmSettingsTitle;
var localized string ConfirmSettingsText;
var localized string ConfirmSettingsCancelTitle;
var localized string ConfirmSettingsCancelText;
var localized string ConfirmDriverTitle;
var localized string ConfirmDriverText;
var NerfMessageBox ConfirmDriver;


var string OldSettings;

var NerfButtonControl VideoButton;
var UWindowLabelControl DriverDesc;
var localized string VideoButtonHelp;

// NAB RePumped: the renderer and colour depth, chosen in place. The platform's renderers come from the system ini, section
// [NabRePumped.Video] (Platform, Devices and DeviceNames as comma-separated lists; written by scripts/setup-runtime.sh on the desktop
// and by the Android app). Changing the renderer saves it and restarts the game (Relaunch=True; the launcher starts it again).
var NerfSelectorControl RendererSelector;
var localized string RendererText;
var localized string RendererHelp;
var NerfMessageBox ConfirmRenderer;
var localized string ConfirmRendererTitle;
var localized string ConfirmRendererText;
var string CurrentRenderer;
var bool bAndroid;
var NerfSelectorControl DepthSelector;
var localized string DepthText;
var localized string DepthHelp;

// Brightness
var NerfSliderControl BrightnessSlider;
var localized string BrightnessText;
var localized string BrightnessHelp;





// Fullscreen Mode
var bool FullScreenMode;
var UWindowLabelControl FSLabel;
var localized string FSLabelText;

var NerfButtonControl FSOnButton;
var localized string FSOnButtonText;
var localized string FSOnButtonHelp;

var NerfButtonControl FSOffButton;
var localized string FSOffButtonText;
var localized string FSOffButtonHelp;

// Resolution
var NerfSelectorControl ResolutionSelector;
var localized string ResolutionText;
var localized string ResolutionHelp;
var bool bResReady;

// Texture Detail
var NerfSelectorControl TextureDetailSelector;
var localized string TextureDetailText;
var localized string TextureDetailHelp;
var localized string Details[3];

// Music Volume
var NerfSliderControl MusicVolumeSlider;
var localized string MusicVolumeText;
var localized string MusicVolumeHelp;

// Sound Volume
var NerfSliderControl SoundVolumeSlider;
var localized string SoundVolumeText;
var localized string SoundVolumeHelp;

// Sound Quality
var bool HighSoundQuality;
var UWindowLabelControl SoundQualityLabel;
var localized string SoundQualityLabelText;

var NerfButtonControl SoundQualityHighButton;
var localized string SoundQualityHighButtonText;
var localized string SoundQualityHighButtonHelp;

var NerfButtonControl SoundQualityLowButton;
var localized string SoundQualityLowButtonText;
var localized string SoundQualityLowButtonHelp;

// Message Beep
var UWindowLabelControl MessageBeepLabel;
var localized string MessageBeepText;

var NerfButtonControl MessageBeepOnButton;
var localized string MessageBeepOnText;
var localized string MessageBeepOnHelp;

var NerfButtonControl MessageBeepOffButton;
var localized string MessageBeepOffText;
var localized string MessageBeepOffHelp;

// Advanced Button
var UWindowLabelControl AdvancedLabel;
var localized string AdvancedLabelText;

var NerfButtonControl AdvancedButton;
var localized string AdvancedButtonText;
var localized string AdvancedButtonHelp;

// Skin Detail
var NerfSelectorControl SkinDetailSelector;
var localized string SkinDetailText;
var localized string SkinDetailHelp;

// Mouse Speed
var NerfSliderControl MouseSlider;
var localized string MouseText;
var localized string MouseHelp;

var int ControlHeight;


function Created()
{
	local int ControlWidth, ControlLeft;
	local int ControlTop;

	local float Brightness;
	local int SoundVolume;
	local int MusicVolume;

	Initialized = False;
	DontToggle = False;

	Super.Created();

	if (NerfRootWindow(Root).bPDALowRes)
		ControlWidth = WinWidth - 20;
	else
		ControlWidth = WinWidth - 10;

	ControlLeft = 5;
	ControlTop = 0;
	
	OldSettings = GetPlayerOwner().ConsoleCommand("GetCurrentRes");

	//
	// Create components.
	//

	//
	// Video
	//
	bAndroid = GetConfigString("NabRePumped.Video", "Platform", "System") ~= "Android";

	// Renderer (NAB RePumped: replaces the original's driver button, which relaunched into the Windows video wizard)
	RendererSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, ControlHeight));
	RendererSelector.SetText(RendererText);
	RendererSelector.SetHelpText(RendererHelp);
	RendererSelector.SetFont(F_Normal);
	RendererSelector.SetEditable(False);
	RendererSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	RendererSelector.EditBox.WinWidth /= 2;
	SetVideoDriver();
	ControlTop += ControlHeight+4;

	// Brightness
	BrightnessSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	BrightnessSlider.bNoSlidingNotify = True;
	BrightnessSlider.SetRange(0, 7, 0.25);
	Brightness = (float(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager Brightness")) * 10);
	BrightnessSlider.SetValue(Brightness);
	BrightnessSlider.SetText(BrightnessText);
	BrightnessSlider.SetHelpText(BrightnessHelp);
	BrightnessSlider.SetFont(F_Normal);
	BrightnessSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight+2;
		
	//
	// Fullscreen mode
	//

	// label
	FSLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	FSLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	FSLabel.SetText(FSLabelText);
	FSLabel.SetFont(F_Normal);

	// Fullscreen mode ON button
	FSOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	FSOnButton.bIgnoreLDoubleclick = True;
	FSOnButton.SetText(FSOnButtonText);
	FSOnButton.SetHelpText(FSOnButtonHelp);
	FSOnButton.SetFont(F_Normal);
	FSOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Fullscreen mode OFF button
	FSOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	FSOffButton.bIgnoreLDoubleclick = True;
	FSOffButton.SetText(FSOffButtonText);
	FSOffButton.SetHelpText(FSOffButtonHelp);
	FSOffButton.SetFont(F_Normal);
	FSOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetFullScreenMode(bool(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager StartupFullscreen")));
	if (bAndroid)
	{
		// The app always shows the game full-screen; this row offers the colour depth instead (the software renderer draws 32-bit,
		// 16-bit 5-6-5 or 15-bit 5-5-5 pixels, as the original did in 16-bit display modes).
		FSLabel.HideWindow(); FSOnButton.HideWindow(); FSOffButton.HideWindow();
		DepthSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, ControlHeight));
		DepthSelector.SetText(DepthText);
		DepthSelector.SetHelpText(DepthHelp);
		DepthSelector.SetFont(F_Normal);
		DepthSelector.SetEditable(False);
		DepthSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
		DepthSelector.EditBox.WinWidth /= 2;
		SetDepths();
	}
	ControlTop += ControlHeight+5;

	// Resolution
	ResolutionSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, ControlHeight));
	ResolutionSelector.SetText(ResolutionText);
	ResolutionSelector.SetHelpText(ResolutionHelp);
	ResolutionSelector.SetFont(F_Normal);
	ResolutionSelector.SetEditable(False);
	ResolutionSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ResolutionSelector.EditBox.WinWidth /= 2;
	SetAvailableResolutions();
	bResReady = True;
	ControlTop += ControlHeight+6;

	// Texture Detail
	TextureDetailSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, ControlHeight));
	TextureDetailSelector.SetText(TextureDetailText);
	TextureDetailSelector.SetHelpText(TextureDetailHelp);
	TextureDetailSelector.SetFont(F_Normal);
	TextureDetailSelector.SetEditable(False);
	TextureDetailSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight+5;

	// The display names are localized.  These strings match the enums in UnCamMgr.cpp.
	TextureDetailSelector.AddItem(Details[0], "High");
	TextureDetailSelector.AddItem(Details[1], "Medium");
	TextureDetailSelector.AddItem(Details[2], "Low");
	TextureDetailSelector.SetSelectedIndex(Max(0, TextureDetailSelector.FindItemIndex2(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager TextureDetail"))));

	// Music Volume
	MusicVolumeSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	MusicVolumeSlider.bNoSlidingNotify = False;
	MusicVolumeSlider.SetRange(0, 255, 1);
	MusicVolume = int(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.AudioDevice MusicVolume"));
	MusicVolumeSlider.SetValue(MusicVolume);
	MusicVolumeSlider.SetText(MusicVolumeText);
	MusicVolumeSlider.SetHelpText(MusicVolumeHelp);
	MusicVolumeSlider.SetFont(F_Normal);
	MusicVolumeSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
		
	// Sound Volume
	SoundVolumeSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	SoundVolumeSlider.bNoSlidingNotify = False;
	SoundVolumeSlider.SetRange(0, 255, 1);
	SoundVolume = int(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.AudioDevice SoundVolume"));
	SoundVolumeSlider.SetValue(SoundVolume);
	SoundVolumeSlider.SetText(SoundVolumeText);
	SoundVolumeSlider.SetHelpText(SoundVolumeHelp);
	SoundVolumeSlider.SetFont(F_Normal);
	SoundVolumeSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;

	//
	// Sound Quality
	//

	// label
	SoundQualityLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	SoundQualityLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SoundQualityLabel.SetText(SoundQualityLabelText);
	SoundQualityLabel.SetFont(F_Normal);

	// Sound Quality HIGH Button
	SoundQualityHighButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	SoundQualityHighButton.UpTexture   = texture'NerfRes.ButtonOn';
	SoundQualityHighButton.OverTexture = texture'NerfRes.ButtonOn';
	SoundQualityHighButton.DownTexture = texture'NerfRes.ButtonDown';
	SoundQualityHighButton.bIgnoreLDoubleclick = True;
	SoundQualityHighButton.SetText(SoundQualityHighButtonText);
	SoundQualityHighButton.SetHelpText(SoundQualityHighButtonHelp);
	SoundQualityHighButton.SetFont(F_Normal);
	SoundQualityHighButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Sound Quality LOW Button
	SoundQualityLowButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	SoundQualityLowButton.UpTexture   = texture'NerfRes.ButtonOff';
	SoundQualityLowButton.OverTexture = texture'NerfRes.ButtonOver';
	SoundQualityLowButton.DownTexture = texture'NerfRes.ButtonDown';
	SoundQualityLowButton.bIgnoreLDoubleclick = True;
	SoundQualityLowButton.SetText(SoundQualityLowButtonText);
	SoundQualityLowButton.SetHelpText(SoundQualityLowButtonHelp);
	SoundQualityLowButton.SetFont(F_Normal);
	SoundQualityLowButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	SetHighSoundQuality(!bool(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.AudioDevice LowSoundQuality")));
	ControlTop += ControlHeight+5;
		
	// Skin Detail
	SkinDetailSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	SkinDetailSelector.SetText(SkinDetailText);
	SkinDetailSelector.SetHelpText(SkinDetailHelp);
	SkinDetailSelector.SetFont(F_Normal);
	SkinDetailSelector.SetEditable(False);
	SkinDetailSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SkinDetailSelector.SetEditable(False);
	SkinDetailSelector.AddItem(Details[0], "High");
	SkinDetailSelector.AddItem(Details[1], "Medium");
	SkinDetailSelector.AddItem(Details[2], "Low");
	SkinDetailSelector.SetSelectedIndex(Max(0, SkinDetailSelector.FindItemIndex2(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager SkinDetail"))));
	ControlTop += ControlHeight+2;

	// Mouse sensitivity slider
	MouseSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	MouseSlider.bNoSlidingNotify = True;
	MouseSlider.SetRange(40, 150, 5);
	MouseSlider.SetValue(Root.Console.MouseScale * 100);
	MouseSlider.SetText(MouseText);
	MouseSlider.SetHelpText(MouseHelp);
	MouseSlider.SetFont(F_Normal);
	MouseSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;
	
	//
	// Message Beep
	//
	MessageBeepLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	MessageBeepLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MessageBeepLabel.SetText(MessageBeepText);
	MessageBeepLabel.SetFont(F_Normal);
	
	// Message Beep ON button
	MessageBeepOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 20));
	MessageBeepOnButton.bIgnoreLDoubleclick = True;
	MessageBeepOnButton.SetText(MessageBeepOnText);
	MessageBeepOnButton.SetHelpText(MessageBeepOnHelp);
	MessageBeepOnButton.SetFont(F_Normal);
	MessageBeepOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MessageBeepOnButton.UpTexture   = texture'NerfRes.ButtonOff';
	MessageBeepOnButton.OverTexture = texture'NerfRes.ButtonOver';
	MessageBeepOnButton.DownTexture = texture'NerfRes.ButtonDown';
	
	// Message Beep OFF button
	MessageBeepOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 20));
	MessageBeepOffButton.bIgnoreLDoubleclick = True;
	MessageBeepOffButton.SetText(MessageBeepOffText);
	MessageBeepOffButton.SetHelpText(MessageBeepOffHelp);
	MessageBeepOffButton.SetFont(F_Normal);
	MessageBeepOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MessageBeepOffButton.UpTexture   = texture'NerfRes.ButtonOff';
	MessageBeepOffButton.OverTexture = texture'NerfRes.ButtonOver';
	MessageBeepOffButton.DownTexture = texture'NerfRes.ButtonDown';

	if(GetPlayerOwner().bMessageBeep == False)
	{
		ButtonDown(MessageBeepOffButton);
		ButtonUp(MessageBeepOnButton);
	}
	else if(GetPlayerOwner().bMessageBeep == True)
	{
		ButtonUp(MessageBeepOffButton);
		ButtonDown(MessageBeepOnButton);
	}

	ControlTop += 25;

	
	//
	// Advanced Options
	//

	// label
	AdvancedLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	AdvancedLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	AdvancedLabel.SetText(AdvancedLabelText);
	AdvancedLabel.SetFont(F_Normal);

	// Advanced options button
	AdvancedButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 115, ControlTop, 71, ControlHeight));
	AdvancedButton.UpTexture   = texture'NerfRes.ButtonOff';
	AdvancedButton.OverTexture = texture'NerfRes.ButtonOver';
	AdvancedButton.DownTexture = texture'NerfRes.ButtonDown';
	AdvancedButton.bIgnoreLDoubleclick = True;
	AdvancedButton.SetText(AdvancedButtonText);
	AdvancedButton.SetHelpText(AdvancedButtonHelp);
	AdvancedButton.SetFont(F_Normal);
	AdvancedButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight;

	Initialized = True;
	
	
	SetFullScreenButtons(bool(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager StartupFullscreen")));
}

function Notify(UWindowDialogControl C, byte E)
{
	if (!Initialized)
		return;

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{

		case FSOnButton:
			SetFullScreenMode(True);
			break;

		case FSOffButton:
			SetFullScreenMode(False);
			break;

		case SoundQualityHighButton:
			SetHighSoundQuality(True);
			break;

		case SoundQualityLowButton:
			SetHighSoundQuality(False);
			break;
		
		case MessageBeepOnButton:
			ButtonDown(MessageBeepOnButton);
			ButtonUp(MessageBeepOffButton);
			SetConfigString("Engine.Playerpawn","bMessageBeep","True","User.ini");
			GetPlayerOwner().bMessageBeep = True;
			Changed = True;
			SaveConfigs();
			break;
		
		case MessageBeepOffButton:
			ButtonDown(MessageBeepOffButton);
			ButtonUp(MessageBeepOnButton);
			SetConfigString("Engine.Playerpawn","bMessageBeep","False","User.ini");
			GetPlayerOwner().bMessageBeep = False;
			Changed = True;
			SaveConfigs();
			break;

		case AdvancedButton:
			GetPlayerOwner().ConsoleCommand("PREFERENCES");
			break;
		}
		break;
	case DE_Change:
		switch (C)
		{
		case BrightnessSlider:
			GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.ViewportManager Brightness "$(BrightnessSlider.Value / 10));
			//GetPlayerOwner().ConsoleCommand("FLUSH");
			break;



		case ResolutionSelector:
			if (bResReady)
				ResolutionSettingChanged();
			break;

		case RendererSelector:
			RendererChanged();
			break;

		case DepthSelector:
			DepthChanged();
			break;

		case TextureDetailSelector:
			GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.ViewportManager TextureDetail " $ TextureDetailSelector.GetValue2());
			break;

		case MusicVolumeSlider:
			GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.AudioDevice MusicVolume " $ MusicVolumeSlider.Value);
			break;

		case SoundVolumeSlider:
			GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.AudioDevice SoundVolume " $ SoundVolumeSlider.Value);
			break;

		case SkinDetailSelector:
			GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.ViewportManager SkinDetail " $ SkinDetailSelector.GetValue2());
			break;

		case MouseSlider:
			MouseChanged();
			break;
		}
		break;
	}
}

// The renderer list ([NabRePumped.Video] Devices / DeviceNames) with the current one selected; without a list, just the current one.
function SetVideoDriver()
{
	local string Devices, Names, D, N;
	local int i, j, Sel;
	local bool WasInit;

	WasInit = Initialized;
	Initialized = False;
	CurrentRenderer = GetConfigString("Engine.Engine", "GameRenderDevice", "System");
	Devices = GetConfigString("NabRePumped.Video", "Devices", "System");
	Names = GetConfigString("NabRePumped.Video", "DeviceNames", "System");
	RendererSelector.Clear();
	Sel = -1;
	while (Devices != "")
	{
		i = InStr(Devices, ",");
		if (i == -1) { D = Devices; Devices = ""; } else { D = Left(Devices, i); Devices = Mid(Devices, i + 1); }
		j = InStr(Names, ",");
		if (j == -1) { N = Names; Names = ""; } else { N = Left(Names, j); Names = Mid(Names, j + 1); }
		if (N == "") N = D;
		RendererSelector.AddItem(N, D);
		if (D ~= CurrentRenderer) Sel = RendererSelector.FindItemIndex2(D, True);
	}
	if (Sel == -1)
	{
		RendererSelector.AddItem(CurrentRenderer, CurrentRenderer);
		Sel = RendererSelector.FindItemIndex2(CurrentRenderer, True);
	}
	RendererSelector.SetSelectedIndex(Sel);
	Initialized = WasInit;
}

// The colour depths the current renderer can draw (Android).
function SetDepths()
{
	local string Bits;
	local bool WasInit;

	WasInit = Initialized;
	Initialized = False;
	DepthSelector.Clear();
	DepthSelector.AddItem("32 bit", "32");
	if (CurrentRenderer ~= "SoftDrv.SoftwareRenderDevice")
	{
		DepthSelector.AddItem("16 bit", "16");
		DepthSelector.AddItem("15 bit", "15");
		Bits = GetConfigString("SoftDrv.SoftwareRenderDevice", "ColorBits", "System");
	}
	DepthSelector.SetSelectedIndex(Max(0, DepthSelector.FindItemIndex2(Bits)));
	Initialized = WasInit;
}

function RendererChanged()
{
	if (!Initialized || RendererSelector.GetValue2() ~= CurrentRenderer)
		return;
	ConfirmRenderer = NerfMessageBox(ConfirmRendererTitle, ConfirmRendererText, MB_YesNo, MR_No, MR_None);
}

// Saved for the next start and applied now: the software renderer reallocates its frame buffer at the next frame.
function DepthChanged()
{
	local string Bits;

	if (!Initialized || !(CurrentRenderer ~= "SoftDrv.SoftwareRenderDevice"))
		return;
	Bits = DepthSelector.GetValue2();
	SetConfigString("SoftDrv.SoftwareRenderDevice", "ColorBits", Bits, "System");
	GetPlayerOwner().ConsoleCommand("set SoftDrv.SoftwareRenderDevice ColorBits " $ Bits);
}

//
// Message handlers
//

function SetAvailableResolutions()
{
	local int ResNum, P;
	local string CurrentRes;
	local string AvailableRes;
	local string ParseString, ThisRes;

	AvailableRes = GetPlayerOwner().ConsoleCommand("GetRes");
	CurrentRes = GetPlayerOwner().ConsoleCommand("GetCurrentRes");	
	ResNum = 0;
	ParseString = AvailableRes;
	P = InStr(ParseString, " ");
	while (P != -1) 
	{
		ThisRes = Left(ParseString, P);

		ResolutionSelector.AddItem(ThisRes);
		if (ThisRes ~= CurrentRes)
			ResolutionSelector.SetSelectedIndex(ResNum);
		ResNum++;
		
		ParseString = Right(ParseString, Len(ParseString) - P - 1);
		P = InStr(ParseString, " ");
	}
	ResolutionSelector.AddItem(ParseString);
	if (ParseString ~= CurrentRes)
		ResolutionSelector.SetSelectedIndex(ResNum);
}

function LoadAvailableSettings()
{
	local float Brightness;
	local int P;
	local string CurrentDepth;
	local string ParseString, ThisRes;

	// Load available video drivers and current video driver here.
	Initialized = False;

	ResolutionSelector.Clear();
	ParseString = GetPlayerOwner().ConsoleCommand("GetRes");
	P = InStr(ParseString, " ");
	while (P != -1) 
	{
		ThisRes = Left(ParseString, P);
		
		ResolutionSelector.AddItem(ThisRes);
		ParseString = Mid(ParseString, P+1);
		P = InStr(ParseString, " ");
	}
	ResolutionSelector.AddItem(ParseString);
	ResolutionSelector.SetValue(GetPlayerOwner().ConsoleCommand("GetCurrentRes"));

/*
	ColorDepthCombo.Clear();
	ParseString = GetPlayerOwner().ConsoleCommand("GetColorDepths");
	P = InStr(ParseString, " ");
	while (P != -1) 
	{
		ColorDepthCombo.AddItem(Left(ParseString, P)@BitsText, Left(ParseString, P));
		ParseString = Mid(ParseString, P+1);
		P = InStr(ParseString, " ");
	}
	ColorDepthCombo.AddItem(ParseString@BitsText, ParseString);
	CurrentDepth = GetPlayerOwner().ConsoleCommand("GetCurrentColorDepth");
	ColorDepthCombo.SetValue(CurrentDepth@BitsText, CurrentDepth);
*/
	Initialized = True;
}



function SettingsChanged()
{
	local string NewSettings;
	local int pos;

	if (Initialized)
	{
			//$"x"$GetPlayerOwner().ConsoleCommand("GetCurrentColorDepth");
		NewSettings = ResolutionSelector.GetValue();
			//$"x"$ColorDepthCombo.GetValue2();

		if (NewSettings != OldSettings)
		{
			GetPlayerOwner().ConsoleCommand("SetRes "$NewSettings);
			LoadAvailableSettings();
			pos = InStr(NewSettings,"x");
			ConfirmSettings = NerfMessageBox(ConfirmSettingsTitle, ConfirmSettingsText, MB_YesNo, MR_No, MR_None, 10);
			ConfirmSettings.CenterWindow(float(right(NewSettings,pos)),float(left(NewSettings,pos)));
		}
	}
}

function ResolutionSettingChanged()			  
{
	local string NewSettings;
	local int pos;

	if ( Initialized )
	{
		OldSettings = GetPlayerOwner().ConsoleCommand("GetCurrentRes");
		NewSettings = ResolutionSelector.GetValue();
									  

		if ( NewSettings!=OldSettings )
		{
			GetPlayerOwner().ConsoleCommand("SetRes "$NewSettings);
			LoadAvailableSettings();

			if ( !DontAsk )
			{
				pos = InStr(NewSettings,"x");
				ConfirmSettings = NerfMessageBox(ConfirmSettingsTitle, ConfirmSettingsText, MB_YesNo, MR_No, MR_None, 10);
				ConfirmSettings.CenterWindow(float(right(NewSettings,pos)),float(left(NewSettings,pos)));
			}
		}
	}
}


function DriverChange()
{
	local int pos;
	
	pos = InStr(OldSettings,"x");
	
	GetParent(class'UWindow.UWindowFramedWindow').Close();
	Root.Console.CloseUWindow();
	GetPlayerOwner().ConsoleCommand("RELAUNCH -changevideo");
	//ConfirmDriver = NerfMessageBox(ConfirmDriverTitle, ConfirmDriverText, MB_YesNo, MR_No, MR_None, 10);
	//ConfirmDriver.CenterWindow(float(right(OldSettings,pos)),float(left(OldSettings,pos)));
}


function NerfMessageBoxDone(NerfMessageBox W, MessageBoxResult Result)
{
	if (W == ConfirmSettings)
	{
		ConfirmSettings = None;
		if (Result != MR_Yes)
		{
			GetPlayerOwner().ConsoleCommand("SetRes "$OldSettings);
			LoadAvailableSettings();			
			//NerfMessageBox(ConfirmSettingsCancelTitle, ConfirmSettingsCancelText, MB_OK, MR_OK, MR_OK);
		}
		else
		{
			OldSettings = GetPlayerOwner().ConsoleCommand("GetCurrentRes");
		}
	}
	else
	if (W == ConfirmRenderer)
	{
		ConfirmRenderer = None;
		if (Result == MR_Yes)
		{
			// Save the renderer, ask the launcher (scripts/run-desktop.sh, the Android app) to start the game again, and quit.
			SetConfigString("Engine.Engine", "GameRenderDevice", RendererSelector.GetValue2(), "System");
			SetConfigString("Engine.Engine", "WindowedRenderDevice", RendererSelector.GetValue2(), "System");
			SetConfigString("NabRePumped.Video", "Relaunch", "True", "System");
			GetPlayerOwner().ConsoleCommand("exit");
		}
		else
			SetVideoDriver();
	}
	else
	if (W == ConfirmDriver)
	{
		ConfirmDriver = None;
		if (Result == MR_Yes)
		{
			GetParent(class'UWindow.UWindowFramedWindow').Close();
			Root.Console.CloseUWindow();
			GetPlayerOwner().ConsoleCommand("RELAUNCH -changevideo");
		}
	}
}


function bool IsWindowedMode()
{
	return (GetPlayerOwner().ConsoleCommand("GetRes") ~= "320x240 400x300 512x384 640x480 800x600");
}

function ResolutionChanged(float W, float H)
{
	Super.ResolutionChanged(W, H);

	//DontToggle = True;
	//SetFullScreenMode(!IsWindowedMode());
	//DontToggle = False;
}
	
function SetFullScreenButtons(bool yn)
{	
	if (yn)
	{
		ButtonDown(FSOnButton);
		ButtonUp(FSOffButton);
		GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.ViewportManager StartupFullscreen True");
	}
	else
	{
		ButtonDown(FSOffButton);
		ButtonUp(FSOnButton);
		GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.ViewportManager StartupFullscreen False");
	}
}
	
function SetFullScreenMode(bool yn)
{
	DontAsk = True;

	if (Initialized && yn == FullScreenMode)
		return;

	SetFullScreenButtons(yn);
	
	FullScreenMode = yn;
	if (Initialized && !DontToggle)
	{
		GetPlayerOwner().ConsoleCommand("TOGGLEFULLSCREEN");
		FullScreenMode = bool(GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.ViewportManager StartupFullscreen"));	
		Changed = True;
	}

	if (ResolutionSelector != None)
	{
		ResolutionSelector.Clear();
		SetAvailableResolutions();
	}

	DontAsk = False;
}

function SetHighSoundQuality(bool yn)
{
	if (Initialized && yn == HighSoundQuality)
		return;

	if (yn)
	{
		ButtonDown(SoundQualityHighButton);
		ButtonUp(SoundQualityLowButton);
	}
	else
	{
		ButtonDown(SoundQualityLowButton);
		ButtonUp(SoundQualityHighButton);
	}

	HighSoundQuality = yn;
	if (Initialized)
	{
		GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.AudioDevice LowSoundQuality " $ int(!HighSoundQuality));
		Changed = True;
	}
}

function MouseChanged()
{
	Root.Console.MouseScale = (MouseSlider.Value / 100);
	Root.Console.SaveConfig();
}

function SaveConfigs()
{
	GetPlayerOwner().SaveConfig();
	Root.Console.SaveConfig();
	Super.SaveConfigs();
}

defaultproperties
{
      ControlHeight=15
      VideoLabelText="Video"
      VideoButtonHelp="Press"
      RendererText="Renderer"
      RendererHelp="Choose how the game is drawn (the game restarts)"
      ConfirmRendererTitle="Renderer"
      ConfirmRendererText="The game restarts to switch the renderer. Continue?"
      DepthText="Color depth"
      DepthHelp="Colors per pixel (software renderer)"
      BrightnessText="Brightness"
      BrightnessHelp="Adjust"
      FSLabelText="Screen"
      FSOnButtonText="FULLSCREEN"
      FSOnButtonHelp="Play"
      FSOffButtonText="WINDOWED"
      FSOffButtonHelp="Turn"
      ResolutionText="Resolution"
      ResolutionHelp="Select"
      TextureDetailText="World"
      TextureDetailHelp="Change"
      Details="High"
      Details(1)="Medium"
      Details(2)="Low"
      MusicVolumeText="Music"
      MusicVolumeHelp="Adjust"
      SoundVolumeText="Sound"
      SoundVolumeHelp="Adjust"
      SoundQualityLabelText="Sound"
      SoundQualityHighButtonText="HIGH"
      SoundQualityHighButtonHelp="Enables"
      SoundQualityLowButtonText="LOW"
      SoundQualityLowButtonHelp="Sets"
      AdvancedLabelText="Advanced"
      AdvancedButtonText="Advanced"
      AdvancedButtonHelp="Display"
      SkinDetailText="Skin"
      SkinDetailHelp="Change"
      MouseText="GUI"
      MouseHelp="Adjust"
}
