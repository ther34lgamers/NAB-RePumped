//=============================================================================
// NabGamepad: gamepad input for NAB RePumped.
//
// Reads the pad through the NabCompat natives and feeds PlayerPawn.PlayerInput:
//  * radial deadzones and a response curve for each stick,
//  * look speed in degrees/second, optional Y inversion, FOV scaling,
//  * look "ramping": holding the stick near its limit speeds the turn up over time,
//  * console-style aim assist (slowdown/friction and rotational magnetism toward
//    visible enemies near the crosshair), every part adjustable,
//  * configurable button bindings (any console command; Fire/AltFire/Duck are held).
// Settings live in User.ini ([Engine.NabGamepad]) and are edited from the NerfPDA
// Controls > Gamepad panel (or by hand).
//=============================================================================
class NabGamepad extends Object
	config(User);

// ---- general ----
var() config bool  bEnabled;
var() config bool  bDebug;                   // log pad state twice a second
var() config float TriggerThreshold;        // trigger pull that counts as a button press

// ---- sticks ----
var() config float LeftDeadzone;            // radial inner deadzone, 0..0.5
var() config float RightDeadzone;
var() config float OuterDeadzone;           // stick travel treated as "full", 0.5..1
var() config float LookCurve;               // response exponent: 1 linear, 2 fine control near centre
var() config float MoveCurve;
var() config float LookSpeedYaw;            // degrees/second at full deflection (FOV 90)
var() config float LookSpeedPitch;
var() config bool  bInvertY;
var() config float WalkThreshold;           // left stick below this switches to walking animation/speed (0 = off; analog speed already scales speed)

// ---- look ramping ----
var() config bool  bLookRamp;
var() config float RampTime;                // seconds of full deflection to reach the maximum boost
var() config float RampMax;                 // look speed multiplier at full ramp
var() config float RampThreshold;           // stick magnitude that starts the ramp
var() config float RampDecay;               // seconds to lose the ramp once released below the threshold

// ---- aim assist ----
var() config float AimAssist;               // master strength 0..1 (0 = off)
var() config float AimSlowdown;             // 0..1: how much to slow the stick near a target
var() config float AimMagnetism;            // 0..1: how strongly the view is pulled toward a target
var() config float AimRange;                // maximum assist distance (unreal units)
var() config float AimCone;                 // assist cone half angle (degrees, widened for big/near targets)
var() config bool  bAimAssistOnlyWhenFiring;
var() config bool  bAimAssistWhileMoving;   // also pull while only the left stick is used

// ---- bindings: 0..14 pad buttons (see Core.Object.NabGamepadPoll), 15 left trigger, 16 right trigger ----
var() config string ButtonBind[17];

// ---- feedback ----
var() config bool  bRumble;
var() config float RumbleScale;
var() config float RumbleFire;              // 0..1 strength of the shot pulses
var() config float RumbleDamage;            // 0..1 strength of the hit and death rumble

// ---- runtime state ----
var bool  bConnected, bWasConnected;
var int   OldMask;
var float RampValue;
var Pawn  AimTarget;
var float AimTargetTime;
var bool  bRunSetByPad, bFireByPad, bAltByPad, bDuckByPad, bCenterByPad;
var int   LastPressed;                      // index of the last pressed binding slot (for "press a button" mapping)
var float LastPressedTime;
var int   PressSerial;                      // incremented on every press (also while a menu is open)
var int   UIOldMask;
var int   UIMask;                           // pad buttons held while a menu is open (read by the menu navigation)
var float UILX, UILY, UIRX, UIRY;           // raw sticks while a menu is open
var string PadName;
var float NextDebugTime;
var int   LastHealth, LastFireState;
var float NextFirePulse;

// aTurn units per degree/second: UpdateRotation adds 32*dt*aTurn rotation units (65536 = 360 degrees) and every
// PlayerMove state first scales aTurn/aLookUp by 0.24, so degrees/second = aTurn * 32 * 0.24 / 182.04
const DEG_TO_AXIS = 23.70;
// Keyboard axis bindings ("Axis aBaseY Speed=300") reach PlayerInput as 6000: the engine scales key axis speeds by 20.
// Full left stick must equal a held key, or the pawn's friction beats the tiny acceleration request.
const MOVE_AXIS = 6000.0;

