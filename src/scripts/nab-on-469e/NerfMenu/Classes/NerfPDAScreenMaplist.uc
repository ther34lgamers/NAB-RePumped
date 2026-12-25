//=============================================================================
// NerfPDAScreenMaplist.
//=============================================================================
class NerfPDAScreenMaplist expands NerfWindow;


// Event
var config string GameType;
var class<GameInfo> GameClass;
var string Games[64];
var int MaxGames;
var NerfSelectorControl EventSelector;
var localized string EventText;
var localized string EventHelp;

var UWindowCheckbox ShuffleCheck;
var localized string ShuffleText;
var localized string ShuffleHelp;
var bool bShuffle, bInitialized, bBusy;

var ExcludedMapsListBox Exclude;
var IncludedMapsListBox Include;

var localized string ExcludeCaption;
var localized string IncludeCaption;

// Clear all
var NerfButtonControl ClearAllButton;
var localized string ClearAllButtonText;
var localized string ClearAllButtonHelp;

function Created() 
{
	local int i, Pos, Selection;
	local class<GameInfo> TempClass;
	local string TempGame;
	local string NextGame;
	local string TempGames[64];
	local bool bFoundSavedGameClass;

	Super.Created();
	bInitialized = false;
	bBusy = true;
	
	//
	// Create components.
	//
	
	// Event (GameType)
	EventSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', 2, 2, (WinWidth - 4), 1));
	EventSelector.SetText(EventText);
	EventSelector.SetHelpText(EventHelp);
	EventSelector.SetFont(F_Normal);
	EventSelector.SetEditable(False);
	EventSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	i = 0;
	NextGame = GetPlayerOwner().GetNextInt("GameInfo", 0); 
	while (NextGame != "")
	{
		Pos = InStr(NextGame, ".");
		TempGames[i] = NextGame;
		i++;
		if(i == 64)
		{
			Log("More than 64 gameinfos listed in int files");
			break;
													 
		}
		NextGame = GetPlayerOwner().GetNextInt("GameInfo", i);
	}

	// Fill the control with events (gametypes)
	for (i = 0; i < 64; i++)
	{
		if (TempGames[i] != "")
		{
			Games[MaxGames] = TempGames[i];
			if ( !bFoundSavedGameClass && (Games[MaxGames] ~= GameType) )
			{
				bFoundSavedGameClass = true;
				Selection = MaxGames;
			}
			TempClass = Class<GameInfo>(DynamicLoadObject(Games[MaxGames], class'Core.Class'));
			EventSelector.AddItem(TempClass.Default.GameName, TempGames[i]);
			MaxGames++;
		}
		else
			i = 64;
	}
	
	EventSelector.Sort();
	EventSelector.SetSelectedIndex(EventSelector.FindItemIndex2(GetConfigString("NerfMenu.NerfPDAScreenSetupBotmatch", "GameType", "System.ini"), true));	
	GameType = EventSelector.GetValue2();
	GameClass = Class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
	
	// Checkbox
	ShuffleCheck = UWindowCheckbox(CreateControl(class'UWindow.UWindowCheckbox', 2, 22, 190, 1));
	ShuffleCheck.SetText(ShuffleText);
	ShuffleCheck.SetHelpText(ShuffleHelp);
	ShuffleCheck.SetFont(F_Normal);
	ShuffleCheck.Align = TA_Right;
	ShuffleCheck.bChecked = bool(GetConfigString(string(GameClass.Default.MapListType), "bShuffle","System.ini"));
	
	// Map list areas
	Exclude = ExcludedMapsListBox(CreateControl(class'ExcludedMapsListBox', 2, 60, (winwidth/2)-4, (WinHeight - 90)));
	Exclude.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	Include = IncludedMapsListBox(CreateControl(class'IncludedMapsListBox', (winwidth/2)+2, 60, (winwidth/2)-4, (WinHeight - 90)));
	Include.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	Include.DoubleClickList = Exclude;
	Exclude.DoubleClickList = Include;
	
	ClearAllButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', WinWidth - 70, WinHeight - 30, 68, 12));
	ClearAllButton.UpTexture   = texture'NerfRes.ButtonOff';
	ClearAllButton.OverTexture = texture'NerfRes.ButtonOver';
	ClearAllButton.DownTexture = texture'NerfRes.ButtonDown';
	ClearAllButton.bIgnoreLDoubleclick = True;
	ClearAllButton.SetText(ClearAllButtonText);
	ClearAllButton.SetHelpText(ClearAllButtonHelp);
	ClearAllButton.SetFont(F_Normal);
	ClearAllButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	LoadMaps();
	bInitialized = true;
	
	Include.SetSelectedItem(UWindowListBoxItem(Include.Items.Sentinel.Next));
	Include.MakeSelectedVisible();
	Exclude.SetSelectedItem(UWindowListBoxItem(Exclude.Items.Sentinel.Next));
	Exclude.MakeSelectedVisible();
	bBusy = false;
}

