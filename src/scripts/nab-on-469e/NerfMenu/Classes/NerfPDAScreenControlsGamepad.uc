//=============================================================================
// NerfPDAScreenControlsGamepad: gamepad settings panel (Controls > Gamepad).
//
//   Sticks     look speed, deadzones, response curve, look ramping, invert, rumble
//   Aim assist presets (Off/Low/Standard/High) and every aim-assist parameter
//   Buttons    map each game action to a pad button: click an action, press a button
//
// All values are edited on the player's NabGamepad object (Engine.NabGamepad) and
// saved to User.ini when the panel or the menu closes.
//=============================================================================
class NerfPDAScreenControlsGamepad extends NerfWindow;

var NabGamepad Pad;
var int Page;                       // 0 sticks, 1 aim assist, 2 buttons, 3 more
var int Capturing;                  // action index waiting for a pad button, or -1
var int CaptureSerial;
var float RefreshTime;
var bool bBuilt;

var NerfButtonControl PageButton[4];
var string PageName[4];
var UWindowLabelControl StatusLabel;
var UWindowLabelControl HintLabel;
var NerfButtonControl DefaultsButton;
var NerfButtonControl PresetButton[4];
var string PresetName[4];

// settings (pages 0 and 1)
var int SetCount;
var string SetProp[24];
var string SetText[24];
var float SetMin[24];
var float SetMax[24];
var int SetPage[24];
var int SetKind[24];                // 0 slider, 1 on/off button
var UWindowLabelControl SetCaption[24];
var NerfSliderControl SetSlider[24];
var NerfButtonControl SetToggle[24];
var int RowH;

// actions (page 2)
var string ActText[11];
var string ActCmd[11];
var UWindowLabelControl ActCaption[11];
var NerfButtonControl ActButton[11];

function AddSetting(string Prop, string Text, float Min, float Max, int InPage, int Kind)
{
	SetProp[SetCount] = Prop;
	SetText[SetCount] = Text;
	SetMin[SetCount] = Min;
	SetMax[SetCount] = Max;
	SetPage[SetCount] = InPage;
	SetKind[SetCount] = Kind;
	SetCount++;
}

function NerfButtonControl MakeButton(int X, int Y, int W, int H, string Caption)
{
	local NerfButtonControl B;

	B = NerfButtonControl(CreateControl(class'NerfButtonControl', X, Y, W, H));
	B.UpTexture   = texture'NerfRes.ButtonOff';
	B.OverTexture = texture'NerfRes.ButtonOver';
	B.DownTexture = texture'NerfRes.ButtonDown';
	B.bIgnoreLDoubleclick = True;
	B.SetText(Caption);
	B.SetFont(F_Normal);
	B.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	B.bStretched = false;
	return B;
}

function UWindowLabelControl MakeLabel(int X, int Y, int W, int H, string Caption)
{
	local UWindowLabelControl L;

	L = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', X, Y, W, H));
	L.SetText(Caption);
	L.SetFont(F_Normal);
	L.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	return L;
}

