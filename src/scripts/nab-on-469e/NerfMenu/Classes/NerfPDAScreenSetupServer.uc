class NerfPDAScreenSetupServer extends NerfWindow;

var bool Initialized;
var bool Changed;
var Class IpServerClass;

// Event
var config string GameType;
var class<GameInfo> GameClass;
var string GameINI;
var string Games[64];
var int MaxGames;
var NerfSelectorControl EventSelector;
var localized string EventText;
var localized string EventHelp;

// Arena
var config string Map;
var NerfSelectorControl ArenaSelector;
var localized string ArenaText;
var localized string ArenaHelp;

// Weapon Pak
var config string WeaponPak;
var NerfSelectorControl WeaponPakSelector;
var localized string WeaponPakText;
var localized string WeaponPakHelp;
var config string WeaponPakClass[10];
var localized string WeaponPakNames[10];

// Point Limit
var config int PointLimit;
var NerfEditControl PointLimitEdit;
var localized string PointLimitText;
var localized string PointLimitHelp;

// Time Limit
var config int TimeLimit;
var NerfEditControl TimeLimitEdit;
var localized string TimeLimitText;
var localized string TimeLimitHelp;

// Max Players
var config int MaxPlayers;
var NerfEditControl MaxPlayersEdit;
var localized string MaxPlayersText;
var localized string MaxPlayersHelp;

// Server Name
var config string ServerName;
var NerfEditControl ServerNameEdit;
var localized string ServerNameText;
var localized string ServerNameHelp;

// Publish Server
var config bool PublishServer;
var UWindowLabelControl PublishServerLabel;
var localized string PublishServerText;

var NerfButtonControl PublishServerOnButton;
var localized string PublishServerOnText;
var localized string PublishServerOnHelp;

var NerfButtonControl PublishServerOffButton;
var localized string PublishServerOffText;
var localized string PublishServerOffHelp;

//// Team Play
//var config bool TeamPlay;
//var UWindowLabelControl TeamPlayLabel;
//var localized string TeamPlayText;
//
//var NerfButtonControl TeamPlayOnButton;
//var localized string TeamPlayOnText;
//var localized string TeamPlayOnHelp;
//
//var NerfButtonControl TeamPlayOffButton;
//var localized string TeamPlayOffText;
//var localized string TeamPlayOffHelp;

// Weapon Stay
var config bool WeaponStay;
var UWindowLabelControl WeaponStayLabel;
var localized string WeaponStayText;

var NerfButtonControl WeaponStayOnButton;
var localized string WeaponStayOnText;
var localized string WeaponStayOnHelp;

var NerfButtonControl WeaponStayOffButton;
var localized string WeaponStayOffText;
var localized string WeaponStayOffHelp;

// Dedicated Server
var config bool DedicatedServer;
var UWindowLabelControl DedicatedServerLabel;
var localized string DedicatedServerText;

var NerfButtonControl DedicatedServerOnButton;
var localized string DedicatedServerOnText;
var localized string DedicatedServerOnHelp;

var NerfButtonControl DedicatedServerOffButton;
var localized string DedicatedServerOffText;
var localized string DedicatedServerOffHelp;

// Difficulty

var NerfSelectorControl DiffSelector;
var localized string DiffText;
var localized string DiffHelp;
var localized string Diff[4];
var int DiffStore;

// Mutators
var localized string MutatorString;

var config string SavedMutatorString;

var config int NumInitialBots;
var UWindowCheckbox BotsCheck;
var NerfEditControl BotsEdit;
var UWindowLabelControl BotsLabel;
var localized string BotsCheckText;
var localized string BotsEditText;
var localized string BotsCheckHelp;
var localized string BotsEditHelp;

var string ValidateServer;
var int FragLimit;

