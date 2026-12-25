//=============================================================================
// NerfPDAScreenStats.
//
// Raj:
//
// This is the new class for the stats display on the default menu screen. All
// code needed has been moved here, but, the parent (NerfPDAScreenMain) must
// be set up to work with the new screen(s) below it. Setup Botmatch will be
// the first additional screen added there, but once this is worked out, other
// screens can be added quite easily assuming there is room for a button to
// take you there. This can be modled after NerfPDAScreenOptions.
//
//=============================================================================
class NerfPDAScreenStats expands NerfWindow;

// Background
var() bool BackgroundSmooth;
var() string BackgroundName;
var texture Background;

//
// Components
//

// Character info
var UWindowLabelControl CharacterNameLabel;
//var UWindowLabelControl CharacterRankLabel;
var UWindowLabelControl CharacterPointsLabel;
var UWindowLabelControl CharacterLevelLabel;
var UWindowLabelControl CharacterEventsLabel;
var localized String NameLabelText;
//var localized String RankLabelText;
var localized String PointsLabelText;
var localized String LevelLabelText;
var localized String EventsLabelText;

var int		ControlLeft;
var int		ControlHeight;

var UWindowHTMLTextArea Tip;
var() color TipColor,TipLinkColor,TipALinkColor;
var localized String Tips[365];

function Created() 
{
	local Color TextColor;
	local int ControlTop,i,TipNum;
	local string TimeDay,Temp,TipTrim;
	local bool bFound;

	Super.Created();

	TextColor.R = 255;
	TextColor.G = 255;
	TextColor.B = 255;

	//
	// Load the background.
	//
	Background = Texture(DynamicLoadObject(BackgroundName, Class'Engine.Texture'));

	//
	// Create components.
	//
	ControlTop = 50;
	ControlHeight = 16;
	controlLeft = Winwidth/2 - 60;

	// Name
	CharacterNameLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	CharacterNameLabel.SetTextColor(TextColor);
	CharacterNameLabel.SetText(NameLabelText);
	CharacterNameLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

//	// Rank
//	CharacterRankLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
//	CharacterRankLabel.SetTextColor(TextColor);
//	CharacterRankLabel.SetText(RankLabelText);
//	CharacterRankLabel.SetFont(F_Normal);
//	ControlTop += ControlHeight;	

	// Points
	CharacterPointsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	CharacterPointsLabel.SetTextColor(TextColor);
	CharacterPointsLabel.SetText(PointsLabelText);
	CharacterPointsLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

	// Level
	CharacterLevelLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	CharacterLevelLabel.SetTextColor(TextColor);
	CharacterLevelLabel.SetText(LevelLabelText);
	CharacterLevelLabel.SetFont(F_Normal);
	ControlTop += ControlHeight;	

	// Events
	CharacterEventsLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', ControlLeft, ControlTop, 150, 20));
	CharacterEventsLabel.SetTextColor(TextColor);
	CharacterEventsLabel.SetText(EventsLabelText);
	CharacterEventsLabel.SetFont(F_Normal);
	
	// Tip
	TimeDay = string(GetPlayerOwner().Level.Month);
	
	Switch(TimeDay)
	{
		case "1": TimeDay = "A";
		break;
		case "2": TimeDay = "B";
		break;
		case "3": TimeDay = "C";
		break;
		case "4": TimeDay = "D";
		break;
		case "5": TimeDay = "E";
		break;
		case "6": TimeDay = "F";
		break;
		case "7": TimeDay = "G";
		break;
		case "8": TimeDay = "H";
		break;
		case "9": TimeDay = "I";
		break;
		case "10": TimeDay = "J";
		break;
		case "11": TimeDay = "K";
		break;
		case "12": TimeDay = "L";
		break;
	}
	
	if(GetPlayerOwner().Level.Day < 10)
		TimeDay = TimeDay $ "0" $ string(GetPlayerOwner().Level.Day);
	else
		TimeDay = TimeDay $ string(GetPlayerOwner().Level.Day);
		
	Tip = UWindowHTMLTextArea(CreateControl(class'NerfHTMLTextArea', 4,  WinHeight * 3/4, WinWidth-4, (WinHeight/4) - 6));
	Tip.bTopCentric = True;
	Tip.bAutoScrollbar = True;	
	Tip.SetFont(F_Normal);
	Tip.LinkColor = TipLinkColor;
	Tip.ALinkColor = TipALinkColor;
	Tip.TextColor = TipColor;
	Tip.SetTextColor(TipColor);
	
	for(i = 0; i < 366; i++)
	{
		if(bFound)
			break;

		Temp = Tips[i];
		Temp = Left(Temp,3);
		
		
		if((Temp == TimeDay) && (!bFound))
		{
			TipNum = i;
			bFound = True;
		}
	}
	
	TipTrim = right(Tips[TipNum],(Len(Tips[TipNum]) - 4));
	if(TipTrim != "")
		Tip.AddText("<b>Tip of the day:</b> " $ TipTrim);
	else
		Tip.AddText("Couldn't find tip for " $ TimeDay);

}
function ShowCharInfoHack(string Name, string Rank, int Points, string Level, int Events)
{
	// name
	CharacterNameLabel.SetText(NameLabelText $ Name);

	// level
	CharacterLevelLabel.SetText(LevelLabelText $ Level);	

	// points
	CharacterPointsLabel.SetText(PointsLabelText $ Points);	

	// events
	CharacterEventsLabel.SetText(EventsLabelText $ Events);	
	}

function Paint(Canvas C, float X, float Y) // NerfRes.MainScrBack
{
	C.bNoSmooth = !BackgroundSmooth;			// note: false causes tiling artifacts (gaps)
	C.SetPos(0, -8);
	C.DrawIcon(Background, 1.0);
	
	DrawUpBevel( C,4,WinHeight * 3/4,WinWidth-4,(WinHeight/4) - 6, texture'MenuUpdate.WhiteBack');
}

defaultproperties
{
      BackgroundName="NerfRes.MainScrBack"
      TipLinkColor=(R=0,G=0,B=255,A=0)
      TipALinkColor=(R=128,G=0,B=255,A=0)
}