static function string BindingName(int i)
{
	switch (i)
	{
		case 0: return "A";          case 1: return "B";           case 2: return "X";
		case 3: return "Y";          case 4: return "Back";        case 5: return "Guide";
		case 6: return "Start";      case 7: return "Left stick";  case 8: return "Right stick";
		case 9: return "LB";         case 10: return "RB";         case 11: return "D-pad up";
		case 12: return "D-pad down"; case 13: return "D-pad left"; case 14: return "D-pad right";
		case 15: return "LT";        case 16: return "RT";
	}
	return "?";
}

function float Pow(float X, float Y)
{
	if (X <= 0.0)
		return 0.0;
	return Exp(Y * Loge(X));
}

// Radial deadzone + response curve. Returns the shaped magnitude; OX/OY keep the direction.
function float Shape(float X, float Y, float Inner, float Curve, out float OX, out float OY)
{
	local float M, M2, Span;

	M = Sqrt(X * X + Y * Y);
	OX = 0; OY = 0;
	if (M <= Inner)
		return 0.0;
	Span = FMax(0.05, OuterDeadzone - Inner);
	M2 = FClamp((M - Inner) / Span, 0.0, 1.0);
	M2 = Pow(M2, FMax(0.1, Curve));
	OX = X / M * M2;
	OY = Y / M * M2;
	return M2;
}

function float DegDiff(int A, int B)
{
	local int D;

	D = (A - B) & 65535;
	if (D > 32767)
		D -= 65536;
	return D * 0.0054931640625;                 // 360/65536
}

function bool IsEnemy(PlayerPawn P, Pawn T)
{
	if (T == None || T == P || T.Health <= 0 || !T.bIsPlayer || T.IsA('Spectator'))
		return false;
	if (P.PlayerReplicationInfo != None && T.PlayerReplicationInfo != None
		&& T.PlayerReplicationInfo.Team != 255
		&& T.PlayerReplicationInfo.Team == P.PlayerReplicationInfo.Team)
		return false;
	return true;
}

