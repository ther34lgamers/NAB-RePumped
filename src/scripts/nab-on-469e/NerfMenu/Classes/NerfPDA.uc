//
//
//	NerfPDA (Abstract base-class)
//
//	Resolution-independent main menu.
//
//	All menu functionality that is not dependant on resolution should go here
//
//
class NerfPDA extends NerfWindow
	config(user) abstract;

enum EAIGameType
{
    AITYPE_None,
    AITYPE_PointMatch,
    AITYPE_ArenaRace,
    AITYPE_ScavengerHunt
};

var() bool BackgroundSmooth;
var float FontHeight;
var int ScreenW, ScreenH;
var int PDAWidth, PDAHeight;

// player profile interface object
var() string PlayerProfileClass;
var NerfPlayerProfile PlayerProfile;

var localized string LevelDescriptions[4];
var() string ReadyRooms[8];

var sound ShowSound, HideSound;

// card info
var string CharName;
//var int CharIndex;
var int CharLevel;
var string PlayerClass;
var byte Difficulty;
var string DifficultyDesc;
var string CharPicture;
var string Rank;
var int Events;
var() string CharClass[32];
var() string CharPicName[4];

var bool bMustTravel;
var bool bMultiPlayerMode;
var bool bNameOnly;
var class<GameInfo> GameClass;

var bool bDoTick;			// Hack flag
var bool bFirstRun;

// 'cards'
var NerfCardName NameCard;
var NerfCardChar CharacterCard;
var NerfCardLevel LevelCard;
var NerfCardProfile ProfileCard;

// Character picture
var texture PDACharPic;
var bool ShowPic;
//var string PDACharName[4];


// Controls
var NerfButtonControl StatsButton;
var localized string StatsButtonText;
var localized string StatsButtonHelp;

var NerfButtonControl OptionsButton;
var localized string OptionsButtonText;
var localized string OptionsButtonHelp;

var NerfButtonControl ControlsButton;
var localized string ControlsButtonText;
var localized string ControlsButtonHelp;

var NerfButtonControl MultiPlayerButton;
var localized string MultiPlayerButtonText;
var localized string MultiPlayerButtonHelp;

var NerfButtonControl PlayButton;
var localized string PlayButtonText;
var localized string PlayButtonHelp;

var NerfButtonControl NewGameButton;
var localized string NewGameButtonText;
var localized string NewGameButtonHelp;

var NerfButtonControl ExitEventButton;
var localized string ExitEventButtonText;
var localized string ExitEventButtonHelp;

var NerfButtonControl QuitButton;
var localized string QuitButtonText;
var localized string QuitButtonHelp;


// Message boxes
var NerfQuitBox ConfirmExit;
var localized string ConfirmExitTitle;
var localized string ConfirmExitText;


// Misc windows
var	NerfHelpWindow HelpWindow;
var	NerfStatusWindow StatusWindow;
var UWindowLabelControl ScreenTitleLabel;

var string MainScreenTitle;
var localized string MainScreenTitleStats;
var localized string MainScreenTitleLevel;
var string ScreenTitleSave;
var bool MultiplayerScreenShown;
var() int ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight;

// In-PDA screens
var NerfPDAScreenMain MainScreen;
var NerfPDAScreenOptions OptionsScreen;
var NerfPDAScreenControls ControlsScreen;
var NerfPDAScreenMultiPlayer MultiPlayerScreen;

var int	ixPreviousOwner;

// DSL EuroPDA

var int	BtnProfile_W;	// differing widths and x-locs - rh buttons on profile card
var int	BtnProfile_X;
var int	BtnMS_W;		// differing widths and x-locs - rh buttons on main screen
var int	BtnMS_X;
var int	BtnCredit_W;	// differing widths and x-locs - exit with credits
var int	BtnCredit_X;

var localized string PlayerName;

