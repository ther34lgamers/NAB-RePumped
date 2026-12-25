class NerfPDAScreenControlsMovement extends NerfControlsBase;

var NerfPDAScreenControlsGeneral	OtherControlsWindow;
var NerfPDAScreenControlsMisc	OtherControlsWindow2;

function ProcessMenuKey( int KeyNo, string KeyName )
{
	if ( (KeyName == "") || (KeyName == "Escape")  
		|| ((KeyNo >= 0x70 ) && (KeyNo <= 0x79)) // function keys
		|| ((KeyNo >= 0x30 ) && (KeyNo <= 0x39))) // number keys
		return;

	// remove key from other window
	if ( OtherControlsWindow == None )
		OtherControlsWindow = NerfPDAScreenControls(ParentWindow).GeneralControlsScreen;
//log( "DSL: "$self$" mov processing key calling "$OtherControlsWindow );
	if (OtherControlsWindow != None)
		OtherControlsWindow.RemoveExistingKey(KeyNo, KeyName, true);
		
		if ( OtherControlsWindow2 == None )
		OtherControlsWindow2 = NerfPDAScreenControls(ParentWindow).MiscControlsScreen;
//log( "DSL: "$self$" gen processing key calling "$OtherControlsWindow2 );
	if (OtherControlsWindow2 != None)
		OtherControlsWindow2.RemoveExistingKey(KeyNo, KeyName, true);
		
	Super.ProcessMenuKey(KeyNo, KeyName);
}

function Notify(UWindowDialogControl C, byte E)
{
	if ( OtherControlsWindow == None )
		OtherControlsWindow = NerfPDAScreenControls(ParentWindow).GeneralControlsScreen;
	if (OtherControlsWindow != None && C == DefaultsButton && E == DE_Click)
	{
		OtherControlsWindow.GetPlayerOwner().ResetKeyboard();
		OtherControlsWindow.LoadExistingKeys();
	}
	
	if ( OtherControlsWindow2 == None )
		OtherControlsWindow2 = NerfPDAScreenControls(ParentWindow).MiscControlsScreen;
	if (OtherControlsWindow2 != None && C == DefaultsButton && E == DE_Click)
	{
		OtherControlsWindow2.GetPlayerOwner().ResetKeyboard();
		OtherControlsWindow2.LoadExistingKeys();
	}
	
	Super.Notify(C, E);
}

defaultproperties
{
      AliasNames="MoveForward"
      AliasNames(1)="MoveBackward"
      AliasNames(2)="TurnLeft"
      AliasNames(3)="TurnRight"
      AliasNames(4)="StrafeLeft"
      AliasNames(5)="StrafeRight"
      AliasNames(6)="Jump"
      AliasNames(7)="Duck"
      AliasNames(8)="Walking"
      AliasNames(9)="Strafe"
      LabelList="Move"
      LabelList(1)="Move"
      LabelList(2)="Turn"
      LabelList(3)="Turn"
      LabelList(4)="Strafe"
      LabelList(5)="Strafe"
      LabelList(6)="Jump"
      LabelList(7)="Crouch"
      LabelList(8)="Walk"
      LabelList(9)="Strafe"
}
