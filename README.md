# NAB RePumped - Release #3 of the EpicFail Collection

Nerf Arena Blast (1999) on OldUnreal's Unreal Tournament 469e engine, for Windows, Linux, macOS and Android. The maps, characters, weapons and game modes are the original ones, read from your own copy; the original's game code runs on the newer engine with its own additions intact. By the real gamers.

You need your own copy of Nerf Arena Blast. Nothing of the original is in this repository or in any download. No download holds anything of OldUnreal's either, the Android app included: the first start downloads their patch straight from OldUnreal's GitHub page, checks it against a pinned SHA-256 and sets it up. That needs an internet connection, once.

<a href="https://recomplauncher.com"><picture><source media="(prefers-color-scheme: dark)" srcset="https://recomplauncher.com/assets/press/launcher/badge-light.svg"><img alt="Get it on RecompLauncher" src="https://recomplauncher.com/assets/press/launcher/badge-dark.svg" height="48"></picture></a>

## Downloads

On the Releases page; `RELEASE_NOTES.md` has the notes of the latest release.

* **Windows:** `NerfArenaBlast-RePumped-<date>-<version>-windows-x64.zip` (64-bit Windows; the engine in it is OldUnreal's 32-bit one, 469e has no 64-bit Windows engine)
* **Linux:** `NerfArenaBlast-RePumped-<date>-<version>-linux-amd64.zip` and `-linux-arm64.zip`, or the same as `.AppImage`
* **macOS:** `NerfArenaBlast-RePumped-<version>-macos.dmg` (Apple silicon and Intel)
* **Android:** `NAB-RePumped-<version>-android-arm64-x86_64.apk` (64-bit ARM, and Intel or AMD Chromebooks; a pre-release)

## What it adds

* Native 64-bit builds for Linux x86-64 and ARM64, the 32-bit engine on current Windows, a Mac app, and an Android app with touch controls, rumble and gamepad support.
* **Renderers** (Options > General > Renderer): a patched XOpenGL (better lightmaps, 8x anisotropic filtering, relief and reflections from normal maps), **XOpenGL EX** (per-pixel lighting of characters and weapons), OpenGL, Vulkan, and the original software renderer, ported to every platform. On Android, GPU renderers made for the app (NabGpuDrv, AXOpenGLDrv).
* Any resolution, windowed or full screen, and an Options > Graphics tab with light intensity, anti-aliasing and separate menu and HUD scaling (the original draws both at a fixed pixel size).
* [RecompLauncher](https://recomplauncher.com) support: Easy Setup, settings, backups and cloud saves.
* Gamepads with rumble, and mouse and keyboard, on every platform.
* CD music from your own Ogg rips (`CDTrack01.ogg` ...).
* Optional materials: relief and reflections made from the original's textures on your computer (`MATERIALS.md`).

## Installing

### Windows

Extract the zip somewhere writable (not `Program Files`) and run `Nerf Arena Blast.exe`. The first start asks for your Nerf Arena Blast folder (the one with `System`, `Maps`, `Sounds`, `Textures` and `Help`, and `Music` if yours has one), downloads OldUnreal's 469e patch (about 101 MB) and installs it, with our files, into a `RePumped` folder inside your game folder. The original's files are only read.

### Linux

Needs a few things from your distribution (Debian and Ubuntu names):

```
sudo apt install libsdl2-2.0-0 libopenal1 curl bzip2
```

Extract the zip and run `NerfArenaBlast.sh` (or double-click `Nerf Arena Blast.desktop`), or make the AppImage executable and run that. The first start asks for your Nerf Arena Blast folder (only read, and remembered), downloads OldUnreal's 469e patch (about 72 MB) and sets it up. `--game-dir=DIR`, `--choose-game-dir` and `--where` work as on the other ports.

### macOS

macOS 11 or newer, Apple silicon or Intel. Open the disk image and drag "Nerf Arena Blast" to Applications (or anywhere). The app isn't notarized, so the first time macOS refuses to open it: System Settings > Privacy & Security, scroll down to "Nerf Arena Blast", **Open Anyway**. That's once.

The first start downloads OldUnreal's 469e patch for macOS (about 94 MB), builds the game's app from it in `~/Library/Application Support/NAB RePumped Engine` and signs it there, in a window with a progress bar. It then asks for your NAB folder (not if it sits beside the app, named `Nerf Arena Blast`) and only reads it. Settings, saves and logs are in `~/Library/Application Support/NAB RePumped`; `open -a "Nerf Arena Blast" --args --choose-game-dir` asks for the folder again.

### Android

Android 10 or newer on 64-bit ARM, or an Intel or AMD Chromebook; OpenGL ES 3 for the GPU renderers. Install the APK, copy the original's `System`, `Maps`, `Sounds`, `Textures` and `Help` folders (and `Music`) to the device (by default `/sdcard/NerfArenaBlast`), start the app and point it at the folder (**Choose folder...**; it asks for "All files access" so it can read it). The first **Play** asks before it downloads OldUnreal's 469e patch for Linux (about 71 MB, once), checks it and unpacks the engine into the app's storage (about 20 MB); the download is deleted afterwards and continues where it stopped if it's interrupted. Text fields, such as the player name of a new game, bring up the on-screen keyboard when no keyboard is connected.

### RecompLauncher

The Windows, Linux and macOS downloads carry a `recomplauncher.json`, so [RecompLauncher](https://recomplauncher.com) can set the game up: choose your Nerf Arena Blast folder, turn on the download of OldUnreal's patch and press Set Up. Everything then stays in the launcher's own folder for the game, and the original folder is only read (on Windows its files are hard-linked, or copied when the launcher's library is on another drive). Its backups and cloud saves cover the player profiles, with the career progress, high scores and controls, and the saved games; Windows, Linux and macOS can share them. The Android app lets RecompLauncher, and no other app, copy the same two: install the app, then add it in the launcher with Settings > Catalog and Updates > Bring Your Own Recomps. They stay separate from the ones on a computer.

## Building and docs

* `BUILD.md`: every package from a fresh clone, with one command.
* `MATERIALS.md`: normal maps and reflections from your own textures, and where they go.
* `docs/RENDERERS.md`: the renderers the packages carry.

## Licences

The port's own work is under `LICENSE` (noncommercial, attribution). OldUnreal's patch keeps its own terms; its notices arrive with the download; the Android app shows them (Setup, Licenses) with those of the libraries it carries. The renderer and engine sources we build carry their own licenses, which travel with them. `RecompSaveDoor.java` in the Android app is from RecompLauncher (MIT, the notice is in the file). No game content belongs in this repository, ever: not the original's files, and not anything made from them.
