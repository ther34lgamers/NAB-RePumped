# What's new in NAB RePumped

NAB RePumped runs Nerf Arena Blast (1999) on **OldUnreal's Unreal Tournament v469e engine**, the community-maintained update of the engine Nerf Arena Blast was built on. The maps, characters, weapons, sounds and game modes are the original ones, taken from your own copy of the game. NAB's game code was carried over onto the newer engine, with NAB's own additions kept intact. This page lists what is different from the retail game.

## Platforms

| Platform | Retail (1999) | NAB RePumped |
|---|---|---|
| Windows | 32-bit, Windows 95/98 era | Current Windows (32-bit engine), install zip with a double-click launcher |
| Linux x86-64 | — | Native 64-bit, install zip with launcher and desktop file |
| Linux ARM64 | — | Native 64-bit ARM (e.g. single-board computers, ARM laptops), install zip with launcher |
| macOS | — | An app for Apple silicon and Intel Macs, macOS 11 or newer |
| Android (ARM64) | — | Experimental app: the game runs on the phone or handheld, with touch controls (not part of the install zips) |

* **Install from your own copy.** The packages hold no game data and none of OldUnreal's files. The first start asks for your Nerf Arena Blast folder (retail install or community pack; it's only read), downloads OldUnreal's 469e patch, checks it and sets it up with our files. That needs an internet connection, once.
* **Settings survive updates.** Extracting a newer package over an install keeps your profiles, controls and options. NAB RePumped was called NAB-NextGen before: copied into an install of a NAB-NextGen package, it carries that install's settings and saved games over from its `NextGen` folder on the first start (see README.txt).
* **RecompLauncher:** its Easy Setup, settings, backups and cloud saves work with the Windows, Linux and macOS downloads, and its cloud saves with the Android app.
* **Linux requirements:** glibc 2.14 (x86-64) / 2.17 (ARM64) or newer, which is the same as the OldUnreal engine itself, plus SDL2 2.0.9 or newer and OpenAL. The launcher says if a library is missing.
* **Android:** tested on a Retroid Pocket Nova (Android 13) and a Lenovo tablet (TB-J716F, Android 13). You copy your game files to the device yourself, and the first Play downloads OldUnreal's 469e patch (about 71 MB, once): the app holds none of OldUnreal's files. Text fields such as the player name bring up the on-screen keyboard when no keyboard is connected. The app has its own GPU renderer (OpenGL ES 3) and a software renderer, sound, on-screen touch controls with rumble, gamepads, and physical keyboard and mouse. Switching to another app or turning the screen off opens the game's menu, which pauses a single-player game, and the game continues where you left it when you come back; a network game stays connected. Back quits the game.

## Graphics