function Created()
{
	local int I, N, Rows, ColX, ColW, SliderX, SliderW, Y0, SliderRows, X, Y, Half;

	Super.Created();
	Pad = GetPlayerOwner().GetGamepad();
	Capturing = -1;

	PageName[0] = "Sticks";
	PageName[1] = "Aim assist";
	PageName[2] = "Buttons";
	PageName[3] = "More";
	PresetName[0] = "Off";
	PresetName[1] = "Low";
	PresetName[2] = "Standard";
	PresetName[3] = "High";

	// ---- settings table: sliders first, then toggles, per page ----
	AddSetting("LookSpeedYaw",    "Look speed",         60.0, 480.0, 0, 0);
	AddSetting("LookSpeedPitch",  "Vertical speed",     40.0, 360.0, 0, 0);
	AddSetting("RightDeadzone",   "Right deadzone",      0.0,   0.45, 0, 0);
	AddSetting("LeftDeadzone",    "Left deadzone",       0.0,   0.45, 0, 0);
	AddSetting("LookCurve",       "Response curve",      1.0,   3.0, 0, 0);
	AddSetting("RampMax",         "Ramp boost",          1.0,   2.5, 0, 0);
	AddSetting("bLookRamp",       "Look ramping",        0.0,   1.0, 0, 1);
	AddSetting("bInvertY",        "Invert look",         0.0,   1.0, 0, 1);
	AddSetting("AimAssist",       "Strength",            0.0,   1.0, 1, 0);
	AddSetting("AimSlowdown",     "Slowdown",            0.0,   1.0, 1, 0);
	AddSetting("AimMagnetism",    "Magnetism",           0.0,   1.0, 1, 0);
	AddSetting("AimRange",        "Range",             500.0, 6000.0, 1, 0);
	AddSetting("AimCone",         "Cone (degrees)",      1.0,  20.0, 1, 0);
	AddSetting("bAimAssistOnlyWhenFiring", "Only while firing",  0.0, 1.0, 1, 1);
	AddSetting("bAimAssistWhileMoving",    "Also while moving",  0.0, 1.0, 1, 1);
	AddSetting("RampTime",        "Ramp time (s)",       0.1,   1.5, 3, 0);
	AddSetting("MoveCurve",       "Move response",       1.0,   2.5, 3, 0);
	AddSetting("TriggerThreshold","Trigger press",       0.1,   0.9, 3, 0);
	AddSetting("RumbleFire",      "Fire rumble",         0.0,   1.0, 3, 0);
	AddSetting("RumbleDamage",    "Damage rumble",       0.0,   1.0, 3, 0);
	AddSetting("bRumble",         "Rumble",              0.0,   1.0, 3, 1);
	AddSetting("bEnabled",        "Gamepad enabled",     0.0,   1.0, 3, 1);

	ActText[0] = "Fire";            ActCmd[0] = "Fire";
	ActText[1] = "Alt fire";        ActCmd[1] = "AltFire";
	ActText[2] = "Jump";            ActCmd[2] = "Jump";
	ActText[3] = "Duck";            ActCmd[3] = "Duck";
	ActText[4] = "Next weapon";     ActCmd[4] = "NextWeapon";
	ActText[5] = "Prev weapon";     ActCmd[5] = "PrevWeapon";
	ActText[6] = "Use item";        ActCmd[6] = "ActivateItem";
	ActText[7] = "Scores";          ActCmd[7] = "ShowScores";
	ActText[8] = "Menu";            ActCmd[8] = "ShowMenu";
	ActText[9] = "Center view";     ActCmd[9] = "CenterView";
	ActText[10] = "Camera";         ActCmd[10] = "ViewToggle";

	// ---- layout: ~11 rows share the window height ----
	RowH = Clamp((WinHeight - 8) / 11, 11, 18);
	Y0 = 2 * RowH + 6;
	ColX = 6;
	ColW = WinWidth * 42 / 100;
	SliderX = ColX + ColW + 4;
	SliderW = WinWidth - SliderX - 8;
	Half = WinWidth / 2;

	// page buttons and status line
	N = (WinWidth - 12) / 4;
	for (I = 0; I < 4; I++)
		PageButton[I] = MakeButton(6 + I * N, 1, N - 2, RowH, PageName[I]);
	StatusLabel = MakeLabel(ColX, RowH + 3, WinWidth - 12, RowH, "");

	// settings rows
	for (I = 0; I < SetCount; I++)
	{
		// row of this item inside its page
		Rows = 0;
		for (N = 0; N < I; N++)
			if (SetPage[N] == SetPage[I] && SetKind[N] == SetKind[I])
				Rows++;
		if (SetKind[I] == 0)
		{
			Y = Y0 + Rows * RowH;
			SetCaption[I] = MakeLabel(ColX, Y + 1, ColW, RowH, "");
			SetSlider[I] = NerfSliderControl(CreateControl(class'NerfSliderControl', SliderX, Y, SliderW, RowH));
			SetSlider[I].SetRange(SetMin[I], SetMax[I], 0);
		}
		else
		{
			SliderRows = 0;
			for (N = 0; N < SetCount; N++)
				if (SetPage[N] == SetPage[I] && SetKind[N] == 0)
					SliderRows++;
			if (SetPage[I] == 1)
				SliderRows++;                           // preset row sits between sliders and toggles
			X = ColX + (Rows % 2) * Half;
			Y = Y0 + (SliderRows + Rows / 2) * RowH + 4;
			SetToggle[I] = MakeButton(X, Y, Half - 10, RowH - 1, "");
		}
	}

	// aim-assist presets (row after the five sliders)
	for (I = 0; I < 4; I++)
		PresetButton[I] = MakeButton(6 + I * ((WinWidth - 12) / 4), Y0 + 5 * RowH + 2, (WinWidth - 12) / 4 - 2, RowH - 1, PresetName[I]);

	// buttons page: two columns of actions
	for (I = 0; I < 11; I++)
	{
		X = ColX + (I / 6) * Half;
		Y = Y0 + (I % 6) * (RowH + 2);
		ActCaption[I] = MakeLabel(X, Y + 1, Half * 45 / 100, RowH, ActText[I]);
		ActButton[I] = MakeButton(X + Half * 45 / 100, Y, Half * 55 / 100 - 10, RowH - 1, "");
	}

	HintLabel = MakeLabel(ColX, WinHeight - 2 * RowH - 2, WinWidth - 12, RowH, "");
	DefaultsButton = MakeButton(WinWidth / 4, WinHeight - RowH - 1, WinWidth / 2, RowH - 1, "Reset to defaults");

	bBuilt = true;
	ShowPage(0);
}

