class NerfPDAScreenMain extends NerfWindow;

var NerfPDAScreenSetupBotmatch BotmatchScreen;
var NerfPDAScreenMutatorsBotmatch MutatorsScreen;
var NerfPDAScreenStats StatsScreen;
var NerfPDAScreenMaplist MaplistScreen;

var string SavedName;
var string SavedRank ;
var int SavedPoints;
var string SavedLevel;
var int SavedEvents;

// Botmatch Button
var NerfButtonControl BotmatchButton;
var localized string BotmatchButtonText;
var localized string BotmatchButtonHelp;
var() int ScreenLeft, ScreenTop, ScreenWidth, ScreenHeight;

var NerfButtonControl StatsButton;
var localized string StatsButtonText;
var localized string StatsButtonHelp;

var localized string BotmatchTitle;
var localized string MutatorsTitle;
var localized string MaplistsTitle;

// Botmatch Button
var NerfButtonControl MutatorsButton;
var localized string MutatorsButtonText;
var localized string MutatorsButtonHelp;

// Maplists Button
var NerfButtonControl MaplistsButton;
var localized string MaplistsButtonText;
var localized string MaplistsButtonHelp;

function Created() 
{
	local Color TextColor;

	Super.Created();
	
	TextColor.R = 255;
	TextColor.G = 255;
	TextColor.B = 255;

	
	if (NerfRootWindow(Root).bPDALowRes)
	{
		// low-res version
		ScreenTop		= 30;
	}
	else
	{
		// high-res version
		ScreenTop		= 44;
	}


	//BotmatchScreen = NerfPDAScreenSetupBotmatch(CreateWindow(class'NerfPDAScreenSetupBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	StatsScreen = NerfPDAScreenStats(CreateWindow(class'NerfPDAScreenStats', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(StatsScreen);
	StatsScreen.ShowCharInfoHack(SavedName, SavedRank, SavedPoints, SavedLevel, SavedEvents);
	
	StatsButton= NerfButtonControl(CreateCONTROL(class'NerfButtonControl', Winwidth/6 - 28, 0, 38, 20));
	StatsButton.UpTexture   = texture'NerfRes.ButtonOver';
	StatsButton.OverTexture = texture'NerfRes.ButtonOver';
	StatsButton.DownTexture = texture'NerfRes.ButtonDown';
	StatsButton.bIgnoreLDoubleclick = True;
	StatsButton.SetText(StatsButtonText);
	StatsButton.SetHelpText(StatsButtonHelp);
	StatsButton.SetFont(F_Normal);
	StatsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	
	// Botmatch Button
	BotmatchButton= NerfButtonControl(CreateCONTROL(class'NerfButtonControl', Winwidth/6 + 12, 0, 71, 20));
	BotmatchButton.UpTexture   = texture'NerfRes.ButtonOff';
	BotmatchButton.OverTexture = texture'NerfRes.ButtonOver';
	BotmatchButton.DownTexture = texture'NerfRes.ButtonDown';
	BotmatchButton.bIgnoreLDoubleclick = True;
	BotmatchButton.SetText(BotmatchButtonText);
	BotmatchButton.SetHelpText(BotmatchButtonHelp);
	BotmatchButton.SetFont(F_Normal);
	BotmatchButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	// Mutators Button
	MutatorsButton= NerfButtonControl(CreateCONTROL(class'NerfButtonControl', Winwidth/6 + 85, 0, 50, 20));
	MutatorsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MutatorsButton.OverTexture = texture'NerfRes.ButtonOver';
	MutatorsButton.DownTexture = texture'NerfRes.ButtonDown';
	MutatorsButton.bIgnoreLDoubleclick = True;
	MutatorsButton.SetText(MutatorsButtonText);
	MutatorsButton.SetHelpText(MutatorsButtonHelp);
	MutatorsButton.SetFont(F_Normal);
	MutatorsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	// Maplists Button
	MaplistsButton= NerfButtonControl(CreateCONTROL(class'NerfButtonControl', Winwidth/6 + 137, 0, 50, 20));
	MaplistsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MaplistsButton.OverTexture = texture'NerfRes.ButtonOver';
	MaplistsButton.DownTexture = texture'NerfRes.ButtonDown';
	MaplistsButton.bIgnoreLDoubleclick = True;
	MaplistsButton.SetText(MaplistsButtonText);
	MaplistsButton.SetHelpText(MaplistsButtonHelp);
	MaplistsButton.SetFont(F_Normal);
	MaplistsButton.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	
	
	// (during the PDA's own creation there is no PDA window yet; ShowCharInfo sets the title once it exists)
	if ( NerfRootWindow(Root).PDAMainWindow() != None )
		NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(StatsTitle());
}

function Notify(UWindowDialogControl C, byte E)
{
	Super.Notify(C, E);

	switch (E)
	{
	case DE_Click:
		switch (C)
		{
		case BotMatchButton:
			ShowBotmatchScreen();
			break;
		case MutatorsButton:
			ShowMutatorsScreen();
			break;

		case StatsButton:
			ShowStatsScreen();
			break;      
		case MaplistsButton:
	        ShowMaplistScreen();
		}
		break;
	}
}

// NAB RePumped: the stats page title ("<player name>'s stats"). Before a level is entered (the menu's entry level) the player
// has no PlayerReplicationInfo yet: NAB read its PlayerName regardless (an "Accessed None"; the name came out empty).
function string StatsTitle()
{
	local string N;

	if ( GetPlayerOwner() != None && GetPlayerOwner().PlayerReplicationInfo != None )
		N = GetPlayerOwner().PlayerReplicationInfo.PlayerName;
	return N $ NerfRootWindow(Root).PDAMainWindow().MainScreenTitleStats;
}

