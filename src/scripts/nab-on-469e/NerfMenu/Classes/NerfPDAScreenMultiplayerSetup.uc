class NerfPDAScreenMultiplayerSetup extends NerfWindow
	config(user);

// NAB RePumped: load the texture packages before the defaults below are parsed
#exec OBJ LOAD FILE=..\Textures\NerfWeapon2.utx PACKAGE=NerfWeapon2

// Character Name
var NerfEditControl NameEdit;
var localized string NameText;
var localized string NameHelp;

// Character
var NerfSelectorControl CharacterSelector;
var localized string CharacterText;
var localized string CharacterHelp;
var globalconfig string CharacterClass;

var string CharClass[34];
var string CharTeam[34];
var NerfPlayerProfile pp;

// 3D viewer control
var NerfMeshActor MeshActor;
var rotator CenterRotator, ViewRotator;
var int CurIndex;

var UWindowButton LeftButton, RightButton;

var UWindowHTMLTextArea Bio;

var bool bRotate, bTween;

var() mesh MeshIndex[34];
var() texture SkinIndex[34];
var localized string BioIndex[34];
var() texture BackIndex[34];

var localized string RotLHelp;
var localized string RotRHelp;

function Created() 
{
	local int ControlWidth, ControlLeft;
	local int ControlTop;

	local int i, j, Pos;
	local int iy;
	local string NextChar;
	local class<NerfBotInfo> CharInfo;
	
	local mesh PlayerMesh;

	Super.Created();

	pp = NerfRootWindow(Root).PDAMainWindow().PlayerProfile;

	ControlWidth = WinWidth - 20;
	ControlLeft = 10;
	ControlTop = 10;

	//
	// Create components.
	//

	// Character Name
	NameEdit = NerfEditControl(CreateControl(class'NerfEditControl', ControlLeft, ControlTop, ControlWidth, 1));
	NameEdit.SetText(NameText);
	NameEdit.SetHelpText(NameHelp);
	NameEdit.SetFont(F_Normal);
	NameEdit.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	NameEdit.SetNumericOnly(False);
	NameEdit.SetMaxLength(32);
	NameEdit.SetValue(GetPlayerOwner().PlayerReplicationInfo.PlayerName);
	ControlTop += 20;

	// Character (CharType)
	CharacterSelector = NerfSelectorControl(CreateControl(class'NerfSelectorControl', ControlLeft, ControlTop, ControlWidth, 1));
	CharacterSelector.SetText(CharacterText);
	CharacterSelector.SetHelpText(CharacterHelp);
	CharacterSelector.SetFont(F_Normal);
	CharacterSelector.SetEditable(False);
	CharacterSelector.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

	// Compile a list of all Character types (NerfKids in NerfIPlayer)
	// to associate with character name
	i = 0; j = 0;
	NextChar = GetPlayerOwner().GetNextInt("NerfIPlayer", 0); 
	while (NextChar != "")
	{
		Pos = InStr(NextChar, ".");
		if (Left(NextChar, Pos) ~= "NerfKids")
		{
			CharClass[i] = NextChar;
			switch (i / 4)
			{
				case 0:		CharTeam[i] = "Twisters";		break;
				case 1:		CharTeam[i] = "Tycoons";		break;
				case 2:		CharTeam[i] = "Rockheads";		break;
				case 3:		CharTeam[i] = "Tribe";			break;
				case 4:		CharTeam[i] = "Lunas";			break;
				case 5:		CharTeam[i] = "Baracudas";		break;
				case 6:		CharTeam[i] = "Orbiteers";		break;
				case 7:		CharTeam[i] = "Gators";			break;
				default:	CharTeam[i] = "(Unknown)";		break;
			}
			i++;
			if(i == 34)
			{
				Log("More than 34 NerfKids listed in int files");
				break;
			}
		}
		j++;
		NextChar = GetPlayerOwner().GetNextInt("NerfIPlayer", j);
	}

	// create a nerfbot info object so we can grab some default properties
	CharInfo = Class<NerfBotInfo>(DynamicLoadObject("NerfI.NerfBotInfo", class'Core.Class'));

	// fill the control
	for (i = 0; i < 32; i++)
		CharacterSelector.AddItem(CharTeam[i] $ ": " $ CharInfo.default.BotNames[i], CharClass[i]);

	// select an item
//	CharacterSelector.SetSelectedIndex(Max(CharacterSelector.FindItemIndex2(CharacterClass),0));	
	iy = int(GetConfigString("NerfI.NerfIPlayer", "DefaultMPIndex", "user.ini"));
	if ( iy < 0 || iy > 31 ) iy = 0;
log ( "MPSU setting index to "$iy );
	CharacterSelector.SetSelectedIndex(iy);
	ControlTop += 20;
	
	// 3D viewer
	CurIndex = CharacterSelector.GetSelectedIndex();
	ViewRotator.Yaw = -32768;
	
	LeftButton = UWindowButton(CreateControl(class'UWindow.UWindowButton', 0, 56, WinWidth/6, WinHeight-56));
	LeftButton.bIgnoreLDoubleclick = True;
	LeftButton.SetHelpText(RotLHelp);

	RightButton = UWindowButton(CreateControl(class'UWindow.UWindowButton', (WinWidth/6)*2, 56, WinWidth/6, WinHeight-56));
	RightButton.bIgnoreLDoubleclick = True;
	RightButton.SetHelpText(RotRHelp);
	
	// Bio
	
	Bio = UWindowHTMLTextArea(CreateControl(class'NerfHTMLTextArea', WinWidth/2+4, 56, WinWidth/2-4, WinHeight-56));
	Bio.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
	Bio.TextColor = NerfLookAndFeel(LookAndFeel).DefaultTextColor;
	Bio.AddText(BioIndex[CurIndex]);
	Bio.bTopCentric = True;
	Bio.bAutoScrollbar = True;
	Bio.SetFont(F_Normal);
	Bio.TextColor = NerfLookAndFeel(LookAndFeel).DefaultTextColor;
	Bio.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

}

