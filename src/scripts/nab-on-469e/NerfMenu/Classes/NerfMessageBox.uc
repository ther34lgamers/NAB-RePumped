class NerfMessageBox extends NerfWindow;

var float TimeOutTime;
var int TimeOut;
var int FrameCount;

var MessageBoxButtons Buttons;
var MessageBoxResult Result;
var MessageBoxResult EnterResult;

// Background
var() bool BackgroundSmooth;
var() string BackgroundName;
var texture Background;

//
// Components
//

// Window Title
var UWindowLabelControl TitleLabel;

// Yes Button
var NerfButtonControl YesButton;
var localized string YesButtonText;
var localized string YesButtonHelp;

// No Button
var NerfButtonControl NoButton;
var localized string NoButtonText;
var localized string NoButtonHelp;

// Ok Button
var NerfButtonControl OkButton;
var localized string OkButtonText;
var localized string OkButtonHelp;

// Cancel Button
var NerfButtonControl CancelButton;
var localized string CancelButtonText;
var localized string CancelButtonHelp;

var UWindowHTMLTextArea MessageTextArea;

function Created() 
{
	local Color TitleColor, TextColor, LinkColor, ALinkColor;

	Super.Created();

	TitleColor.R = 200;
	TitleColor.G = 200;
	TitleColor.B = 200;

	TextColor.R = 0;
	TextColor.G = 0;
	TextColor.B = 0;

	LinkColor.R = 255;
	LinkColor.G = 0;
	LinkColor.B = 0;

	ALinkColor.R = 255;
	ALinkColor.G = 255;
	ALinkColor.B = 0;

	WinWidth = 242;
	WinHeight = 125;

	// Center Window
	CenterWindow();

	//
	// Load the background.
	//

	Background = Texture(DynamicLoadObject(BackgroundName, Class'Engine.Texture'));

	//
	// Create components.
	//

	// Card Title
	TitleLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', 25, 12, 130, 20));
	TitleLabel.SetTextColor(TitleColor);

	// Message Text
	MessageTextArea = UWindowHTMLTextArea(CreateControl(class'NerfHTMLTextArea', 20, 35, WinWidth-50, WinHeight-70));
	MessageTextArea.SetTextColor(TextColor);
	MessageTextArea.bTopCentric = True;
	MessageTextArea.bVCenter = True;
	MessageTextArea.bAutoScrollbar = True;
	MessageTextArea.SetFont(F_Normal);
	MessageTextArea.TextColor = TextColor;
	MessageTextArea.LinkColor = LinkColor;
	MessageTextArea.ALinkColor = ALinkColor;

	bAcceptsFocus = True;			// allow key input for return key detection

	NerfRootWindow(Root).PDAMainWindow().EnablePDA(False);
}

function SetupMessageBox(string Title, string Message, MessageBoxButtons InButtons, MessageBoxResult InESCResult, optional MessageBoxResult InEnterResult, optional int InTimeOut)
{
	if (len(Title) > 25)
	{
		TitleLabel.WinLeft = 15;
		TitleLabel.WinWidth = WinWidth - 30;
		TitleLabel.SetFont(F_Normal);
	}
	else
	{
		TitleLabel.WinLeft = 20;
		TitleLabel.WinWidth = WinWidth - 50;
		TitleLabel.SetFont(F_Bold);
	}
		
	TitleLabel.SetText(Title);
	Buttons = InButtons;
	EnterResult = InEnterResult;
	MessageTextArea.Clear();
	MessageTextArea.AddText(Message);

	// Create buttons
	switch(Buttons)
	{
	case MB_YesNo:
		// Yes Button
		YesButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 28, 90, 58, 28));
// DSL EuroPDA
//		YesButton.UpTexture   = texture'Yes';
//		YesButton.OverTexture = texture'YesOver';
//		YesButton.DownTexture = texture'YesDown';
		YesButton.UpTexture   = texture(DynamicLoadObject("PDA.Yes", class'Engine.Texture'));
		YesButton.OverTexture = texture(DynamicLoadObject("PDA.YesOver", class'Engine.Texture'));
		YesButton.DownTexture = texture(DynamicLoadObject("PDA.YesDown", class'Engine.Texture'));
// end of DSL EuroPDA

		YesButton.bIgnoreLDoubleclick = True;
//		YesButton.SetText(YesButtonText);
//		YesButton.SetHelpText(YesButtonHelp);
//		YesButton.SetFont(F_Normal);
//		YesButton.SetTextColor(TextColor);

		// No Button
		NoButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 127, 90, 58, 28));
// DSL EuroPDA
//		NoButton.UpTexture   = texture'No';
//		NoButton.OverTexture = texture'NoOver';
//		NoButton.DownTexture = texture'NoDown';
		NoButton.UpTexture   = texture(DynamicLoadObject("PDA.No", class'Engine.Texture'));
		NoButton.OverTexture = texture(DynamicLoadObject("PDA.NoOver", class'Engine.Texture'));
		NoButton.DownTexture = texture(DynamicLoadObject("PDA.NoDown", class'Engine.Texture'));