// ---- display -------------------------------------------------------------

function string ValueText(int I)
{
	local string V;
	local float F;

	V = Pad.GetPropertyText(SetProp[I]);
	if (SetKind[I] == 1)
		return V;
	F = float(V);
	if (SetMax[I] >= 100.0)
		return string(int(F));
	return Left(string(F), InStr(string(F), ".") + 3);
}

function RefreshControls()
{
	local int I;
	local string V;

	for (I = 0; I < SetCount; I++)
	{
		if (SetKind[I] == 0 && SetSlider[I] != None)
		{
			SetSlider[I].SetValue(float(Pad.GetPropertyText(SetProp[I])), true);
			SetCaption[I].SetText(SetText[I] $ ": " $ ValueText(I));
		}
		else if (SetKind[I] == 1 && SetToggle[I] != None)
		{
			V = Pad.GetPropertyText(SetProp[I]);
			if (V ~= "True")
				SetToggle[I].SetText(SetText[I] $ ": On");
			else
				SetToggle[I].SetText(SetText[I] $ ": Off");
		}
	}
	for (I = 0; I < 11; I++)
		RefreshAction(I);
}

function string ActionButtonText(int I)
{
	local int Slot;

	if (Capturing == I)
		return "Press a pad button...";
	Slot = Pad.SlotOf(ActCmd[I]);
	if (Slot < 0)
		return "(none)";
	return Pad.BindingName(Slot);
}

function RefreshAction(int I)
{
	if (ActButton[I] != None)
		ActButton[I].SetText(ActionButtonText(I));
}

function RefreshStatus()
{
	if (Pad.bConnected)
		StatusLabel.SetText("Gamepad connected: " $ Pad.PadName);
	else
		StatusLabel.SetText("No gamepad detected - settings still apply when one is connected");
}

function SetVisible(UWindowDialogControl C, bool bShow)
{
	if (C == None)
		return;
	if (bShow)
		C.ShowWindow();
	else
		C.HideWindow();
}