// Finds the best visible enemy near the crosshair. Outputs: slow factor for the stick (1 = none) and the
// extra turn (degrees/second) that magnetism adds.
function AimAssistUpdate(PlayerPawn P, float DeltaTime, float StickMag, float MoveMag,
		out float SlowFactor, out float YawPull, out float PitchPull)
{
	local Pawn T, Best;
	local vector Eye, Aim;
	local rotator R, V;
	local float Dist, Dy, Dp, Ang, Cone, Score, BestScore, BestDy, BestDp, BestAng, BestCone;
	local float Falloff, Strength, Rate;

	SlowFactor = 1.0; YawPull = 0.0; PitchPull = 0.0;
	if (AimAssist <= 0.0 || P == None)
	{
		AimTarget = None;
		return;
	}
	if (bAimAssistOnlyWhenFiring && P.bFire == 0 && P.bAltFire == 0)
	{
		AimTarget = None;
		return;
	}
	if (StickMag <= 0.0 && !(bAimAssistWhileMoving && MoveMag > 0.0))
		return;                                  // no input: keep the target, assist nothing

	Eye = P.Location;
	Eye.Z += P.EyeHeight;
	V = P.ViewRotation;
	BestScore = 99999.0;
	foreach P.AllActors(class'Pawn', T)
	{
		if (!IsEnemy(P, T))
			continue;
		Dist = VSize(T.Location - Eye);
		if (Dist > AimRange || Dist < 64.0)
			continue;
		Aim = T.Location;
		Aim.Z += T.CollisionHeight * 0.35;
		R = rotator(Aim - Eye);
		Dy = DegDiff(R.Yaw, V.Yaw);
		Dp = DegDiff(R.Pitch, V.Pitch);
		Ang = Sqrt(Dy * Dy * Square(Cos(Dp * 0.0174533)) + Dp * Dp);
		Cone = AimCone + Atan(T.CollisionRadius / Dist) * 57.29578;
		if (T == AimTarget)
			Cone *= 1.5;                         // hysteresis: stick with the current target
		if (Ang > Cone)
			continue;
		if (!P.LineOfSightTo(T))
			continue;
		Score = Ang / Cone + Dist / AimRange * 0.25;
		if (Score < BestScore)
		{
			BestScore = Score; Best = T; BestDy = Dy; BestDp = Dp; BestAng = Ang; BestCone = Cone;
		}
	}
	AimTarget = Best;
	if (Best == None)
		return;

	Falloff = FClamp(1.0 - BestAng / BestCone, 0.0, 1.0);
	// friction: slow the stick-driven turn while the crosshair is near the target
	if (StickMag > 0.0)
		SlowFactor = 1.0 - FClamp(AimSlowdown, 0.0, 1.0) * AimAssist * (0.35 + 0.65 * Falloff);
	// magnetism: rotate the view toward the target (degrees/second), never overshooting
	Strength = FClamp(AimMagnetism, 0.0, 1.0) * AimAssist * Falloff;
	if (MoveMag > 0.0 && StickMag <= 0.0 && !bAimAssistWhileMoving)
		Strength = 0.0;
	if (Strength > 0.0)
	{
		Rate = 6.0 * Strength;                   // fraction of the remaining error closed per second
		YawPull = BestDy * Rate;
		PitchPull = BestDp * Rate;
		if (DeltaTime > 0.0)
		{
			if (Abs(YawPull) * DeltaTime > Abs(BestDy)) YawPull = BestDy / DeltaTime;
			if (Abs(PitchPull) * DeltaTime > Abs(BestDp)) PitchPull = BestDp / DeltaTime;
		}
	}
}

function DoBinding(PlayerPawn P, string Cmd, bool bPress)
{
	if (Cmd == "")
		return;
	if (Cmd ~= "Fire")
	{
		if (bPress) { P.bFire = 1; bFireByPad = true; P.Fire(0); }
		else if (bFireByPad) { P.bFire = 0; bFireByPad = false; }
		return;
	}
	if (Cmd ~= "AltFire")
	{
		if (bPress) { P.bAltFire = 1; bAltByPad = true; P.AltFire(0); }
		else if (bAltByPad) { P.bAltFire = 0; bAltByPad = false; }
		return;
	}
	if (Cmd ~= "Duck")
	{
		if (bPress) { P.bDuck = 1; bDuckByPad = true; }
		else if (bDuckByPad) { P.bDuck = 0; bDuckByPad = false; }
		return;
	}
	// Some command names are also input aliases (Jump, NextWeapon, ...); a console command with such a name resolves to
	// the alias, which refers back to itself and does nothing. Call the pawn directly instead.
	if (Cmd ~= "CenterView")
	{
		if (bPress) { P.bSnapLevel = 1; bCenterByPad = true; }
		else if (bCenterByPad) { P.bSnapLevel = 0; bCenterByPad = false; }
		return;
	}
	if (bPress)
	{
		if (Cmd ~= "Jump")           { P.Jump(0.0); return; }
		if (Cmd ~= "NextWeapon")     { P.NextWeapon(); return; }
		if (Cmd ~= "PrevWeapon")     { P.PrevWeapon(); return; }
		if (Cmd ~= "ActivateItem")   { P.ActivateItem(); return; }
		if (Cmd ~= "NextItem")       { P.NextItem(); return; }
		if (Cmd ~= "PrevItem")       { P.PrevItem(); return; }
	}
	if (bPress)
	{
		if (bDebug)
			Log("PADBIND "$Cmd$" -> ["$P.ConsoleCommand(Cmd)$"] jump="$P.bPressedJump);
		else
			P.ConsoleCommand(Cmd);
	}
}