function Created() 
{
//##nerf WES
// Patch Patch Patch!!!!
	local byte PatchFlag;
	local int ix;
	local string cstr;
	local string langstr;

	bDoTick = False;
	bMustTravel = False;
	bMultiPlayerMode = False;
	bNameOnly = False;

// DSL - EuroPDA
    langstr = GetConfigString("Engine.Engine", "Language", "Nerf.ini");

    if ( (Left(langstr, 3) ~= "itt") || (Left(langstr, 3) ~= "det") )
    {
log( "PDA - using European buttons" );
		BtnProfile_W = 64;
		BtnProfile_X = 210;
		BtnMS_W = 58;
		BtnMS_X = 452;
        BtnCredit_W = 64;
		BtnCredit_X = 174;
    }
    else    // int
    {
log( "PDA - assuming American buttons" );
		BtnProfile_W = 32;
		BtnProfile_X = 222;
		BtnMS_W = 32;
		BtnMS_X = 461;
        BtnCredit_W = 32;
		BtnCredit_X = 197;
    }



	PatchFlag = byte(GetConfigString("PatchUpdate", "Update", "Nerf.ini"));

	/*if (PatchFlag == 0)
	{
// Set the Default Point Limit
		SetConfigString("NerfMenu.NerfPDAScreenSetupServer", "Pointlimit", "0", "Nerf.ini");

// Set the TeamGame server properties
		SetConfigString("NerfI.TeamGame", "MaxTeams", "2", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "GoalTeamScore", "0", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[0]", "Twister", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[1]", "Tycoon", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[2]", "Asteroid", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[3]", "Sequoia", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[4]", "Luna", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[5]", "Barracuda", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[6]", "Orbital", "Nerf.ini");
		SetConfigString("NerfI.TeamGame", "TeamColor[7]", "Gator", "Nerf.ini");
	
// Set the TeamScavengerHuntGame server properties
		SetConfigString("NerfI.TeamScavengerHuntGame", "MaxTeams", "2", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "GoalTeamScore", "0", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[0]", "Twister", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[1]", "Tycoon", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[2]", "Asteroid", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[3]", "Sequoia", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[4]", "Luna", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[5]", "Barracuda", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[6]", "Orbital", "Nerf.ini");
		SetConfigString("NerfI.TeamScavengerHuntGame", "TeamColor[7]", "Gator", "Nerf.ini");

// Set the TeamArenaRaceGame server properties
		SetConfigString("NerfI.TeamArenaRaceGame", "bSpawnInTeamArea", "False", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "bNoTeamChanges", "False", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "FriendlyFireScale", "0", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "MaxTeams", "2", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "GoalTeamScore", "0", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "bNoMonsters", "True", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "bHumansOnly", "False", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "bCoopWeaponMode", "False", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "bClassicDeathmessages", "False", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[0]", "Twister", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[1]", "Tycoon", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[2]", "Asteroid", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[3]", "Sequoia", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[4]", "Luna", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[5]", "Barracuda", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[6]", "Orbital", "Nerf.ini");
		SetConfigString("NerfI.TeamArenaRaceGame", "TeamColor[7]", "Gator", "Nerf.ini");

		SetConfigString("PatchUpdate", "Update", "1", "Nerf.ini");

// DSL patch patch patch
// in case user saved INI in MP mode, return classes to appropriate Twisters
		SetConfigString("Card1", "Class", "NerfKids.Ted",   "User.ini" );
		SetConfigString("Card2", "Class", "NerfKids.Jami",  "User.ini" );
		SetConfigString("Card3", "Class", "NerfKids.Ryan",  "User.ini" );
		SetConfigString("Card4", "Class", "NerfKids.Sarge", "User.ini" );
		ix = int(GetConfigString("DefaultPlayer", "Index", "User.ini"));
		switch( ix )
		{
		case 1:	cstr = "NerfKids.Ted";		break;
		case 2: cstr = "NerfKids.Jami";		break;
		case 3: cstr = "NerfKids.Ryan";		break;
		case 4: cstr = "NerfKids.Sarge";	break;
		default:
			bDoTick=True;
			SetConfigString("DefaultPlayer", "Index", "1", "User.ini" );
			cstr = "NerfKids.Ted";
			ix = 1;
			break;
		}	
		SetConfigString("DefaultPlayer", "Class", cstr, "User.ini" );
		GetPlayerOwner().UpdateURL("Class", cstr, true);
		GetPlayerOwner().PlayerReplicationInfo.TeamType = TEAM_Twisters; 
		PlayerClass = CharClass[ix-1];
//		bMustTravel = true;
	}*/
	
		Super.Created();

	// create the player profile interface
	PlayerProfile = New(None) class<NerfPlayerProfile>(DynamicLoadObject(PlayerProfileClass, class'Core.Class'));
//	PlayerProfile.CurrentProfile = 1;
	PlayerProfile.SetPDA(self);
}