function Paint(Canvas C, float X, float Y)
{
	Super.Paint(C, X, Y);
	
	DrawUpBevel( C,2,22,WinWidth-4,14, GetLookAndFeelTexture());
	C.DrawColor.R = 50;
	C.DrawColor.G = 150;
	C.DrawColor.B = 100;
	DrawUpBevel( C, 2, 38, (WinWidth-4)/2, 20, GetLookAndFeelTexture());
	DrawUpBevel( C, WinWidth/2, 38, (WinWidth-4)/2, 20, GetLookAndFeelTexture());
	C.DrawColor.R = 255;
	C.DrawColor.G = 255;
	C.DrawColor.B = 255;
	ClipText(C, 10, 43, ExcludeCaption, True);
	C.DrawColor.R = 255;
	C.DrawColor.G = 255;
	C.DrawColor.B = 255;
	ClipText(C, WinWidth/2 + 10, 43, IncludeCaption, True);
	C.DrawColor.R = 255;
	C.DrawColor.G = 255;
	C.DrawColor.B = 255;
	DrawUpBevel( C, 2, 60, (winwidth/2)-4, (WinHeight - 90), texture'MenuUpdate.WhiteBack');
	DrawUpBevel( C, (winwidth/2)+2, 60, (winwidth/2)-4, (WinHeight - 90), texture'MenuUpdate.WhiteBack');
}

function SaveMapConfig()
{
	local int i, IncludeCount;
	local MapsListItem MLI;
	local MapList myList;
	
	if((!WindowIsVisible()) || (GameClass == none))
		return;
	
	myList = GetPlayerOwner().spawn(GameClass.Default.MapListType);
	
	MLI = MapsListItem(Include.Items.Next);
	IncludeCount = ArrayCount(GameClass.Default.MapListType.Default.Maps);
	
	SetConfigString(string(GameClass.Default.MapListType), "bShuffle", ShuffleCheck.bChecked, "Nerf.ini");
	
	if(myList != none)
		myList.default.bShuffle = ShuffleCheck.bChecked;
	
	for(i=0;i<IncludeCount;i++)
	{
		if(MLI == none)
		{
			SetConfigString(string(GameClass.Default.MapListType), "Maps[" $ i $ "]", "", "Nerf.ini");
			myList.default.Maps[i] = "";
		}
		else
		{
			SetConfigString(string(GameClass.Default.MapListType), "Maps[" $ i $ "]", MLI.FullMapName, "Nerf.ini");
			myList.default.Maps[i] = MLI.FullMapName;
			MLI = MapsListItem(MLI.Next);
		}
	}
}

function Notify(UWindowDialogControl C, byte E)
{
Super.Notify(C, E);

	switch(E)
	{
		case DE_Click:
		
		switch (C)
		{
			case ClearAllButton:
				ClearAllMaps();
				break;
		}
		
		break;
	
		case DE_Change:
		
		switch(C)
		{
		case ShuffleCheck:
			if(bInitialized)
			{
				SaveMapConfig();
				if(GameClass != none)
					GameClass.SaveConfig();
				SaveConfig();
			}
			
			break;
		case EventSelector:
			if(bInitialized)
			{
				SaveMapConfig();
				
				GameType = EventSelector.GetValue2();
				
				if(GameType != "")
					GameClass = Class<GameInfo>(DynamicLoadObject(GameType, class'Core.Class'));
				if(GameClass != none)
					ShuffleCheck.bChecked = bool(GetConfigString(string(GameClass.Default.MapListType), "bShuffle","System.ini"));
					
				LoadMaps();
			}
			
			break;
		}
		break;
	}
}

function LoadMaps()
{
	local string FirstMap, NextMap, TestMap, MapName, MapTitle;
	local MapsListItem MLI;
	local int i, Marker, IncludeCount;
	local LevelSummary L;
	
	if(GameClass == none)
		return;

	Exclude.Items.Clear();
	FirstMap = GetPlayerOwner().GetMapName(GameClass.Default.MapPrefix, "", 0);
	NextMap = FirstMap;
	
	while (!(FirstMap ~= TestMap))
	{
		if(!(Left(NextMap, Len(NextMap) - 4) ~= (GameClass.Default.MapPrefix$"-tut")))
		{
			L = LevelSummary(DynamicLoadObject(NextMap$".LevelSummary", class'Engine.LevelSummary'));
				
			if(L != None)
				MapTitle = L.Title;
		
			MLI = MapsListItem(Exclude.Items.Append(class'NerfMenu.MapsListItem'));
			MLI.FullMapName = NextMap;
			MLI.MapClassName = "Engine.Level";
			
			if(MLI != none)
			{
				if(MapTitle == "")	
					MLI.DisplayName = FriendlyMapName(MLI.FullMapName);
				else
					MLI.DisplayName = MapTitle;
			}
		}
		
		NextMap = GetPlayerOwner().GetMapName(GameClass.Default.MapPrefix, NextMap, 1);
		TestMap = NextMap;
	}
	
	Include.Items.Clear();
	IncludeCount = ArrayCount(GameClass.Default.MapListType.Default.Maps);
	
	for(i=0;i<IncludeCount;i++)
	{
		MapName = GameClass.Default.MapListType.Default.Maps[i];
		if(MapName == "")
			i = IncludeCount;
		else
		{
			MLI = MapsListItem(Exclude.Items).FindMap(MapName);
	
			if(MLI != None)
			{
				MLI.Remove();
				Include.Items.AppendItem(MLI);
			}
			else
				Log("Unknown map in Map List: "$MapName);
		}
	}
	
	Exclude.Sort();
}

function ClearAllMaps()
{
	local MapsListItem MLI, MLIN;
	
	bBusy = true;
	MLI = MapsListItem(Include.Items.Next);
	
	while(MLI != none)
	{
		MLIN = MapsListItem(MLI.Next);
		
		if(MLI != none)
		{
			if(MLIN == none)
				bBusy = false;
			Exclude.ReceiveDoubleClickItem(Include, MLI);
		}
		
		MLI = MLIN;
	}
	
	Exclude.MakeSelectedVisible();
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
