//=============================================================================
// GameInfo.
//
// default game info is normal single player
//
//=============================================================================
class GameInfo extends Info
	native;

//-----------------------------------------------------------------------------
// Variables.





														// (cosine of max error to correct)







//##nerf WES


// Message classes.

// Mutator (for modifying actors as they enter the game)

// Default waterzone entry and exit effects

// What state a player should start in for this game type

// ReplicationInfo

// Server Log

// Statistics Logging

// Demo Information

// Server query info

// UTPG

// OldUnreal


//------------------------------------------------------------------------------
// Admin

// Admin account protection
//

// ---- NAB additions: appended after every 469 variable so native layout is unchanged ----
var int ItemGoals;  // Special game goals.
var int KillGoals;
var int SecretGoals;
var byte Difficulty;  // 0=easy, 1=medium, 2=hard, 3=very hard.
var() config bool bNoMonsters;  // Whether monsters are allowed in this play mode.
var() globalconfig bool bMuteSpectators;  // Whether spectators are allowed to speak.
var() config bool bHumansOnly;  // Whether non human player models are allowed.
var() bool bRestartLevel;
var() bool bPauseable;  // Whether the level is pauseable.
var() config bool bCoopWeaponMode;  // Whether or not weapons stay when picked up.
var() config bool bClassicDeathmessages;  // Weapon deathmessages if false.
var globalconfig bool bLowGore;  // Whether or not to reduce gore.
var bool bCanChangeSkin;  // Allow player to change skins in game.
var() bool bTeamGame;  // This is a teamgame.
var globalconfig bool bVeryLowGore;  // Greatly reduces gore.
var() globalconfig bool bNoCheating;  // Disallows cheating. Hehe.
var() globalconfig bool bAllowFOV;  // Allows FOV changes in net games
var() bool bDeathMatch;  // This game is some type of deathmatch (where players can respawn during gameplay)
var bool bGameEnded;  // set when game ends
var bool bOverTime;
var localized bool bAlternateMode;
var bool bCanViewOthers;
var globalconfig bool bExternalBatcher;
var() globalconfig float AutoAim;  // How much autoaiming to do (1 = none, 0 = always).
var() globalconfig float GameSpeed;  // Scale applied to game rate.
var float StartTime;
var() class<playerpawn> DefaultPlayerClass;
var() class<weapon> DefaultWeapon;  // Default weapon given to player at start.
var() globalconfig int MaxSpectators;  // Maximum number of spectators.
var int NumSpectators;  // Current number of spectators.
var() private globalconfig string AdminPassword;  // Password to receive bAdmin privileges.
var() private globalconfig string GamePassword;  // Password to enter game.
var() class<scoreboard> ScoreBoardType;  // Type of scoreboard this game uses.
var() class<menu> GameMenuType;  // Type of oldstyle game options menu to display.
var() string BotMenuType;  // Type of bot menu to display.
var() string RulesMenuType;  // Type of rules menu to display.
var() string SettingsMenuType;  // Type of settings menu to display.
var() string GameUMenuType;  // Type of Game dropdown to display.
var() string MultiplayerUMenuType;  // Type of Multiplayer dropdown to display.
var() string GameOptionsMenuType;  // Type of options dropdown to display.
var() class<hud> HUDType;  // HUD class this game uses.
var() class<MapList> MapListType;  // Maplist this game uses.
var() string MapPrefix;  // Prefix characters for names of maps for this game type.
var() string BeaconName;  // Identifying string used for finding LAN servers.
var() string SpecialDamageString;
var localized string SwitchLevelMessage;
var int SentText;
var localized string DefaultPlayerName;
var localized string LeftMessage;
var localized string FailedSpawnMessage;
var localized string FailedPlaceMessage;
var localized string FailedTeamMessage;
var localized string NameChangedMessage;
var localized string EnteredMessage;
var localized string GameName;
var localized string MaxedOutMessage;
var localized string WrongPassword;
var localized string NeedPassword;
var localized string IPBanned;
var() globalconfig int MaxPlayers;
var int NumPlayers;
var int CurrentID;
var class<LocalMessage> DeathMessageClass;
var class<LocalMessage> DMMessageClass;
var class<Mutator> MutatorClass;
var Mutator BaseMutator;
var Mutator DamageMutator;  // linked list of mutators which affect damage
var Mutator MessageMutator;  // linked list of mutators which get localized message queries
var class<ZoneInfo> WaterZoneType;
var name DefaultPlayerState;
var() class<GameReplicationInfo> GameReplicationInfoClass;
var GameReplicationInfo GameReplicationInfo;
var globalconfig string ServerLogName;
var StatLog LocalLog;
var StatLog WorldLog;
var globalconfig bool bLocalLog;
var globalconfig bool bWorldLog;
var globalconfig bool bBatchLocal;
var bool bLoggingGame;  // Does this gametype log?
var string LocalLogFileName;
var string WorldLogFileName;
var class<StatLog> StatLogClass;
var globalconfig int DemoBuild;
var globalconfig int DemoHasTuts;
var string EnabledMutators;
var globalconfig float PlayerViewDelay;
var globalconfig float PlayerSpeechDelay;
var globalconfig float PlayerTauntDelay;
var config float MinFOV;
var config float MaxFOV;
var config int MaxNameChanges;
var globalconfig int NoLockdown;  // Disables minigun and pulsegun lockdown. 1 = Like CB12/UTPure (no momentum transfer at all) - 2 = Like LCWeapons (nullify small momentum transfers but allow big transfers such as the initial pushback)
var config bool bFixMultiWeaponBug;
var config bool bFixFeignDeathZoomBug;
var globalconfig bool bLogAdminActions;
var globalconfig float LoginDelaySeconds;  // Seconds after unsuccessful login before allowing another attempt
var globalconfig int MaxLoginAttempts;  // Maximum number of unsuccessful logins from a player before taking action
var globalconfig enum ELoginAction
{	DO_Nothing,			
	DO_Log,				
	DO_DisableLogin,	
	DO_KickPlayer,		
	DO_KickBanPlayer 	
} ActionToTake;  // Do nothing (standard)
var() globalconfig string IPPolicies[255];
var() bool bDenyBonusPoints;  // True to turn off the bonus 25 and 100 points for hits and headhots.
var() bool bDenyHeadStomps;  // True to turn off the 1 point health loss for headstomps.
var() bool bAllowGoombaStomps;  // True to turn on instakills for headstomps.
var() bool bDenyLozenges;  // True to stop players from ever dropping point pickup lozenges.
var bool Goldspawned;
var globalconfig bool bFastWeaponSwitch;  // Whether or not to have fast weapon switch.
var() bool bForceRespawn;
var int QueueCount;
var PlayerPawn RespawnQueue[64];
var() bool bCareerMode;
var int NabClockSync;   // NAB RePumped: counter for NabSyncClock (appended last: native layout)
var int NabHeldTime;    // NAB RePumped: the match clock held by NabHoldClock until the start buzzer (appended last: native layout)

function AdminLogin( PlayerPawn P, string Password )
{
	if (AdminPassword == "")
		return;

	if (Password == AdminPassword)
	{
		P.bAdmin = True;
		P.bSuperAdmin = True;
		P.PlayerReplicationInfo.bAdmin = P.bAdmin;
		if (bLogAdminActions)
			log(P.PlayerReplicationInfo.PlayerName@"logged in as administrator from"@P.GetPlayerNetworkAddress(),'Admin');
		else Log("Administrator logged in.");
		BroadcastMessage( P.PlayerReplicationInfo.PlayerName@"became a server administrator." );
	}
}

function AdminLogout( PlayerPawn P )
{
	local float OldScore;
	if (AdminPassword == "")
		return;

	if (P.bAdmin)
	{
		P.bAdmin = False;
		P.bSuperAdmin = False;
		P.PlayerReplicationInfo.bAdmin = P.bAdmin;
		if ( P.ReducedDamageType == 'All' )
			P.ReducedDamageType = '';
		P.StartWalk();
		OldScore = P.PlayerReplicationInfo.Score;
		P.Suicide();
		P.PlayerReplicationInfo.Score = OldScore;
		if (bLogAdminActions)
			log(P.PlayerReplicationInfo.PlayerName@"logged out as administrator.");
		else Log("Administrator logged out.");
		BroadcastMessage( P.PlayerReplicationInfo.PlayerName@"gave up administrator abilities." );
	}
}

//------------------------------------------------------------------------------
// Engine notifications.

