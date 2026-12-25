//=============================================================================
// NabClientGame: stand-in for Level.Game on network clients.
//
// A GameInfo only exists on the server (or standalone). NAB's HUD (NerfI.NerfHUD) reads
// Level.Game.bDeathMatch and DeathMatchGame(Level.Game).RemainingTime every frame, so on a
// network client the clock, score and standing never drew and the log filled with
// "Accessed None 'Game'". PlayerPawn spawns this class on a client when Level.Game is None.
// All start-up behaviour of the real game (mutators, stat log, game speed, timers) is
// disabled; only the clock is kept in step with the replicated GameReplicationInfo.
//=============================================================================
class NabClientGame extends NerfI.DeathMatchGame;

function PreBeginPlay()
{
}

function PostBeginPlay()
{
}

function Timer()
{
}

event Tick(float Delta)
{
	local PlayerPawn P;

	ForEach AllActors(class'PlayerPawn', P)
		if (P.GameReplicationInfo != None && Viewport(P.Player) != None)
		{
			RemainingTime = P.GameReplicationInfo.RemainingTime;
			return;
		}
}

defaultproperties
{
	bDeathMatch=True
	bHidden=True
	RemoteRole=ROLE_None
}
