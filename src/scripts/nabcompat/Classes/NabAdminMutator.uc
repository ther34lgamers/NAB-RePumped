//=============================================================================
// NabAdminMutator
//
// NAB RePumped compatibility package. In NAB's own Engine.u the PlayerPawn class held a number
// of admin commands that use DeathMatchGame and ShockWave. Engine cannot depend
// on those packages on the 469 engine, so Engine.PlayerPawn forwards the commands here
// (PlayerPawn.NabForward -> Mutate("NABADMIN <command> <argument>")).
//
// Ported from the original bodies in src/scripts/nabcompat/reference/. Behavioural changes:
//   * the calling player is the `Sender` parameter instead of `Self`;
//   * GetConfigString(..."bUseBotRebalance"...) (a NAB-engine native) is replaced by reading the
//     variable from the DeathMatchGame object directly.
//=============================================================================
class NabAdminMutator extends Mutator;


function Mutate(string MutateString, PlayerPawn Sender)
{
	local string Rest, Cmd, Arg;
	local int i;

	if ( Left(MutateString, 8) ~= "NABADMIN" )
	{
		Rest = Mid(MutateString, 9);
		i = InStr(Rest, " ");
		if ( i < 0 )
		{
			Cmd = Rest;
			Arg = "";
		}
		else
		{
			Cmd = Left(Rest, i);
			Arg = Mid(Rest, i + 1);
		}
		Run(Cmd, Arg, Sender);
		return;
	}
	if ( NextMutator != None )
		NextMutator.Mutate(MutateString, Sender);
}

function Run(string Cmd, string Arg, PlayerPawn P)
{
	if ( P == None )
		return;
	if ( Cmd ~= "PointLimit" )		PointLimit(P, int(Arg));
	else if ( Cmd ~= "BotBalance" )		BotBalance(P);
	else if ( Cmd ~= "BotRebalance" )	BotRebalance(P);
	else if ( Cmd ~= "Spectate" )		Spectate(P);
	else if ( Cmd ~= "Smite" )		Smite(P, Arg);
	else if ( Cmd ~= "SmiteAll" )		SmiteAll(P);
	else if ( Cmd ~= "AddTime" )		AddTime(P, int(Arg));
}

function PointLimit(PlayerPawn P, int NewLimit)
{
	local DeathMatchGame D;
	D = DeathMatchGame(Level.Game);
	if ( D == None )
		return;
	if ( NewLimit >= 0 )
	{
		if ( P.bAdmin || Level.Netmode == NM_Standalone )
		{
			D.FragLimit = NewLimit;
			P.ClientMessage("Setting point limit to " $ NewLimit);
			D.SaveConfig();
		}
	}
	else
		P.ClientMessage("Invalid value specified, use a non-negative integer");
}

function BotBalance(PlayerPawn P)
{
	local DeathMatchGame D;
	D = DeathMatchGame(Level.Game);
	if ( D == None )
		return;
	if ( P.bAdmin || Level.Netmode == NM_Standalone )
	{
		if ( !D.bUseBotRebalance )
		{
			P.ClientMessage("Bot rebalancing has been enabled");
			D.bUseBotRebalance = True;
			P.ClientMessage("Rebalancing bots...");
			D.RebalanceBots();
		}
		else
		{
			P.ClientMessage("Bot rebalancing has been disabled");
			D.bUseBotRebalance = False;
		}
		D.SaveConfig();
	}
}

function BotRebalance(PlayerPawn P)
{
	local DeathMatchGame D;
	D = DeathMatchGame(Level.Game);
	if ( D == None )
		return;
	if ( P.bAdmin || Level.Netmode == NM_Standalone )
	{
		P.ClientMessage("Rebalancing bots...");
		D.RebalanceBots();
	}
}

