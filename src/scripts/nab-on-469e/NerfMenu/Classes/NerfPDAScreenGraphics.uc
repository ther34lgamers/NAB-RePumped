//=============================================================================
// NerfPDAScreenGraphics: NAB RePumped's graphics options (Options > Graphics): light intensity, the materials layer (relief, reflections,
// on/off), anti-aliasing and the menu / HUD sizes. Render-device settings go through "ini:Engine.Engine.GameRenderDevice": the device configured as
// GameRenderDevice in [Engine.Engine], whichever it is (XOpenGLDrv on the desktop, NabGpuDrv / SoftDrv on Android). "set ini:..." changes
// the running device and saves the setting; a device without the setting ignores it and the control shows its default.
//=============================================================================
class NerfPDAScreenGraphics extends NerfWindow;

var bool Initialized;
var int ControlHeight;

// Light intensity (Engine.NabMatTable.LightScale: static light brightness, applied when a map loads)
var NerfSliderControl LightScaleSlider;
var localized string LightScaleText;
var localized string LightScaleHelp;

// Bump strength (BumpIntensity: XOpenGLDrv, NabGpuDrv, SoftDrv; applies at once)
var NerfSliderControl BumpSlider;
var localized string BumpText;
var localized string BumpHelp;

// Reflections (SpecularIntensity: XOpenGLDrv, NabGpuDrv; applies at once)
var NerfSliderControl SpecSlider;
var localized string SpecText;
var localized string SpecHelp;

// Materials on/off (NabMatTable.SetMaterials: normal maps, reflections and smoothed logos, or the original rendering; applies at once)
var UWindowLabelControl MaterialsLabel;
var localized string MaterialsText;
var NerfButtonControl MaterialsOnButton;
var NerfButtonControl MaterialsOffButton;
var localized string MaterialsOnText;
var localized string MaterialsOffText;
var localized string MaterialsOnHelp;
var localized string MaterialsOffHelp;

// Mesh lighting (NabMatTable.SetMeshLight: soft or the engine's classic curve, softness, shadow fill; applies at once)
var UWindowLabelControl MeshLightLabel;
var localized string MeshLightText;
var NerfButtonControl MeshSoftButton;
var NerfButtonControl MeshClassicButton;
var localized string MeshSoftText;
var localized string MeshClassicText;
var localized string MeshSoftHelp;
var localized string MeshClassicHelp;
var NerfSliderControl MeshSoftnessSlider;
var localized string MeshSoftnessText;
var localized string MeshSoftnessHelp;
var NerfSliderControl MeshFillSlider;
var localized string MeshFillText;
var localized string MeshFillHelp;

// Anti-aliasing (UseAA + NumAASamples: XOpenGLDrv applies it when the game starts, NabGpuDrv at once; software renderers have none)
var NerfSelectorControl AASelector;
var localized string AAText;
var localized string AAHelp;
var localized string AAOffText;

// Menu and HUD size (Engine.NabUIScale: MenuScale / HUDScale; apply at once, capped so the PDA / HUD still fits the screen)
var NerfSelectorControl MenuScaleSelector;
var localized string MenuScaleText;
var localized string MenuScaleHelp;
var NerfSelectorControl HUDScaleSelector;
var localized string HUDScaleText;
var localized string HUDScaleHelp;