* **Modern renderers**, selectable in **Options > General > Renderer** (the game restarts itself with the new one):
  * OpenGL (469e's OpenGLDrv): the default on Linux ARM64
  * XOpenGL: the default on Windows and Linux x86-64. It is an enhanced build with improved lightmaps, 8x anisotropic filtering and the materials support below.
  * Vulkan
  * Software: Unreal's original software renderer, on every platform. Windows uses 469e's own; on Linux and Android it is our port of it to x86-64 and ARM64 (it draws what the original draws, and also shows the materials' relief).
* **Any resolution**, including widescreen and high-DPI sizes, windowed or fullscreen.
* **New Options > Graphics tab:**
  * **Light Intensity:** brightness of the maps' lighting (30–150%, applies from the next map)
  * **Anti-aliasing:** Off, 2x, 4x or 8x
  * **Menu Size and HUD Size:** 1x, 1.5x, 2x or 3x, set separately. NAB's menu and HUD were drawn at a fixed pixel size and became tiny at high resolutions. Text is scaled smoothly at in-between sizes.
  * **Materials, Bump Strength and Reflections** (see below)
* **Materials (optional, XOpenGL and Android):** with materials made from your own textures (the source repository's MATERIALS.md says how), surfaces get normal-map relief and per-material reflections (fabric, metal, stone, plastic, painted). Logos and emblems are drawn at 2x resolution with clean edges. Every map is covered. Materials can be switched off in the Graphics tab.

## Sound and music

* **Music from the game CD.** NAB's music was never in its files: the maps play audio tracks from the retail CD, which the newer engine cannot read. Rip the CD's music tracks to Ogg Vorbis files named `CDTrack01.ogg` ... `CDTrack06.ogg` (disc tracks 2 to 7) into a `Music` folder next to `Maps`, and the maps that had music play it again, looping. Without the files the game is as before: sound effects only.
* **NAB's sound mix.** New installs start with NAB's own music and effects volumes instead of the engine's quieter defaults.

## Controls

* **Full gamepad support:**
  * The game and the PDA menu can both be played with a pad: navigate menus, press buttons, start matches.
  * **Controls > Gamepad** in the PDA has bindings, stick deadzones and response curves, look acceleration, and adjustable console-style **aim assist**.
  * **Rumble** when firing and taking damage, each with its own strength. Seems to have issues with some bluetooth pads, WIP. Rumble on my RPNova handheld works great.
  * Backends: SDL2 game controllers on Linux and Android; XInput and DirectInput on Windows.
* **Touch controls on Android:** move and look sticks; buttons for fire, alt-fire, jump, duck, use, weapon switching, scores and the menu; tap-to-click in the menus.

## Gameplay

* **The match clock starts with the match.** In the retail game the time limit counted down from the moment the map loaded, through the opening announcement, the bots entering and (online) the wait for players, so up to half a minute of a match was gone before the start buzzer. The clock now starts at the buzzer.

## Online play

* Built on 469e's networking: dedicated servers, listen servers and clients work. Legacy/CP3.1 Nerf Arena Blast clients may not connect, this has not been tested.
* **Server browser and master servers:** the Internet server browser lists games from the OldUnreal and 333networks master servers, and servers set up with the publish option announce themselves there. The retail game used GameSpy's master server, which shut down in 2014.
* **Fixes for problems in NAB's own code:**
  * The match clock now shows the right time on clients; NAB never sent it to them.
  * The HUD no longer depends on data that only exists on the server, so connected players get a complete HUD.
* **NAB's admin commands still work:** PointLimit, BotBalance, BotRebalance, Spectate, Smite, SmiteAll and AddTime.

## Under the hood

* NAB's changes to the Unreal engine's script code (player, game rules, menus, HUD hooks) were merged onto 469e's versions. The rebuilt packages load NAB's original game packages unchanged, and every reference from all of NAB's packages and maps resolves.
* NAB's menu (the PDA) was rebuilt from its source, and its text is installed where the new engine reads it. Several menu controls that the newer engine no longer drew (for example the option sliders) were fixed.
* **Mapping a gamepad button** in Controls > Gamepad no longer starts over when the button is A (or another menu button) and the pointer is still on the field.
* Native helper module (NabCompat): it restores engine functions NAB's code relies on, and provides the gamepad, UI scaling and materials support.
* **Game type and mutator settings are used.** NAB's game types and mutators keep their settings in their own files in `System` (CTF.ini, KingOfTheHill.ini, the arena mutators' files, ...); the newer engine looks for them elsewhere and used built-in defaults instead. The launcher now copies them to where the engine reads them (your changes there are kept).
* All 706 maps of the community pack were tested on dedicated servers: 702 load; the other 4 need packages that are missing from the pack (they fail with the original game too).

## Known limitations

* **Windows** builds have been tested under Wine, not yet on real Windows hardware. The Windows gamepad backend is untested on hardware.
* **XOpenGL on Linux ARM64** is untested on real hardware, which is why OpenGL is the default there.
* **Rumble on the 8BitDo Ultimate 2 over Bluetooth** does not work yet: SDL cannot drive it, and the direct HID fallback sends its rumble report without errors but the pad does not react.
* **Android** is experimental; a real mouse's relative motion is untested.
* **Videos:** the retail game played Bink clips (intro, credits, championship win) with a separate player, from the CD. NAB RePumped has no video playback.
* **CD music** plays the map's own track in a loop; the retail game moved on through the CD's tracks.
