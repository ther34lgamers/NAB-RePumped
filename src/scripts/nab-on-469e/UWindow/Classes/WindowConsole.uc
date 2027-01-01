//=============================================================================
// WindowConsole - console replacer to implement UWindow UI System
//=============================================================================
class WindowConsole extends Console;






var UWindowRootWindow Root;
var() config string RootWindow;
var float OldClipX;
var float OldClipY;
var bool bCreatedRoot;
var float MouseX;
var float MouseY;
var float MouseW;  // stijn: OldUnreal scroll wheel support
var class<UWindowConsoleWindow> ConsoleClass;
var config float MouseScale;
var config bool ShowDesktop;
var config bool bShowConsole;
var bool bBlackout;
var bool bUWindowType;
var bool bUWindowActive;
var bool bQuickKeyEnable;
var bool bLocked;
var bool bLevelChange;
var string OldLevel;
var globalconfig byte ConsoleKey;
var config EInputKey UWindowKey;
var UWindowConsoleWindow ConsoleWindow;
var float MenuScale;   // NAB RePumped: menu size factor in effect (NabUIScale); 1 until the first frame
var bool bNabTextInput;   // NAB RePumped: an edit box has the keyboard focus, and the platform was told (NabTextInput)
var int NabTextInputAt;   // where that box ends, in thousandths of the screen's height

function ResetUWindow()
{
	if(Root != None)
		Root.Close();
	Root = None;
	bCreatedRoot = False;
	ConsoleWindow = None;
	bShowConsole = False;
	CloseUWindow();
}

event bool KeyEvent( EInputKey Key, EInputAction Action, FLOAT Delta )
{
	local byte k;
	switch(Action)
	{
	case IST_Press:
		switch(Key)
		{
		case IK_Escape:
			if (bLocked)
				return true;

			bQuickKeyEnable = False;
			LaunchUWindow();
			return true;
		case IK_Tilde:
			if (bLocked)
				return true;

			bQuickKeyEnable = True;
			LaunchUWindow();
			if(!bShowConsole)
				ShowConsole();
			return true;
		}
		break;
	}

	return Super.KeyEvent(Key, Action, Delta);
}

function ShowConsole()
{
	bShowConsole = true;
	if(bCreatedRoot)
		ConsoleWindow.ShowWindow();
}

function HideConsole()
{
	ConsoleLines = 0;
	bShowConsole = false;
	if (ConsoleWindow != None)
		ConsoleWindow.HideWindow();
}

event Tick( float Delta )
{
	Super.Tick(Delta);

	if(bLevelChange && Root != None && string(Viewport.Actor.Level) != OldLevel)
	{
		OldLevel = string(Viewport.Actor.Level);
		// if this is Entry, we could be falling through to another level...
		if(Viewport.Actor.Level != Viewport.Actor.GetEntryLevel())
			bLevelChange = False;
		Root.NotifyAfterLevelChange();
	}
}