function Created()
{
	local int ControlWidth, ControlLeft, ControlTop, Samples;
	local string S;

	Initialized = False;
	Super.Created();

	if (NerfRootWindow(Root).bPDALowRes)
		ControlWidth = WinWidth - 20;
	else
		ControlWidth = WinWidth - 10;
	ControlLeft = 5;
	ControlTop = 0;

	LightScaleSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	LightScaleSlider.bNoSlidingNotify = True;
	LightScaleSlider.SetRange(20, 150, 5);
	LightScaleSlider.SetValue(class'NabMatTable'.default.LightScale * 100);
	LightScaleSlider.SetText(LightScaleText);
	LightScaleSlider.SetHelpText(LightScaleHelp);
	LightScaleSlider.SetFont(F_Normal);
	LightScaleSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight + 4;

	MaterialsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	MaterialsLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MaterialsLabel.SetText(MaterialsText);
	MaterialsLabel.SetFont(F_Normal);
	MaterialsOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	MaterialsOnButton.bIgnoreLDoubleclick = True;
	MaterialsOnButton.SetText(MaterialsOnText);
	MaterialsOnButton.SetHelpText(MaterialsOnHelp);
	MaterialsOnButton.SetFont(F_Normal);
	MaterialsOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MaterialsOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	MaterialsOffButton.bIgnoreLDoubleclick = True;
	MaterialsOffButton.SetText(MaterialsOffText);
	MaterialsOffButton.SetHelpText(MaterialsOffHelp);
	MaterialsOffButton.SetFont(F_Normal);
	MaterialsOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetMaterialsButtons(class'NabMatTable'.default.bMaterials);
	ControlTop += ControlHeight + 9;

	BumpSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	BumpSlider.bNoSlidingNotify = True;
	BumpSlider.SetRange(0, 200, 10);
	BumpSlider.SetValue(RenderDeviceFloat("BumpIntensity", 1.5) * 100);
	BumpSlider.SetText(BumpText);
	BumpSlider.SetHelpText(BumpHelp);
	BumpSlider.SetFont(F_Normal);
	BumpSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight + 4;

	SpecSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	SpecSlider.bNoSlidingNotify = True;
	SpecSlider.SetRange(0, 200, 10);
	SpecSlider.SetValue(RenderDeviceFloat("SpecularIntensity", 1.0) * 100);
	SpecSlider.SetText(SpecText);
	SpecSlider.SetHelpText(SpecHelp);
	SpecSlider.SetFont(F_Normal);
	SpecSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight + 4;

	MeshLightLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	MeshLightLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MeshLightLabel.SetText(MeshLightText);
	MeshLightLabel.SetFont(F_Normal);
	MeshSoftButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 70, ControlHeight));
	MeshSoftButton.bIgnoreLDoubleclick = True;
	MeshSoftButton.SetText(MeshSoftText);
	MeshSoftButton.SetHelpText(MeshSoftHelp);
	MeshSoftButton.SetFont(F_Normal);
	MeshSoftButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MeshClassicButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 70, ControlHeight));
	MeshClassicButton.bIgnoreLDoubleclick = True;
	MeshClassicButton.SetText(MeshClassicText);
	MeshClassicButton.SetHelpText(MeshClassicHelp);
	MeshClassicButton.SetFont(F_Normal);
	MeshClassicButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetMeshLightButtons(class'NabMatTable'.default.bSoftMeshLight);
	ControlTop += ControlHeight + 9;

	MeshSoftnessSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	MeshSoftnessSlider.bNoSlidingNotify = True;
	MeshSoftnessSlider.SetRange(0, 100, 5);
	MeshSoftnessSlider.SetValue(class'NabMatTable'.default.MeshLightSoftness * 100);
	MeshSoftnessSlider.SetHelpText(MeshSoftnessHelp);
	MeshSoftnessSlider.SetFont(F_Normal);
	MeshSoftnessSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight + 4;

	MeshFillSlider = NerfSliderControl(CreateControl(class'NerfSliderControl', ControlLeft, ControlTop, ControlWidth, 1));
	MeshFillSlider.bNoSlidingNotify = True;
	MeshFillSlider.SetRange(0, 30, 1);
	MeshFillSlider.SetValue(class'NabMatTable'.default.MeshLightFill * 100);
	MeshFillSlider.SetHelpText(MeshFillHelp);
	MeshFillSlider.SetFont(F_Normal);
	MeshFillSlider.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlTop += ControlHeight + 4;
	MeshLightLabels();

	AASelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, ControlHeight));
	AASelector.SetText(AAText);
	AASelector.SetHelpText(AAHelp);
	AASelector.SetFont(F_Normal);
	AASelector.SetEditable(False);
	AASelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	AASelector.EditBox.WinWidth /= 2;
	AASelector.AddItem(AAOffText, "0");
	AASelector.AddItem("2x", "2");
	AASelector.AddItem("4x", "4");
	AASelector.AddItem("8x", "8");
	S = GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.GameRenderDevice UseAA");
	Samples = 0;
	if ( S ~= "True" )
		Samples = int(RenderDeviceFloat("NumAASamples", 4));
	AASelector.SetSelectedIndex(Max(0, AASelector.FindItemIndex2(string(Samples))));
	ControlTop += ControlHeight + 4;

	MenuScaleSelector = CreateScaleSelector(ControlLeft, ControlTop, ControlWidth, MenuScaleText, MenuScaleHelp, class'NabUIScale'.default.MenuScale);
	ControlTop += ControlHeight + 4;
	HUDScaleSelector = CreateScaleSelector(ControlLeft, ControlTop, ControlWidth, HUDScaleText, HUDScaleHelp, class'NabUIScale'.default.HUDScale);
	ControlTop += ControlHeight + 4;

	Initialized = True;
}