function Notify(UWindowDialogControl C, byte E)
{
	local string CharName;
	local int iy;

	Super.Notify(C, E);

	switch (E)
	{
	case DE_Change:
		switch (C)
		{
		case CharacterSelector:
			NerfRootWindow(Root).PDAMainWindow().bMustTravel = True;
			CharName = CharacterSelector.GetValue();
			CharName = right(CharName, Len(CharName) - instr(CharName, ":") - 2);
			NerfRootWindow(Root).PDAMainWindow().SetCharPicture(CharName);
			CharacterClass = CharacterSelector.GetValue2();
			GetPlayerOwner().UpdateURL("Class", CharacterClass, true);
			pp.SetPClass("NerfKids."$CharName );
			iy = CharacterSelector.GetSelectedIndex();
			SetConfigString("NerfI.NerfIPlayer", "DefaultMPIndex", iy, "user.ini");
			CurIndex = CharacterSelector.GetSelectedIndex();
			
			if(MeshActor == none)
			MeshActor = GetPlayerOwner().Spawn(class'NerfMeshActor', GetPlayerOwner());	
			MeshActor.Mesh = MeshIndex[CurIndex];
			MeshActor.Skin = SkinIndex[CurIndex];
			MeshActor.LoopAnim('RunSM',1.0,0.1);
			ViewRotator.Yaw = -32768;
			MeshActor.Drawscale = 0.045;
			Bio.Clear();
			Bio.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);
			Bio.TextColor = NerfLookAndFeel(LookAndFeel).DefaultTextColor;
			Bio.AddText(BioIndex[CurIndex]);
			Bio.bTopCentric = True;
			Bio.bAutoScrollbar = True;
			Bio.SetFont(F_Normal);
			Bio.TextColor = NerfLookAndFeel(LookAndFeel).DefaultTextColor;
			Bio.SetTextColor(NerfLookAndFeel(LookAndFeel).DefaultTextColor);

//			SaveConfig();
			break;

		case NameEdit:
			NerfRootWindow(Root).PDAMainWindow().bMustTravel = True;
//			GetPlayerOwner().UpdateURL("Name",NameEdit.GetValue(), true);
			pp.SetPName(NameEdit.GetValue());
			break;
		}
	}
}