state UWindow
{
	event Tick( float Delta )
	{
		Global.Tick(Delta);
		if(Root != None)
			Root.DoTick(Delta);
	}

	event PostRender( canvas Canvas )
	{
		if (ConsoleWindow != None)
			UWindowConsoleClientWindow(ConsoleWindow.ClientArea).TextArea.SetPrompt("(> "$TypedStr);

		if(Root != None)
		{
			Root.bUWindowActive = True;
		}
		RenderUWindow( Canvas );
	}

	event bool KeyType( EInputKey Key )
	{
		if (Root != None)
		{
			Root.WindowEvent(WM_KeyType, None, MouseX, MouseY, Key);
		}
		return True;
	}

	event bool KeyEvent( EInputKey Key, EInputAction Action, FLOAT Delta )
	{
		local int k;

		k = Key;

		switch (Action) {
		case IST_Release:
			switch (Key) {
			case IK_LeftMouse:
				if(Root != None) {
					Root.WindowEvent(WM_LMouseUp, None, MouseX, MouseY, k);
				}
				break;
			case IK_RightMouse:
				if(Root != None) {
					Root.WindowEvent(WM_RMouseUp, None, MouseX, MouseY, k);
				}
				break;
			case IK_MiddleMouse:
				if(Root != None) {
					Root.WindowEvent(WM_MMouseUp, None, MouseX, MouseY, k);
				}
				break;
			case EInputKey.IK_MouseWheelDown:
			case EInputKey.IK_MouseWheelUp:
				if (Root != None)
					Root.WindowEvent(WM_MouseWheelUp, None, MouseX, MouseY, int(MouseW));
				break;
			default:
				if(Root != None) {
					Root.WindowEvent(WM_KeyUp, None, MouseX, MouseY, k);
				}
				break;
			}
			break;

		case IST_Press:
			switch (Key) {
			case IK_F9:	// Screenshot
				return Global.KeyEvent(Key, Action, Delta);
				break;
			case IK_Tilde:
				if (bShowConsole)
				{
					HideConsole();
					if(bQuickKeyEnable)
						CloseUWindow();
				}
				else
					ShowConsole();

					break;
			case IK_Escape:
				if(Root != None)
					Root.CloseActiveWindow();
				break;
			case IK_LeftMouse:
				if(Root != None) {
					Root.WindowEvent(WM_LMouseDown, None, MouseX, MouseY, k);
				}
				break;
			case IK_RightMouse:
				if(Root != None) {
					Root.WindowEvent(WM_RMouseDown, None, MouseX, MouseY, k);
				}
				break;
			case IK_MiddleMouse:
				if(Root != None) {
					Root.WindowEvent(WM_MMouseDown, None, MouseX, MouseY, k);
				}
				break;
			case EInputKey.IK_MouseWheelDown:
			case EInputKey.IK_MouseWheelUp:
				if (Root != None)
					Root.WindowEvent(WM_MouseWheelDown, None, MouseX, MouseY, int(MouseW));
				break;
			default:
				if(Root != None) {
					Root.WindowEvent(WM_KeyDown, None, MouseX, MouseY, k);
				}
				break;
			}
			break;
		case IST_Axis:
			switch (Key) {
			case IK_MouseX:
				MouseX = MouseX + (MouseScale * Delta);
				break;
			case IK_MouseY:
				MouseY = MouseY - (MouseScale * Delta);
				break;
			case IK_MouseW:
				if (Delta > 0)
					MouseW = -1;
				else
					MouseW = 1;
				break;
			}
		default:
			break;
		}

		return true;
	}

Begin:
}

function ToggleUWindow()
{
}

function LaunchUWindow()
{
	local int i;
	bUWindowActive = !bQuickKeyEnable;
	Viewport.bShowWindowsMouse = True;

	if(bQuickKeyEnable)
		bNoDrawWorld = False;
	else
	{
		if(Viewport.Actor.Level.NetMode == NM_Standalone)
			Viewport.Actor.SetPause( True );
		bNoDrawWorld = ShowDesktop;
	}
	if(Root != None)
		Root.bWindowVisible = True;
	GotoState('UWindow');
}

// NAB RePumped: tells the platform while an edit box that can be typed in has the keyboard focus, and where it is on the screen
// (SetTrace with the topic NabTextInput: NabCompat writes it where the Android app reads it, and the app shows the on-screen
// keyboard when no keyboard is connected; everywhere else nothing happens). Called every frame the windows are drawn; it only
// reports a change.
function NabTextInput()
{
	local UWindowEditBox Box;
	local float X, Y;
	local int At;
	local bool bWant;

	if ( Root != None && (bUWindowActive || bQuickKeyEnable) )
		Box = UWindowEditBox(Root.KeyFocusWindow);
	bWant = Box != None && Box.bCanEdit && Box.WindowIsVisible();
	if ( bWant )
	{
		Box.WindowToGlobal(0, Box.WinHeight, X, Y);
		At = Clamp(int(Y * 1000.0 / FMax(Root.WinHeight, 1.0)), 0, 1000);
	}
	if ( bWant == bNabTextInput && (!bWant || At == NabTextInputAt) )
		return;
	bNabTextInput = bWant;
	NabTextInputAt = At;
	if ( bWant )
		SetTrace("NabTextInput", 1, At);
	else
		SetTrace("NabTextInput", 0, 0);
}

