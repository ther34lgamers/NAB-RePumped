Nerf Arena Blast - NAB RePumped @VERSION@ (@PLATFORM@)
==========================================================

Nerf Arena Blast on OldUnreal's Unreal Tournament 469e engine: modern renderers, gamepad support, menu and HUD scaling (WHATS_NEW.md has the full list). This package holds only our engine add-ons and the updated game code. The maps, textures and sounds come from your own copy of Nerf Arena Blast.


INSTALLING
----------

1. Extract the zip somewhere you can write to, your Documents or Games folder for example.
{windows}2. Double-click "Nerf Arena Blast.exe".
{linux}2. Double-click "Nerf Arena Blast.desktop", or run ./NerfArenaBlast.sh in a terminal (or start the AppImage). GNOME may want you to right-click the file and pick "Allow Launching" first; KDE asks whether to run it.
3. The first start asks for your Nerf Arena Blast folder, the one with System, Maps, Sounds, Textures and Help (and Music, if yours has one). It's remembered, and only read.
{windows}   A retail CD install usually sits in C:\Program Files\Nerf Arena Blast (or C:\Program Files (x86)\...). The setup adds a RePumped folder to the game folder you pick and keeps the settings there, so the folder has to be writable: copy the game out of "Program Files" first.
4. Then the setup runs, in a window that shows each step. OldUnreal's files can't be redistributed, so this package has none of them. The setup:
{windows}     - downloads OldUnreal's Unreal Tournament patch 469e from github.com/OldUnreal (about 101 MB) and checks it against its checksum,
{linux}     - downloads OldUnreal's Unreal Tournament patch 469e from github.com/OldUnreal (about 72 MB) and checks it against its checksum,
{windows}     - unpacks it into the RePumped folder in your game folder, adds our files and changes what the port needs changed (a few hundred bytes of the Engine library, the 469e packages NAB has its own versions of, NAB's text merged into 469e's),
{linux}     - unpacks it into ~/.local/share/NAB-RePumped/package, adds our files and changes what the port needs changed (a few hundred bytes of the Engine library, the 469e packages NAB has its own versions of, NAB's text merged into 469e's),
     - deletes the download.
{windows}   That needs an internet connection, once; the package brings its own Python.
{linux}   That needs an internet connection, once, plus curl (or wget), tar, bzip2 and python3.
   A newer package of ours only adds its own files again; the patch is downloaded again only when the engine changes.

The game starts in the Amateur Arena lobby.

{windows}After the setup, the package's folder still holds payload\ and Kit\. Keep them: updates take the new files from there.

UPDATING FROM A NAB-NEXTGEN PACKAGE
-----------------------------------

NAB RePumped used to be called NAB-NextGen. To update a NextGen install (a NerfArenaBlast-NextGen folder with a NextGen folder inside), copy everything in this package's NerfArenaBlast-RePumped folder over it, replacing files when asked. The first start carries your settings, mod settings and saved games over from NextGen into RePumped; after that the NextGen folder isn't used any more and can go.


{linux}REQUIREMENTS
{linux}------------
{linux}
{linux}SDL2 and OpenAL from your distribution (the launcher tells you if one is missing):
{linux}    Debian/Ubuntu:  sudo apt install libsdl2-2.0-0 libopenal1
{linux}    Fedora:         sudo dnf install SDL2 openal-soft
{linux}    Arch:           sudo pacman -S sdl2 openal
{linux}This package is for @PLATFORM@ computers. Options > General > Renderer offers OpenGL, XOpenGL, Vulkan and Software (the original Unreal software renderer, ported; it needs nothing from the graphics card).
{linux}The software renderer's source and license are in RePumped/SoftDrv-source.zip. If you pass this package on, keep that file in it: the renderer's license requires the source with every copy, and forbids commercial use.
{linux}
{linux}
{windows}REQUIREMENTS
{windows}------------
{windows}
{windows}64-bit Windows 10 or 11 (the launcher is a 64-bit program; the engine it starts is OldUnreal's 32-bit one). A graphics card with OpenGL. XOpenGL is the default; Options > General > Renderer also offers OpenGL (for older cards), Vulkan and the software renderer.
{windows}
{windows}
SETTINGS AND UPDATES
--------------------

The first start creates your settings in @SETTINGS@\Nerf469.ini and @SETTINGS@\User469.ini (player profiles, controls and gamepad settings are in User469.ini). Delete the two files to go back to the defaults.

To update, extract the newer package over this one; its first start adds its files and keeps your settings and game files.

Optional, materials: normal maps and reflections for the XOpenGL renderer, made from your own textures. The source repository's MATERIALS.md says how to make them; NabNrm*.u and NabMaterials.txt go into the System folder of your Nerf Arena Blast folder.

Optional, music: the original's music is on the CD as audio tracks. Rip tracks 2 to 7 to Ogg Vorbis and put them in a Music folder in your Nerf Arena Blast folder (next to Maps) as CDTrack01.ogg to CDTrack06.ogg: disc track 2 is CDTrack01.ogg, track 3 is CDTrack02.ogg, and so on. With ffmpeg, for example:
    ffmpeg -i "Track 02.wav" -c:a libvorbis -q:a 6 CDTrack01.ogg


TROUBLESHOOTING
---------------

{windows}The engine's log is RePumped\NAB-RePumped.log.
{linux}The engine's log is RePumped/System64/UnrealTournament.log (ARM64: RePumped/SystemARM64/), the launcher's is RePumped/launcher.log.
If the game won't start after a renderer change, delete @SETTINGS@\Nerf469.ini to get the default renderer back.


ABOUT
-----

NAB RePumped is a fan project, not affiliated with or endorsed by Hasbro, Atari or Epic Games. Nerf Arena Blast is required and not included. OldUnreal's 469e engine is used under its license (RePumped\OldUnreal-LICENSE.md). The license of our own work is in LICENSE.txt (noncommercial).