function Resized()
{
	Super.Resized();

	LeftButton.SetSize(WinWidth/6, WinHeight-56);
	LeftButton.WinLeft = 0;

	RightButton.SetSize(WinWidth/6, WinHeight-56);
	RightButton.WinLeft = (WinWidth/6)*2;
}
function BeforePaint(Canvas C, float X, float Y)
{
//	FaceButton.AutoWidth(C);
	if (LeftButton.bMouseDown) {
		ViewRotator.Yaw += 512;
	} else if (RightButton.bMouseDown) {
		ViewRotator.Yaw -= 512;
	}	
}

function Paint(Canvas C, float X, float Y) 
{
	local float OldFov;

	//C.Style = GetPlayerOwner().ERenderStyle.STY_Modulated;
	DrawStretchedTexture(C, 0, 56, WinWidth/2, WinHeight-56, BackIndex[CurIndex]);
	C.Style = GetPlayerOwner().ERenderStyle.STY_Normal;

	if (MeshActor != None)
	{
		OldFov = GetPlayerOwner().FOVAngle;
		GetPlayerOwner().SetFOVAngle(30);
			DrawClippedActor( C, WinWidth/2, WinHeight/2 -56, MeshActor, False, ViewRotator, vect(0.3, -2, -0.75) );
		GetPlayerOwner().SetFOVAngle(OldFov);
		
		if(MeshActor.AnimRate != 1.0)
		MeshActor.AnimRate = 1.0;
	}
	else
	{
		if(MeshActor == none)
		{
		MeshActor = GetPlayerOwner().Spawn(class'NerfMeshActor', GetPlayerOwner());	
		MeshActor.Mesh = MeshIndex[CurIndex];
		MeshActor.Skin = SkinIndex[CurIndex];
		MeshActor.LoopAnim('RunSM',1.0,0.1);
		ViewRotator.Yaw = -32768;
		MeshActor.Drawscale = 0.045;
		}

	}
}
function Tick(float Delta)
{
	if (bRotate)
		ViewRotator.Yaw += 128;
}
function Close(optional bool bByParent)
{
	if(MeshActor != None)
	{
		MeshActor.Destroy();
		MeshActor = None;
	}
	
	Super.Close(bByParent);
}

function LeftPressed()
{
	ViewRotator.Yaw += 128;
}

function RightPressed()
{
	ViewRotator.Yaw -= 128;
}