function PreBeginPlay()
{
	// NAB RePumped: loading NabCompat binds its native module (natives 737-740 that NAB's own Core.dll
	// provided: Get/SetConfigString, Get/SetTrace) before any NAB script calls them (InitGame, menus).
	DynamicLoadObject("NabCompat.NabNatives", class'Class', true);

	StartTime = 0;
	SetTimer(1.0, true);
	SetGameSpeed(GameSpeed);
	Level.bNoCheating = bNoCheating;
	Level.bAllowFOV = bAllowFOV;

	// Make sure MaxFOV cannot be set below MinFOV,
	// Also make sure we have valid values
	MinFOV = FClamp(MinFOV, 1.0, 130.0);
	MaxFOV = FClamp(MaxFOV, MinFOV, 170.0);

	if (GameReplicationInfoClass != None)
		GameReplicationInfo = Spawn(GameReplicationInfoClass);
	else
		GameReplicationInfo = Spawn(class'GameReplicationInfo');
	InitGameReplicationInfo();
}

function PostBeginPlay()
{
	local ZoneInfo W;

	if ( bVeryLowGore )
		bLowGore = true;

	if ( WaterZoneType != None )
	{
		ForEach AllActors(class'ZoneInfo', W )
			if ( W.bWaterZone )
			{
				if( W.EntryActor == None )
					W.EntryActor = WaterZoneType.Default.EntryActor;
				if( W.ExitActor == None )
					W.ExitActor = WaterZoneType.Default.ExitActor;
				if( W.EntrySound == None )
					W.EntrySound = WaterZoneType.Default.EntrySound;
				if( W.ExitSound == None )
					W.ExitSound = WaterZoneType.Default.ExitSound;
			}
	}

	// Setup local statistics logging.
	InitLogging();

	Super.PostBeginPlay();
}

function InitLogging()
{
	local Mutator M;

	if (bLocalLog && bLoggingGame)
	{
		Log("Initiating local logging...");
		LocalLog = spawn(class'StatLogFile');
		LocalLog.bWorld = False;
		LocalLog.StartLog();
		LocalLog.LogStandardInfo();
		LocalLog.LogServerInfo();
		LocalLog.LogMapParameters();
		for (M = BaseMutator; M != None; M = M.NextMutator)
			LocalLog.LogMutator(M);
		LogGameParameters(LocalLog);
		LocalLogFileName = LocalLog.GetLogFileName();
	}

	// Setup world statistics logging.
	if ((Level.NetMode != NM_DedicatedServer) && (Level.NetMode != NM_ListenServer))
		return;

	if (bWorldLog && bLoggingGame)
	{
		Log("Initiating world logging...");
		WorldLog = spawn(class'StatLogFile');
		WorldLog.bWorld = True;
		WorldLog.StartLog();
		WorldLog.LogStandardInfo();
		WorldLog.LogServerInfo();
		WorldLog.LogMapParameters();
		WorldLog.InitialCheck(Self);
		for (M = BaseMutator; M != None; M = M.NextMutator)
			WorldLog.LogMutator(M);
		LogGameParameters(WorldLog);
		WorldLogFileName = WorldLog.GetLogFileName();
	}
}

function Timer()
{
	local int i;
	
	SentText = 0;
	
	QueueCount++;
	
	if(QueueCount > 3)
	{
		if((bDeathMatch) && (bForceRespawn))
		{
			for(i = 0; i < 64; i++)
			{
				if((RespawnQueue[i] != none) && (RespawnQueue[i].Health <= 0) && (!RespawnQueue[i].IsInState('PlayerSpectating')) && (!RespawnQueue[i].IsInState('PlayerSpecialSpectating')))
				{
					RespawnQueue[i].Fire();
					RespawnQueue[i] = none;
				}
			}
		}
		
		QueueCount = 0;
	}

	NabSyncClock(NabHoldClock());
}

// NAB RePumped: NAB's match clock starts with the match. NerfI.DeathMatchGame.Timer counts RemainingTime down every
// second from the moment the level loads, while the StartGun only lets the players go (bGameIsAfoot) after its
// announcement and buzzer (in multiplayer after a further 25 s countdown), so up to half a minute of a match was gone
// before it began. Until the buzzer, add back the second that DeathMatchGame.Timer is about to take off (it calls this
// Timer first, through Super.Timer, and counts down only while the game is in progress, not ended, and time is left).
// Games without a StartGun are afoot from the first login; other game classes have no bGameIsAfoot and are not touched.
// Returns true while the clock is held.
function bool NabHoldClock()
{
	local int T;

	if ( !(GetPropertyText("bGameIsAfoot") ~= "False") || (GetPropertyText("bGameEnded") ~= "True")
		|| !(GetPropertyText("bGameInProgress") ~= "True") )
		return false;
	T = int(GetPropertyText("RemainingTime"));
	if ( T <= 0 )
		return false;
	// NabHeldTime + 1: last second's addition was not counted down (a game class whose Timer does not count): keep it.
	// Any other value is the first held second or a deliberate change (AddTime): hold that.
	if ( T != NabHeldTime + 1 )
		NabHeldTime = T;
	SetPropertyText("RemainingTime", string(NabHeldTime + 1));
	return true;
}

// NAB RePumped: NAB's match clock (NerfI.DeathMatchGame.RemainingTime) only exists on the server, so network clients
// never had a clock (NAB's own HUD code notes this as a FIXME). Publish it through the replicated GameReplicationInfo:
// RemainingTime reaches clients that join later, RemainingMinute re-syncs the clients' local countdown.
// bHeld: the match has not started yet (NabHoldClock): publish the held time and stop the clients' countdown.
function NabSyncClock(optional bool bHeld)
{
	local string S;
	local int T;

	if ( (GameReplicationInfo == None) || (Level.NetMode == NM_Standalone) )
		return;
	S = GetPropertyText("RemainingTime");
	if ( S == "" )
		return;
	T = int(S);
	if ( bHeld )
		T = NabHeldTime;
	GameReplicationInfo.RemainingTime = T;
	GameReplicationInfo.bStopCountDown = bHeld || (T <= 0);
	NabClockSync++;
	if ( NabClockSync >= 5 )
	{
		NabClockSync = 0;
		GameReplicationInfo.RemainingMinute = T;
	}
}

// Called when game shutsdown.
event GameEnding()
{
log( self$" gameending" );
	if (LocalLog != None)
	{
		LocalLog.LogGameEnd("serverquit");
		LocalLog.StopLog();
		LocalLog.Destroy();
		LocalLog = None;
	}

	if (WorldLog != None)
	{
		WorldLog.LogGameEnd("serverquit");
		WorldLog.StopLog();
		WorldLog.Destroy();
		WorldLog = None;
	}
}

//------------------------------------------------------------------------------
// Replication

function InitGameReplicationInfo()
{
	GameReplicationInfo.bTeamGame = bTeamGame;
	GameReplicationInfo.GameName = GameName;
	GameReplicationInfo.bClassicDeathmessages = bClassicDeathmessages;
}

native function string GetNetworkNumber();

//------------------------------------------------------------------------------
// Game Querying.

function string GetInfo()
{
	local string ResultSet;

	// World logging
	if (WorldLog != None)
		ResultSet = "\\worldlog\\true";
	else
		ResultSet = "\\worldlog\\false";

	// World logging activated
	if ( WorldLog != None )
		ResultSet $= "\\wantworldlog\\true";
	else
		ResultSet $= "\\wantworldlog\\false";

	return ResultSet;
}

// OldUnreal: moved into C++ because this can cause heavy lag spikes on the server if we don't do it efficiently
// See OldUnreal/UnrealTournamentPatches/issues/1218
native function string GetMutatorList();

function string GetRules()
{
    local string ResultSet;
	
	if( EnabledMutators == "" )
	{
        EnabledMutators = GetMutatorList();
	    if(EnabledMutators == "")
	        EnabledMutators = " ";		
    }	

	// utpg: mutator/browser fix begin
	if(EnabledMutators != " ")
		ResultSet = "\\mutators\\"$EnabledMutators;
		
	// utpg: mutator/browser fix end
	ResultSet $= "\\listenserver\\"$string(Level.NetMode==NM_ListenServer)
			  $  "\\password\\"$string(GamePassword!="");

	return ResultSet;
}

// Return the server's port number.
function int GetServerPort()
{
	return int(class'InternetInfo'.static.GetPort( Level.GetAddressURL() ));
}

function bool SetPause( BOOL bPause, PlayerPawn P )
{
	if ( BaseMutator.HandlePauseRequest(P) )
		return true;

	if( bPauseable || P.bAdmin || Level.Netmode==NM_Standalone )
	{
		if( bPause )
			Level.Pauser=P.PlayerReplicationInfo.PlayerName;
		else
			Level.Pauser="";
		return True;
	}
	else
		return False;
}

//------------------------------------------------------------------------------
// Stat Logging.