// Release anything the pad is holding (menus opened, pad unplugged).
function ReleaseAll(PlayerPawn P)
{
	if (P != None)
	{
		if (bFireByPad) P.bFire = 0;
		if (bAltByPad) P.bAltFire = 0;
		if (bDuckByPad) P.bDuck = 0;
		if (bCenterByPad) P.bSnapLevel = 0;
		if (bRunSetByPad) P.bRun = 0;
	}
	bFireByPad = false; bAltByPad = false; bDuckByPad = false; bCenterByPad = false; bRunSetByPad = false;
	OldMask = 0; RampValue = 0.0; AimTarget = None;
}

function Rumble(float Low, float High, float Seconds)
{
	if (bRumble && RumbleScale > 0.0)
		NabGamepadRumble(Low * RumbleScale, High * RumbleScale, Seconds);
}


// Rumble feedback for firing and damage (local pawn only; works on clients: Health and weapon state are replicated).
function Feedback(PlayerPawn P, float DeltaTime)
{
	local int St, Dmg;
	local float S;

	if (!bRumble || P == None)
	{
		if (P != None) LastHealth = P.Health;
		return;
	}
	// damage / death
	if (LastHealth > 0 && P.Health < LastHealth && RumbleDamage > 0.0)
	{
		Dmg = LastHealth - P.Health;
		if (P.Health <= 0)
			Rumble(1.0 * RumbleDamage, 0.9 * RumbleDamage, 0.6);
		else
		{
			S = FClamp(Dmg / 30.0, 0.25, 1.0) * RumbleDamage;
			Rumble(0.3 + 0.7 * S, 0.2 + 0.6 * S, 0.12 + 0.28 * S);
		}
	}
	LastHealth = P.Health;
	// shots: a pulse when the weapon enters its firing state and again while it keeps firing
	St = 0;
	if (P.Health > 0 && P.Weapon != None)
	{
		if (P.Weapon.IsInState('NormalFire') || P.Weapon.IsInState('ClientFiring'))
			St = 1;
		else if (P.Weapon.IsInState('AltFiring') || P.Weapon.IsInState('ClientAltFiring'))
			St = 2;
	}
	if (St != 0 && RumbleFire > 0.0 && (St != LastFireState || P.Level.TimeSeconds >= NextFirePulse))
	{
		NextFirePulse = P.Level.TimeSeconds + 0.16;
		if (St == 1)
			Rumble(0.10 * RumbleFire, 0.55 * RumbleFire, 0.07);
		else
			Rumble(0.35 * RumbleFire, 0.75 * RumbleFire, 0.12);
	}
	LastFireState = St;
}