function CloseUWindow()
{
	if(!bQuickKeyEnable)
		Viewport.Actor.SetPause( False );

	bNoDrawWorld = False;
	bQuickKeyEnable = False;
	bUWindowActive = False;
	Viewport.bShowWindowsMouse = False;

	if(Root != None)
		Root.bWindowVisible = False;
	NabTextInput();
	GotoState('');
}

function CreateRootWindow(Canvas Canvas)
{
	local int i;

	OldClipX = Canvas.ClipX;
	OldClipY = Canvas.ClipY;	
	
	Log("Creating root window: "$RootWindow);
	
	Root = New(None) class<UWindowRootWindow>(DynamicLoadObject(RootWindow, class'Class'));

	Root.BeginPlay();
	Root.WinTop = 0;
	Root.WinLeft = 0;
	Root.WinWidth = Canvas.ClipX / Root.GUIScale;
	Root.WinHeight = Canvas.ClipY / Root.GUIScale;

	Root.RealWidth = Canvas.ClipX;
	Root.RealHeight = Canvas.ClipY;

	Root.ClippingRegion.X = 0;
	Root.ClippingRegion.Y = 0;
	Root.ClippingRegion.W = Root.WinWidth;
	Root.ClippingRegion.H = Root.WinHeight;

	Root.Console = Self;

	Root.bUWindowActive = bUWindowActive;

	Root.Created();
	bCreatedRoot = True;

	// Create the console window.
	ConsoleWindow = UWindowConsoleWindow(Root.CreateWindow(ConsoleClass, 100, 100, 200, 200));
	if(!bShowConsole)
		HideConsole();

	UWindowConsoleClientWindow(ConsoleWindow.ClientArea).TextArea.AddText(" ");
	for (I=0; I<4; I++)
		UWindowConsoleClientWindow(ConsoleWindow.ClientArea).TextArea.AddText(MsgText[I]);
}

function RenderUWindow( canvas Canvas )
{
	// NAB RePumped: menu size setting. The whole UWindow tree works on a virtual canvas MenuScale times smaller.
	MenuScale = Canvas.NabScaleBegin(class'NabUIScale'.default.MenuScale, class'NabUIScale'.default.MenuMinWidth, class'NabUIScale'.default.MenuMinHeight);
	if ( MenuScale <= 0.0 )
		MenuScale = 1.0;
	RenderUWindowScaled(Canvas);
	Canvas.NabScaleEnd();
}

function RenderUWindowScaled( canvas Canvas )
{
	local UWindowWindow NewFocusWindow;

	Canvas.bNoSmooth = True;
	Canvas.Z = 1;
	Canvas.Style = 1;
	Canvas.DrawColor.r = 255;
	Canvas.DrawColor.g = 255;
	Canvas.DrawColor.b = 255;

	if(Viewport.bWindowsMouseAvailable && Root != None)
	{
		MouseX = Viewport.WindowsMouseX/(Root.GUIScale*MenuScale);
		MouseY = Viewport.WindowsMouseY/(Root.GUIScale*MenuScale);
	}

	if(!bCreatedRoot) 
		CreateRootWindow(Canvas);

	Root.bWindowVisible = True;
	Root.bUWindowActive = bUWindowActive;
	Root.bQuickKeyEnable = bQuickKeyEnable;

	if(Canvas.ClipX != OldClipX || Canvas.ClipY != OldClipY)
	{
		OldClipX = Canvas.ClipX;
		OldClipY = Canvas.ClipY;
		
		Root.WinTop = 0;
		Root.WinLeft = 0;
		Root.WinWidth = Canvas.ClipX / Root.GUIScale;
		Root.WinHeight = Canvas.ClipY / Root.GUIScale;

		Root.RealWidth = Canvas.ClipX;
		Root.RealHeight = Canvas.ClipY;

		Root.ClippingRegion.X = 0;
		Root.ClippingRegion.Y = 0;
		Root.ClippingRegion.W = Root.WinWidth;
		Root.ClippingRegion.H = Root.WinHeight;

		Root.Resized();
	}

	if(MouseX > Root.WinWidth) MouseX = Root.WinWidth;
	if(MouseY > Root.WinHeight) MouseY = Root.WinHeight;
	if(MouseX < 0) MouseX = 0;
	if(MouseY < 0) MouseY = 0;


	// Check for keyboard focus
	NewFocusWindow = Root.CheckKeyFocusWindow();

	if(NewFocusWindow != Root.KeyFocusWindow)
	{
		Root.KeyFocusWindow.KeyFocusExit();		
		Root.KeyFocusWindow = NewFocusWindow;
		Root.KeyFocusWindow.KeyFocusEnter();
	}
	NabTextInput();


	Root.MoveMouse(MouseX, MouseY);
	Root.WindowEvent(WM_Paint, Canvas, MouseX, MouseY, 0);
	if(bUWindowActive || bQuickKeyEnable) 
		Root.DrawMouse(Canvas);
}

