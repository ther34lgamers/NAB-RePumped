class UWindowConsoleClientWindow extends UWindowClientWindow;

var UWindowConsoleTextAreaControl TextArea;

function Created()
{
	TextArea = UWindowConsoleTextAreaControl(CreateWindow(class'UWindowConsoleTextAreaControl', 0, 0, WinWidth, WinHeight));
	TextArea.SetScrollable(true);
}

function Paint(Canvas C, float X, float Y)
{
	DrawStretchedTexture(C, 0, 0, WinWidth, WinHeight, Texture'BlackTexture');
}

function Resized()
{
	Super.Resized();

	TextArea.SetSize(WinWidth, WinHeight);
}


function BeforePaint(Canvas C, float X, float Y)
{
	TextArea.WinWidth = WinWidth;
	TextArea.WinHeight = WinHeight;
}

defaultproperties
{
      TextArea=None
      EditControl=None
      History=""
      History(1)=""
      History(2)=""
      History(3)=""
      History(4)=""
      History(5)=""
      History(6)=""
      History(7)=""
      History(8)=""
      History(9)=""
      History(10)=""
      History(11)=""
      History(12)=""
      History(13)=""
      History(14)=""
      History(15)=""
      History(16)=""
      History(17)=""
      History(18)=""
      History(19)=""
      History(20)=""
      History(21)=""
      History(22)=""
      History(23)=""
      History(24)=""
      History(25)=""
      History(26)=""
      History(27)=""
      History(28)=""
      History(29)=""
      History(30)=""
      History(31)=""
}