// end of DSL EuroPDA

		NoButton.bIgnoreLDoubleclick = True;
//		NoButton.SetText(NoButtonText);
//		NoButton.SetHelpText(NoButtonHelp);
//		NoButton.SetFont(F_Normal);
//		NoButton.SetTextColor(TextColor);
		
//		if (EnterResult == MR_Yes)
//			YesButton.SetFont(F_Bold);
//		else
//			YesButton.SetFont(F_Normal);
		break;

	case MB_OKCancel:
		// Cancel Button
		CancelButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 127, 90, 58, 28));
		CancelButton.UpTexture   = texture'NerfRes.Cancel';
		CancelButton.OverTexture = texture'NerfRes.CancelOver';
		CancelButton.DownTexture = texture'NerfRes.CancelDown';
		CancelButton.bIgnoreLDoubleclick = True;
//		CancelButton.SetText(NoButtonText);
//		CancelButton.SetHelpText(NoButtonHelp);
//		CancelButton.SetFont(F_Normal);
//		CancelButton.SetTextColor(TextColor);
		// (note: no break)

	case MB_OK:
		// Ok Button
		OkButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 28, 90, 58, 28));
		OkButton.UpTexture   = texture'NerfRes.Okay';
		OkButton.OverTexture = texture'NerfRes.OkayOver';
		OkButton.DownTexture = texture'NerfRes.OkayDown';
		OkButton.bIgnoreLDoubleclick = True;
//		OkButton.SetText(YesButtonText);
//		OkButton.SetHelpText(YesButtonHelp);
//		OkButton.SetFont(F_Normal);
//		OkButton.SetTextColor(TextColor);
		
//		if (EnterResult == MR_Yes)
//			YesButton.SetFont(F_Bold);
//		else
//			YesButton.SetFont(F_Normal);
		break;

		// not supported
		break;
	}
	Result = InESCResult;
	TimeOutTime = 0;
	TimeOut = InTimeOut;
	FrameCount = 0;
}

function Notify(UWindowDialogControl C, byte E)
{
	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case YesButton:
			Result = MR_Yes;
			Close();
			break;

		case NoButton:
			Result = MR_No;
			Close();
			break;

		case OKButton:
			Result = MR_OK;
			Close();
			break;

		case CancelButton:
			Result = MR_Cancel;
			Close();
			break;
		}
		break;
	}
}

function Close(optional bool bByParent)
{
	NerfRootWindow(Root).PDAMainWindow().EnablePDA(True);
	Super.Close(bByParent);
	NerfWindow(OwnerWindow).NerfMessageBoxDone(Self, Result);
}

function AfterPaint(Canvas C, float X, float Y)
{
	Super.AfterPaint(C, X, Y);

	if (TimeOut != 0)
	{
		FrameCount++;
		
		if (FrameCount >= 5)
		{
			TimeOutTime = GetEntryLevel().TimeSeconds + TimeOut;
			TimeOut = 0;
		}
	}

	if (TimeOutTime != 0 && GetEntryLevel().TimeSeconds > TimeOutTime)
	{
		TimeOutTime = 0;
		Close();
	}
}

// NAB RePumped: NAB centred the resolution confirmation on the new resolution, H and W parsed from the "SetRes" string
// in real pixels (for "1280x720" the parse even gives H = 0, W = 1280). The menu works on a scaled canvas (GUIScale and
// the menu size, e.g. 2x on an Android tablet), so the box landed off screen with its Yes button. H and W are ignored:
// the box is centred on its parent (the root window, the size of the virtual screen), kept on screen, and centred again
// when the screen size changes (ResolutionChanged; the root only gets the new size a frame after SetRes).
function CenterWindow(optional float H, optional Float W)
{
	WinTop = FMax(0.0, (ParentWindow.WinHeight - WinHeight) / 2);
	WinLeft = FMax(0.0, (ParentWindow.WinWidth - WinWidth) / 2);
}

function ResolutionChanged(float W, float H)
{
	Super.ResolutionChanged(W, H);
	CenterWindow();
}

function KeyDown(int Key, float X, float Y)
{
	if(Key == 0x0D) 
		Close();
	else
		Super.KeyDown(Key, X, Y);
}

function Paint(Canvas C, float X, float Y)
{
	C.bNoSmooth = !BackgroundSmooth;			// note: false causes tiling artifacts (gaps)

	// Draw background
	C.SetPos(0, 0);
	C.DrawIcon(Background, 1.0);
}

defaultproperties
{
      BackgroundName="NerfRes.NerfMessageBoxBack"
      YesButtonText="No"
      YesButtonHelp="Click"
}