// A size selector (1x, 1.5x, 2x, 3x) showing the setting closest to Current.
function NerfSelectorControl CreateScaleSelector(int Left, int Top, int Width, string Text, string Help, float Current)
{
	local NerfSelectorControl Sel;
	local int i, Best;
	local float D, BestD;
	local string Values[4];

	Values[0] = "1"; Values[1] = "1.5"; Values[2] = "2"; Values[3] = "3";
	Sel = NerfSelectorControl(CreateControl(class'NerfSelectorControl', Left, Top, Width, ControlHeight));
	Sel.SetText(Text);
	Sel.SetHelpText(Help);
	Sel.SetFont(F_Normal);
	Sel.SetEditable(False);
	Sel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	Sel.EditBox.WinWidth /= 2;
	BestD = 999.0;
	for ( i = 0; i < 4; i++ )
	{
		Sel.AddItem(Values[i] $ "x", Values[i]);
		D = Abs(float(Values[i]) - Current);
		if ( D < BestD )
		{
			BestD = D;
			Best = i;
		}
	}
	Sel.SetSelectedIndex(Best);
	return Sel;
}

function SetMaterialsButtons(bool bOn)
{
	if ( bOn ) { ButtonDown(MaterialsOnButton); ButtonUp(MaterialsOffButton); }
	else { ButtonDown(MaterialsOffButton); ButtonUp(MaterialsOnButton); }
}

function SetMeshLightButtons(bool bSoft)
{
	if ( bSoft ) { ButtonDown(MeshSoftButton); ButtonUp(MeshClassicButton); }
	else { ButtonDown(MeshClassicButton); ButtonUp(MeshSoftButton); }
}

// The sliders' labels with their values ("Mesh Softness 60%")
function MeshLightLabels()
{
	MeshSoftnessSlider.SetText(MeshSoftnessText @ int(MeshSoftnessSlider.Value + 0.5) $ "%");
	MeshFillSlider.SetText(MeshFillText @ int(MeshFillSlider.Value + 0.5) $ "%");
}

function ApplyMeshLight(bool bSoft)
{
	class'NabMatTable'.static.SetMeshLight(bSoft, MeshSoftnessSlider.Value / 100, MeshFillSlider.Value / 100);
	SetMeshLightButtons(bSoft);
	MeshLightLabels();
}

// A float setting of the active render device; a renderer without it answers with an error text instead of a number: Fallback.
function float RenderDeviceFloat(string Prop, float Fallback)
{
	local string S;

	S = GetPlayerOwner().ConsoleCommand("get ini:Engine.Engine.GameRenderDevice " $ Prop);
	if ( (S == "") || (InStr("0123456789.", Left(S, 1)) < 0) )
		return Fallback;
	return float(S);
}