function AfterCreated()
{
	local Color MiscColor;
	local int ix;
	
	SetScreenTitle(GetPlayerOwner().PlayerReplicationInfo.PlayerName $ MainScreenTitleStats);

	StatsButton.bIgnoreLDoubleclick = True;
	StatsButton.SetHelpText(StatsButtonHelp);
	OptionsButton.bIgnoreLDoubleclick = True;
	OptionsButton.SetHelpText(OptionsButtonHelp);
	ControlsButton.bIgnoreLDoubleclick = True;
	ControlsButton.SetHelpText(ControlsButtonHelp);
	MultiPlayerButton.bIgnoreLDoubleclick = True;
	MultiPlayerButton.SetHelpText(MultiPlayerButtonHelp);
	PlayButton.bIgnoreLDoubleclick = True;
	NewGameButton.bIgnoreLDoubleclick = True;
	NewGameButton.SetHelpText(NewGameButtonHelp);
	ExitEventButton.bIgnoreLDoubleclick = True;
	ExitEventButton.SetHelpText(ExitEventButtonHelp);
	QuitButton.bIgnoreLDoubleclick = True;
	QuitButton.SetHelpText(QuitButtonHelp);
	MiscColor.R = 200;
	MiscColor.G = 200;
	MiscColor.B = 200;
	ScreenTitleLabel.SetTextColor(MiscColor);
	ScreenTitleLabel.SetText("");
	ScreenTitleLabel.SetFont(F_Bold);
/*
 *	In case we want to internationalize the buttons with text somehow
 *
	StatsButton.SetText(StatsButtonText);
	StatsButton.SetFont(F_Normal);
	StatsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	OptionsButton.SetText(OptionsButtonText);
	OptionsButton.SetFont(F_Normal);
	OptionsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ControlsButton.SetText(ControlsButtonText);
	ControlsButton.SetFont(F_Normal);
	ControlsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MultiPlayerButton.SetText(MultiPlayerButtonText);
	MultiPlayerButton.SetFont(F_Normal);
	MultiPlayerButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	PlayButton.SetText(PlayButtonText);
	PlayButton.SetFont(F_Normal);
	PlayButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	NewGameButton.SetText(NewGameButtonText);
	NewGameButton.SetFont(F_Normal);
	NewGameButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ExitEventButton.SetText(ExitEventButtonText);
	ExitEventButton.SetFont(F_Normal);
	ExitEventButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	QuitButton.SetText(QuitButtonText);
	QuitButton.SetFont(F_Normal);
	QuitButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
 */

	//
	// Screens
	//
	OptionsScreen = NerfPDAScreenOptions(CreateWindow(class'NerfPDAScreenOptions', ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight, self));
	HideChildWindow(OptionsScreen);

	ControlsScreen = NerfPDAScreenControls(CreateWindow(class'NerfPDAScreenControls', ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight, self));
	HideChildWindow(ControlsScreen);

	MultiPlayerScreen = NerfPDAScreenMultiPlayer(CreateWindow(class'NerfPDAScreenMultiPlayer', ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight, self));
	HideChildWindow(MultiPlayerScreen);

	MainScreen = NerfPDAScreenMain(CreateWindow(class'NerfPDAScreenMain', ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight, self));
	HideChildWindow(MainScreen);

	// center mouse  FIXME: doesnt work right when starting in windowed mode
	Root.SetMousePos(NerfRootWindow(Root).ScreenWidth/2, NerfRootWindow(Root).ScreenHeight/2);

	MultiplayerScreenShown = False;
	bFirstRun = False;

// hardwired fix for errant user.ini files
	SetConfigString("Card1", "Class", "NerfKids.Ted",   "User.ini" );
	SetConfigString("Card2", "Class", "NerfKids.Jami",  "User.ini" );
	SetConfigString("Card3", "Class", "NerfKids.Ryan",  "User.ini" );
	SetConfigString("Card4", "Class", "NerfKids.Sarge", "User.ini" );

	PlayerProfile.ReadProfiles();	// bring in defaults from INI
	ix = PlayerProfile.GetPCardIndex(0);
	if ( ix < 1 || ix > 4 )
		ix = int(GetConfigString("NerfI.NerfIPlayer", "DefaultSPIndex", "user.ini"));

	if ( ix < 1 || ix > 4 )			// was in (gasp) multiplayer mode?
	{
		if ( ix == 5 )
			PlayerProfile.StoreCurrentProfile();
		PlayerProfile.ReadProfile(1);
		UpdatePlayer();
		bDoTick = True;
	}
	else
	{
		PlayerProfile.ReadProfile(ix);
//		UpdateData();
		UpdatePlayer();
		SetCharInfo();
	}
}

function Tick(float Delta)
{
	Super.Tick(Delta);

	// must do this modal window in tick since doing it in Create() is a bad thing...
	if (bDoTick)
	{
		bDoTick = False;
		bFirstRun = True;
//		PlayerProfile.KiboshCurrentProfile();
//log( "DoTick1 with CP = "$PlayerProfile.CurrentProfile$" and ix = "$PlayerProfile.GetPCardIndex(0) );
		PlayerProfile.ReadProfile(1);		// start off with Ted
		NewPlayerProfile();
	}
}

function UpdateData()
{
// DSL - bring everything in from USER.INI ( and NERF.INI )
	if ( !bMultiplayerMode )
		PlayerProfile.ReadProfiles();
// get latest poop from actual player in memory
//	PlayerProfile.SetPTotalScore(GetPlayerOwner().TotalScore);
//	PlayerProfile.SetPAccessLevel(GetPlayerOwner().ArenaAccessLevel);
//	PlayerProfile.SetPCurrentScore(GetPlayerOwner().PlayerReplicationInfo.Score);
	UpdateFromPlayer();
// make backup copy
	PlayerProfile.StoreCurrentProfile();
// assume we're gonna get right back into things and not have to change URL
	bMustTravel = False;
}