function StartServer()
{
	local string URL;
	local GameInfo NewGame;
	
	Notify(ServerNameEdit, DE_Change);
	GameClass = class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
	GameINI = Left(string(GameClass), InStr(string(GameClass), ".")) $ ".ini";
	if(GameINI == "NerfI.ini")
		GameINI = "System.ini";

	NewGame = GetPlayerOwner().Spawn(GameClass);
	NewGame.ResetGame();
	
	//MutatorString = NerfPDAScreenMultiplayer(ParentWindow).MutatorsScreen.SavedMutatorList;
	MutatorString = GetConfigString("NerfMenu.NerfPDAScreenMutatorsServer", "SavedMutatorList", "System.ini");

	DeathMatchGame(NewGame).Default.FragLimit = PointLimit;
	DeathMatchGame(NewGame).Default.TimeLimit = TimeLimit;
	DeathMatchGame(NewGame).Default.MaxPlayers = MaxPlayers;
	DeathMatchGame(NewGame).Default.bCoopWeaponMode	= WeaponStay;
	DeathMatchGame(NewGame).Default.bHardCoreMode = bool(GetConfigString("NerfI.DeathMatchGame","bHardCoreMode",GameIni));
	DeathMatchGame(NewGame).Default.bMegaSpeed = bool(GetConfigString("NerfI.DeathMatchGame","bMegaSpeed",GameIni));
	DeathMatchGame(NewGame).Default.bUseRecommendedBotCountOnline = BotsCheck.bChecked;
	DeathMatchGame(NewGame).Default.InitialBots = NumInitialBots;

	// FIXME: TODO: implement team play
	NewGame.Destroy();
	
	SetConfigString(GameClass,"InitialBots",int(BotsEdit.GetValue()),GameINI);
	SetConfigString(GameClass,"bUseRecommendedBotCountOnline",string(BotsCheck.bChecked),GameINI);
	SetConfigString(GameClass,"bHardCoreMode",bool(GetConfigString("NerfI.DeathmatchGame","bHardCoreMode",GameINI)),GameINI);
	SetConfigString(GameClass,"bMegaSpeed",bool(GetConfigString("NerfI.DeathmatchGame","bMegaSpeed",GameINI)),GameINI);
	
	URL = Map $ "?Game=" $ GameType;
	URL = URL $ "?TimeLimit=" $ TimeLimit;
	//URL = URL $ "?FragLimit=" $ PointLimit;
	
		
	if ((DiffStore < 0) || (DiffStore > 3))
	DiffStore = 1;
	URL = URL $ "?Difficulty=" $ DiffStore;
	if (GetPlayerOwner().Level.Game != None)
		URL = URL $ "?GameSpeed=" $ GetPlayerOwner().Level.Game.GameSpeed;
	if (!DedicatedServer)
		URL = URL $ "?Listen";
	if(!BotsCheck.bChecked)
		URL = URL $ "?bots=" $ int(BotsEdit.GetValue());
	URL = URL $ "?CoopWeaponMode=" $ WeaponStay;
	URL = URL $ "?Mutator=" $ MutatorString;
	if(MutatorString != "")
	SavedMutatorString = MutatorString;
	
	if((!bool(GetConfigString(GameClass,"bMegaSpeed",GameINI))) && (!bool(GetConfigString(GameClass,"bHardCoreMode",GameINI))))
		URL = URL $ "?Variant=0";
	else if((bool(GetConfigString(GameClass,"bMegaSpeed",GameINI))) && (!bool(GetConfigString(GameClass,"bHardCoreMode",GameINI))))
		URL = URL $ "?Variant=1";
	else if((!bool(GetConfigString(GameClass,"bMegaSpeed",GameINI))) && (bool(GetConfigString(GameClass,"bHardCoreMode",GameINI))))
		URL = URL $ "?Variant=2";
	else if((bool(GetConfigString(GameClass,"bMegaSpeed",GameINI))) && (bool(GetConfigString(GameClass,"bHardCoreMode",GameINI))))
		URL = URL $ "?Variant=3";
	
	SaveConfig();
	log("URL: '" $ URL $ "'");

//	GetPlayerOwner().PlayEnterSound();
	Root.Close();

	if (DedicatedServer)
	{
		UpdateServerName();
		log("Starting a Dedicated Server");
		
		GetPlayerOwner().ConsoleCommand("RELAUNCH " $ URL $ " -server log=" $ GameClass.Default.ServerLogName);
	}
	else
	{
		UpdateServerName();
		log("Starting a Multiplayer Server");

		GetPlayerOwner().ClientTravel(URL, TRAVEL_Absolute, false);
	}
}