function LogGameParameters(StatLog StatLog)
{
	if (StatLog == None)
		return;

	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"GameName"$Chr(9)$GameName);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"GameClass"$Chr(9)$Class);// <-- Move to c++
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"GameVersion"$Chr(9)$Level.EngineVersion);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MinNetVersion"$Chr(9)$Level.MinNetVersion);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"NoMonsters"$Chr(9)$bNoMonsters);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MuteSpectators"$Chr(9)$bMuteSpectators);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"HumansOnly"$Chr(9)$bHumansOnly);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"WeaponsStay"$Chr(9)$bCoopWeaponMode);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"ClassicDeathmessages"$Chr(9)$bClassicDeathmessages);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"LowGore"$Chr(9)$bLowGore);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"VeryLowGore"$Chr(9)$bVeryLowGore);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"TeamGame"$Chr(9)$bTeamGame);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"GameSpeed"$Chr(9)$int(GameSpeed*100));
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MaxSpectators"$Chr(9)$MaxSpectators);
	StatLog.LogEventString(StatLog.GetTimeStamp()$Chr(9)$"game"$Chr(9)$"MaxPlayers"$Chr(9)$MaxPlayers);
}

//------------------------------------------------------------------------------
// Game parameters.

//
// Set gameplay speed.
//
function SetGameSpeed( Float T )
{
	GameSpeed = FMax(T, 0.1);
	Level.TimeDilation = GameSpeed;
	SetTimer(Level.TimeDilation, true);
	Level.SetupTimer();
}

static function ResetGame();

//
// Called after setting low or high detail mode.
//
event DetailChange()
{
	local Actor A;
	local Zoneinfo Z;

	if( !Level.bHighDetailMode )
	{
		foreach AllActors(class'Actor', A)
		{
			if( A.bHighDetail && !A.bGameRelevant )
				A.Destroy();
		}
	}
	foreach AllActors(class'ZoneInfo', Z)
		Z.LinkToSkybox();
}

//
// Return whether an actor should be destroyed in
// this type of game.
//
function bool IsRelevant( actor Other )
{
	local byte bSuperRelevant;

	// let the mutators mutate the actor or choose to remove it
	if ( BaseMutator.AlwaysKeep(Other) )
		return true;
	if ( BaseMutator.IsRelevant(Other, bSuperRelevant) )
	{
		if ( bSuperRelevant == 1 ) // mutator wants to override any logic in here
			return true;
	}
	else return false;

	if
	(	(Difficulty==0 && !Other.bDifficulty0 )
	||  (Difficulty==1 && !Other.bDifficulty1 )
	||  (Difficulty==2 && !Other.bDifficulty2 )
	||  (Difficulty==3 && !Other.bDifficulty3 )
	||  (!Other.bSinglePlayer && (Level.NetMode==NM_Standalone) )
	||  (!Other.bNet && ((Level.NetMode == NM_DedicatedServer) || (Level.NetMode == NM_ListenServer)) )
	||  (!Other.bNetSpecial  && (Level.NetMode==NM_Client)) )
		return False;

	if( bNoMonsters && (Pawn(Other) != None) && !Pawn(Other).bIsPlayer )
		return False;

	if( FRand() > Other.OddsOfAppearing )
		return False;

    // Update the level info goal counts.
    if( Other.bIsSecretGoal )
       SecretGoals++;

    if( Other.bIsItemGoal )
       ItemGoals++;

    if( Other.bIsKillGoal )
       KillGoals++;

	return True;
}

//------------------------------------------------------------------------------
// Player start functions

//
// Grab the next option from a string.
//
function bool GrabOption( out string Options, out string Result )
{
	if( Left(Options,1)=="?" )
	{
		// Get result.
		Result = Mid(Options,1);
		if( InStr(Result,"?")>=0 )
			Result = Left( Result, InStr(Result,"?") );

		// Update options.
		Options = Mid(Options,1);
		if( InStr(Options,"?")>=0 )
			Options = Mid( Options, InStr(Options,"?") );
		else
			Options = "";

		return true;
	}
	else return false;
}

//
// Break up a key=value pair into its key and value.
//
function GetKeyValue( string Pair, out string Key, out string Value )
{
	if( InStr(Pair,"=")>=0 )
	{
		Key   = Left(Pair,InStr(Pair,"="));
		Value = Mid(Pair,InStr(Pair,"=")+1);
	}
	else
	{
		Key   = Pair;
		Value = "";
	}
}

//
// See if an option was specified in the options string.
//
function bool HasOption( string Options, string InKey )
{
	local string Pair, Key, Value;
	while( GrabOption( Options, Pair ) )
	{
		GetKeyValue( Pair, Key, Value );
		if( Key ~= InKey )
			return true;
	}
	return false;
}

//
// Find an option in the options string and return it.
//
function string ParseOption( string Options, string InKey )
{
	local string Pair, Key, Value;
	while( GrabOption( Options, Pair ) )
	{
		GetKeyValue( Pair, Key, Value );
		if( Key ~= InKey )
			return Value;
	}
	return "";
}

//
// Initialize the game.
//warning: this is called before actors' PreBeginPlay.
//
event InitGame( string Options, out string Error )
{
	local string InOpt, LeftOpt;
	local int pos;
	local class<Mutator> MClass;

	log( "InitGame:" @ Options );

//	MaxPlayers = GetIntOption( Options, "MaxPlayers", MaxPlayers );
//##nerf WES
// Getting MaxPlayers from the PDA.
	MaxPlayers = GetIntOption( "NerfMenu.NerfPDASetupScreenServer", "MaxPlayers", MaxPlayers );

	InOpt = ParseOption( Options, "Difficulty" );
	if( InOpt != "" )
	{
//		log(class$ " WES: InitGame Difficulty for InOpt" @InOpt);
		Difficulty = int(InOpt);
	}

	InOpt = ParseOption( Options, "AdminPassword");
	if( InOpt!="" )
		AdminPassword = InOpt;

	InOpt = ParseOption( Options, "GameSpeed");
	if( InOpt != "" )
	{
		log("GameSpeed"@InOpt);
		SetGameSpeed(float(InOpt));
	}

	BaseMutator = spawn(MutatorClass);
	log("Base Mutator is "$BaseMutator);
	InOpt = ParseOption( Options, "Mutator");
	if ( InOpt != "" )
	{
		log("Mutators"@InOpt);
		while ( InOpt != "" )
		{
			pos = InStr(InOpt,",");
			if ( pos > 0 )
			{
				LeftOpt = Left(InOpt, pos);
				InOpt = Right(InOpt, Len(InOpt) - pos - 1);
			}
			else
			{
				LeftOpt = InOpt;
				InOpt = "";
			}
			log("Add mutator "$LeftOpt);
			MClass = class<Mutator>(DynamicLoadObject(LeftOpt, class'Class'));
			BaseMutator.AddMutator(Spawn(MClass));
		}
	}

	InOpt = ParseOption( Options, "GamePassword");
	if( InOpt != "" )
	{
		GamePassWord = InOpt;
		log( "GamePassword" @ InOpt );
	}

	InOpt = ParseOption( Options, "LocalLog");
	if( InOpt ~= "true" )
		bLocalLog = True;

	InOpt = ParseOption( Options, "WorldLog");
	if( InOpt ~= "true" )
		bWorldLog = True;
}

//
// Return beacon text for serverbeacon.
//
event string GetBeaconText()
{
	return
		Level.ComputerName
	$	" "
	$	Left(Level.Title,24)
	$	" "
	$	BeaconName
	$	" "
	$	NumPlayers
	$	"/"
	$	MaxPlayers;
}

//
// Optional handling of ServerTravel for network games.
//
function ProcessServerTravel( string URL, bool bItems )
{
	local string ClientURL;
	local PlayerPawn P, LocalPlayer;

	if (LocalLog != None)
	{
		LocalLog.LogGameEnd("mapchange");
		LocalLog.StopLog();
		LocalLog.Destroy();
		LocalLog = None;
	}

	if (WorldLog != None)
	{
		WorldLog.LogGameEnd("mapchange");
		WorldLog.StopLog();
		WorldLog.Destroy();
		WorldLog = None;
	}

	// Notify clients we're switching level and give them time to receive.
	// We call PreClientTravel directly on any local PlayerPawns (ie listen server)

	if ( Level.NetMode == NM_Standalone )
	{
		foreach AllActors( class'PlayerPawn', P )
			break;
		if ( P != None )
		{
			if ( P.bMatriculate )
				P.ConsoleCommand("exit");
		}
	}


	log("ProcessServerTravel:"@URL);
	ClientURL = Repl( URL, "?listen", "", false);
	foreach AllActors( class'PlayerPawn', P )
		if( NetConnection(P.Player)!=None )
			P.ClientTravel( ClientURL, TRAVEL_Relative, bItems );
		else
			P.PreClientTravel();

	// Switch immediately if not networking.
	if( Level.NetMode!=NM_DedicatedServer && Level.NetMode!=NM_ListenServer )
		Level.NextSwitchCountdown = 0.0;
}