function UpdatePlayer()
{
	local int i;

	GetPlayerOwner().PlayerReplicationInfo.PlayerName = PlayerProfile.GetPName(0);
//log( "PDAUPDATE player  name = "$PlayerProfile.GetPName(0) );
//log( "PDAUPDATE player class = "$PlayerProfile.GetPClass(0) );
	GetPlayerOwner().UpdateURL("Class", PlayerProfile.GetPClass(0), true);
	GetPlayerOwner().UpdateURL("Name", PlayerProfile.GetPName(0), true);
	GetPlayerOwner().PlayerReplicationInfo.Team = PlayerProfile.GetPTeam(0);
	GetPlayerOwner().PlayerReplicationInfo.Score = PlayerProfile.GetPCurrentScore(0);
	if ( !bMultiplayerMode )
	{
		if ( GetPlayerOwner().Level != None )
		{
			if ( GetPlayerOwner().Level.Game != None )
				GetPlayerOwner().Level.Game.Difficulty = PlayerProfile.GetPDifficulty(0);
		}
	}
	GetPlayerOwner().TotalScore = PlayerProfile.GetPTotalScore(0);
	GetPlayerOwner().ArenaAccessLevel = PlayerProfile.GetPAccessLevel(0);
//	GetPlayerOwner().LastGameType = EAIGameType(PlayerProfile.GetPLastGameType(0));

	for( i = 0; i < 28; i++ )
	{
		GetPlayerOwner().LevelHighScore[i] = PlayerProfile.GetPLHighScore(0,i);
		GetPlayerOwner().LevelClear[i] = PlayerProfile.GetPLClear(0,i);
		GetPlayerOwner().LevelRank[i] = PlayerProfile.GetPLRank(0,i);
	}

//##nerf WES 
// Should only save this in single player game. No need to do it in Multiplayer.
	if ( !bMultiplayerMode )
		GetPlayerOwner().SaveConfig();
}
function UpdateFromPlayer()
{
	local int i;

	PlayerProfile.SetPName(GetPlayerOwner().PlayerReplicationInfo.PlayerName);
	PlayerProfile.SetPTeam(GetPlayerOwner().PlayerReplicationInfo.Team);
	PlayerProfile.SetPCurrentScore(GetPlayerOwner().PlayerReplicationInfo.Score);
	if ( !bMultiplayerMode )
	{
		if ( GetPlayerOwner().Level != None )
		{
			if ( GetPlayerOwner().Level.Game != None )
				PlayerProfile.SetPDifficulty(GetPlayerOwner().Level.Game.Difficulty);
		}
	}
	PlayerProfile.SetPTotalScore(GetPlayerOwner().TotalScore);
	PlayerProfile.SetPAccessLevel(GetPlayerOwner().ArenaAccessLevel);

	for( i = 0; i < 28; i++ )
	{
		PlayerProfile.SetPLHighScore(i,GetPlayerOwner().LevelHighScore[i] );
		PlayerProfile.SetPLClear(i,GetPlayerOwner().LevelClear[i] );
		PlayerProfile.SetPLRank(i,GetPlayerOwner().LevelRank[i] );
	}
// DSL -- EuroPatch
	PlayerProfile.StoreCurrentProfile();
// end of EuroPatch
}

function Notify(UWindowDialogControl C, byte E)
{
	if (!WindowEnabled)
		return;

	Super.Notify(C, E);
}

function Paint(Canvas C, float X, float Y)
{
	local float Junk;

	if (FontHeight == 0)
		TextSize(C, "TEST", Junk, FontHeight);
}

function SetPlayCredits(bool yn)
{
	SetConfigString("NerfI.NerfIPlayer", "bPlayCredits", yn, "user.ini");
}
function SetDefaultPlayers()
{
	local int ix, iy;

	iy = -1;
	ix = PlayerProfile.GetPCardIndex(0);		// will be 5 if we were multiplaying
	if ( ix == 5 )
		iy = ClassToIndex( PlayerProfile.GetPClass(0) );	// maybe was updated just now

	if ( iy == -1 )
	{
		iy = int(GetConfigString("NerfI.NerfIPlayer", "DefaultMPIndex", "user.ini"));
		if ( iy < 0 || iy > 31 )
			iy = 29;									// default multiplayer is Wes
	}

	if ( ix < 1 || ix > 4 )
	{
		ix = int(GetConfigString("NerfI.NerfIPlayer", "DefaultSPIndex", "user.ini"));
		if ( ix < 1 || ix > 4 )				// if not set or if oor
			ix = 1;
	}
	PlayerProfile.StoreCurrentProfile();
	PlayerProfile.ReadProfile(ix);
	PlayerProfile.SaveProfiles();
	SetConfigString("NerfI.NerfIPlayer", "DefaultSPIndex", ix, "user.ini");
	SetConfigString("NerfI.NerfIPlayer", "DefaultMPIndex", iy, "user.ini");
}
//
// Card creation functions
// - to support dynamic loading of cards
//
function ShowNewNameCard()
{
	EnablePDA(False);
	NameCard = NerfCardName(Root.CreateWindow(class'NerfCardName', 0, 0, 0, 0));
	bNameOnly = true;
	ShowModal(NameCard);
}

