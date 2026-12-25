class NerfCardLevel extends NerfCard;

var byte	SelectedDifficulty;

//
// Components
//

var NerfButtonControl JuniorButton;
var NerfButtonControl AmateurButton;
var NerfButtonControl SuperButton;
var NerfButtonControl MegaButton;
//var localized string LevelButtonHelp[4];

var UWindowLabelControl LevelLabel[4];

var Color	TextColor;
var Color	SelectedTextColor;

var int		ControlLeft;
var int		LevelButtonWidth;
var int		LevelButtonHeight;


function Created() 
{
	local int i;
	local int ControlTop;

	Super.Created();

	TextColor.R = 0;
	TextColor.G = 0;
	TextColor.B = 0;

	SelectedTextColor.R = 255;
	SelectedTextColor.G = 0;
	SelectedTextColor.B = 0;

	//
	// Load the Character Picture
	//
//	SetCharPicture(NerfRootWindow(Root).PDAMainWindow().CharPicName[NerfRootWindow(Root).PDAMainWindow().CharIndex]);
	SetCharPicture(NerfRootWindow(Root).PDAMainWindow().CharPicName[NerfRootWindow(Root).PDAMainWindow().PlayerProfile.CurrentProfile-1]);

	//
	// Create components.
	//
	ControlTop = 87;

	// Level Buttons
	JuniorButton = NerfButtonControl(CreateControl(class'NerfButtonControl', ControlLeft, ControlTop+2, LevelButtonWidth, LevelButtonHeight));
	JuniorButton.UpTexture   = texture'NerfRes.Level';
	JuniorButton.OverTexture = texture'NerfRes.LevelOver';
	JuniorButton.DownTexture = texture'NerfRes.LevelDown';
	JuniorButton.bIgnoreLDoubleclick = True;
	ControlTop += LevelButtonHeight+5;	

	AmateurButton = NerfButtonControl(CreateControl(class'NerfButtonControl', ControlLeft, ControlTop+2, LevelButtonWidth, LevelButtonHeight));
	AmateurButton.UpTexture   = texture'NerfRes.Level';
	AmateurButton.OverTexture = texture'NerfRes.LevelOver';
	AmateurButton.DownTexture = texture'NerfRes.LevelDown';
	AmateurButton.bIgnoreLDoubleclick = True;
	ControlTop += LevelButtonHeight+5;	

	SuperButton = NerfButtonControl(CreateControl(class'NerfButtonControl', ControlLeft, ControlTop+2, LevelButtonWidth, LevelButtonHeight));
	SuperButton.UpTexture   = texture'NerfRes.Level';
	SuperButton.OverTexture = texture'NerfRes.LevelOver';
	SuperButton.DownTexture = texture'NerfRes.LevelDown';
	SuperButton.bIgnoreLDoubleclick = True;
	ControlTop += LevelButtonHeight+5;	

	MegaButton = NerfButtonControl(CreateControl(class'NerfButtonControl', ControlLeft, ControlTop+2, LevelButtonWidth, LevelButtonHeight));
	MegaButton.UpTexture   = texture'NerfRes.Level';
	MegaButton.OverTexture = texture'NerfRes.LevelOver';
	MegaButton.DownTexture = texture'NerfRes.LevelDown';
	MegaButton.bIgnoreLDoubleclick = True;
	ControlTop += LevelButtonHeight+5;	

	// Level Labels
	ControlTop = 87;
	for (i = 0; i < 4; i++)
	{
		LevelLabel[i] = UWindowLabelControl(CreateControl(class'UWindow.UWindowLabelControl', 133, ControlTop, 100, 20));
		LevelLabel[i].SetTextColor(TextColor);
		LevelLabel[i].SetText(NerfRootWindow(Root).PDAMainWindow().LevelDescriptions[i]);
		LevelLabel[i].SetFont(F_Normal);
		ControlTop += LevelButtonHeight+5;	
	}

	// pre-select amateur button
	SelectedDifficulty = 1;
	AmateurButton.UpTexture   = texture'NerfRes.LevelOver';
}

function BeforePaint(Canvas C, float X, float Y)
{
	LevelLabel[SelectedDifficulty].SetTextColor(SelectedTextColor);
}

function byte GetDifficulty()
{
	if ((SelectedDifficulty < 0) || (SelectedDifficulty > 3))
		SelectedDifficulty = 1;

	return 	SelectedDifficulty;
}

function Notify(UWindowDialogControl C, byte E)
{
	Super.Notify(C, E);

	switch (E)
	{
	case DE_EnterPressed:
		bEscapeClose = False;
		Close();
		break;

	case DE_Click:
		LevelLabel[0].SetTextColor(TextColor);
		LevelLabel[1].SetTextColor(TextColor);
		LevelLabel[2].SetTextColor(TextColor);
		LevelLabel[3].SetTextColor(TextColor);

		switch (C)
		{
		case JuniorButton:
			LevelLabel[0].SetTextColor(SelectedTextColor);
			JuniorButton.UpTexture = texture'NerfRes.LevelOver';
			AmateurButton.UpTexture = texture'NerfRes.Level';
			SuperButton.UpTexture = texture'NerfRes.Level';
			MegaButton.UpTexture = texture'NerfRes.Level';
			SelectedDifficulty = 0;
			break;

		case AmateurButton:
			LevelLabel[1].SetTextColor(SelectedTextColor);
			JuniorButton.UpTexture = texture'NerfRes.Level';
			AmateurButton.UpTexture = texture'NerfRes.LevelOver';
			SuperButton.UpTexture = texture'NerfRes.Level';
			MegaButton.UpTexture = texture'NerfRes.Level';
			SelectedDifficulty = 1;
			break;

		case SuperButton:
			LevelLabel[2].SetTextColor(SelectedTextColor);
			JuniorButton.UpTexture = texture'NerfRes.Level';
			AmateurButton.UpTexture = texture'NerfRes.Level';
			SuperButton.UpTexture = texture'NerfRes.LevelOver';
			MegaButton.UpTexture = texture'NerfRes.Level';
			SelectedDifficulty = 2;
			break;

		case MegaButton:
			LevelLabel[3].SetTextColor(SelectedTextColor);
			JuniorButton.UpTexture = texture'NerfRes.Level';
			AmateurButton.UpTexture = texture'NerfRes.Level';
			SuperButton.UpTexture = texture'NerfRes.Level';
			MegaButton.UpTexture = texture'NerfRes.LevelOver';
			SelectedDifficulty = 3;
			break;

		case GoButton:
			bEscapeClose = False;
			Close();
			break;
		}
		break;
	}
}

function Close(optional bool bByParent)
{
	NerfRootWindow(Root).PDAMainWindow().CardLevelClosed();
	Super.Close(bByParent);
}

defaultproperties
{
      ControlLeft=113
      LevelButtonWidth=13
      LevelButtonHeight=8
      BackgroundSmooth=True
      Title="Choose Level of Difficulty"
}