function bool AtCapacity(string Options)
{
	return ( (MaxPlayers>0) && (NumPlayers>=MaxPlayers) );
}

//
// Accept or reject a player on the server.
// Fails login if you set the Error to a non-empty string.
//
event PreLogin
(
	string Options,
	string Address,
	out string Error,
	out string FailCode
)
{
	// Do any name or password or name validation here.
	local string InPassword;

//log ( self$" -DSL- prelogin with options = "$Options );
	Error="";
	InPassword = ParseOption( Options, "Password" );
	if( (Level.NetMode != NM_Standalone) && AtCapacity(Options) )
	{
		Error=MaxedOutMessage;
	}
	else if
	(	GamePassword!=""
	&&	caps(InPassword)!=caps(GamePassword)
	&&	(AdminPassword=="" || caps(InPassword)!=caps(AdminPassword)) )
	{
		if( InPassword == "" )
			Error = NeedPassword;
		else
			Error = WrongPassword;
	}

	if(!CheckIPPolicy(Address))
		Error = IPBanned;
}

function bool CheckIPPolicy(string Address)
{
	local int i, j, LastMatchingPolicy;
	local string Policy, Mask;
	local bool bAcceptAddress, bAcceptPolicy;

	// strip port number
	Address = class'InternetInfo'.static.StripPort(Address);

	bAcceptAddress = True;
	for(i=0; i<ArrayCount(IPPolicies) && IPPolicies[i] != ""; i++)
	{
		j = InStr(IPPolicies[i], ",");
		if(j==-1)
			continue;
		Policy = Left(IPPolicies[i], j);
		Mask = Mid(IPPolicies[i], j+1);
		if(Policy ~= "ACCEPT")
			bAcceptPolicy = True;
		else
		if(Policy ~= "DENY")
			bAcceptPolicy = False;
		else
			continue;

		j = InStr(Mask, "*");
		if(j != -1)
		{
			if(Left(Mask, j) == Left(Address, j))
			{
				bAcceptAddress = bAcceptPolicy;
				LastMatchingPolicy = i;
			}
		}
		else
		{
			if(Mask == Address)
			{
				bAcceptAddress = bAcceptPolicy;
				LastMatchingPolicy = i;
			}
		}
	}

	if(!bAcceptAddress)
		Log("Denied connection for "$Address$" with IP policy "$IPPolicies[LastMatchingPolicy]);

	return bAcceptAddress;
}

function int GetIntOption( string Options, string ParseString, int CurrentValue)
{
	local string InOpt;

	InOpt = ParseOption( Options, ParseString );
	if ( InOpt != "" )
	{
		log(ParseString@InOpt);
		return int(InOpt);
	}
	return CurrentValue;
}

//
// Log a player in.
// Fails login if you set the Error string.
// PreLogin is called before Login, but significant game time may pass before
// Login is called, especially if content is downloaded.
//
event playerpawn Login
(
	string Portal,
	string Options,
	out string Error,
	class<playerpawn> SpawnClass
)
{
	local NavigationPoint StartSpot;
	local PlayerPawn      NewPlayer, TestPlayer;
	local Pawn            PawnLink;
	local string          InName, InPassword, InSkin, InFace, InChecksum;
	local byte            InTeam;

//log( self$" -DSL- regular login of "$SpawnClass$" with errstr = "$Error );
	// Make sure there is capacity. (This might have changed since the PreLogin call).
	if ( Level.NetMode != NM_Standalone )
	{
		if ( ClassIsChildOf(SpawnClass, class'Spectator') )
		{
			if ( NumSpectators >= MaxSpectators )
			{
				Error=MaxedOutMessage;
				return None;
			}
		}
		else if ( (MaxPlayers>0) && (NumPlayers>=MaxPlayers) )
		{
			Error=MaxedOutMessage;
			return None;
		}
	}
	
	BaseMutator.ModifyLogin(SpawnClass, Portal, Options);

//log( self$" -DSL- regular login at options" );
	// Get URL options.
	InName     = Left(ParseOption ( Options, "Name"), 20);
	InTeam     = GetIntOption( Options, "Team", 255 ); // default to "no team"
	InPassword = ParseOption ( Options, "Password" );
	InSkin	   = ParseOption ( Options, "Skin"    );
	InFace     = ParseOption ( Options, "Face"    );
	log( "Login:" @ InName );
	if( InPassword != "" )
		log( "Password"@InPassword );

	// Find a start spot.
	StartSpot = FindPlayerStart( None, InTeam, Portal );

//log( self$" -DSL- regular login at playerstart of "$StartSpot );
	if( StartSpot == None )
	{
		Error = FailedPlaceMessage;
		return None;
	}

	// Try to match up to existing unoccupied player in level,
	// for savegames and coop level switching.
	for( PawnLink=Level.PawnList; PawnLink!=None; PawnLink=PawnLink.NextPawn )
	{
		TestPlayer = PlayerPawn(PawnLink);
		if
		(	TestPlayer!=None
		&&	TestPlayer.Player==None )
		{
			if
			(	(Level.NetMode==NM_Standalone)
			||	(TestPlayer.PlayerReplicationInfo.PlayerName~=InName && TestPlayer.Password~=InPassword) )
			{
				// Found matching unoccupied player, so use this one.
				NewPlayer = TestPlayer;
				break;
			}
		}
	}

//log( self$" -DSL- regular login at spawn newplayer" );
	// In not found, spawn a new player.
	if( NewPlayer==None )
	{
		// Make sure this kind of player is allowed.
		if ( (bHumansOnly || Level.bHumansOnly) && !SpawnClass.Default.bIsHuman
			&& !ClassIsChildOf(SpawnClass, class'Spectator') )
			SpawnClass = DefaultPlayerClass;

		NewPlayer = Spawn(SpawnClass,,,StartSpot.Location,StartSpot.Rotation);
//log( self$" -DSL- newplayer = "$NewPlayer );
		if( NewPlayer!=None )
			NewPlayer.ViewRotation = StartSpot.Rotation;
	}

	// Handle spawn failure.
	if( NewPlayer == None )
	{
		log("Couldn't spawn player at "$StartSpot);
		Error = FailedSpawnMessage;
		return None;
	}

//##nerf WES
// Don't need to call ChangeTeam since it's not a TeamGame
/*
	NewPlayer.static.SetMultiSkin(NewPlayer, InSkin, InFace, InTeam);

	log(class$ " WES: GameInfo Player login got call");

	if ( !ChangeTeam(newPlayer, InTeam) )
	{
		Error = FailedTeamMessage;
		return None;
	}
*/
	if( NewPlayer.IsA('Spectator') && (Level.NetMode == NM_DedicatedServer) )
		NumSpectators++;

//log( self$" -DSL- regular login at admin priv" );
	// Init player's administrative privileges
	NewPlayer.Password = InPassword;
	NewPlayer.bAdmin = AdminPassword!="" && caps(InPassword)==caps(AdminPassword);
	if( NewPlayer.bAdmin )
		log( "Administrator logged in" );

	// Init player's information.
	NewPlayer.ClientSetRotation(NewPlayer.Rotation);
	if( InName=="" )
		InName=DefaultPlayerName;
	if( Level.NetMode!=NM_Standalone || NewPlayer.PlayerReplicationInfo.PlayerName==DefaultPlayerName )
		ChangeName( NewPlayer, InName, false );

	// Init player's replication info
	NewPlayer.GameReplicationInfo = GameReplicationInfo;

	// If we are a server, broadcast a welcome message.
	if( Level.NetMode==NM_DedicatedServer || Level.NetMode==NM_ListenServer )
		BroadcastMessage( NewPlayer.PlayerReplicationInfo.PlayerName$EnteredMessage, false );

	// Teleport-in effect.
	StartSpot.PlayTeleportEffect( NewPlayer, true );

	// Set the player's ID.
	NewPlayer.PlayerReplicationInfo.PlayerID = CurrentID++;

	// Log it.
	if ( LocalLog != None )
		LocalLog.LogPlayerConnect(NewPlayer);
	if ( WorldLog != None )
		WorldLog.LogPlayerConnect(NewPlayer);

	if ( !NewPlayer.IsA('Spectator') )
		NumPlayers++;
//log( self$" -DSL- regular login of "$newPlayer$" in a game of "$GameName );

	return newPlayer;
}