// called by NewPlayerProfile()
function ShowNameCard()
{
	EnablePDA(False);
	NameCard = NerfCardName(Root.CreateWindow(class'NerfCardName', 0, 0, 0, 0));
	bNameOnly = false;
	ShowModal(NameCard);
}
// called by CardNameClosed()
function ShowCharacterCard()
{
	CharacterCard = NerfCardChar(Root.CreateWindow(class'NerfCardChar', 0, 0, 0, 0));
//	CharacterCard.SelectedChar = PlayerProfile.CurrentProfile - 1;
	ShowModal(CharacterCard);
//	ShowChildWindow(CharacterCard);
}
// called by CardCharClosed()
function ShowLevelCard()
{
	LevelCard = NerfCardLevel(Root.CreateWindow(class'NerfCardLevel', 0, 0, 0, 0));
	ShowModal(LevelCard);
//	ShowChildWindow(LevelCard);
}
function ShowProfileCard()
{
	EnablePDA(False);
	PlayerProfile.StoreCurrentProfile();
	ProfileCard = NerfCardProfile(Root.CreateWindow(class'NerfCardProfile', 0, 0, 0, 0));
	ShowModal(ProfileCard);
//	ShowChildWindow(ProfileCard);
}

//
// Card callback interface
// - called by cards to notify us they've been closed
//
function SetPreviousOwner()
{
	ixPreviousOwner = PlayerProfile.CurrentProfile;
}
function int GetPreviousOwner()
{
	if ( ixPreviousOwner < 1 || ixPreviousOwner > 4 )
		ixPreviousOwner = 1;
	return ixPreviousOwner;
}
function CardNameClosed()
{
	if (NameCard.bEscapeClose)
	{
		SetESCPlayerDefaults();
		EnablePDA(True);
	}
	else
	{		
		if ( bNameOnly )
		{
			PlayerProfile.SetPName(NameCard.GetName());
			GetPlayerOwner().PlayerReplicationInfo.PlayerName = NameCard.GetName();
			ShowLevelCard();
//			PlayerProfile.StoreCurrentProfile();
//			ShowCharInfo();
//			EnablePDA(True);
		}
		else
		{
			PlayerProfile.StoreCurrentProfile();
			ShowCharacterCard();
		}
	}
}

function CardCharClosed()
{
	if (CharacterCard.bEscapeClose)
	{
		SetESCPlayerDefaults();
		EnablePDA(True);
	}
	else
	{
		PlayerProfile.StoreCurrentProfile();
		ShowLevelCard();
//		LevelCard.SetCharPicIndex(CharacterCard.SelectedChar);
		LevelCard.SetCharPicIndex(PlayerProfile.CurrentProfile-1);
	
		ShowChildWindow(LevelCard);
	}
}

function CardLevelClosed()
{
	if (LevelCard.bEscapeClose)
	{
		SetESCPlayerDefaults();
		EnablePDA(True);
	}
	else
	{
		if ( bNameOnly )
		{
			bNameOnly = False;
			PlayerProfile.StoreCurrentProfile();
			Difficulty = LevelCard.GetDifficulty();
			DifficultyDesc = LevelDescriptions[Difficulty];
			ShowCharInfo();
			EnablePDA(True);
		}
		else
		{
		// set new player from info in cards
			bMustTravel = True;
			bFirstRun = False;

			PlayerProfile.SetPName(NameCard.GetName());
			PlayerProfile.SetPDifficulty(LevelCard.GetDifficulty());

			GetPlayerOwner().PlayerReplicationInfo.PlayerName = NameCard.GetName();
			PlayerClass = CharacterCard.GetClass();
//			CharIndex = CharacterCard.SelectedChar;
			Difficulty = LevelCard.GetDifficulty();
			DifficultyDesc = LevelDescriptions[Difficulty];
			SetCharPicture(PlayerProfile.GetPKidName(0));
			GetPlayerOwner().TotalScore = 0;
			GetPlayerOwner().PlayerReplicationInfo.Score = 0;
			Events = 0;
			GetPlayerOwner().ArenaAccessLevel = Events;
			PlayerProfile.StoreCurrentProfile();
			ShowCharInfo();
			EnablePDA(True);
		}
	}
}