function ShowCharInfo(string Name, string Rank, int Points, string Level, int Events)
{
	SavedName = Name;
	SavedRank = Rank;
	SavedPoints = Points;
	SavedLevel = Level;
	SavedEvents = Events;
	
	if(StatsScreen != none)
		StatsScreen.ShowCharInfoHack(SavedName, SavedRank, SavedPoints, SavedLevel, SavedEvents);
	
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(StatsTitle());

	
	// NAB RePumped: the sub-screens are created on first use; NAB tested them without a None check (an "Accessed None" in
	// the log every time the PDA opened). Same outcome, no warnings.
	if(BotmatchScreen != None && BotmatchScreen.WindowIsVisible())
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(BotmatchTitle);
	
	else if(MutatorsScreen != None && MutatorsScreen.WindowIsVisible())
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(MutatorsTitle);
	
	else if(MaplistScreen != None && MaplistScreen.WindowIsVisible())
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(MaplistsTitle);
	
	else if(StatsScreen != None && StatsScreen.WindowIsVisible())
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(StatsTitle());
}
function ShowBotmatchScreen()
{
	if(StatsScreen != none)
	HideChildWindow(StatsScreen);
	if (MutatorsScreen != None)
	HideChildWindow(MutatorsScreen);
	
	BotmatchButton.UpTexture   = texture'NerfRes.ButtonOver';
	MutatorsButton.UpTexture  = texture'NerfRes.ButtonOff';
	StatsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MaplistsButton.UpTexture   = texture'NerfRes.ButtonOff';
	
	if(MutatorsScreen == none)
	MutatorsScreen = NerfPDAScreenMutatorsBotmatch(CreateWindow(class'NerfPDAScreenMutatorsBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	HideChildWindow(MutatorsScreen);
	if (MaplistScreen != None)
	HideChildWindow(MaplistScreen);

	if(BotmatchScreen == none)
	BotmatchScreen  = NerfPDAScreenSetupBotmatch(CreateWindow(class'NerfPDAScreenSetupBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(BotmatchScreen);
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(BotmatchTitle);
	if(!MutatorsScreen.bKeepMutators)
		MutatorsScreen.SavedMutatorList = "";
	else
		MutatorsScreen.SavedMutatorList = GetConfigString("NerfMenu.NerfPDAScreenMutatorsBotmatch", "SavedMutatorList", "Nerf.ini");
	MutatorsScreen.SaveMutConfig();

}

function ShowMutatorsScreen()
{
	if(StatsScreen != none)
	HideChildWindow(StatsScreen);
	if (BotmatchScreen != None)
	HideChildWindow(BotmatchScreen);
	
	BotmatchButton.UpTexture   = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture  = texture'NerfRes.ButtonOver';
	StatsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MaplistsButton.UpTexture   = texture'NerfRes.ButtonOff';
	
	if(BotmatchScreen == none)
	BotmatchScreen  = NerfPDAScreenSetupBotmatch(CreateWindow(class'NerfPDAScreenSetupBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	HideChildWindow(BotmatchScreen);
	if (MaplistScreen != None)
	HideChildWindow(MaplistScreen);
	
	if(MutatorsScreen == none)
	MutatorsScreen = NerfPDAScreenMutatorsBotmatch(CreateWindow(class'NerfPDAScreenMutatorsBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(MutatorsScreen);
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(MutatorsTitle);
	
	if(!MutatorsScreen.bKeepMutators)
		MutatorsScreen.SavedMutatorList = "";
	else
		MutatorsScreen.SavedMutatorList = GetConfigString("NerfMenu.NerfPDAScreenMutatorsBotmatch", "SavedMutatorList", "Nerf.ini");
	MutatorsScreen.SaveMutConfig();

}

function ShowStatsScreen()
{
	if (BotmatchScreen != None)
	HideChildWindow(BotmatchScreen);
	if (MutatorsScreen != None)
	HideChildWindow(MutatorsScreen);
	if (MaplistScreen != None)
	HideChildWindow(MaplistScreen);
	
	BotmatchButton.UpTexture   = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture  = texture'NerfRes.ButtonOff';
	StatsButton.UpTexture   = texture'NerfRes.ButtonOver';
	MaplistsButton.UpTexture   = texture'NerfRes.ButtonOff';
	
	if(StatsScreen == none)
	StatsScreen  = NerfPDAScreenStats(CreateWindow(class'NerfPDAScreenStats', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	ShowChildWindow(StatsScreen);
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(StatsTitle());
}


function ShowMaplistScreen()
{
	if(StatsScreen != none)
	HideChildWindow(StatsScreen);
	if(MutatorsScreen != none)
	HideChildWindow(MutatorsScreen);
	if (BotmatchScreen != None)
	HideChildWindow(BotmatchScreen);
	
	BotmatchButton.UpTexture   = texture'NerfRes.ButtonOff';
	MutatorsButton.UpTexture  = texture'NerfRes.ButtonOff';
	StatsButton.UpTexture   = texture'NerfRes.ButtonOff';
	MaplistsButton.UpTexture   = texture'NerfRes.ButtonOver';
	
	if(BotmatchScreen == none)
	BotmatchScreen  = NerfPDAScreenSetupBotmatch(CreateWindow(class'NerfPDAScreenSetupBotmatch', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	HideChildWindow(BotmatchScreen);
	if (MaplistScreen == None)
	MaplistScreen = NerfPDAScreenMaplist(CreateWindow(class'NerfPDAScreenMaplist', 1, ScreenTop, WinWidth, WinHeight - 44, self));
	
	ShowChildWindow(MaplistScreen);
	NerfRootWindow(Root).PDAMainWindow().SetScreenTitle(MaplistsTitle);
}