function SetDevice(string Prop, string Value)
{
	GetPlayerOwner().ConsoleCommand("set ini:Engine.Engine.GameRenderDevice " $ Prop $ " " $ Value);
}

function Notify(UWindowDialogControl C, byte E)
{
	local int Samples;

	if (!Initialized)
		return;
	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case MaterialsOnButton:
			class'NabMatTable'.static.SetMaterials(GetPlayerOwner(), True);
			SetMaterialsButtons(True);
			break;
		case MaterialsOffButton:
			class'NabMatTable'.static.SetMaterials(GetPlayerOwner(), False);
			SetMaterialsButtons(False);
			break;
		case MeshSoftButton:
			ApplyMeshLight(True);
			break;
		case MeshClassicButton:
			ApplyMeshLight(False);
			break;
		}
		break;
	case DE_Change:
		switch (C)
		{
		case LightScaleSlider:
			class'NabMatTable'.static.SetLightScale(LightScaleSlider.Value / 100);   // applies from the next map
			break;
		case BumpSlider:
			SetDevice("BumpIntensity", string(BumpSlider.Value / 100));
			break;
		case SpecSlider:
			SetDevice("SpecularIntensity", string(SpecSlider.Value / 100));
			break;
		case MeshSoftnessSlider:
		case MeshFillSlider:
			ApplyMeshLight(class'NabMatTable'.default.bSoftMeshLight);
			break;
		case AASelector:
			Samples = int(AASelector.GetValue2());
			if ( Samples > 1 )
			{
				SetDevice("NumAASamples", string(Samples));
				SetDevice("UseAA", "True");
			}
			else
				SetDevice("UseAA", "False");
			break;
		case MenuScaleSelector:
			class'NabUIScale'.static.SetMenuScale(float(MenuScaleSelector.GetValue2()));   // the menu resizes on the next frame
			break;
		case HUDScaleSelector:
			class'NabUIScale'.static.SetHUDScale(float(HUDScaleSelector.GetValue2()));
			break;
		}
		break;
	}
}

defaultproperties
{
      ControlHeight=15
      LightScaleText="Light Intensity"
      LightScaleHelp="Arena light brightness in percent (applies from the next map)"
      MaterialsText="Materials"
      MaterialsOnText="ON"
      MaterialsOffText="OFF"
      MaterialsOnHelp="Surface materials: relief, reflections and smoothed logos (applies at once)"
      MaterialsOffHelp="The original rendering, without the materials layer (applies at once)"
      BumpText="Bump Strength"
      BumpHelp="Strength of the surface relief in percent (applies at once)"
      SpecText="Reflections"
      SpecHelp="Strength of the surface highlights (metal, stone, plastic, fabric sheen) in percent (applies at once)"
      MeshLightText="Mesh Lighting"
      MeshSoftText="SOFT"
      MeshClassicText="CLASSIC"
      MeshSoftHelp="Players and objects shaded softly, without black sides in dim arenas (applies at once)"
      MeshClassicHelp="The original mesh lighting: lit from the front, black from the side away from the lights (applies at once)"
      MeshSoftnessText="Mesh Softness"
      MeshSoftnessHelp="How far the light reaches round players and objects, in percent (soft mesh lighting; applies at once)"
      MeshFillText="Shadow Fill"
      MeshFillHelp="How much light the side facing away from the lights still gets, in percent (soft mesh lighting; applies at once)"
      AAText="Anti-aliasing"
      AAHelp="Smooths polygon edges (GPU renderers; XOpenGL applies it when the game starts, the Android GPU renderer at once)"
      AAOffText="Off"
      MenuScaleText="Menu Size"
      MenuScaleHelp="Size of the PDA menu (applies at once; limited to what fits the screen resolution)"
      HUDScaleText="HUD Size"
      HUDScaleHelp="Size of the in-game display: icons, scores and messages (applies at once; limited to what fits the screen resolution)"
}