function Created()
{
	local int ControlWidth, ControlLeft;
	local int ControlTop;

	// Event
	local int i, j, Selection;
	local class<GameInfo> TempClass;
	local string TempGame;
	local string NextGame;
	local string TempGames[64];
	local bool bFoundSavedGameClass;

	Initialized = False;
	
	GameIni = "System.ini";

	PointLimit = int(GetConfigString("NerfMenu.NerfPDAScreenSetupServer", "PointLimit", GameINI));
	TimeLimit = int(GetConfigString("NerfMenu.NerfPDAScreenSetupServer", "TimeLimit", GameINI));

	// Force IPServer to load
	IPServerClass = Class(DynamicLoadObject("IpServer.UdpServerUplink", class'Core.Class'));

	Super.Created();

	ControlWidth = WinWidth - 20;
	ControlLeft = 10;
	ControlTop = 0;

	//
	// Create components.
	//

	// Event (GameType)
	EventSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	EventSelector.SetText(EventText);
	EventSelector.SetHelpText(EventHelp);
	EventSelector.SetFont(F_Normal);
	EventSelector.SetEditable(False);
	EventSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Compile a list of all event types (gametypes)
	i = 0;
	NextGame = GetPlayerOwner().GetNextInt("GameInfo", 0); 
	while (NextGame != "")
	{
		if(NextGame != "")
		{
			TempClass = Class<GameInfo>(DynamicLoadObject(NextGame, class'Core.Class'));
									   
			if(TempClass != none)
			{
				EventSelector.AddItem(TempClass.Default.GameName, NextGame);
				MaxGames++;
			}
		}
		i++;
		if(i == 64)
		{
			Log("More than 64 gameinfos listed in int files");
			break;
		}
		NextGame = GetPlayerOwner().GetNextInt("GameInfo", i);
	}
	
	Selection = 0;


	// Fill the control with events (gametypes)
	for (i = 0; i < 64; i++)
	{
		NextGame = EventSelector.List.GetItemValue2(i);
		if (NextGame != "")
		{
			Games[i] = NextGame;
			if ( !bFoundSavedGameClass && (Games[i] ~= GameType) )
			{
				bFoundSavedGameClass = true;
				Selection = i;
			}													   	  
		}
		else
			i = 64;
	}
	
	EventSelector.Sort();
	EventSelector.SetSelectedIndex(EventSelector.FindItemIndex2(GetConfigString("NerfMenu.NerfPDAScreenSetupServer", "GameType", "System.ini"), true));
	GameType = EventSelector.GetValue2();
	GameClass = Class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
	GameINI = Left(string(GameClass), InStr(string(GameClass), ".")) $ ".ini";
	if(GameINI == "NerfI.ini")
		GameINI = "System.ini";
	ControlTop += 20;

	// Arena
	ArenaSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	ArenaSelector.SetText(ArenaText);
	ArenaSelector.SetHelpText(ArenaHelp);
	ArenaSelector.SetFont(F_Normal);
	ArenaSelector.SetEditable(False);
	ArenaSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	IterateMaps(Map);
	ControlTop += 20;

//	// Weapon Pak
//	WeaponPakSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
//	WeaponPakSelector.SetText(WeaponPakText);
//	WeaponPakSelector.SetHelpText(WeaponPakHelp);
//	WeaponPakSelector.SetFont(F_Normal);
//	WeaponPakSelector.SetEditable(False);
//	WeaponPakSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
//	for (i = 0; i < 10; i++)
//	{
//		if (WeaponPakNames[i] == "")
//			break;
//
//		WeaponPakSelector.AddItem(WeaponPakNames[i], WeaponPakClass[i]);
//	}
//	WeaponPakSelector.SetSelectedIndex(Max(WeaponPakSelector.FindItemIndex2(WeaponPak),0));	
//	ControlTop += 20;

	// Point Limit
	PointLimitEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	PointLimitEdit.SetText(PointLimitText);
	PointLimitEdit.SetHelpText(PointLimitHelp);
	PointLimitEdit.SetFont(F_Normal);
	PointLimitEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	PointLimitEdit.SetNumericOnly(True);
	PointLimitEdit.SetMaxLength(5);
	PointLimitEdit.SetValue(string(PointLimit));
	ControlTop += 20;

	// Time Limit
	TimeLimitEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	TimeLimitEdit.SetText(TimeLimitText);
	TimeLimitEdit.SetHelpText(TimeLimitHelp);
	TimeLimitEdit.SetFont(F_Normal);
	TimeLimitEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	TimeLimitEdit.SetNumericOnly(True);
	TimeLimitEdit.SetMaxLength(3);
	TimeLimitEdit.SetValue(string(TimeLimit));
	ControlTop += 20;

	// Max Players
	MaxPlayersEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	MaxPlayersEdit.SetText(MaxPlayersText);
	MaxPlayersEdit.SetHelpText(MaxPlayersHelp);
	MaxPlayersEdit.SetFont(F_Normal);
	MaxPlayersEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MaxPlayersEdit.SetNumericOnly(True);
	MaxPlayersEdit.SetMaxLength(2);
	MaxPlayersEdit.SetDelayedNotify(False);
	MaxPlayersEdit.SetValue(string(MaxPlayers));
	ControlTop += 20;

	// Server Name
	ServerNameEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	ServerNameEdit.SetText(ServerNameText);
	ServerNameEdit.SetHelpText(ServerNameHelp);
	ServerNameEdit.SetFont(F_Normal);
	ServerNameEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	ServerNameEdit.SetNumericOnly(False);
	ServerNameEdit.SetMaxLength(40);
	ServerNameEdit.SetDelayedNotify(True);
	ServerName = GetPlayerOwner().GameReplicationInfo.ServerName;
	ServerNameEdit.SetValue(ServerName);
	ControlTop += 20;

	//
	// Publish Server on Master Server (i.e. GameSpy, etc.)
	//
	// label
	PublishServerLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	PublishServerLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	PublishServerLabel.SetText(PublishServerText);
	PublishServerLabel.SetFont(F_Normal);

	// Publish Server ON button
	PublishServerOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 20));
	PublishServerOnButton.bIgnoreLDoubleclick = True;
	PublishServerOnButton.SetText(PublishServerOnText);
	PublishServerOnButton.SetHelpText(PublishServerOnHelp);
	PublishServerOnButton.SetFont(F_Normal);
	PublishServerOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Publish Server OFF button
	PublishServerOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 20));
	PublishServerOffButton.bIgnoreLDoubleclick = True;
	PublishServerOffButton.SetText(PublishServerOffText);
	PublishServerOffButton.SetHelpText(PublishServerOffHelp);
	PublishServerOffButton.SetFont(F_Normal);
	PublishServerOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetPublishServer(GetPlayerOwner().ConsoleCommand("get IpServer.UdpServerUplink DoUplink") ~= "True");
	ControlTop += 25;

	//
	// Team Play
	//
	// label
