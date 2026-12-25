//=============================================================================
// Player: Corresponds to a real player (a local camera or remote net player).
// This is a built-in Unreal class and it shouldn't be modified.
//=============================================================================
class Player extends Object
	native
	noexport;

//-----------------------------------------------------------------------------
// Player properties.

// Internal.

// The actor this player controls.

// Window input variables
var native const pointer vfOut;
var native const pointer vfExec;
var transient const playerpawn Actor;
var transient const console Console;
var transient const bool bWindowsMouseAvailable;
var bool bShowWindowsMouse;
var bool bSuspendPrecaching;
var transient const float WindowsMouseX;
var transient const float WindowsMouseY;
var int CurrentNetSpeed;
var globalconfig int ConfiguredInternetSpeed;
var globalconfig int ConfiguredLanSpeed;
var byte SelectedCursor;

const IDC_ARROW=0;
const IDC_SIZEALL=1;
const IDC_SIZENESW=2;
const IDC_SIZENS=3;
const IDC_SIZENWSE=4;
const IDC_SIZEWE=5;
const IDC_WAIT=6;

defaultproperties
{
      bShowWindowsMouse=False
      bSuspendPrecaching=False
      CurrentNetSpeed=0
      ConfiguredInternetSpeed=10000
      ConfiguredLanSpeed=10000
      SelectedCursor=0
}