// Called from PlayerPawn.PlayerInput once per frame (after mouse/keyboard processing, before HandleWalking).
function Process(PlayerPawn P, float DeltaTime, bool bUIActive)
{
	local float LX, LY, RX, RY, LT, RT, OX, OY, SX, SY;
	local float LMag, RMag, FOVScale, Speed, SlowFactor, YawPull, PitchPull;
	local int Mask, Changed, i;

	bConnected = NabGamepadPoll(LX, LY, RX, RY, LT, RT, Mask);
	if (bConnected && PadName == "")
		PadName = NabGamepadName();
	if (!bConnected)
		PadName = "";

	// triggers behave as buttons 15 and 16
	if (LT > TriggerThreshold) Mask = Mask | (1 << 15);
	if (RT > TriggerThreshold) Mask = Mask | (1 << 16);

	if (!bConnected || !bEnabled || bUIActive)
	{
		if (bWasConnected || OldMask != 0)
			ReleaseAll(P);
		bWasConnected = bConnected && bEnabled;
		// while a menu is open nothing is executed, but presses are still recorded (button mapping panel)
		// and the live state is published for the menu navigation (NerfConsole)
		UIMask = Mask; UILX = LX; UILY = LY; UIRX = RX; UIRY = RY;
		if (P != None) LastHealth = P.Health;
		if (bConnected)
		{
			Changed = Mask & ~UIOldMask;
			for (i = 0; i < 17; i++)
				if ((Changed & (1 << i)) != 0)
				{
					LastPressed = i;
					PressSerial++;
				}
			UIOldMask = Mask;
		}
		else
			UIOldMask = 0;
		return;
	}
	bWasConnected = true;
	UIOldMask = Mask;
	UIMask = 0;
	Feedback(P, DeltaTime);

	Changed = Mask ^ OldMask;
	if (Changed != 0)
	{
		for (i = 0; i < 17; i++)
			if ((Changed & (1 << i)) != 0)
			{
				if ((Mask & (1 << i)) != 0)
				{
					LastPressed = i;
					LastPressedTime = P.Level.TimeSeconds;
					PressSerial++;
				}
				DoBinding(P, ButtonBind[i], (Mask & (1 << i)) != 0);
			}
		OldMask = Mask;
	}

	FOVScale = P.DesiredFOV * 0.01111;

	// ---- left stick: movement ----
	LMag = Shape(LX, LY, LeftDeadzone, MoveCurve, OX, OY);
	if (LMag > 0.0)
	{
		P.aStrafe += OX * MOVE_AXIS;
		P.aForward += OY * MOVE_AXIS;
	}
	if (WalkThreshold > 0.0 && LMag > 0.0 && LMag < WalkThreshold)
	{
		P.bRun = 1;
		bRunSetByPad = true;
	}
	else if (bRunSetByPad)
	{
		P.bRun = 0;
		bRunSetByPad = false;
	}

	// ---- right stick: look ----
	RMag = Shape(RX, RY, RightDeadzone, LookCurve, SX, SY);
	if (bLookRamp)
	{
		if (RMag >= RampThreshold)
			RampValue = FMin(1.0, RampValue + DeltaTime / FMax(0.05, RampTime));
		else
			RampValue = FMax(0.0, RampValue - DeltaTime / FMax(0.02, RampDecay));
		Speed = 1.0 + (RampMax - 1.0) * RampValue * RampValue * (3.0 - 2.0 * RampValue);
	}
	else
		Speed = 1.0;

	AimAssistUpdate(P, DeltaTime, RMag, LMag, SlowFactor, YawPull, PitchPull);

	if (bInvertY)
		SY = -SY;
	// stick input is FOV-scaled like mouse/keyboard look; the assist pull is an absolute angle
	P.aTurn += (SX * LookSpeedYaw * Speed * SlowFactor * FOVScale + YawPull) * DEG_TO_AXIS;
	P.aLookUp += (SY * LookSpeedPitch * Speed * SlowFactor * FOVScale + PitchPull) * DEG_TO_AXIS;
	if (bDebug && P.Level.TimeSeconds >= NextDebugTime)
	{
		NextDebugTime = P.Level.TimeSeconds + 0.25;
		Log("PAD L="$LX$","$LY$" R="$RX$","$RY$" mask="$Mask$" ramp="$RampValue$" speed="$Speed$" slow="$SlowFactor$" pull="$YawPull$","$PitchPull$" target="$AimTarget$" aTurn="$P.aTurn$" aFwd="$P.aForward$" vel="$VSize(P.Velocity)$" acc="$VSize(P.Acceleration)$" bRun="$P.bRun$" loc="$P.Location$" adj="$P.NabAdjustCount$" aBaseY="$P.aBaseY$" jump="$P.bPressedJump$" vz="$P.Velocity.Z$" phys="$P.Physics$" bind0="$ButtonBind[0]$" mask="$Mask$" yaw="$P.ViewRotation.Yaw$" fov="$FOVScale);
	}
}

// ---- helpers used by the NerfPDA gamepad panel ----

// The bound slot of a command, or -1.
function int SlotOf(string Cmd)
{
	local int i;

	for (i = 0; i < 17; i++)
		if (ButtonBind[i] ~= Cmd)
			return i;
	return -1;
}