event Message( PlayerReplicationInfo PRI, coerce string Msg, name N )
{
	local string OutText;

	Super.Message( PRI, Msg, N );

	if ( Viewport.Actor == None )
		return;

	if( Msg!="" )
	{
		if (( MsgType[TopLine] == 'Say' ) || ( MsgType[TopLine] == 'TeamSay' ))
			OutText = MsgPlayer[TopLine].PlayerName$": "$MsgText[TopLine];
		else
			OutText = MsgText[TopLine];
		if (ConsoleWindow != None)
			UWindowConsoleClientWindow(ConsoleWindow.ClientArea).TextArea.AddText(OutText);
	}
}

event AddString( coerce string Msg )
{
	Super.AddString( Msg );

	if( Msg!="" )
	{
		if (ConsoleWindow != None)
			UWindowConsoleClientWindow(ConsoleWindow.ClientArea).TextArea.AddText(Msg);
	}
}

function UpdateHistory()
{
	// Update history buffer.
	HistoryCur = HistoryBot;
	if (History[(MaxHistory + HistoryCur - 1) % MaxHistory] == TypedStr) HistoryCur--;
	History[HistoryCur++ % MaxHistory] = TypedStr;
	if( HistoryCur > HistoryBot )
		HistoryBot++;
	if( HistoryCur - HistoryTop >= MaxHistory )
		HistoryTop = HistoryCur - MaxHistory + 1;
	SaveConfig();
}

function HistoryUp()
{
	if( HistoryCur > HistoryTop )
	{
		History[HistoryCur % MaxHistory] = TypedStr;
		TypedStr = History[--HistoryCur % MaxHistory];
		SaveConfig();
	}
}

function HistoryDown()
{
	History[HistoryCur % MaxHistory] = TypedStr;
	if( HistoryCur < HistoryBot )
		TypedStr = History[++HistoryCur % MaxHistory];
	else
		TypedStr="";
	SaveConfig();
}

function NotifyLevelChange()
{
	Super.NotifyLevelChange();
	bLevelChange = True;
	if(Root != None)
		Root.NotifyBeforeLevelChange();
}

defaultproperties
{
      Root=None
      RootWindow="UWindow.UWindowRootWindow"
      OldClipX=0.000000
      OldClipY=0.000000
      bCreatedRoot=False
      MouseX=0.000000
      MouseY=0.000000
      MouseW=0.000000
      ConsoleClass=Class'UWindow.UWindowConsoleWindow'
      MouseScale=0.600000
      ShowDesktop=False
      bShowConsole=False
      bBlackout=False
      bUWindowType=False
      bUWindowActive=False
      bQuickKeyEnable=False
      bLocked=False
      bLevelChange=False
      OldLevel=""
      ConsoleKey=192
      UWindowKey=0
      ConsoleWindow=None
}
