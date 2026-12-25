class NerfConsole extends WindowConsole; // NerfMenu.NerfRootWindow

// NAB RePumped gamepad menu navigation state (see PadMenuTick)
var float PadCursorX, PadCursorY;
var float PadLastWarpX, PadLastWarpY;
var bool  bPadCursorValid;
var int   PadOldMask;
var float PadRepeatTime;
var int   PadRepeatDir;

var UWindowWindow PadCtl[64];
var float PadCtlX[64];
var float PadCtlY[64];
var int   PadCtlCount;
// Controls > Gamepad is waiting for a button to bind (bPadCapture), or has just bound one and the pad's buttons are still
// held (bPadSwallow): the buttons belong to the panel, not to the navigation. Otherwise the A that is being bound clicks the
// field under the cursor on its release and starts the capture again, forever.
var bool  bPadCapture, bPadSwallow;


event bool KeyEvent( EInputKey Key, EInputAction Action, FLOAT Delta )
{
	return Super(Console).KeyEvent( Key, Action, Delta );
}

exec function ShowNerfMenu()
{
	Super.LaunchUWindow();
}

exec function AdminTalk()
{
	TypedStr="AdminSay ";
	bNoStuff = true;
	GotoState( 'Typing' );
}


// ============================================================================
// NAB RePumped: gamepad menu navigation.
//  left stick   moves the cursor (it also warps the real pointer, because RenderUWindow reads the OS pointer)
//  D-pad        snaps the cursor to the nearest control in that direction; left/right adjust a slider
//  A or RT      left click (hold to drag a slider)      B or Start   Escape / back
// ============================================================================
function PadCollect(UWindowWindow W)
{
	local UWindowWindow C;
	local float GX, GY;

	if (W == None || !W.bWindowVisible)
		return;
	if (UWindowDialogControl(W) != None && UWindowLabelControl(W) == None && W.WinWidth > 4.0 && W.WinHeight > 4.0
		&& PadCtlCount < 64)
	{
		if (UWindowButton(W) == None || !UWindowButton(W).bDisabled)
		{
			W.WindowToGlobal(W.WinWidth * 0.5, W.WinHeight * 0.5, GX, GY);
			PadCtl[PadCtlCount] = W;
			PadCtlX[PadCtlCount] = GX;
			PadCtlY[PadCtlCount] = GY;
			PadCtlCount++;
		}
	}
	for (C = W.FirstChildWindow; C != None; C = C.NextSiblingWindow)
		PadCollect(C);
}

// the control under the cursor, if any
function UWindowDialogControl PadHovered()
{
	local int I;
	local float GX, GY;
	local UWindowWindow W;

	for (I = 0; I < PadCtlCount; I++)
	{
		W = PadCtl[I];
		W.WindowToGlobal(0.0, 0.0, GX, GY);
		if (PadCursorX >= GX && PadCursorX <= GX + W.WinWidth && PadCursorY >= GY && PadCursorY <= GY + W.WinHeight)
			return UWindowDialogControl(W);
	}
	return None;
}

function PadWarp()
{
	local float S;

	S = Root.GUIScale * FMax(MenuScale, 1.0);
	PadLastWarpX = PadCursorX;
	PadLastWarpY = PadCursorY;
	MouseX = PadCursorX;
	MouseY = PadCursorY;
	ConsoleCommand("SETMOUSE "$int(PadCursorX * S)$" "$int(PadCursorY * S));
}

// Dir: 0 up, 1 down, 2 left, 3 right
function PadSnap(int Dir)
{
	local int I, Best;
	local float DX, DY, Along, Perp, Score, BestScore;
	local UWindowWindow C, Top;

	PadCtlCount = 0;
	// a modal message box owns the navigation
	for (C = Root.LastChildWindow; C != None; C = C.PrevSiblingWindow)
		if (C.bWindowVisible && UWindowMessageBox(C) != None)
		{
			Top = C;
			break;
		}
	if (Top != None)
		PadCollect(Top);
	else
		PadCollect(Root);

	Best = -1;
	BestScore = 999999.0;
	for (I = 0; I < PadCtlCount; I++)
	{
		DX = PadCtlX[I] - PadCursorX;
		DY = PadCtlY[I] - PadCursorY;
		switch (Dir)
		{
			case 0: Along = -DY; Perp = Abs(DX); break;
			case 1: Along = DY;  Perp = Abs(DX); break;
			case 2: Along = -DX; Perp = Abs(DY); break;
			default: Along = DX; Perp = Abs(DY); break;
		}
		if (Along < 6.0)
			continue;
		Score = Along + 2.5 * Perp;
		if (Score < BestScore)
		{
			BestScore = Score;
			Best = I;
		}
	}
	if (Best >= 0)
	{
		PadCursorX = PadCtlX[Best];
		PadCursorY = PadCtlY[Best];
		PadWarp();
	}
}