//	TeamPlayLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
//	TeamPlayLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
//	TeamPlayLabel.SetText(TeamPlayText);
//	TeamPlayLabel.SetFont(F_Normal);
//
//	// Team Play ON button
//	TeamPlayOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 20));
//	TeamPlayOnButton.bIgnoreLDoubleclick = True;
//	TeamPlayOnButton.SetText(TeamPlayOnText);
//	TeamPlayOnButton.SetHelpText(TeamPlayOnHelp);
//	TeamPlayOnButton.SetFont(F_Normal);
//	TeamPlayOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
//
//	// Team Play OFF button
//	TeamPlayOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 20));
//	TeamPlayOffButton.bIgnoreLDoubleclick = True;
//	TeamPlayOffButton.SetText(TeamPlayOffText);
//	TeamPlayOffButton.SetHelpText(TeamPlayOffHelp);
//	TeamPlayOffButton.SetFont(F_Normal);
//	TeamPlayOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
//	SetTeamPlay(TeamPlay);
//	ControlTop += 25;

	//
	// Weapons Stay
	//
	// label
	WeaponStayLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	WeaponStayLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	WeaponStayLabel.SetText(WeaponStayText);
	WeaponStayLabel.SetFont(F_Normal);

	// Weapons Stay ON button
	WeaponStayOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 20));
	WeaponStayOnButton.bIgnoreLDoubleclick = True;
	WeaponStayOnButton.SetText(WeaponStayOnText);
	WeaponStayOnButton.SetHelpText(WeaponStayOnHelp);
	WeaponStayOnButton.SetFont(F_Normal);
	WeaponStayOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Weapons Stay OFF button
	WeaponStayOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 20));
	WeaponStayOffButton.bIgnoreLDoubleclick = True;
	WeaponStayOffButton.SetText(WeaponStayOffText);
	WeaponStayOffButton.SetHelpText(WeaponStayOffHelp);
	WeaponStayOffButton.SetFont(F_Normal);
	WeaponStayOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetWeaponStay(WeaponStay);
	ControlTop += 25;

	//
	// Dedicated Server
	//
	// label
	DedicatedServerLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 20));
	DedicatedServerLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	DedicatedServerLabel.SetText(DedicatedServerText);
	DedicatedServerLabel.SetFont(F_Normal);

	// Dedicated Server ON button
	DedicatedServerOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 20));
	DedicatedServerOnButton.bIgnoreLDoubleclick = True;
	DedicatedServerOnButton.SetText(DedicatedServerOnText);
	DedicatedServerOnButton.SetHelpText(DedicatedServerOnHelp);
	DedicatedServerOnButton.SetFont(F_Normal);
	DedicatedServerOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Dedicated Server OFF button
	DedicatedServerOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 20));
	DedicatedServerOffButton.bIgnoreLDoubleclick = True;
	DedicatedServerOffButton.SetText(DedicatedServerOffText);
	DedicatedServerOffButton.SetHelpText(DedicatedServerOffHelp);
	DedicatedServerOffButton.SetFont(F_Normal);
	DedicatedServerOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetDedicatedServer(DedicatedServer);
	ControlTop += 25;
	
	// Difficulty
	DiffSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	DiffSelector.SetText(DiffText);
	DiffSelector.SetHelpText(DiffHelp);
	DiffSelector.SetFont(F_Normal);
	DiffSelector.SetEditable(False);
	DiffSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	DiffSelector.AddItem(Diff[0], "Nerf Junior");
	DiffSelector.AddItem(Diff[1], "Amateur Pro");
	DiffSelector.AddItem(Diff[2], "Super Nerf Pro");
	DiffSelector.AddItem(Diff[3], "Mega Nerf");
	DiffStore = GetPlayerOwner().level.game.Difficulty;
	DiffSelector.SetSelectedIndex(GetPlayerOwner().level.game.Difficulty);

	ControlTop += 20;

	// Bots
	BotsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, ControlWidth/2, 20));
	BotsLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsLabel.SetText(BotsEditText);
	BotsLabel.SetFont(F_Normal);
	BotsEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft + ControlWidth/ 3.33, ControlTop, ControlWidth/ 2.5, 1));
	BotsEdit.SetHelpText(BotsEditHelp);
	BotsEdit.SetFont(F_Normal);
	BotsEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsEdit.SetNumericOnly(True);
	BotsEdit.SetMaxLength(2);
	BotsEdit.SetDelayedNotify(False);
	BotsEdit.SetValue(string(NumInitialBots));
	
	// Checkbox
	BotsCheck = UWindowCheckbox(CreateControl(class'UWindow.UWindowCheckbox', ControlLeft + 2.6* ControlWidth/ 3.5, ControlTop, ControlWidth/ 3.75, 1));
	BotsCheck.SetText(BotsCheckText);
	BotsCheck.SetHelpText(BotsCheckHelp);
	BotsCheck.SetFont(F_Normal);
	BotsCheck.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsCheck.bChecked = bool(GetConfigString(GameClass,"bUseRecommendedBotCountOnline",GameINI));
	
	// Mutators
	/*MutatorEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	MutatorEdit.SetText(MutatorText);
	MutatorEdit.SetHelpText(MutatorHelp);
	MutatorEdit.SetFont(F_Normal);
	MutatorEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MutatorEdit.SetNumericOnly(False);
	MutatorEdit.SetMaxLength(1024);
	MutatorEdit.SetDelayedNotify(True);
	if(SavedMutatorString != "")
	MutatorEdit.SetValue(SavedMutatorString);
	ControlTop += 20;*/

	Initialized = True;
}