//
// Called after a successful login. This is the first place
// it is safe to call replicated functions on the PlayerPawn.
//
event PostLogin( playerpawn NewPlayer )
{
	local Pawn P;
	// Start player's music.
	NewPlayer.ClientSetMusic( Level.Song, Level.SongSection, Level.CdTrack, MTRAN_Fade );
	if ( Level.NetMode != NM_Standalone )
	{
		// replicate skins
		for ( P=Level.PawnList; P!=None; P=P.NextPawn )
			if ( P.bIsPlayer && (P != NewPlayer) )
			{
				if ( P.bIsMultiSkinned )
					NewPlayer.ClientReplicateSkins(P.MultiSkins[0], P.MultiSkins[1], P.MultiSkins[2], P.MultiSkins[3]);
				else
					NewPlayer.ClientReplicateSkins(P.Skin);

				if ( (P.PlayerReplicationInfo != None) && P.PlayerReplicationInfo.bWaitingPlayer && P.IsA('PlayerPawn') )
				{
					if ( NewPlayer.bIsMultiSkinned )
						PlayerPawn(P).ClientReplicateSkins(NewPlayer.MultiSkins[0], NewPlayer.MultiSkins[1], NewPlayer.MultiSkins[2], NewPlayer.MultiSkins[3]);
					else
						PlayerPawn(P).ClientReplicateSkins(NewPlayer.Skin);
				}
			}
	}

	// Set all expoit limits
	NewPlayer.ViewDelay = PlayerViewDelay;
	NewPlayer.SpeechDelay = PlayerSpeechDelay;
	NewPlayer.TauntDelay = PlayerTauntDelay;
	NewPlayer.MinFOV = Max( MinFOV, 1 );
	NewPlayer.MaxFOV = Min( MaxFOV, 170 );
	NewPlayer.MaxNameChanges = MaxNameChanges;
}

//
// Add bot to game.
//
function bool AddBot();
function bool ForceAddBot();

//
// Pawn exits.
//
function Logout( pawn Exiting )
{
	local bool bMessage;

	bMessage = true;
	if ( Exiting.IsA('PlayerPawn') )
	{
		if ( Exiting.IsA('Spectator') )
		{
			bMessage = false;
			if ( Level.NetMode == NM_DedicatedServer )
				NumSpectators--;
		}
		else
			NumPlayers--;
	}
	if( bMessage && (Level.NetMode==NM_DedicatedServer || Level.NetMode==NM_ListenServer) )
		BroadcastMessage( Exiting.PlayerReplicationInfo.PlayerName$LeftMessage, false );

	if ( LocalLog != None )
		LocalLog.LogPlayerDisconnect(Exiting);
	if ( WorldLog != None )
		WorldLog.LogPlayerDisconnect(Exiting);
}

//
// Examine the passed player's inventory, and accept or discard each item.
// AcceptInventory needs to gracefully handle the case of some inventory
// being accepted but other inventory not being accepted (such as the default
// weapon).  There are several things that can go wrong: A weapon's
// AmmoType not being accepted but the weapon being accepted -- the weapon
// should be killed off. Or the player's selected inventory item, active
// weapon, etc. not being accepted, leaving the player weaponless or leaving
// the HUD inventory rendering messed up (AcceptInventory should pick another
// applicable weapon/item as current).
//
event AcceptInventory( Pawn PlayerPawn)
{
	//default accept all inventory except default weapon (spawned explicitly)

	// Initialize the inventory.
	AddDefaultInventory( PlayerPawn );

	log( "All inventory from" @ PlayerPawn.PlayerReplicationInfo.PlayerName @ "is accepted" );
}

//
// Spawn any default inventory for the player.
//
function AddDefaultInventory( pawn PlayerPawn )
{
	local Weapon newWeapon;
	local class<Weapon> WeapClass;
	local PointPickup Pp;

	PlayerPawn.JumpZ = PlayerPawn.Default.JumpZ * PlayerJumpZScaling();
	
	if(!bDenyLozenges)
	{ 
	//##nerf WES
	// Give all the players a Pointpickup to drop when they die.	
		Pp = Spawn(class'PointPickup',,, PlayerPawn.Location);
		if (Pp != None)
		{
			Pp.bHeldItem = true;
			Pp.GiveTo( PlayerPawn );
			PlayerPawn.Pointpickup=pp;
		}
	}
	if( PlayerPawn.IsA('Spectator') )
		return;
	BaseMutator.ModifyPlayer(PlayerPawn);

	// Spawn default weapon.
	WeapClass = BaseMutator.MutatedDefaultWeapon();
	if( WeapClass==None || PlayerPawn.FindInventoryType(WeapClass)!=None )
		return;

	newWeapon = Spawn(WeapClass);
	if( newWeapon != None )
	{
		newWeapon.Instigator = PlayerPawn;
		newWeapon.BecomeItem();
		PlayerPawn.AddInventory(newWeapon);
		newWeapon.BringUp();
		newWeapon.GiveAmmo(PlayerPawn);
		newWeapon.SetSwitchPriority(PlayerPawn);
		newWeapon.WeaponSet(PlayerPawn);
	}
}

// DSL: dummy stub for training games and end game pauses
function GamePlaySound( sound S );
function CeasePlay();
function EquipPlayer( pawn Player );
//
// Return the 'best' player start for this player to start from.
// Re-implement for each game type.
//
function NavigationPoint FindPlayerStart( Pawn Player, optional byte InTeam, optional string incomingName )
{
	local PlayerStart Dest;
	local Teleporter Tel;

	if( incomingName!="" )
		foreach AllActors( class 'Teleporter', Tel )
			if( string(Tel.Tag)~=incomingName )
				return Tel;
	foreach AllActors( class 'PlayerStart', Dest )
		if( Dest.bSinglePlayerStart && Dest.bEnabled )
			return Dest;

	// if none, check for any that aren't enabled
	log("WARNING: All single player starts were disabled - picking one anyway!");
	foreach AllActors( class 'PlayerStart', Dest )
		if( Dest.bSinglePlayerStart )
			return Dest;
	log( "No single player start found" );
	return None;
}

//
// Restart a player.
//
function bool RestartPlayer( pawn aPlayer )
{
	local NavigationPoint startSpot;
	local bool foundStart;

//log( self$"------------------------------------------------------" );
//log( self$" RestartPlayer "$aPlayer );
//log( self$"------------------------------------------------------" );
//log( self$"                       bRestartLevel = "$bRestartLevel );
//log( self$" Level.NetMode != NM_DEDICATEDSERVER = "$(Level.NetMode!=NM_DedicatedServer) );
//log( self$"    Level.NetMode != NM_LISTENSERVER = "$(Level.NetMode!=NM_ListenServer) );
	if( bRestartLevel && Level.NetMode!=NM_DedicatedServer && Level.NetMode!=NM_ListenServer )
		return true;

	startSpot = FindPlayerStart(aPlayer, 255);
//log( self$" found startSpot "$startSpot );
	if( startSpot == None )
		return false;
		
	foundStart = aPlayer.SetLocation(startSpot.Location);
	if( foundStart )
	{
		startSpot.PlayTeleportEffect(aPlayer, true);
		aPlayer.SetRotation(startSpot.Rotation);
		aPlayer.ViewRotation = aPlayer.Rotation;
		aPlayer.Acceleration = vect(0,0,0);
		aPlayer.Velocity = vect(0,0,0);
		aPlayer.Health = aPlayer.Default.Health;
		aPlayer.SetCollision( true, true, true );
		aPlayer.ClientSetLocation( startSpot.Location, startSpot.Rotation );
		aPlayer.bHidden = false;
		aPlayer.DamageScaling = aPlayer.Default.DamageScaling;
		aPlayer.SoundDampening = aPlayer.Default.SoundDampening;
// NERF:DSL -- added to recover from our suitdeath routine
        aPlayer.bBlockActors = aPlayer.Default.bBlockActors;
        aPlayer.Style = aPlayer.Default.Style;
// -- end of addition
		AddDefaultInventory(aPlayer);
	}

//log( self$" returning "$foundStart );
//log( self$"------------------------------------------------------" );
	return foundStart;
}

//
// Start a player.
//
function StartPlayer(PlayerPawn Other)
{
	if( Level.NetMode==NM_DedicatedServer || Level.NetMode==NM_ListenServer || !bRestartLevel )
{
//log( self$" StartPlayer via Other.GotoState - "$Other );
		Other.GotoState(Other.PlayerRestartState);
}
	else
{
//log( self$" StartPlayer via Other.ClientTravel - "$Other );
		Other.ClientTravel( "?restart", TRAVEL_Relative, false );
}
}

