//=============================================================================
// NerfPDAScreenSetupBotmatch.
//=============================================================================
class NerfPDAScreenSetupBotmatch expands NerfWindow;

var bool Initialized;
var bool Changed;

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

// Difficulty

var NerfSelectorControl DiffSelector;
var localized string DiffText;
var localized string DiffHelp;
var localized string Diff[4];
var int DiffStore;

// Mutators
var string MutatorString;
/*var NerfEditControl MutatorEdit;
var localized string MutatorText;
var localized string MutatorHelp;*/

var config string SavedMutatorString;
var NerfScreenshotWindow ScreenshotWindow;

var UWindowHTMLTextArea MapDescription;
var localized string MapDescriptionText;
var localized string MapName;

var() class BaseLevelClass;

var config int NumInitialBots;
var UWindowCheckbox BotsCheck;
var NerfEditControl BotsEdit;
var UWindowLabelControl BotsLabel;
var localized string BotsCheckText;
var localized string BotsEditText;
var localized string BotsCheckHelp;
var localized string BotsEditHelp;

var int FragLimit;


function StartMatch()
{
	local string URL;
	local GameInfo NewGame;

	GameClass = class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
	GameINI = Left(string(GameClass), InStr(string(GameClass), ".")) $ ".ini";
	if(GameINI == "NerfI.ini")
		GameINI = "System.ini";

	NewGame = GetPlayerOwner().Spawn(GameClass);
	NewGame.ResetGame();
	
	MutatorString = GetConfigString("NerfMenu.NerfPDAScreenMutatorsBotmatch", "SavedMutatorList", "System.ini");
	
	DeathMatchGame(NewGame).Default.FragLimit = PointLimit;
	DeathMatchGame(NewGame).Default.TimeLimit = TimeLimit;
	DeathMatchGame(NewGame).Default.bCoopWeaponMode	= WeaponStay;
	DeathMatchGame(NewGame).Default.bHardCoreMode = bool(GetConfigString("NerfI.DeathmatchGame","bHardCoreMode",GameINI));
	DeathMatchGame(NewGame).Default.bMegaSpeed = bool(GetConfigString("NerfI.DeathmatchGame","bMegaSpeed",GameINI));
	DeathMatchGame(NewGame).Default.bUseRecommendedBotCount = BotsCheck.bChecked;
	DeathMatchGame(NewGame).Default.InitialBots = NumInitialBots;

	NewGame.Destroy();
	
	SetConfigString(GameClass,"InitialBots",int(BotsEdit.GetValue()),GameINI);
	SetConfigString(GameClass,"bUseRecommendedBotCount",string(BotsCheck.bChecked),GameINI);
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
	Log("Starting botmatch at URL: '" $ URL $ "'");

//	GetPlayerOwner().PlayEnterSound();
	Root.Close();
	GetPlayerOwner().ClientTravel(URL, TRAVEL_Absolute, false);
	//GetPlayerOwner().ConsoleCommand("OPEN " $ URL );
	}
	