function Spectate(PlayerPawn P)
{
	local DeathMatchGame D;
	D = DeathMatchGame(Level.Game);
	if ( D == None )
		return;
	if ( D.bGameIsAfoot && (P.bAdmin || Level.NetMode == NM_StandAlone) )
	{
		if ( P.IsInState('PlayerSpectating') )
		{
			P.bHidden = false;
			P.ViewTarget = None;
			P.bBehindView = false;
			P.PlayerRestartState = 'PlayerWalking';
			P.GoToState('PlayerWaking');
			P.SetPhysics(PHYS_Falling);
			P.EyeHeight = P.default.EyeHeight;
			P.bHidden = False;
			P.Health = P.default.Health;
			P.Visibility = P.default.Visibility;
			Level.Game.AddDefaultInventory(P);
			P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " is no longer spectating", false);
		}
		else
		{
			P.bHidden = true;
			P.DropWhenKilled = None;

			Level.Game.DiscardInventory(P);
			P.PlayerRestartState = 'PlayerSpectating';
			P.GoToState('PlayerSpectating');
			P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " is now spectating", false);
		}
		if ( D.bUseBotRebalance )
			D.RebalanceBots();
	}
}

function Smite(PlayerPawn P, string Named)
{
	local DeathMatchGame D;
	local Pawn V;
	local ShockWave S;
	D = DeathMatchGame(Level.Game);

	if ( !P.bAdmin && (Level.Netmode != NM_Standalone) )
		return;
	if ( D != None && !D.bGameIsAfoot )
		return;

	for ( V = Level.PawnList; V != None; V = V.NextPawn )
		if ( V.bIsPlayer && (V.PlayerReplicationInfo.PlayerName ~= Named) && PlayerPawn(V) != None && !PlayerPawn(V).bAdmin )
		{
			if ( Level.Game.bTeamGame && (P.PlayerReplicationInfo.Team == V.PlayerReplicationInfo.Team) )
				P.ClientMessage("You can't smite a team member!",,true);
			else
			{
				V.Health = 1;
				S = P.Spawn(class'ShockWave', P,, V.Location);
				P.BroadcastMessage(V.PlayerReplicationInfo.PlayerName $ " was smote by " $ P.PlayerReplicationInfo.PlayerName $ ".", false);
			}
		}
}

function SmiteAll(PlayerPawn P)
{
	local DeathMatchGame D;
	local Pawn V;
	local ShockWave S;
	D = DeathMatchGame(Level.Game);

	if ( !P.bAdmin && (Level.Netmode != NM_Standalone) )
		return;
	if ( D != None && !D.bGameIsAfoot )
		return;

	for ( V = Level.PawnList; V != None; V = V.NextPawn )
		if ( V.bIsPlayer && PlayerPawn(V) != None && !PlayerPawn(V).bAdmin )
		{
			if ( Level.Game.bTeamGame && (P.PlayerReplicationInfo.Team != V.PlayerReplicationInfo.Team) )
			{
				V.Health = 1;
				S = P.Spawn(class'ShockWave', P,, V.Location);
			}
			else if ( !Level.Game.bTeamGame )
			{
				V.Health = 1;
				S = P.Spawn(class'ShockWave', P,, V.Location);
			}
		}
	P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " smote everyone.", false);
}

function AddTime(PlayerPawn P, int Amount)
{
	local DeathMatchGame D;
	D = DeathMatchGame(Level.Game);
	if ( !P.bAdmin && (Level.Netmode != NM_Standalone) )
		return;
	if ( D == None || Level.Game.bGameEnded )
	{
		P.ClientMessage("Invalid time value! Use a non-zero value from -60 to 60 minutes.",,true);
		return;
	}

	if ( (Amount <= 60) && (Amount > 0) )
	{
		if ( D.RemainingTime < 3600 )		// one hour is the maximum time limit
		{
			D.RemainingTime += (Amount * 60);
			if ( D.RemainingTime > 3599 )
			{
				D.RemainingTime = 3599;
				P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " set the time limit to the 60 minute maximum.", true);
			}
			else
				P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " added " $ Amount $ " minutes to the game", true);
		}
		else
			P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " set the time limit to the 60 minute maximum.", true);
	}
	else if ( (Amount <= -1) && (Amount >= -60) )
	{
		if ( D.RemainingTime > 0 )
		{
			D.RemainingTime += (Amount * 60);
			if ( D.RemainingTime < 0 )
			{
				D.RemainingTime = 1;
				P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " set the time limit to the 1 second minimum.", true);
			}
			else
				P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " subtracted " $ (-1 * Amount) $ " minutes from the game", true);
		}
		else
			P.BroadcastMessage(P.PlayerReplicationInfo.PlayerName $ " set the time limit to zero.", true);
	}
	else
		P.ClientMessage("Invalid time value! Use a non-zero value from -60 to 60 minutes.",,true);
}