//------------------------------------------------------------------------------
// Level death message functions.

function Killed( pawn Killer, pawn Other, name damageType )
{
	local String Message, KillerWeapon, OtherWeapon;
	local bool bSpecialDamage;
	local int h;
	
	if((Other.IsA('PlayerPawn')) && (!Other.IsInState('PlayerSpectating')) && (!Other.IsInState('PlayerSpecialSpectating')))
	{
		for(h = 0; h < 64; h++)
		{
			if(RespawnQueue[h] == none)
			{
				RespawnQueue[h] = PlayerPawn(Other);
			}
		}
	}

	Other.PlayerReplicationInfo.SuicideType = '';

	if (Other.bIsPlayer)
	{
		if ( (Killer != None) && (!Killer.bIsPlayer) )
		{
			Message = Other.PlayerReplicationInfo.PlayerName$Killer.KillMessage(damageType, Other);
			BroadcastMessage( Message, false, 'DeathMessage');
			return;
		}
		if ( (DamageType == 'SpecialDamage') && (SpecialDamageString != "") )
		{
			if (Killer != None && Killer.PlayerReplicationInfo != None)
				Message = Killer.PlayerReplicationInfo.PlayerName;
			if (Other != None && Other.PlayerReplicationInfo != None)
				OtherWeapon = Other.PlayerReplicationInfo.PlayerName;
			if (Killer != None && Killer.Weapon != None)
				KillerWeapon = Killer.Weapon.ItemName;
			BroadcastMessage( ParseKillMessage(
					Message,
					OtherWeapon,
					KillerWeapon,
					SpecialDamageString
					),
				false, 'DeathMessage');
			bSpecialDamage = True;
		}
		if ( (Killer == Other) || (Killer == None) )
		{
			// Suicide
			if (damageType == '')
			{
				if ( LocalLog != None )
					LocalLog.LogSuicide(Other, 'Unknown', Killer);
				if ( WorldLog != None )
					WorldLog.LogSuicide(Other, 'Unknown', Killer);
			} else {
				if ( LocalLog != None )
					LocalLog.LogSuicide(Other, damageType, Killer);
				if ( WorldLog != None )
					WorldLog.LogSuicide(Other, damageType, Killer);
			}
			if (!bSpecialDamage)
			{
//##nerf WES
// For Message Display.
				Other.PlayerReplicationInfo.SuicideType = damageType;
				BroadcastLocalizedMessage(DeathMessageClass, 1, Other.PlayerReplicationInfo, None);
			}
//##nerf WES
// For point deduction.
			Other.PlayerReplicationInfo.SuicideType = 'Suicide';
		} 
		else 
		{
			// Increment deaths if you were killed by another player. (But not for suicides.)
			Other.PlayerReplicationInfo.Deaths += 1;
			if ( Killer.bIsPlayer )
			{
				KillerWeapon = "None";
				if (Killer.Weapon != None)
					KillerWeapon = Killer.Weapon.ItemName;
				OtherWeapon = "None";
				if (Other.Weapon != None)
					OtherWeapon = Other.Weapon.ItemName;
				if ( Killer.PlayerReplicationInfo.Team == Other.PlayerReplicationInfo.Team )
				{
					if ( LocalLog != None )
						LocalLog.LogTeamKill(
							Killer.PlayerReplicationInfo.PlayerID,
							Other.PlayerReplicationInfo.PlayerID,
							KillerWeapon,
							OtherWeapon,
							damageType
						);
					if ( WorldLog != None )
						WorldLog.LogTeamKill(
							Killer.PlayerReplicationInfo.PlayerID,
							Other.PlayerReplicationInfo.PlayerID,
							KillerWeapon,
							OtherWeapon,
							damageType
						);
				} else {
					if ( LocalLog != None )
						LocalLog.LogKill(
							Killer.PlayerReplicationInfo.PlayerID,
							Other.PlayerReplicationInfo.PlayerID,
							KillerWeapon,
							OtherWeapon,
							damageType
						);
					if ( WorldLog != None )
						WorldLog.LogKill(
							Killer.PlayerReplicationInfo.PlayerID,
							Other.PlayerReplicationInfo.PlayerID,
							KillerWeapon,
							OtherWeapon,
							damageType
						);
				}
				if (!bSpecialDamage && (Other != None))
					BroadcastRegularDeathMessage(Killer, Other, damageType);
			}
		}
	}
	ScoreKill(Killer, Other);
}


// DSL - added protection from no longer weaponed killer
function BroadcastRegularDeathMessage(pawn Killer, pawn Other, name damageType)
{
    if ( Killer.Weapon != None )
    {
    	BroadcastLocalizedMessage(DeathMessageClass, 0, Killer.PlayerReplicationInfo, Other.PlayerReplicationInfo, Killer.Weapon.Class);
    }
}


// %k = Owner's PlayerName (Killer)
// %o = Other's PlayerName (Victim)
// %w = Owner's Weapon ItemName
static native function string ParseKillMessage( string KillerName, string VictimName, string WeaponName, string DeathMessage );

function ScoreKill(pawn Killer, pawn Other)
{
	Other.DieCount++;

//##nerf WES 
// Take away the 1 point kill count
	if( (killer == Other) || (killer == None) )
		;//Other.PlayerReplicationInfo.Score -= 1;
	else if ( killer != None )
	{
		killer.killCount++;
		if ( killer.PlayerReplicationInfo != None )
			;//killer.PlayerReplicationInfo.Score += 1;
	}

	BaseMutator.ScoreKill(Killer, Other);
}

//
// Default death message.
//
static function string KillMessage( name damageType, pawn Other )
{
	return " died.";
}

//-------------------------------------------------------------------------------------
// Level gameplay modification.

//
// Return whether Viewer is allowed to spectate from the
// point of view of ViewTarget.
//
function bool CanSpectate( pawn Viewer, actor ViewTarget )
{
	return true;
}
function RegisterDamageMutator(Mutator M)
{
	M.NextDamageMutator = DamageMutator;
	DamageMutator = M;
}

function RegisterMessageMutator(Mutator M)
{
	M.NextMessageMutator = MessageMutator;
	MessageMutator = M;
}

//
// Use reduce damage for teamplay modifications, etc.
//
function int ReduceDamage( int Damage, name DamageType, pawn injured, pawn instigatedBy )
{
	if( injured.Region.Zone.bNeutralZone )
		return 0;
	return Damage;
}

//
// Award a score to an actor.
//
function ScoreEvent( name EventName, actor EventActor, pawn InstigatedBy )
{
}

//
// Return whether an item should respawn.
//
function bool ShouldRespawn( actor Other )
{
	if( Level.NetMode == NM_StandAlone )
		return false;
	return Inventory(Other)!=None && Inventory(Other).ReSpawnTime!=0.0;
}

//
// Called when pawn has a chance to pick Item up (i.e. when
// the pawn touches a weapon pickup). Should return true if
// he wants to pick it up, false if he does not want it.
//
function bool PickupQuery( Pawn Other, Inventory Item )
{
	local byte bAllowPickup;

	if ( BaseMutator.HandlePickupQuery(Other, Item, bAllowPickup) )
		return (bAllowPickup == 1);

	if ( Other.Inventory == None )
		return true;
	else
		return !Other.Inventory.HandlePickupQuery(Item);
}