function ShowPage(int NewPage)
{
	local int I;

	SavePad();
	SetCapture(-1);
	Page = NewPage;
	for (I = 0; I < 4; I++)
	{
		if (I == Page)
			PageButton[I].UpTexture = texture'NerfRes.ButtonOver';
		else
			PageButton[I].UpTexture = texture'NerfRes.ButtonOff';
	}
	for (I = 0; I < SetCount; I++)
	{
		SetVisible(SetCaption[I], SetPage[I] == Page);
		SetVisible(SetSlider[I], SetPage[I] == Page);
		SetVisible(SetToggle[I], SetPage[I] == Page);
	}
	for (I = 0; I < 4; I++)
		SetVisible(PresetButton[I], Page == 1);
	for (I = 0; I < 11; I++)
	{
		SetVisible(ActCaption[I], Page == 2);
		SetVisible(ActButton[I], Page == 2);
	}
	switch (Page)
	{
		case 0: HintLabel.SetText("Ramping speeds the turn up while a stick is held at its limit."); break;
		case 1: HintLabel.SetText("Aim assist slows and gently pulls the view toward visible enemies."); break;
		case 2: HintLabel.SetText("Click an action, then press the gamepad button to use for it."); break;
		case 3: HintLabel.SetText("Rumble strengths apply when Rumble is on."); break;
	}
	RefreshStatus();
	RefreshControls();
}

// Start (I >= 0) or end (-1) waiting for a pad button. While waiting, and until the pad's buttons are released after it,
// the console's pad menu navigation leaves the buttons alone (NerfConsole.bPadCapture / bPadSwallow).
function SetCapture(int I)
{
	local NerfConsole C;

	Capturing = I;
	C = NerfConsole(Root.Console);
	if (C == None)
		return;
	if (I >= 0)
		C.bPadCapture = true;
	else if (C.bPadCapture)
	{
		C.bPadCapture = false;
		C.bPadSwallow = true;
	}
}

function SavePad()
{
	if (Pad != None)
		Pad.SaveConfig();
}

function Close(optional bool bByParent)
{
	SetCapture(-1);
	SavePad();
	Super.Close(bByParent);
}

function WindowHidden()
{
	SetCapture(-1);
	SavePad();
	Super.WindowHidden();
}

// ---- input ---------------------------------------------------------------

function Tick(float Delta)
{
	local int Slot;

	Super.Tick(Delta);
	if (!bBuilt || Pad == None)
		return;

	if (Capturing >= 0 && Pad.PressSerial != CaptureSerial)
	{
		Slot = Pad.LastPressed;
		Pad.AssignBinding(ActCmd[Capturing], Slot);
		SetCapture(-1);
		RefreshControls();
		SavePad();
	}
	RefreshTime += Delta;
	if (RefreshTime >= 0.5)
	{
		RefreshTime = 0.0;
		RefreshStatus();
	}
}

function Notify(UWindowDialogControl C, byte E)
{
	local int I, Cur;

	Super.Notify(C, E);
	if (!bBuilt || Pad == None)
		return;

	if (E == DE_Change)
	{
		for (I = 0; I < SetCount; I++)
			if (SetKind[I] == 0 && C == SetSlider[I])
			{
				Pad.SetPropertyText(SetProp[I], string(SetSlider[I].GetValue()));
				SetCaption[I].SetText(SetText[I] $ ": " $ ValueText(I));
			}
	}
	else if (E == DE_Click)
	{
		if (Capturing >= 0 && C != ActButton[Capturing])
		{
			SetCapture(-1);
			RefreshControls();
		}
		for (I = 0; I < 4; I++)
			if (C == PageButton[I])
				ShowPage(I);
		for (I = 0; I < SetCount; I++)
			if (SetKind[I] == 1 && C == SetToggle[I])
			{
				if (Pad.GetPropertyText(SetProp[I]) ~= "True")
					Pad.SetPropertyText(SetProp[I], "False");
				else
					Pad.SetPropertyText(SetProp[I], "True");
				RefreshControls();
				SavePad();
			}
		for (I = 0; I < 4; I++)
			if (C == PresetButton[I])
			{
				Pad.ApplyAimPreset(I);
				RefreshControls();
				SavePad();
			}
		for (I = 0; I < 11; I++)
			if (C == ActButton[I])
			{
				Cur = Capturing;
				SetCapture(I);
				CaptureSerial = Pad.PressSerial;
				if (Cur >= 0)
					RefreshAction(Cur);
				RefreshAction(I);
			}
		if (C == DefaultsButton)
		{
			Pad.ResetToDefaults();
			RefreshControls();
			SavePad();
		}
	}
}

defaultproperties
{
}