function CardProfileClosed()
{
	EnablePDA(True);

//log( "PDA CardProfileClosed called" );
	if (ProfileCard.bEscapeClose)
	{
		SetESCPlayerDefaults();
		ShowCharInfo();
	}
	else
	{
		PlayerProfile.ReadProfile(PlayerProfile.CurrentProfile);
		SetCharInfo();
		bMustTravel = True;
		Play("", True);
	}
}

function NewPlayerProfile()
{
	bMustTravel = True;		// URL is a-changin' (probably)
	PlayerProfile.KiboshCurrentProfile();
	PlayerProfile.StoreCurrentProfile();

	if (!bFirstRun)
		ShowProfileCard();
	else
		ShowNameCard();
}

function SetESCPlayerDefaults()
{
	// set player profile to defaults when user ESC's out of firstrun cards
	
	if (!bFirstRun)
	{
		if ( ixPreviousOwner < 1 || ixPreviousOwner > 4 )
			ixPreviousOwner = 1;
		PlayerProfile.ReadProfile(ixPreviousOwner);
		return;
	}

	PlayerProfile.ReadProfile(1);				// set up Ted as default
	bMustTravel = True;
	PlayerClass = CharClass[0];
	GetPlayerOwner().PlayerReplicationInfo.PlayerName = PlayerName;
	Difficulty = 1;
	DifficultyDesc = LevelDescriptions[Difficulty];
//	CharIndex = 0;
//	CharPicture = PDACharName[0];
	SetCharPicture("Ted");
	GetPlayerOwner().TotalScore = 0;
	GetPlayerOwner().PlayerReplicationInfo.Score = 0;
	Events = 0;
	PlayerProfile.SaveProfiles();
	ShowCharInfo();	
}

// set player info from profile
function SetCharInfo()
{
	local int i;
			
	PlayerClass = PlayerProfile.GetPClass(0);
	GetPlayerOwner().PlayerReplicationInfo.PlayerName = PlayerProfile.GetPName(0);
	Difficulty = PlayerProfile.GetPDifficulty(0);
	DifficultyDesc = LevelDescriptions[Difficulty];
//	CharIndex = ClassToIndex(PlayerClass);
	SetCharPicture(PlayerProfile.GetPKidName(0));
	GetPlayerOwner().TotalScore = PlayerProfile.GetPTotalScore(0);
//	GetPlayerOwner().PlayerReplicationInfo.Score = 0;
//	Events = PlayerProfile.InfoEvents;
//	GetPlayerOwner().ArenaAccessLevel = Events;
//	SetConfigString("DefaultPlayer", "Profile", PlayerProfile.CurrentProfile, "user.ini");
//	SetConfigString("DefaultPlayer", "Name", PlayerProfile.InfoName, "user.ini");
//	SetConfigString("DefaultPlayer", "Class", PlayerProfile.InfoClass, "user.ini");

	ShowCharInfo();	
}


// update Character info in the PDA
function ShowCharInfo()
{
	local int CompletedEvents;
	local string PName;
	local int Points;

	// show appropriate screen only
	HideChildWindow(OptionsScreen);
	HideChildWindow(ControlsScreen);
	HideChildWindow(MultiPlayerScreen);
	MultiPlayerScreenShown = False;
	ShowStatusWindow(False);
	ShowChildWindow(MainScreen);

	//  PDA Picture
	SetCharPicture(PlayerProfile.GetPKidName(0));

	//  Character Name
	if(MainScreen.BotmatchScreen == none)
	SetScreenTitle(GetPlayerOwner().PlayerReplicationInfo.PlayerName $ MainScreenTitleStats);

	PName = PlayerProfile.GetPName(0);
	CompletedEvents = PlayerProfile.GetCompletions();
	Points = PlayerProfile.GetPTotalScore(0);

	MainScreen.ShowCharInfo( PName, MainScreenTitleLevel $ " " $ Rank,
		Points, DifficultyDesc, CompletedEvents);
}