function IterateMaps(string DefaultMap)
{
	local string FirstMap, NextMap, TestMap;
	local int Selected;
	local string MapName, MapTitle;
//##nerf WES 
// Prefix of the Map
	local string PrefixString;
	local int Marker;
	local LevelSummary L;

	FirstMap = GetPlayerOwner().GetMapName(GameClass.Default.MapPrefix, "", 0);

	ArenaSelector.Clear();
	NextMap = FirstMap;

	while (!(FirstMap ~= TestMap))
	{
		L = LevelSummary(DynamicLoadObject(NextMap$".LevelSummary", class'Engine.LevelSummary'));
		MapName = FriendlyMapName(NextMap);
		
		if(L != None)
			MapTitle = L.Title;
		else
			MapTitle = "ERROR LOADING " $ MapName;
		
		if(MapTitle == "")
			MapTitle = MapName;
		// Add the map.

//##nerf WES 
// Checking Tutorial Levels.
		if (!(MapName ~= "Tut"))
			ArenaSelector.AddItem(MapTitle, NextMap);

		// Get the next map.
		NextMap = GetPlayerOwner().GetMapName(GameClass.Default.MapPrefix, NextMap, 1);

		// Text to see if this is the last.
		TestMap = NextMap;
	}
	ArenaSelector.Sort();

	ArenaSelector.SetSelectedIndex(Max(ArenaSelector.FindItemIndex2(DefaultMap, True), 0));	
}