function FindMapInt(string TheMap)
{
	local string FirstInt, TestInt, friendlymapnamestring;
	local int MapIntNum;
	local LevelSummary L;
	
	if(TheMap == "")
		return;

	MapIntNum = 0;

	FirstInt = GetPlayerOwner().GetNextInt(String(BaseLevelClass), 0);
	TestInt = FirstInt;
	
	if(!(TestInt ~= TheMap))
	{	
		MapIntNum++;
		TestInt = GetPlayerOwner().GetNextInt(String(BaseLevelClass), MapIntNum);
	
		while (!(TestInt ~= ""))
		{
			if(TestInt ~= TheMap)
				break;
			
			MapIntNum++;
			TestInt = GetPlayerOwner().GetNextInt(String(BaseLevelClass), MapIntNum);
		}
	}
	GetPlayerOwner().GetNextIntDesc(String(BaseLevelClass), MapIntNum, MapName, MapDescriptionText);
	
	L = LevelSummary(DynamicLoadObject(TheMap$".LevelSummary", class'Engine.LevelSummary'));
	friendlymapnamestring = FriendlyMapName(TheMap);
	
	if(ScreenshotWindow.MapTitle != "")
		friendlymapnamestring = ScreenshotWindow.MapTitle;
		
	MapDescription.Clear();
	
	if(L == none)
	{
		MapDescription.AddText("ERROR: There was an error loading resources needed for this map. Please ensure the needed resources are installed properly. Check the log for more details.");
		MapDescription.AddText("");
	}
	
	if((MapName ~= TheMap) && (!(MapDescriptionText~= "")))
		MapDescription.AddText("<b>" $ friendlymapnamestring$ "</b>: " $ MapDescriptionText);
	else
		MapDescription.AddText("<b>" $ friendlymapnamestring$ "</b>: " $ "No description Available...");
	
	if(ScreenshotWindow.MapAuthor != "")
	{
		MapDescription.AddText("");
		MapDescription.AddText("<b>Author(s)</b>: " $ ScreenshotWindow.MapAuthor);
	}
	if(ScreenshotWindow.IdealPlayerCount != "")
	{
		MapDescription.AddText("");
		MapDescription.AddText("<b>Ideal Player Load</b>: " $ ScreenshotWindow.IdealPlayerCount);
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
	local bool bFoundSavedGameClass;

	Initialized = False;
	
	GameIni = "System.ini";

	PointLimit = int(GetConfigString("NerfMenu.NerfPDAScreenSetupBotmatch", "PointLimit", GameINI));
	TimeLimit = int(GetConfigString("NerfMenu.NerfPDAScreenSetupBotmatch", "TimeLimit", GameINI));

	Super.Created();

	ControlWidth = WinWidth - 20;
	ControlLeft = 10;
	ControlTop = 0;

	//
	// Create components.
	//
			ScreenshotWindow = NerfScreenshotWindow(CreateWindow(class'NerfScreenshotWindow', 0, 0, 100, 100));
	
	// Mutator description field
	MapDescription = UWindowHTMLTextArea(CreateControl(class'NerfHTMLTextArea', 102, 0, WinWidth-102, 99));
	MapDescription.Clear();
	MapDescription.AddText("Select a map...");
	//MapDescription.bTopCentric = True;
	MapDescription.bVCenter = True;
	MapDescription.bAutoScrollbar = True;
	MapDescription.SetFont(F_Normal);
	MapDescription.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	MapDescription.LinkColor.R = 255;
	MapDescription.LinkColor.G = 128;
	MapDescription.LinkColor.B = 0;

	MapDescription.LinkColor.R = 255;
	MapDescription.LinkColor.G = 255;
	MapDescription.LinkColor.B = 0;

	ControlTop += 100;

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
		if((NextGame != "NerfI.CoopCareerGame") && (NextGame != ""))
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
	EventSelector.SetSelectedIndex(EventSelector.FindItemIndex2(GetConfigString("NerfMenu.NerfPDAScreenSetupBotmatch", "GameType", "System.ini"), true));	
	GameType = EventSelector.GetValue2();
	GameClass = Class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
	GameINI = Left(string(GameClass), InStr(string(GameClass), ".")) $ ".ini";
	if(GameINI == "NerfI.ini")
		GameINI = "System.ini";
	ControlTop += 18;

	// Arena
	ArenaSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	ArenaSelector.SetText(ArenaText);
	ArenaSelector.SetHelpText(ArenaHelp);
	ArenaSelector.SetFont(F_Normal);
	ArenaSelector.SetEditable(False);
	ArenaSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	IterateMaps(Map);
	ControlTop += 18;

	// Point Limit
	PointLimitEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	PointLimitEdit.SetText(PointLimitText);
	PointLimitEdit.SetHelpText(PointLimitHelp);
	PointLimitEdit.SetFont(F_Normal);
	PointLimitEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	PointLimitEdit.SetNumericOnly(True);
	PointLimitEdit.SetMaxLength(5);
	PointLimitEdit.SetValue(string(PointLimit));
	ControlTop += 18;

	// Time Limit
	TimeLimitEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	TimeLimitEdit.SetText(TimeLimitText);
	TimeLimitEdit.SetHelpText(TimeLimitHelp);
	TimeLimitEdit.SetFont(F_Normal);
	TimeLimitEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	TimeLimitEdit.SetNumericOnly(True);
	TimeLimitEdit.SetMaxLength(3);
	TimeLimitEdit.SetValue(string(TimeLimit));
	ControlTop += 18;

	//
	// Weapons Stay
	//
	// label
	WeaponStayLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop + 5, ControlWidth/2, 12));
	WeaponStayLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	WeaponStayLabel.SetText(WeaponStayText);
	WeaponStayLabel.SetFont(F_Normal);

	// Weapons Stay ON button
	WeaponStayOnButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 155, ControlTop, 71, 12));
	WeaponStayOnButton.bIgnoreLDoubleclick = True;
	WeaponStayOnButton.SetText(WeaponStayOnText);
	WeaponStayOnButton.SetHelpText(WeaponStayOnHelp);
	WeaponStayOnButton.SetFont(F_Normal);
	WeaponStayOnButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Weapons Stay OFF button
	WeaponStayOffButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 80, ControlTop, 71, 12));
	WeaponStayOffButton.bIgnoreLDoubleclick = True;
	WeaponStayOffButton.SetText(WeaponStayOffText);
	WeaponStayOffButton.SetHelpText(WeaponStayOffHelp);
	WeaponStayOffButton.SetFont(F_Normal);
	WeaponStayOffButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	SetWeaponStay(WeaponStay);
	ControlTop += 14;
	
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
	ControlTop += 18;

	// Bots
	BotsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, (ControlWidth / 2), 20));
	BotsLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsLabel.SetText(BotsEditText);
	BotsLabel.SetFont(F_Normal);
	BotsEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft + ControlWidth/ 3.33, ControlTop, (ControlWidth / 2.5) - 1, 1));
	BotsEdit.SetHelpText(BotsEditHelp);
	BotsEdit.SetFont(F_Normal);
	BotsEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsEdit.SetNumericOnly(True);
	BotsEdit.SetMaxLength(2);
	BotsEdit.SetDelayedNotify(False);
	BotsEdit.SetValue(string(NumInitialBots));
	
	// Checkbox
	BotsCheck = UWindowCheckbox(CreateControl(class'UWindow.UWindowCheckbox', ControlLeft + (2.5 * (ControlWidth / 3.5)), ControlTop, ControlWidth / 3.33, 1));
	BotsCheck.SetText(BotsCheckText);
	BotsCheck.SetHelpText(BotsCheckHelp);
	BotsCheck.SetFont(F_Normal);
	BotsCheck.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	BotsCheck.bChecked = bool(GetConfigString(GameClass,"bUseRecommendedBotCount",GameINI));
	
	ControlTop += 18;
	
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
	
	ScreenshotWindow.SetMap(Map);
	FindMapInt(Map);

	Initialized = True;
}

