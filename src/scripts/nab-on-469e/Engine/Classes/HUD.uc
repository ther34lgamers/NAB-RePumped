//=============================================================================
// HUD: Superclass of the heads-up display.
//=============================================================================
class HUD extends Actor
	abstract
	native
	config(user);

//=============================================================================
// Variables.


var globalconfig int HudMode;
var globalconfig int Crosshair;
var() class<menu> MainMenuType;
var() string HUDConfigWindowType;
var color WhiteColor;
var Menu MainMenu;
var Mutator HUDMutator;
var PlayerPawn PlayerOwner;  // always the actual owner

struct HUDLocalizedMessage
{
	var Class<LocalMessage> Message;
	var int Switch;
	var PlayerReplicationInfo RelatedPRI_1;
	var PlayerReplicationInfo RelatedPRI_2;
	var Object OptionalObject;
	var float EndOfLife;

	var bool bIsString;
	var string StringMessage;
};

//=============================================================================
// Status drawing.

simulated event PreRender( canvas Canvas );
simulated event PostRender( canvas Canvas );
simulated function InputNumber(byte F);
simulated function ChangeHud(int d);
simulated function ChangeCrosshair(int d);
simulated function HideCrosshair();
simulated function DrawCrossHair( canvas Canvas, int StartX, int StartY);

//=============================================================================
// Messaging.

simulated function Message( PlayerReplicationInfo PRI, coerce string Msg, name N );
simulated function LocalizedMessage( class<LocalMessage> Message, optional int Switch, optional PlayerReplicationInfo RelatedPRI_1, optional PlayerReplicationInfo RelatedPRI_2, optional Object OptionalObject, optional string CriticalString );

simulated function SetWinnerSplash( bool bOnOff, string Moniker );       // NERF:DSL

simulated function PlayReceivedMessage( string S, string PName, ZoneInfo PZone )
{
	PlayerPawn(Owner).ClientMessage(S);
	if (PlayerPawn(Owner).bMessageBeep)
		PlayerPawn(Owner).PlayBeepSound();
}

// DisplayMessages is called by the Console in PostRender.
// It offers the HUD a chance to deal with messages instead of the
// Console.  Returns true if messages were dealt with.
simulated function bool DisplayMessages(canvas Canvas)
{
	return false;
}

// ---- restored from OldUnreal 469e (absent in NAB's older base) ----
function bool ProcessKeyEvent( int Key, int Action, FLOAT Delta )
{
	return false;
}

defaultproperties
{
      HudMode=0
      Crosshair=1
      MainMenuType=None
      HUDConfigWindowType="UMenu.UMenuHUDConfigCW"
      WhiteColor=(R=0,G=128,B=255,A=0)
      MainMenu=None
      HUDMutator=None
      PlayerOwner=None
      bHidden=True
      bAlwaysTick=True
      RemoteRole=ROLE_SimulatedProxy
}