function Notify(UWindowDialogControl C, byte E)
{
	Super.Notify(C, E);

	Changed = False;

	switch (E)
	{
	case DE_Change:
		switch(C)
		{
		case EventSelector:
			GameChanged();
			Changed = True;
			break;

		case ArenaSelector:
			MapChanged();
			Changed = True;
			break;

//		case WeaponPakSelector:
//			WeaponPak = WeaponPakSelector.GetValue2();
//			// FIXME: currently does nothing
//			Changed = True;
//			break;

		case PointLimitEdit:
			PointLimit = int(PointLimitEdit.GetValue());
			Changed = True;
			break;

		case TimeLimitEdit:
			TimeLimit = int(TimeLimitEdit.GetValue());
			Changed = True;
			break;

		case MaxPlayersEdit:
			if(int(MaxPlayersEdit.GetValue()) > 32)
				MaxPlayersEdit.SetValue("32");
			MaxPlayers = int(MaxPlayersEdit.GetValue());
			Changed = True;
			break;

		case ServerNameEdit:
		ValidateServer = ServerNameEdit.GetValue();
		ReplaceText(ValidateServer," ","");
			if(ValidateServer == "")
				ServerNameEdit.SetValue(default.ServerName);
			ServerName = ServerNameEdit.GetValue();
			GetPlayerOwner().GameReplicationInfo.ServerName = ServerName;
			GetPlayerOwner().GameReplicationInfo.Default.ServerName = ServerName;
			GetPlayerOwner().GameReplicationInfo.Static.StaticSaveConfig();
//			class'Engine.GameReplicationInfo'.Default.ServerName = ServerName;
//			class'Engine.GameReplicationInfo'.Static.StaticSaveConfig();
			Changed = True;
			break;
			
		case DiffSelector:
			DiffChanged();
			Changed = True;
			break;
			
		case BotsEdit:
			if(int(BotsEdit.GetValue()) > 32)
				BotsEdit.SetValue("32");
			NumInitialBots = int(BotsEdit.GetValue());
			SetConfigString(GameClass,"InitialBots",int(BotsEdit.GetValue()),GameINI);
			
			if((!BotsCheck.bChecked) && (int(BotsEdit.GetValue()) == 0))
				SetConfigString(GameClass,"bMultiplayerBots","False",GameINI);
			else
				SetConfigString(GameClass,"bMultiplayerBots","True",GameINI);
				
			Changed = True;
			break;
			
		case BotsCheck:
			SetConfigString(GameClass,"bUseRecommendedBotCountOnline",string(BotsCheck.bChecked),GameINI);
			
			if((!BotsCheck.bChecked) && (int(BotsEdit.GetValue()) == 0))
				SetConfigString(GameClass,"bMultiplayerBots","False",GameINI);
			else
				SetConfigString(GameClass,"bMultiplayerBots","True",GameINI);
				
			Changed = True;
			break;
		}
		break;

	case DE_Click:
		switch (C)
		{
		case PublishServerOnButton:
			SetPublishServer(True);
			Changed = True;
			break;

		case PublishServerOffButton:
			SetPublishServer(False);
			Changed = True;
			break;

//		case TeamPlayOnButton:
//			SetTeamPlay(True);
//			Changed = True;
//			break;
//
//		case TeamPlayOffButton:
//			SetTeamPlay(False);
//			Changed = True;
//			break;
//
		case WeaponStayOnButton:
			SetWeaponStay(True);
			break;

		case WeaponStayOffButton:
			SetWeaponStay(False);
			break;

		case DedicatedServerOnButton:
			SetDedicatedServer(True);
			break;

		case DedicatedServerOffButton:
			SetDedicatedServer(False);
			break;
		}
		break;
	}
	if (Initialized && Changed)
	{
		SaveConfig();
		if(DeathmatchGame(GetPlayerOwner().Level.Game) != none)
			DeathmatchGame(GetPlayerOwner().Level.Game).SaveConfig();
		if(GameClass != none)
			GameClass.SaveConfig();
	}
}

