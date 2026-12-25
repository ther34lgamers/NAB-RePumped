//=============================================================================
// NerfHTMLTextArea: the HTML text area as Nerf Arena Blast's UWindow drew it.
//
// NAB's UWindowHTMLTextArea.Paint drew no background (the fill was commented out), so the PDA screens' text sits on their own
// artwork. 469e's version fills the area with BGColor (black by default), which hid the black message-box text and put black panels
// on the Stats, Weapon, Bio and description screens. NAB's menus use this class instead; UWindow itself stays 469e's.
//=============================================================================
class NerfHTMLTextArea expands UWindowHTMLTextArea;

function Paint(Canvas C, float X, float Y)
{
	Super(UWindowDynamicTextArea).Paint(C, X, Y);
	bReleased = False;
}
