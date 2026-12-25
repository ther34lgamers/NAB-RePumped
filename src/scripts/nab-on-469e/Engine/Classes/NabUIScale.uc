//=============================================================================
// NabUIScale: NAB RePumped size settings for the PDA menu and the HUD (Options > Graphics). NAB draws both at fixed pixel sizes
// (a 512x384 PDA, 1:1 HUD art and bitmap fonts), so they get small at high resolutions. Each setting is a factor (1, 1.5, 2, 3);
// Canvas.NabScaleBegin draws the block on a virtual canvas that much smaller and scales the result up, and it caps the factor so
// that the virtual canvas stays at least MenuMinWidth x MenuMinHeight (the whole PDA fits) or HUDMinWidth x HUDMinHeight (NAB's
// HUD switches to its half-size art below 640 wide).
//=============================================================================
class NabUIScale extends Object
	config(User);

var() config float MenuScale;   // PDA menu size factor
var() config float HUDScale;    // HUD size factor

var float MenuMinWidth, MenuMinHeight;
var float HUDMinWidth, HUDMinHeight;

static function float ClampScale(float S)
{
	if ( S < 1.0 )
		return 1.0;
	return FMin(S, 4.0);
}

static function float SetMenuScale(float S)
{
	default.MenuScale = ClampScale(S);
	StaticSaveConfig();
	return default.MenuScale;
}

static function float SetHUDScale(float S)
{
	default.HUDScale = ClampScale(S);
	StaticSaveConfig();
	return default.HUDScale;
}

// The factor that applies on a canvas of this size (the setting, capped so the minimum virtual size fits; at least 1).
static function float Effective(float Scale, float ClipX, float ClipY, float MinW, float MinH)
{
	return FMax(1.0, FMin(Scale, FMin(ClipX / MinW, ClipY / MinH)));
}

defaultproperties
{
	MenuScale=1.000000
	HUDScale=1.000000
	MenuMinWidth=512.000000
	MenuMinHeight=384.000000
	HUDMinWidth=640.000000
	HUDMinHeight=360.000000
}
