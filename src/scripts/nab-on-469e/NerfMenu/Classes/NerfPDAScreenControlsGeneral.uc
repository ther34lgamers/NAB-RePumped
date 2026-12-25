class NerfPDAScreenControlsGeneral extends NerfControlsBase;

var NerfPDAScreenControlsMovement	OtherControlsWindow;
var NerfPDAScreenControlsMisc	OtherControlsWindow2;

function ProcessMenuKey( int KeyNo, string KeyName )
{
	if ( (KeyName == "") || (KeyName == "Escape")  
		|| ((KeyNo >= 0x70 ) && (KeyNo <= 0x79)) // function keys
		|| ((KeyNo >= 0x30 ) && (KeyNo <= 0x39))) // number keys
		return;

	// remove key from other window
	if ( OtherControlsWindow == None )
		OtherControlsWindow = NerfPDAScreenControls(ParentWindow).MovementControlsScreen;
//log( "DSL: "$self$" gen processing key calling "$OtherControlsWindow );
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
		OtherControlsWindow = NerfPDAScreenControls(ParentWindow).MovementControlsScreen;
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
      AliasNames="Fire"
      AliasNames(1)="AltFire"
      AliasNames(2)="Look"
      AliasNames(3)="LookUp"
      AliasNames(4)="LookDown"
      AliasNames(5)="CenterView"
      AliasNames(6)="NextWeapon"
      AliasNames(7)="PrevWeapon"
      AliasNames(8)="ThrowWeapon"
      AliasNames(9)="Taunt Victory1"
      AliasNames(10)="Taunt JoinMe"
      AliasNames(11)="Taunt Taunt1"
      AliasNames(12)="Taunt Wave"
      LabelList="Fire"
      LabelList(1)="Alternate"
      LabelList(2)="Mouse"
      LabelList(3)="Look"
      LabelList(4)="Look"
      LabelList(5)="Center"
      LabelList(6)="Next"
      LabelList(7)="Previous"
      LabelList(8)="Throw"
      LabelList(9)="Gesture"
      LabelList(10)="Gesture"
      LabelList(11)="Gesture"
      LabelList(12)="Gesture"
}