function Play(optional string StartMap, optional bool bNoClose)
{
	local string URL;
	local GameInfo NewGame;
	local string GameType;
	local string Map;

	UpdatePlayer();						// from our array to player ram

//##nerf WES
// Only need to save profile for single player game. No need to do it in multiplayer.

	if (!bMultiplayerMode)
	{
		PlayerProfile.SaveProfiles();		// from our array to USER.INI
		if( (MainScreen.BotmatchScreen != None && MainScreen.BotmatchScreen.WindowIsVisible()) || (MainScreen.MutatorsScreen != None && MainScreen.MutatorsScreen.WindowIsVisible()))
		{
			log("Starting Botmatch");
			MainScreen.BotmatchScreen.StartMatch();
		}
	}

//log( "PLAY "$StartMap$" bNC = "$bNoClose );
//log( "PLAY MPM = "$bMultiPlayerMode );
//	if (MultiPlayerScreen.WindowIsVisible())

//	if ( bMultiPlayerMode )
	else
	{
		if (MultiPlayerScreen.SetupServerScreen != None && MultiPlayerScreen.SetupServerScreen.WindowIsVisible())
		{
			log("Starting Multiplayer Server");
			MultiPlayerScreen.SetupServerScreen.StartServer();
		}
		else if (MultiPlayerScreen.JoinGameScreen != None && MultiPlayerScreen.JoinGameScreen.WindowIsVisible())
		{
			log("Joining a Multiplayer Game");
			MultiPlayerScreen.JoinGameScreen.JoinGame();
		}
		else if (MultiPlayerScreen.MutatorsScreen != None && MultiPlayerScreen.MUtatorsScreen.WindowIsVisible())
		{
			log("Starting Multiplayer Server");
			MultiPlayerScreen.SetupServerScreen.StartServer();
		}

//log( "PLAY MPM, closing and returning" );
		if (!bNoClose)
			Root.Close();
		return;
	}

	if (!bNoClose)
		Root.Close();

//	GetPlayerOwner().TotalScore = PlayerProfile.GetPTotalScore(0);
//	GetPlayerOwner().ArenaAccessLevel = PlayerProfile.GetPAccessLevel(0);

	if (StartMap == "")
	{
		log("Returning to existing single-player game");
		return;
	}

	log("Starting a Singleplayer Game");

	if (!bMustTravel)
		return;

	bMustTravel = False;

	StartMap = ReadyRooms[GetPlayerOwner().ArenaAccessLevel]
		$ "?Class=" $ PlayerClass
		$ "?Difficulty=" $ Difficulty
		$ "?Name="  $ GetPlayerOwner().PlayerReplicationInfo.PlayerName
		$ "?Team="  $ GetPlayerOwner().PlayerReplicationInfo.Team
		$ "?Rate="  $ GetPlayerOwner().Player.CurrentNetSpeed;

	GetPlayerOwner().ClientTravel(StartMap, TRAVEL_Absolute, false);
}

function ExitGame()
{
	local NerfQuitBox W;
	local UWindowFramedWindow F;
	
//	PlayerProfile.SaveProfiles();		// from our array to USER.INI

	ConfirmExit = NerfQuitBox(Root.CreateWindow(class'NerfQuitBox', 100, 100, 100, 100, Self));
	ConfirmExit.SetupMessageBox(ConfirmExitTitle, ConfirmExitText, MB_YesNo, MR_No);
	F = UWindowFramedWindow(GetParent(class'UWindow.UWindowFramedWindow'));

	if (F != None)
		F.ShowModal(ConfirmExit);
	else
		Root.ShowModal(ConfirmExit);
}

function NerfMessageBoxDone(NerfMessageBox W, MessageBoxResult Result)
{
	if (W == ConfirmExit)
	{
		SetPlayCredits(ConfirmExit.bPlayCredits);
		ConfirmExit = None;
		if (Result == MR_Yes)
		{
			SetConfigString("Engine.Engine", "RRStart", "cold", "Nerf.ini");

// DSL - save game safety -- EuroPatch
	UpdateFromPlayer();
	PlayerProfile.StoreCurrentProfile();
// end of EuroPatch
			NerfRootWindow(Root).DoQuitGame();
			if ( bMultiplayerMode ) DeactivateMultiplayerScreen();
			SetDefaultPlayers();				// always come up as single player
			SetConfigString("Engine.PlayerPawn", "bMatriculate", "false", "user.ini");
			PlayerProfile.SaveProfiles();		// from our array to USER.INI
			GetPlayerOwner().ConsoleCommand("Exit");
		}
	}
}

function ShowStatusWindow(bool yn)
{
	if (StatusWindow != None)
		if (yn)
			ShowChildWindow(StatusWindow);
		else
			HideChildWindow(StatusWindow);
}

function SetScreenTitle(String S)
{
	ScreenTitleLabel.SetText(S);
}

function Display(bool bShow)
{
	if (bShow)
	{
		UpdateData();
		GetPlayerOwner().PlaySound(ShowSound, SLOT_Interface);

		if (NameCard != None)		HideChildWindow(NameCard);
		if (CharacterCard != None)	HideChildWindow(CharacterCard);
		if (LevelCard != None)		HideChildWindow(LevelCard);
		if (ProfileCard != None)	HideChildWindow(ProfileCard);

		EnablePDA(True);

//		if ( GetLevel().NetMode != NM_Standalone )		// activate Multiplayer mode
		if ( bMultiplayerMode )
		{
			ActivateMultiplayerScreen();
		}
		else
			ShowCharInfo();
	}
	else
	{
		GetPlayerOwner().PlaySound(HideSound, SLOT_Interface);
		if (bMustTravel)
			Play(ReadyRooms[GetPlayerOwner().ArenaAccessLevel]);
	}
}