//
// Message handlers
//

//function SetTeamPlay(bool yn)
//{
//	TeamPlay = yn;
//	if (yn)
//	{
//		ButtonDown(TeamPlayOnButton);
//		ButtonUp(TeamPlayOffButton);
//	}
//	else
//	{
//		ButtonDown(TeamPlayOffButton);
//		ButtonUp(TeamPlayOnButton);
//	}
//}

function UpdateServerName()
{
	ServerName = ServerNameEdit.GetValue();
	GetPlayerOwner().GameReplicationInfo.ServerName = ServerName;
	GetPlayerOwner().GameReplicationInfo.Default.ServerName = ServerName;
	GetPlayerOwner().GameReplicationInfo.Static.StaticSaveConfig();
}

function DiffChanged()
{
	local string DiffName;
	
	DiffName = DiffSelector.GetValue();
	
	if(DiffName == "Nerf Junior")
	DiffStore = 0;
	else if(DiffName == "Amateur Pro")
	DiffStore = 1;
	else if(DiffName == "Super Nerf Pro")
	DiffStore = 2;
	else if(DiffName == "Mega Nerf")
	DiffStore = 3;
	else
	DiffStore = 1;
}

function SetWeaponStay(bool yn)
{
	if (Initialized && yn == WeaponStay)
		return;

	if (yn)
	{
		ButtonDown(WeaponStayOnButton);
		ButtonUp(WeaponStayOffButton);
		SetConfigString(GameClass,"bCoopWeaponMode","True",GameINI);
	}
	else
	{
		ButtonDown(WeaponStayOffButton);
		ButtonUp(WeaponStayOnButton);
		SetConfigString(GameClass,"bCoopWeaponMode","False",GameINI);
	}

	WeaponStay = yn;
	if (Initialized)
		Changed = True;
}

function SetPublishServer(bool yn)
{
	if (Initialized && yn == PublishServer)
		return;

	if (yn)
	{
		// TODO: add hacker warning here...
		ButtonDown(PublishServerOnButton);
		ButtonUp(PublishServerOffButton);
		GetPlayerOwner().ConsoleCommand("set IpServer.UdpServerUplink DoUplink True");
	}
	else
	{
		ButtonDown(PublishServerOffButton);
		ButtonUp(PublishServerOnButton);
		GetPlayerOwner().ConsoleCommand("set IpServer.UdpServerUplink DoUplink False");
	}

	PublishServer = yn;
	if (Initialized)
	{
		class'IpServer.UdpServerUplink'.Static.StaticSaveConfig();
		Changed = True;
	}
}

function SetDedicatedServer(bool yn)
{
	if (Initialized && yn == DedicatedServer)
		return;

	if (yn)
	{
		ButtonDown(DedicatedServerOnButton);
		ButtonUp(DedicatedServerOffButton);
	}
	else
	{
		ButtonDown(DedicatedServerOffButton);
		ButtonUp(DedicatedServerOnButton);
	}

	DedicatedServer = yn;
	if (Initialized)
		Changed = True;
}

