//class NerfCard extends UWindowDialogClientWindow  // DSL - this is where Dave had it
class NerfCard extends NerfWindow					 // DSL - a bit more orthogonal here, but who knows?
	abstract;

var bool bEscapeClose;

// Background
var() bool BackgroundSmooth;
var() string BackgroundName;
var texture Background;

// Character Picture
var texture CharacterPicture;

//
// Components
//

// Card Title
var UWindowLabelControl TitleLabel;
var localized string Title;

// Go Button
var UWindowButton GoButton;


function WindowShown()
{
	bEscapeClose = True;			// assume dismissed via escape key
	Super.WindowShown();
}

function Created() 
{
	bAcceptsFocus = True;			// allow key input for return key detection

	Super.Created();

// DSL EuroPDA - making room for wider buttons
//	WinWidth = 256;
	WinWidth = 280;
	WinHeight = 178;
	CenterWindow();

	// Load the background.
	Background = Texture(DynamicLoadObject(BackgroundName, Class'Engine.Texture'));

	//
	// Create components.
	//

	// Card Title
	TitleLabel = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', 25, 10, 130, 20));
	TitleLabel.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	TitleLabel.SetText(Title);
	TitleLabel.SetFont(F_Normal);

	// Go Button
	GoButton = NerfButtonControl(CreateCONTROL(class'NerfButtonControl', 93, 145, 58, 28));
// DSL EuroPDA
//	GoButton.UpTexture   = texture'Go';
//	GoButton.OverTexture = texture'GoOver';
//	GoButton.DownTexture = texture'GoDown';
	GoButton.UpTexture   = texture(DynamicLoadObject("PDA.NameGo", class'Engine.Texture'));
	GoButton.OverTexture = texture(DynamicLoadObject("PDA.NameGoOver", class'Engine.Texture'));
	GoButton.DownTexture = texture(DynamicLoadObject("PDA.NameGoDown", class'Engine.Texture'));
// end of DSL EuroPDA

	GoButton.bIgnoreLDoubleclick = True;
}

function CenterWindow()
{
	WinTop = (Root.WinHeight-WinHeight)/2;
	WinLeft = (Root.WinWidth-WinWidth)/2;
	WinLeft += 24;
}

function SetCharPicIndex(int Index)
{
	CharacterPicture = Texture(DynamicLoadObject(NerfRootWindow(Root).PDAMainWindow().CharPicName[Index], Class'Engine.Texture'));
}

function SetCharPicture(string Name)
{
	CharacterPicture = Texture(DynamicLoadObject(Name, Class'Engine.Texture'));
}

function Paint(Canvas C, float X, float Y)
{
	C.bNoSmooth = !BackgroundSmooth;			// note: false causes tiling artifacts (gaps)

	// Draw background
	C.SetPos(0, 0);
	C.DrawIcon(Background, 1.0);

	// Draw character picture, if exists
	if (CharacterPicture == None)
		return;
	C.SetPos(0, 35);
	C.DrawIcon(CharacterPicture, 1.0);
}


function KeyDown(int Key, float X, float Y)
{
	if (Key == 0x0D)		// enter key
	{
		bEscapeClose = False; 
		Close();
	}
	else
		Super.KeyDown(Key, X, Y);
}

function Close(optional bool bByParent)
{
	// bypass the UClientWindow trying to close the parent window thingy
	Super(UWindowWindow).Close(bByParent);
}

// Nerf Message Box
function NerfMessageBox NerfMessageBox(string Title, string Message, MessageBoxButtons Buttons, MessageBoxResult ESCResult, optional MessageBoxResult EnterResult, optional int TimeOut)
{
	local NerfMessageBox W;
	local UWindowFramedWindow F;
	
	W = NerfMessageBox(Root.CreateWindow(class'NerfMessageBox', 100, 100, 100, 100, Self));
	W.SetupMessageBox(Title, Message, Buttons, ESCResult, EnterResult, TimeOut);
	F = UWindowFramedWindow(GetParent(class'UWindow.UWindowFramedWindow'));

	if (F != None)
		F.ShowModal(W);
	else
		Root.ShowModal(W);

	return W;
}

function NerfMessageBoxDone(NerfMessageBox W, MessageBoxResult Result)
{
}

defaultproperties
{
      BackgroundName="NerfRes.CardBack"
      Title="(No Title)"
}
