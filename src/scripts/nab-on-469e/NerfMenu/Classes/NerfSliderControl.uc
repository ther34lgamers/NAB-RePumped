// hook to nerf-ify slider control

class NerfSliderControl extends UWindowHSliderControl;

var float GrabOffset;           // where on the knob the press landed, so the knob does not jump to the pointer
var() float GrabSlop;           // extra UI units on each side of the knob that still grab it


// NAB RePumped: the 469 UWindowHSliderControl draws its track/knob from LookAndFeel.HLine and the bevel regions, which
// NerfLookAndFeel does not define (nothing was drawn). Draw a plain track and knob in the menu's teal instead.
function Paint( Canvas C, float X, float Y )
{
	local float KnobX;

	if ( Text != "" )
	{
		C.DrawColor = TextColor;
		ClipText( C, TextX, TextY, Text );
	}
	// track
	C.DrawColor.R = 40;  C.DrawColor.G = 110; C.DrawColor.B = 115;
	DrawStretchedTexture( C, SliderDrawX, SliderDrawY - 1, SliderWidth, 3, Texture'WhiteTexture' );
	// knob (TrackStart is the knob's left edge in control coordinates)
	KnobX = TrackStart;
	C.DrawColor.R = 150; C.DrawColor.G = 215; C.DrawColor.B = 215;
	DrawStretchedTexture( C, KnobX, SliderDrawY - 5, TrackWidth + 4, 11, Texture'WhiteTexture' );
	C.DrawColor.R = 255; C.DrawColor.G = 255; C.DrawColor.B = 255;
}

simulated function MouseEnter()
{
	Super.MouseEnter();
	if (NerfLookAndFeel(LookAndFeel).OverSound != None)
		GetPlayerOwner().PlaySound(NerfLookAndFeel(LookAndFeel).OverSound, SLOT_Interface);
}

simulated function Click(float X, float Y) 
{
	Notify(DE_Click);
	if (NerfLookAndFeel(LookAndFeel).DownSound != None)
		GetPlayerOwner().PlaySound(NerfLookAndFeel(LookAndFeel).DownSound, SLOT_Interact);
}


// NAB RePumped: the stock hit box for the knob is TrackWidth (4) UI units, but the knob drawn above is TrackWidth + 4 wide: only its left half grabbed, and a
// press beside it just stepped the value. A finger cannot hit that. Grab the knob from a wider area, and drag relative to where it was grabbed.
function LMouseDown(float X, float Y)
{
	if (X >= TrackStart - GrabSlop && X <= TrackStart + TrackWidth + 4.0 + GrabSlop)
	{
		GrabOffset = X - TrackStart;
		Super.LMouseDown(TrackStart + 1.0, Y);        // inside the stock hit box: starts the slide and captures the mouse
		return;
	}
	GrabOffset = 0.0;
	Super.LMouseDown(X, Y);
}

function MouseMove(float X, float Y)
{
	if (bSliding && bMouseDown)
	{
		Super(UWindowDialogControl).MouseMove(X, Y);
		SetValue((((X - GrabOffset - SliderDrawX) / (SliderWidth - TrackWidth)) * (MaxValue - MinValue)) + MinValue, bNoSlidingNotify);
	}
	else
		Super.MouseMove(X, Y);
}

defaultproperties
{
	GrabSlop=8
}