function GameChanged()
{
	local int CurrentGame, i;

	if (!Initialized)
		return;

	if(GameClass != None)
		GameClass.static.StaticSaveConfig();

	CurrentGame = EventSelector.GetSelectedIndex();

	GameType = EventSelector.GetValue2();
	
	if(GameType != "")
		GameClass = Class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
		
	GameINI = Left(string(GameClass), InStr(string(GameClass), ".")) $ ".ini";
	if(GameINI == "NerfI.ini")
		GameINI = "System.ini";

	if (GameClass == None)
	{
		MaxGames--;
		if ( MaxGames > CurrentGame )
		{
			for ( i=CurrentGame; i<MaxGames; i++ )
				Games[i] = Games[i+1];
		}
		else if ( CurrentGame > 0 )
			CurrentGame--;
		EventSelector.SetSelectedIndex(CurrentGame);
		return;
	}
	if (ArenaSelector != None)
		IterateMaps(Map);
		
	BotsCheck.bChecked = bool(GetConfigString(GameClass,"bUseRecommendedBotCountOnline",GameINI));
	BotsEdit.SetValue(GetConfigString(GameClass,"InitialBots",GameINI));
}

function MapChanged()
{
	if (!Initialized)
		return;

	Map = ArenaSelector.GetValue2();
//	ScreenshotWindow.SetMap(BotmatchParent.Map);
}

function string FriendlyMapName(string MapName)
{
	local string FriendlyName;
	local string PrefixString;
	local int Marker;
	
	// Make map name more 'friendly'
	FriendlyName = Left(MapName, InStr(MapName, ".nrf"));	// strip file extension
	Marker = Instr(FriendlyName, " ");
	PrefixString = Left( FriendlyName, InStr(FriendlyName,"-"));

	// strip prefix
	if (Marker < 0)
		Marker = Instr(FriendlyName, "-");
	if (Marker > -1)
		FriendlyName = Right(FriendlyName, Len(FriendlyName) - Marker - 1);
		
	Marker = Max(Instr(PrefixString, "x"), Instr(PrefixString, "X"));
	
	if (Marker > -1)
	{
		PrefixString = Right (PrefixString, Len(PrefixString) - Marker - 1);
		if(PrefixString ~= "x")
			FriendlyName=FriendlyName $ " Bonus";
		else
			FriendlyName=FriendlyName $ " Bonus " $ PrefixString;
	}
	
	return FriendlyName;
}

defaultproperties
{
      GameType="NerfI.DeathMatchGame"
      Map="PM-Slam'sHauntedHomestead.nrf"
      WeaponPak="NerfWeapon.WeaponPak"
      WeaponPakClass="NerfWeapon.WeaponPak"
      TimeLimit=15
      MaxPlayers=16
      WeaponStay=True
      SavedMutatorString="RajMutators.vammo"
      EventText="Select"
      EventHelp="Select"
      ArenaText="Select"
      ArenaHelp="Select"
      WeaponPakText="Select"
      WeaponPakHelp="Pick"
      WeaponPakNames="Default"
      PointLimitText="Point"
      PointLimitHelp="The"
      TimeLimitText="Time"
      TimeLimitHelp="The"
      MaxPlayersText="Max"
      MaxPlayersHelp="Maximum"
      ServerName="Rajada's Server"
      ServerNameText="Server"
      ServerNameHelp="Name"
      PublishServerText="Publish"
      PublishServerOnText="PUBLIC"
      PublishServerOnHelp="List"
      PublishServerOffText="PRIVATE"
      PublishServerOffHelp="This"
      WeaponStayText="Blasters"
      WeaponStayOnText="STAY"
      WeaponStayOnHelp="Picked"
      WeaponStayOffText="NORMAL"
      WeaponStayOffHelp="Picked"
      DedicatedServerText="Dedicated"
      DedicatedServerOnText="DEDICATED"
      DedicatedServerOnHelp="Run"
      DedicatedServerOffText="PARTICIPATE"
      DedicatedServerOffHelp="This"
}