function IterateMaps(string DefaultMap)
{
	local string FirstMap, NextMap, TestMap, MapName, MapTitle;
	local int Selected;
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
		if ((!(MapName ~= "Tut")) && (!(MapName ~= "")))
			ArenaSelector.AddItem(MapTitle, NextMap);

		// Get the next map.
		NextMap = GetPlayerOwner().GetMapName(GameClass.Default.MapPrefix, NextMap, 1);

		// Test to see if this is the last.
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

		case PointLimitEdit:
			PointLimit = int(PointLimitEdit.GetValue());
			Changed = True;
			break;

		case TimeLimitEdit:
			TimeLimit = int(TimeLimitEdit.GetValue());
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
			Changed = True;
			break;
			
		case BotsCheck:
			SetConfigString(GameClass,"bUseRecommendedBotCount",string(BotsCheck.bChecked),GameINI);
			Changed = True;
			break;
		}
		break;

	case DE_Click:
		switch (C)
		{

		case WeaponStayOnButton:
			SetWeaponStay(True);
			break;

		case WeaponStayOffButton:
			SetWeaponStay(False);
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
function Paint(Canvas C, float X, float Y)
{
	Super.Paint(C, X, Y);
	
	C.DrawColor.R = 50;
	C.DrawColor.G = 150;
	C.DrawColor.B = 100;
	DrawUpBevel( C,102, 0, WinWidth-102, 100, GetLookAndFeelTexture());
	C.DrawColor.R = 0;
	C.DrawColor.G = 0;
	C.DrawColor.B = 0;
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
		
		BotsCheck.bChecked = bool(GetConfigString(GameClass,"bUseRecommendedBotCount",GameINI));
		BotsEdit.SetValue(GetConfigString(GameClass,"InitialBots",GameINI));
		
		ScreenshotWindow.SetMap(Map);
		FindMapInt(Map);
}

function MapChanged()
{
	if (!Initialized)
		return;

	Map = ArenaSelector.GetValue2();
	ScreenshotWindow.SetMap(Map);
	
	FindMapInt(Map);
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
      GameType="LastManStanding.LastManStanding"
      Map="PM-Slam'sHauntedHomestead.nrf"
      PointLimit=10
      SavedMutatorString="RajMutators.MineField"
      BaseLevelClass=Class'Engine.Level'
      NumInitialBots=5
}