// Bind Cmd to a pad slot: the slot's previous command becomes unbound and Cmd leaves its old slot(s).
function AssignBinding(string Cmd, int Slot)
{
	local int i;

	if (Slot < 0 || Slot > 16)
		return;
	for (i = 0; i < 17; i++)
		if (ButtonBind[i] ~= Cmd)
			ButtonBind[i] = "";
	ButtonBind[Slot] = Cmd;
}

// 0 off, 1 low, 2 standard, 3 high
function ApplyAimPreset(int Level)
{
	switch (Level)
	{
		case 0: AimAssist = 0.0; break;
		case 1: AimAssist = 0.35; AimSlowdown = 0.30; AimMagnetism = 0.20; AimRange = 2500.0; AimCone = 5.0; break;
		case 2: AimAssist = 0.60; AimSlowdown = 0.50; AimMagnetism = 0.40; AimRange = 3000.0; AimCone = 6.0; break;
		case 3: AimAssist = 0.90; AimSlowdown = 0.70; AimMagnetism = 0.70; AimRange = 4000.0; AimCone = 9.0; break;
	}
}

function ResetToDefaults()
{
	local int i;

	bEnabled = true; TriggerThreshold = 0.30;
	LeftDeadzone = 0.20; RightDeadzone = 0.15; OuterDeadzone = 0.95;
	LookCurve = 1.80; MoveCurve = 1.00; LookSpeedYaw = 210.0; LookSpeedPitch = 140.0;
	bInvertY = false; WalkThreshold = 0.0;
	bLookRamp = true; RampTime = 0.40; RampMax = 1.60; RampThreshold = 0.90; RampDecay = 0.15;
	ApplyAimPreset(2);
	bAimAssistOnlyWhenFiring = false; bAimAssistWhileMoving = true;
	bRumble = true; RumbleScale = 1.0; RumbleFire = 0.6; RumbleDamage = 0.8;
	for (i = 0; i < 17; i++)
		ButtonBind[i] = "";
	ButtonBind[0] = "Jump"; ButtonBind[1] = "Duck"; ButtonBind[2] = "ActivateItem"; ButtonBind[3] = "NextWeapon";
	ButtonBind[4] = "ShowScores"; ButtonBind[6] = "ShowMenu"; ButtonBind[7] = "Duck"; ButtonBind[8] = "CenterView";
	ButtonBind[9] = "PrevWeapon"; ButtonBind[10] = "NextWeapon"; ButtonBind[11] = "NextWeapon"; ButtonBind[12] = "PrevWeapon";
	ButtonBind[15] = "AltFire"; ButtonBind[16] = "Fire";
}

defaultproperties
{
	bEnabled=True
	bDebug=False
	TriggerThreshold=0.30
	LeftDeadzone=0.20
	RightDeadzone=0.15
	OuterDeadzone=0.95
	LookCurve=1.80
	MoveCurve=1.00
	LookSpeedYaw=210.0
	LookSpeedPitch=140.0
	bInvertY=False
	WalkThreshold=0.00
	bLookRamp=True
	RampTime=0.40
	RampMax=1.60
	RampThreshold=0.90
	RampDecay=0.15
	AimAssist=0.60
	AimSlowdown=0.50
	AimMagnetism=0.40
	AimRange=3000.0
	AimCone=6.0
	bAimAssistOnlyWhenFiring=False
	bAimAssistWhileMoving=True
	ButtonBind(0)="Jump"
	ButtonBind(1)="Duck"
	ButtonBind(2)="ActivateItem"
	ButtonBind(3)="NextWeapon"
	ButtonBind(4)="ShowScores"
	ButtonBind(6)="ShowMenu"
	ButtonBind(7)="Duck"
	ButtonBind(8)="CenterView"
	ButtonBind(9)="PrevWeapon"
	ButtonBind(10)="NextWeapon"
	ButtonBind(11)="NextWeapon"
	ButtonBind(12)="PrevWeapon"
	ButtonBind(15)="AltFire"
	ButtonBind(16)="Fire"
	bRumble=True
	RumbleScale=1.00
	RumbleFire=0.60
	RumbleDamage=0.80
}