//
// Discard a player's inventory after he dies.
//
function DiscardInventory( Pawn Other )
{
	local actor dropped;
	local inventory Inv;
	local weapon weap;
	local float speed;
	local vector X,Y,Z;
	local Pawn P;
	local int Pos;
	local int SuicidePoints;

	if( Other.DropWhenKilled != None )
	{
		dropped = Spawn(Other.DropWhenKilled,,,Other.Location);
		Inv = Inventory(dropped);
		if ( Inv != None )
		{
			Inv.RespawnTime = 0.0; //don't respawn
			Inv.Charge=Other.DropWhenKilledCharge;
			Inv.BecomePickup();		
		}
		if ( dropped != None )
		{
			dropped.RemoteRole = ROLE_DumbProxy;
			dropped.SetPhysics(PHYS_Falling);
			dropped.bCollideWorld = true;
			dropped.Velocity = Other.Velocity + VRand() * 280;
		}
		if ( Inv != None )
			Inv.GotoState('PickUp', 'Dropped');
	}
	if( (Other.Weapon!=None) && (Other.Weapon.Class!=Level.Game.BaseMutator.MutatedDefaultWeapon())
		&& Other.Weapon.bCanThrow )
	{
		speed = VSize(Other.Velocity);
		weap = Other.Weapon;
		if (speed != 0)
			weap.Velocity = Normal(Other.Velocity/speed + 0.5 * VRand()) * (speed + 280);
		else {
			weap.Velocity.X = 0;
			weap.Velocity.Y = 0;
			weap.Velocity.Z = 0;
		}
		Other.TossWeapon();
		if ( weap.PickupAmmoCount == 0 )
			weap.PickupAmmoCount = 1;
	}
	Other.Weapon = None;
	Pos=0;
	Other.SelectedItem = None;	
	for( Inv=Other.Inventory; Inv!=None; Inv=Inv.Inventory )
	{
		if (Inv.IsA('PointPickup'))
		{
			Other.GetAxes(FRand()*Rotation,X,Y,Z);
//##nerf WES
// Check ranking	
			for( P=Level.PawnList; P!=None; P=P.nextPawn )
			{
				if(P.PlayerReplicationInfo.Score > Other.PlayerReplicationInfo.Score)
					Pos++;
			}
			switch(Pos)
			{
				case 0:	PointPickup(Inv).Skin=Texture'Engine.S_1000point';
						PointPickup(Inv).PickupSound=Sound'Engine.Lozenge.PP1000S';
						PointPickup(Inv).Points=1000;
						SuicidePoints=1000;
						break;
				case 1:	PointPickup(Inv).Skin=Texture'Engine.S_750point';
						PointPickup(Inv).PickupSound=Sound'Engine.Lozenge.PP750S';
						PointPickup(Inv).Points=750;
						SuicidePoints=750;
						break;
				case 2:	PointPickup(Inv).Skin=Texture'Engine.S_500point';
						PointPickup(Inv).PickupSound=Sound'Engine.Lozenge.PP500S';
						PointPickup(Inv).Points=500;
						SuicidePoints=500;
						break;
				default:PointPickup(Inv).Skin=Texture'Engine.S_250point';
						PointPickup(Inv).Points=250;
						SuicidePoints=250;
						break;
			}

			Inv.DropFrom(Other.Location + 0.8 * Other.CollisionRadius * X + - 0.5 * Other.CollisionRadius * Y); 
			Inv.LifeSpan=10.00;
			Inv.SetPhysics(PHYS_Rotating);
		}
		else
			Inv.Destroy();
	}
	
	if (Other.PlayerReplicationInfo.SuicideType == 'Suicide')
	{
		Other.PlayerReplicationInfo.Score -= SuicidePoints;
		if (Other.PlayerReplicationInfo.Score < 0)
			Other.PlayerReplicationInfo.Score=0;
	}
}

//##nerf WES
// Discard the colorball in player's inventory after he shot it whether he score or not
// Implemented it subclass
function DiscardBall( Pawn Other, int Ballslot );

//##nerf WES
// Respawn Color ball in the level
// Implemented it subclass
function RespawnColorBall( int Ballslot);

// Return the player jumpZ scaling for this gametype
function float PlayerJumpZScaling()
{
	return 1.0;
}

//
// Try to change a player's name.
//
function ChangeName( Pawn Other, coerce string S, bool bNameChange )
{
	if( S == "" )
		return;
	Other.PlayerReplicationInfo.PlayerName = S;
	if( bNameChange )
		Other.ClientMessage( NameChangedMessage $ Other.PlayerReplicationInfo.PlayerName );
}

//
// Return whether a team change is allowed.
//
function bool ChangeTeam(Pawn Other, int N)
{
	Other.PlayerReplicationInfo.Team = N;
	return true;
}

//
// Play an inventory respawn effect.
//
function float PlaySpawnEffect( inventory Inv )
{
	return 0.3;
}

//
// Generate a player killled message.
//
static function string PlayerKillMessage( name damageType, PlayerReplicationInfo Other )
{
	local string message;

	message = " was knocked out by ";
	return message;
}

//
// Generate a killed by creature message.
//
static function string CreatureKillMessage( name damageType, pawn Other )
{
	return " was knocked out by a ";
}

//
// Send a player to a URL.
//
function SendPlayer( PlayerPawn aPlayer, string URL )
{
	aPlayer.ClientTravel( URL, TRAVEL_Relative, true );
}

//
// Play a teleporting special effect.
//
function PlayTeleportEffect( actor Incoming, bool bOut, bool bSound);

//
// Restart the game.
//
function RestartGame()
{
	Level.ServerTravel( "?Restart", false );
}

//
// Whether players are allowed to broadcast messages now.
//
function bool AllowsBroadcast( actor broadcaster, int Len )
{
	local PlayerPawn P;
	SentText += Len;

	return (SentText < 260);
}

//
// End of game.
//
function EndGame( string Reason )
{
	local Actor A;

//log( self$" EndGame "$Reason );
	// don't end game if not really ready
	if ( !SetEndCams(Reason) )
	{
		bOverTime = true;
		return;
	}
	if ( !BaseMutator.HandleEndGame() && !SetEndCams(Reason) )
	{
		bOverTime = true;
		return;
	}

	bGameEnded = true;
	foreach AllActors(class'Actor', A, 'EndGame')
		A.Trigger(self, none);

	if (LocalLog != None)
	{
		LocalLog.LogGameEnd(Reason);
		LocalLog.StopLog();
		LocalLog.Destroy();
		LocalLog = None;
	}
	if (WorldLog != None)
	{
		WorldLog.LogGameEnd(Reason);
		WorldLog.StopLog();
		WorldLog.Destroy();
		WorldLog = None;
	}
}

function bool SetEndCams(string Reason)
{
	local pawn aPawn;

	for ( aPawn=Level.PawnList; aPawn!=None; aPawn=aPawn.NextPawn )
		if ( aPawn.bIsPlayer )
		{
			aPawn.GotoState('GameEnded');
			aPawn.ClientGameEnded();
		}

	return true;
}