defaultproperties
{
      CharacterClass="NerfKids.Ryan"
      MeshIndex=LodMesh'NerfKids.M_Sport'
      MeshIndex(1)=LodMesh'NerfKids.F_Small'
      MeshIndex(2)=LodMesh'NerfKids.M_Regular'
      MeshIndex(3)=LodMesh'NerfKids.F_Regular'
      MeshIndex(4)=LodMesh'NerfKids.F_Model'
      MeshIndex(5)=LodMesh'NerfKids.M_Small'
      MeshIndex(6)=LodMesh'NerfKids.M_Sport'
      MeshIndex(7)=LodMesh'NerfKids.M_Regular'
      MeshIndex(8)=LodMesh'NerfKids.M_Regular'
      MeshIndex(9)=LodMesh'NerfKids.M_Wide'
      MeshIndex(10)=LodMesh'NerfKids.M_Sport'
      MeshIndex(11)=LodMesh'NerfKids.M_Fireplug'
      MeshIndex(12)=LodMesh'NerfKids.M_Tall'
      MeshIndex(13)=LodMesh'NerfKids.F_Model'
      MeshIndex(14)=LodMesh'NerfKids.M_Wide_T'
      MeshIndex(15)=LodMesh'NerfKids.M_Fireplug_T'
      MeshIndex(16)=LodMesh'NerfKids.F_Regular_T'
      MeshIndex(17)=LodMesh'NerfKids.F_Regular_T'
      MeshIndex(18)=LodMesh'NerfKids.F_Model'
      MeshIndex(19)=LodMesh'NerfKids.F_Gymnast'
      MeshIndex(20)=LodMesh'NerfKids.M_Fireplug'
      MeshIndex(21)=LodMesh'NerfKids.M_Tall_T'
      MeshIndex(22)=LodMesh'NerfKids.M_Regular_M'
      MeshIndex(23)=LodMesh'NerfKids.F_Small_L'
      MeshIndex(24)=LodMesh'NerfKids.M_Tall'
      MeshIndex(25)=LodMesh'NerfKids.M_Small'
      MeshIndex(26)=LodMesh'NerfKids.F_Tall'
      MeshIndex(27)=LodMesh'NerfKids.F_Sport'
      MeshIndex(28)=LodMesh'NerfKids.F_Sport'
      MeshIndex(29)=LodMesh'NerfKids.M_Wide'
      MeshIndex(30)=LodMesh'NerfKids.M_Regular'
      MeshIndex(31)=LodMesh'NerfKids.F_Regular_T'
      MeshIndex(32)=LodMesh'NerfKids.M_Wide'
      MeshIndex(33)=LodMesh'NerfKids.M_Wide'
      SkinIndex=Texture'NerfKids.Skins.Ted'
      SkinIndex(1)=Texture'NerfKids.Skins.Jami'
      SkinIndex(2)=Texture'NerfKids.Skins.Ryan'
      SkinIndex(3)=Texture'NerfKids.Skins.Sarge'
      SkinIndex(4)=Texture'NerfKids.Skins.Hope'
      SkinIndex(5)=Texture'NerfKids.Skins.Jt02b0'
      SkinIndex(6)=Texture'NerfKids.Skins.William'
      SkinIndex(7)=Texture'NerfKids.Skins.Justin'
      SkinIndex(8)=Texture'NerfKids.Skins.Judge'
      SkinIndex(9)=Texture'NerfKids.Skins.OMalley'
      SkinIndex(10)=Texture'NerfKids.Skins.Riles'
      SkinIndex(11)=Texture'NerfKids.Skins.Sam'
      SkinIndex(12)=Texture'NerfKids.Skins.LittleTree'
      SkinIndex(13)=Texture'NerfKids.Skins.WaterSpirit'
      SkinIndex(14)=Texture'NerfKids.Skins.Granite'
      SkinIndex(15)=Texture'NerfKids.Skins.Rabbit'
      SkinIndex(16)=Texture'NerfKids.Skins.Jamie'
      SkinIndex(17)=Texture'NerfKids.Skins.Phoebe'
      SkinIndex(18)=Texture'NerfKids.Skins.Brin'
      SkinIndex(19)=Texture'NerfKids.Skins.Callie'
      SkinIndex(20)=Texture'NerfKids.Skins.Jonas'
      SkinIndex(21)=Texture'NerfKids.Skins.Troy'
      SkinIndex(22)=Texture'NerfKids.Skins.Roger'
      SkinIndex(23)=Texture'NerfKids.Skins.Lori'
      SkinIndex(24)=Texture'NerfKids.Skins.Newton'
      SkinIndex(25)=Texture'NerfWeapon2.Skins.ImprovedFrazier'
      SkinIndex(26)=Texture'NerfKids.Skins.Mary'
      SkinIndex(27)=Texture'NerfKids.Skins.Georgie'
      SkinIndex(28)=Texture'NerfKids.Skins.Jane'
      SkinIndex(29)=Texture'NerfKids.Skins.Wes'
      SkinIndex(30)=Texture'NerfKids.Skins.Vince'
      SkinIndex(31)=Texture'NerfKids.Skins.Sharon'
      SkinIndex(32)=Texture'NerfKids.Skins.Wes'
      SkinIndex(33)=Texture'NerfKids.Skins.Wes'
      BackIndex=Texture'NerfWeapon2.NewMenu.BGTwisters'
      BackIndex(1)=Texture'NerfWeapon2.NewMenu.BGTwisters'
      BackIndex(2)=Texture'NerfWeapon2.NewMenu.BGTwisters'
      BackIndex(3)=Texture'NerfWeapon2.NewMenu.BGTwisters'
      BackIndex(4)=Texture'NerfWeapon2.NewMenu.BGTycoons'
      BackIndex(5)=Texture'NerfWeapon2.NewMenu.BGTycoons'
      BackIndex(6)=Texture'NerfWeapon2.NewMenu.BGTycoons'
      BackIndex(7)=Texture'NerfWeapon2.NewMenu.BGTycoons'
      BackIndex(8)=Texture'NerfWeapon2.NewMenu.BGRockheads'
      BackIndex(9)=Texture'NerfWeapon2.NewMenu.BGRockheads'
      BackIndex(10)=Texture'NerfWeapon2.NewMenu.BGRockheads'
      BackIndex(11)=Texture'NerfWeapon2.NewMenu.BGRockheads'
      BackIndex(12)=Texture'NerfWeapon2.NewMenu.BGTribe'
      BackIndex(13)=Texture'NerfWeapon2.NewMenu.BGTribe'
      BackIndex(14)=Texture'NerfWeapon2.NewMenu.BGTribe'
      BackIndex(15)=Texture'NerfWeapon2.NewMenu.BGTribe'
      BackIndex(16)=Texture'NerfWeapon2.NewMenu.BGLunas'
      BackIndex(17)=Texture'NerfWeapon2.NewMenu.BGLunas'
      BackIndex(18)=Texture'NerfWeapon2.NewMenu.BGLunas'
      BackIndex(19)=Texture'NerfWeapon2.NewMenu.BGLunas'
      BackIndex(20)=Texture'NerfWeapon2.NewMenu.BGBarracudas'
      BackIndex(21)=Texture'NerfWeapon2.NewMenu.BGBarracudas'
      BackIndex(22)=Texture'NerfWeapon2.NewMenu.BGBarracudas'
      BackIndex(23)=Texture'NerfWeapon2.NewMenu.BGBarracudas'
      BackIndex(24)=Texture'NerfWeapon2.NewMenu.BGOrbiteers'
      BackIndex(25)=Texture'NerfWeapon2.NewMenu.BGOrbiteers'
      BackIndex(26)=Texture'NerfWeapon2.NewMenu.BGOrbiteers'
      BackIndex(27)=Texture'NerfWeapon2.NewMenu.BGOrbiteers'
      BackIndex(28)=Texture'NerfWeapon2.NewMenu.BGGators'
      BackIndex(29)=Texture'NerfWeapon2.NewMenu.BGGators'
      BackIndex(30)=Texture'NerfWeapon2.NewMenu.BGGators'
      BackIndex(31)=Texture'NerfWeapon2.NewMenu.BGGators'
      BackIndex(32)=Texture'NerfWeapon2.NewMenu.BGGators'
      BackIndex(33)=Texture'NerfWeapon2.NewMenu.BGGators'
      NameText="Name"
      NameHelp="The"
      CharacterText="Character"
      CharacterHelp="Pick"
      BioIndex="<"
      BioIndex(1)="<"
      BioIndex(2)="<"
      BioIndex(3)="<"
      BioIndex(4)="?"
      BioIndex(5)="?"
      BioIndex(6)="?"
      BioIndex(7)="?"
      BioIndex(8)="?"
      BioIndex(9)="?"
      BioIndex(10)="?"
      BioIndex(11)="?"
      BioIndex(12)="?"
      BioIndex(13)="?"
      BioIndex(14)="?"
      BioIndex(15)="?"
      BioIndex(16)="?"
      BioIndex(17)="?"
      BioIndex(18)="?"
      BioIndex(19)="?"
      BioIndex(20)="?"
      BioIndex(21)="?"
      BioIndex(22)="?"
      BioIndex(23)="?"
      BioIndex(24)="<"
      BioIndex(25)="?"
      BioIndex(26)="?"
      BioIndex(27)="?"
      BioIndex(28)="?"
      BioIndex(29)="Very"
      BioIndex(30)="?"
      BioIndex(31)="?"
      BioIndex(32)="N"
      BioIndex(33)="N"
}