function bool EnablePDA(bool bEnable)
{
	if (bEnable == WindowEnabled)
		return False;				// no change

	WindowEnabled = bEnable;			// Disable PDA window notify
	return True;
}

function int ClassToIndex(string ClassString)
{
	local int i;

	for (i = 0; i < ArrayCount(CharClass); i++)
		if (CharClass[i] == ClassString)
			return i;

	return 0;				// not found
}

function string ClassToPic(string ClassString)
{
	local int i;

	for (i = 0; i < ArrayCount(CharClass); i++)
		if (CharClass[i] == ClassString)
			return CharPicName[i];
	
	return string(None);	// not found
}

function ResolutionChanged(float W, float H)
{
	Super.ResolutionChanged(W, H);

	if (OptionsScreen != None)
		OptionsScreen.ResolutionChanged(W,H);
}

function CenterWindow()
{
	ParentWindow.WinLeft = (NerfRootWindow(Root).ScreenWidth - PDAWidth) / 2;
	ParentWindow.WinTop = (NerfRootWindow(Root).ScreenHeight - PDAHeight) / 2;
}

function SetCharPicture(string PicName)	{	/* implemented in subclass */	}
function ActivateMultiplayerScreen()	{	/* implemented in subclass */	}
function DeactivateMultiplayerScreen()	{	/* implemented in subclass */	}

defaultproperties
{
      PlayerProfileClass="NerfMenu.NerfPlayerProfile"
      ReadyRooms="RR-Amateur"
      ReadyRooms(1)="RR-Sequoia"
      ReadyRooms(2)="RR-Orbital"
      ReadyRooms(3)="RR-Barracuda"
      ReadyRooms(4)="RR-Asteroid"
      ReadyRooms(5)="RR-Sky"
      ReadyRooms(6)="RR-Luna"
      ReadyRooms(7)="RR-Champion"
      ShowSound=Sound'NerfRes.PDAUp'
      HideSound=Sound'NerfRes.PDADown'
      Difficulty=255
      CharClass="NerfKids.Ted"
      CharClass(1)="NerfKids.Jami"
      CharClass(2)="NerfKids.Ryan"
      CharClass(3)="NerfKids.Sarge"
      CharClass(4)="NerfKids.Hope"
      CharClass(5)="NerfKids.Todd"
      CharClass(6)="NerfKids.William"
      CharClass(7)="NerfKids.Justin"
      CharClass(8)="NerfKids.Judge"
      CharClass(9)="NerfKids.OMalley"
      CharClass(10)="NerfKids.Riles"
      CharClass(11)="NerfKids.Sam"
      CharClass(12)="NerfKids.LittleTree"
      CharClass(13)="NerfKids.WaterSpirit"
      CharClass(14)="NerfKids.Granite"
      CharClass(15)="NerfKids.Rabbit"
      CharClass(16)="NerfKids.Jamie"
      CharClass(17)="NerfKids.Phoebe"
      CharClass(18)="NerfKids.Brin"
      CharClass(19)="NerfKids.Callie"
      CharClass(20)="NerfKids.Jonas"
      CharClass(21)="NerfKids.Troy"
      CharClass(22)="NerfKids.Roger"
      CharClass(23)="NerfKids.Lori"
      CharClass(24)="NerfKids.Newton"
      CharClass(25)="NerfKids.Frazier"
      CharClass(26)="NerfKids.Mary"
      CharClass(27)="NerfKids.Georgie"
      CharClass(28)="NerfKids.Jane"
      CharClass(29)="NerfKids.Wes"
      CharClass(30)="NerfKids.Vince"
      CharClass(31)="NerfKids.Sharon"
      CharPicName="NerfRes.CardTed"
      CharPicName(1)="NerfRes.CardJami"
      CharPicName(2)="NerfRes.CardRyan"
      CharPicName(3)="NerfRes.CardSarge"
      LevelDescriptions="Nerf"
      LevelDescriptions(1)="Amateur"
      LevelDescriptions(2)="Super"
      LevelDescriptions(3)="Mega"
      StatsButtonText="Stats"
      StatsButtonHelp="Display"
      OptionsButtonText="Options"
      OptionsButtonHelp="Set"
      ControlsButtonText="Controls"
      ControlsButtonHelp="Adjusts"
      MultiPlayerButtonText="Multiplayer"
      MultiPlayerButtonHelp="Setup"
      PlayButtonText="Play"
      NewGameButtonText="New"
      NewGameButtonHelp="Start"
      ExitEventButtonText="Exit"
      ExitEventButtonHelp="Quit"
      QuitButtonText="Quit"
      QuitButtonHelp="Exit"
      ConfirmExitTitle="Confirm"
      ConfirmExitText="Are"
      MainScreenTitleStats="'"
      MainScreenTitleLevel="Level"
      PlayerName="Player"
}