defaultproperties
{
      ItemGoals=0
      KillGoals=0
      SecretGoals=0
      Difficulty=1
      bNoMonsters=False
      bMuteSpectators=False
      bHumansOnly=False
      bRestartLevel=True
      bPauseable=True
      bCoopWeaponMode=True
      bClassicDeathmessages=False
      bLowGore=False
      bCanChangeSkin=True
      bTeamGame=False
      bVeryLowGore=False
      bNoCheating=True
      bAllowFOV=False
      bDeathMatch=False
      bGameEnded=False
      bOverTime=False
      bAlternateMode=False
      bCanViewOthers=True
      bExternalBatcher=False
      AutoAim=1.000000
      GameSpeed=1.000000
      StartTime=0.000000
      DefaultPlayerClass=None
      DefaultWeapon=None
      MaxSpectators=2
      NumSpectators=0
      AdminPassword=""
      GamePassword=""
      ScoreBoardType=None
      GameMenuType=None
      BotMenuType="UMenu.UMenuBotConfigSClient"
      RulesMenuType="UMenu.UMenuGameRulesSClient"
      SettingsMenuType="UMenu.UMenuGameSettingsSClient"
      GameUMenuType="UMenu.UMenuGameMenu"
      MultiplayerUMenuType="UMenu.UMenuMultiplayerMenu"
      GameOptionsMenuType="UMenu.UMenuOptionsMenu"
      HUDType=None
      MapListType=None
      MapPrefix=""
      BeaconName=""
      SpecialDamageString=""
      SwitchLevelMessage="Switching Levels"
      SentText=0
      DefaultPlayerName="Player"
      LeftMessage=" left the game."
      FailedSpawnMessage="Failed to spawn player actor"
      FailedPlaceMessage="Could not find starting spot (level might need a 'PlayerStart' actor)"
      FailedTeamMessage="Could not find team for player"
      NameChangedMessage="Name changed to "
      EnteredMessage=" entered the game."
      GameName="Game"
      MaxedOutMessage="Server is already at capacity."
      WrongPassword="The password you entered is incorrect."
      NeedPassword="You need to enter a password to join this game."
      IPBanned="Your IP address has been banned on this server."
      MaxPlayers=10
      NumPlayers=0
      CurrentID=0
      DeathMessageClass=Class'Engine.localmessage'
      DMMessageClass=None
      MutatorClass=Class'Engine.Mutator'
      BaseMutator=None
      DamageMutator=None
      MessageMutator=None
      WaterZoneType=None
      DefaultPlayerState="PlayerWalking"
      GameReplicationInfoClass=None
      GameReplicationInfo=None
      ServerLogName="server.log"
      LocalLog=None
      WorldLog=None
      bBatchLocal=False
      bLoggingGame=False
      LocalLogFileName=""
      WorldLogFileName=""
      StatLogClass=Class'Engine.StatLogFile'
      DemoBuild=0
      DemoHasTuts=0
      EnabledMutators=""
      PlayerViewDelay=1.000000
      PlayerSpeechDelay=0.300000
      PlayerTauntDelay=2.000000
      MinFOV=80.000000
      MaxFOV=130.000000
      MaxNameChanges=0
      NoLockdown=1
      bFixMultiWeaponBug=True
      bFixFeignDeathZoomBug=True
      bLogAdminActions=False
      LoginDelaySeconds=0.000000
      MaxLoginAttempts=0
      ActionToTake=0
      IPPolicies="ACCEPT,*"
      IPPolicies(1)=""
      IPPolicies(2)=""
      IPPolicies(3)=""
      IPPolicies(4)=""
      IPPolicies(5)=""
      IPPolicies(6)=""
      IPPolicies(7)=""
      IPPolicies(8)=""
      IPPolicies(9)=""
      IPPolicies(10)=""
      IPPolicies(11)=""
      IPPolicies(12)=""
      IPPolicies(13)=""
      IPPolicies(14)=""
      IPPolicies(15)=""
      IPPolicies(16)=""
      IPPolicies(17)=""
      IPPolicies(18)=""
      IPPolicies(19)=""
      IPPolicies(20)=""
      IPPolicies(21)=""
      IPPolicies(22)=""
      IPPolicies(23)=""
      IPPolicies(24)=""
      IPPolicies(25)=""
      IPPolicies(26)=""
      IPPolicies(27)=""
      IPPolicies(28)=""
      IPPolicies(29)=""
      IPPolicies(30)=""
      IPPolicies(31)=""
      IPPolicies(32)=""
      IPPolicies(33)=""
      IPPolicies(34)=""
      IPPolicies(35)=""
      IPPolicies(36)=""
      IPPolicies(37)=""
      IPPolicies(38)=""
      IPPolicies(39)=""
      IPPolicies(40)=""
      IPPolicies(41)=""
      IPPolicies(42)=""
      IPPolicies(43)=""
      IPPolicies(44)=""
      IPPolicies(45)=""
      IPPolicies(46)=""
      IPPolicies(47)=""
      IPPolicies(48)=""
      IPPolicies(49)=""
      IPPolicies(50)=""
      IPPolicies(51)=""
      IPPolicies(52)=""
      IPPolicies(53)=""
      IPPolicies(54)=""
      IPPolicies(55)=""
      IPPolicies(56)=""
      IPPolicies(57)=""
      IPPolicies(58)=""
      IPPolicies(59)=""
      IPPolicies(60)=""
      IPPolicies(61)=""
      IPPolicies(62)=""
      IPPolicies(63)=""
      IPPolicies(64)=""
      IPPolicies(65)=""
      IPPolicies(66)=""
      IPPolicies(67)=""
      IPPolicies(68)=""
      IPPolicies(69)=""
      IPPolicies(70)=""
      IPPolicies(71)=""
      IPPolicies(72)=""
      IPPolicies(73)=""
      IPPolicies(74)=""
      IPPolicies(75)=""
      IPPolicies(76)=""
      IPPolicies(77)=""
      IPPolicies(78)=""
      IPPolicies(79)=""
      IPPolicies(80)=""
      IPPolicies(81)=""
      IPPolicies(82)=""
      IPPolicies(83)=""
      IPPolicies(84)=""
      IPPolicies(85)=""
      IPPolicies(86)=""
      IPPolicies(87)=""
      IPPolicies(88)=""
      IPPolicies(89)=""
      IPPolicies(90)=""
      IPPolicies(91)=""
      IPPolicies(92)=""
      IPPolicies(93)=""
      IPPolicies(94)=""
      IPPolicies(95)=""
      IPPolicies(96)=""
      IPPolicies(97)=""
      IPPolicies(98)=""
      IPPolicies(99)=""
      IPPolicies(100)=""
      IPPolicies(101)=""
      IPPolicies(102)=""
      IPPolicies(103)=""
      IPPolicies(104)=""
      IPPolicies(105)=""
      IPPolicies(106)=""
      IPPolicies(107)=""
      IPPolicies(108)=""
      IPPolicies(109)=""
      IPPolicies(110)=""
      IPPolicies(111)=""
      IPPolicies(112)=""
      IPPolicies(113)=""
      IPPolicies(114)=""
      IPPolicies(115)=""
      IPPolicies(116)=""
      IPPolicies(117)=""
      IPPolicies(118)=""
      IPPolicies(119)=""
      IPPolicies(120)=""
      IPPolicies(121)=""
      IPPolicies(122)=""
      IPPolicies(123)=""
      IPPolicies(124)=""
      IPPolicies(125)=""
      IPPolicies(126)=""
      IPPolicies(127)=""
      IPPolicies(128)=""
      IPPolicies(129)=""
      IPPolicies(130)=""
      IPPolicies(131)=""
      IPPolicies(132)=""
      IPPolicies(133)=""
      IPPolicies(134)=""
      IPPolicies(135)=""
      IPPolicies(136)=""
      IPPolicies(137)=""
      IPPolicies(138)=""
      IPPolicies(139)=""
      IPPolicies(140)=""
      IPPolicies(141)=""
      IPPolicies(142)=""
      IPPolicies(143)=""
      IPPolicies(144)=""
      IPPolicies(145)=""
      IPPolicies(146)=""
      IPPolicies(147)=""
      IPPolicies(148)=""
      IPPolicies(149)=""
      IPPolicies(150)=""
      IPPolicies(151)=""
      IPPolicies(152)=""
      IPPolicies(153)=""
      IPPolicies(154)=""
      IPPolicies(155)=""
      IPPolicies(156)=""
      IPPolicies(157)=""
      IPPolicies(158)=""
      IPPolicies(159)=""
      IPPolicies(160)=""
      IPPolicies(161)=""
      IPPolicies(162)=""
      IPPolicies(163)=""
      IPPolicies(164)=""
      IPPolicies(165)=""
      IPPolicies(166)=""
      IPPolicies(167)=""
      IPPolicies(168)=""
      IPPolicies(169)=""
      IPPolicies(170)=""
      IPPolicies(171)=""
      IPPolicies(172)=""
      IPPolicies(173)=""
      IPPolicies(174)=""
      IPPolicies(175)=""
      IPPolicies(176)=""
      IPPolicies(177)=""
      IPPolicies(178)=""
      IPPolicies(179)=""
      IPPolicies(180)=""
      IPPolicies(181)=""
      IPPolicies(182)=""
      IPPolicies(183)=""
      IPPolicies(184)=""
      IPPolicies(185)=""
      IPPolicies(186)=""
      IPPolicies(187)=""
      IPPolicies(188)=""
      IPPolicies(189)=""
      IPPolicies(190)=""
      IPPolicies(191)=""
      IPPolicies(192)=""
      IPPolicies(193)=""
      IPPolicies(194)=""
      IPPolicies(195)=""
      IPPolicies(196)=""
      IPPolicies(197)=""
      IPPolicies(198)=""
      IPPolicies(199)=""
      IPPolicies(200)=""
      IPPolicies(201)=""
      IPPolicies(202)=""
      IPPolicies(203)=""
      IPPolicies(204)=""
      IPPolicies(205)=""
      IPPolicies(206)=""
      IPPolicies(207)=""
      IPPolicies(208)=""
      IPPolicies(209)=""
      IPPolicies(210)=""
      IPPolicies(211)=""
      IPPolicies(212)=""
      IPPolicies(213)=""
      IPPolicies(214)=""
      IPPolicies(215)=""
      IPPolicies(216)=""
      IPPolicies(217)=""
      IPPolicies(218)=""
      IPPolicies(219)=""
      IPPolicies(220)=""
      IPPolicies(221)=""
      IPPolicies(222)=""
      IPPolicies(223)=""
      IPPolicies(224)=""
      IPPolicies(225)=""
      IPPolicies(226)=""
      IPPolicies(227)=""
      IPPolicies(228)=""
      IPPolicies(229)=""
      IPPolicies(230)=""
      IPPolicies(231)=""
      IPPolicies(232)=""
      IPPolicies(233)=""
      IPPolicies(234)=""
      IPPolicies(235)=""
      IPPolicies(236)=""
      IPPolicies(237)=""
      IPPolicies(238)=""
      IPPolicies(239)=""
      IPPolicies(240)=""
      IPPolicies(241)=""
      IPPolicies(242)=""
      IPPolicies(243)=""
      IPPolicies(244)=""
      IPPolicies(245)=""
      IPPolicies(246)=""
      IPPolicies(247)=""
      IPPolicies(248)=""
      IPPolicies(249)=""
      IPPolicies(250)=""
      IPPolicies(251)=""
      IPPolicies(252)=""
      IPPolicies(253)=""
      IPPolicies(254)=""
}