function PadSliderStep(int Dir)
{
	local UWindowHSliderControl S;
	local float Step;

	PadCtlCount = 0;
	PadCollect(Root);
	S = UWindowHSliderControl(PadHovered());
	if (S == None)
		return;
	Step = (S.MaxValue - S.MinValue) / 20.0;
	S.SetValue(S.GetValue() + Dir * Step);
}

function bool PadOverSlider()
{
	PadCtlCount = 0;
	PadCollect(Root);
	return (UWindowHSliderControl(PadHovered()) != None);
}

function PadMenuTick(float Delta)
{
	local NabGamepad Pad;
	local float OX, OY, M, Speed, RealX, RealY;
	local int Mask, Pressed, Released, DDir, I;

	if (Root == None || Viewport == None || Viewport.Actor == None)
		return;
	Pad = Viewport.Actor.GetGamepad();
	if (!Pad.bConnected || !Pad.bEnabled)
	{
		PadOldMask = 0;
		return;
	}

	// follow the real mouse unless the pad is driving the cursor
	RealX = Viewport.WindowsMouseX / (Root.GUIScale * FMax(MenuScale, 1.0));
	RealY = Viewport.WindowsMouseY / (Root.GUIScale * FMax(MenuScale, 1.0));
	if (!bPadCursorValid || Abs(RealX - PadLastWarpX) > 4.0 || Abs(RealY - PadLastWarpY) > 4.0)
	{
		PadCursorX = RealX;
		PadCursorY = RealY;
		PadLastWarpX = RealX;
		PadLastWarpY = RealY;
		bPadCursorValid = true;
	}

	// stick -> cursor
	M = Pad.Shape(Pad.UILX, Pad.UILY, 0.25, 1.6, OX, OY);
	if (M > 0.0)
	{
		Speed = Root.WinWidth * 0.55;
		PadCursorX = FClamp(PadCursorX + OX * Speed * Delta, 0.0, Root.WinWidth - 1.0);
		PadCursorY = FClamp(PadCursorY - OY * Speed * Delta, 0.0, Root.WinHeight - 1.0);
		PadWarp();
	}

	// buttons: A / RT click, B / Start escape
	Mask = Pad.UIMask;
	if (bPadCapture || bPadSwallow)
	{
		if (!bPadCapture && Mask == 0)
			bPadSwallow = false;
		PadOldMask = Mask;
		PadRepeatDir = -1;
		return;
	}
	Pressed = Mask & ~PadOldMask;
	Released = PadOldMask & ~Mask;
	if ((Pressed & ((1 << 0) | (1 << 16))) != 0)
	{
		MouseX = PadCursorX; MouseY = PadCursorY;
		KeyEvent(IK_LeftMouse, IST_Press, 0.0);
	}
	if ((Released & ((1 << 0) | (1 << 16))) != 0)
	{
		MouseX = PadCursorX; MouseY = PadCursorY;
		KeyEvent(IK_LeftMouse, IST_Release, 0.0);
	}
	if ((Pressed & ((1 << 1) | (1 << 6))) != 0)
		KeyEvent(IK_Escape, IST_Press, 0.0);

	// D-pad: snap, with auto-repeat while held; left/right adjust a slider under the cursor
	DDir = -1;
	if ((Mask & (1 << 11)) != 0) DDir = 0;
	else if ((Mask & (1 << 12)) != 0) DDir = 1;
	else if ((Mask & (1 << 13)) != 0) DDir = 2;
	else if ((Mask & (1 << 14)) != 0) DDir = 3;
	if (DDir < 0)
		PadRepeatDir = -1;
	else
	{
		PadRepeatTime -= Delta;
		if (DDir != PadRepeatDir || PadRepeatTime <= 0.0)
		{
			if (DDir != PadRepeatDir)
				PadRepeatTime = 0.40;
			else
				PadRepeatTime = 0.14;
			PadRepeatDir = DDir;
			if ((DDir >= 2) && PadOverSlider())
			{
				if (DDir == 2)
					PadSliderStep(-1);
				else
					PadSliderStep(1);
			}
			else
				PadSnap(DDir);
		}
	}
	PadOldMask = Mask;
}

state UWindow
{
	event Tick( float Delta )
	{
		Global.Tick(Delta);
		if (Root != None)
			Root.DoTick(Delta);
		PadMenuTick(Delta);
	}

	function BeginState()
	{
		Log("NERF Console entering UWindow state");
		if (Root != None)
			NerfRootWindow(Root).Display(True);		// notify root window
	}
	function EndState()
	{
		Log("NERF Console leaving UWindow state");
		if (Root != None)
			NerfRootWindow(Root).Display(False);		// notify root window
	}
}

defaultproperties
{
      RootWindow="NerfMenu.NerfRootWindow"
      MouseScale=0.850000
}
