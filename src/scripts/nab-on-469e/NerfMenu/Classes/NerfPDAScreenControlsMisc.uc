//=============================================================================
// NerfPDAScreenControlsMisc.
//=============================================================================
class NerfPDAScreenControlsMisc extends NerfControlsBase;

var NerfPDAScreenControlsMovement	OtherControlsWindow;
var NerfPDAScreenControlsGeneral	OtherControlsWindow2;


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
		OtherControlsWindow2 = NerfPDAScreenControls(ParentWindow).GeneralControlsScreen;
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
		OtherControlsWindow2 = NerfPDAScreenControls(ParentWindow).GeneralControlsScreen;
	if (OtherControlsWindow2 != None && C == DefaultsButton && E == DE_Click)
	{
		OtherControlsWindow2.GetPlayerOwner().ResetKeyboard();
		OtherControlsWindow2.LoadExistingKeys();
	}


	Super.Notify(C, E);
}

defaultproperties
{
      AliasNames="InventoryActivate"
      AliasNames(1)="InventoryNext"
      AliasNames(2)="InventoryPrevious"
      AliasNames(3)="Grab"
      AliasNames(4)="ViewToggle"
      AliasNames(5)="Talk"
      AliasNames(6)="TeamTalk"
      AliasNames(7)="AdminTalk"
      AliasNames(8)="Feigndeath"
}
