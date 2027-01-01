# NAB RePumped v0.1.15

Nerf Arena Blast (1999) on OldUnreal's Unreal Tournament 469e engine, for Windows, Linux, macOS and Android. `WHATS_NEW.md` in the desktop packages lists everything that differs from the original.

## Downloads

| System | File |
|---|---|
| Windows 10 or 11 (64-bit) | `NerfArenaBlast-RePumped-20261231-v0.1.15-windows-x64.zip` |
| Linux x86-64 | `NerfArenaBlast-RePumped-20261231-v0.1.15-linux-amd64.zip` or `.AppImage` |
| Linux ARM64 | `NerfArenaBlast-RePumped-20261231-v0.1.15-linux-arm64.zip` or `.AppImage` |
| macOS 11 or newer (Apple silicon and Intel) | `NerfArenaBlast-RePumped-v0.1.15-macos.dmg` |
| Android 10 or newer (64-bit ARM, Intel and AMD Chromebooks) | `NAB-RePumped-v0.1.15-android-arm64-x86_64.apk` |

## New in this release

- **The Android app no longer holds OldUnreal's engine.** Like the desktop packages, it downloads OldUnreal's 469e patch from OldUnreal at the first Play (about 71 MB, once; it asks first), checks it against a pinned SHA-256 and unpacks the engine into the app's storage (about 20 MB). An interrupted download continues where it stopped. The APK shrank from 31 MB to 20 MB. It installs over the app of v0.1.14; your settings, player profiles and game folder stay, and the first Play then downloads the patch.
- **On-screen keyboard on Android:** a text field, such as the player name of a new game, brings up the device's keyboard when no keyboard is connected, and the picture moves up where the keyboard would cover the field.
- **Android TV:** the setup screen shows which button has the focus and opens on Play, and the download question opens on its Accept button.
- **The Windows zip is now `windows-x64`:** virus scanners took the 32-bit launcher for malware (a false alarm). The launcher and the Python it brings are now 64-bit, and the launcher and our libraries carry version information, an icon and a manifest that asks for no administrator rights. The engine is still OldUnreal's 32-bit one. The `windows-x86` zip is gone.
- From v0.1.14, unchanged: **RecompLauncher support** on Windows, Linux and macOS (Easy Setup, renderer and window settings, backups and cloud saves; see Installation).
- **Cloud saves** cover the player profiles (career progress, high scores and controls) and the saved games. Windows, Linux and macOS keep them in the same places, so they can share them. The Android app lets RecompLauncher copy its saves too; they stay separate from the ones on a computer.

## Requirements

- Your own **Nerf Arena Blast** (a retail CD install or the community pack): its System, Maps, Sounds, Textures and Help folders, and Music if you have one. No download contains game files. The first start (on Android: the first Play) downloads OldUnreal's 469e patch from OldUnreal (an internet connection, once); no download contains any of it.
- **Windows:** 64-bit Windows 10 or 11 (the launcher is a 64-bit program; the engine it starts is OldUnreal's 32-bit one, since 469e has no 64-bit Windows engine); the game folder must be writable (not under `Program Files`).
- **Linux x86-64:** glibc 2.14 or newer, SDL2 and OpenAL (Debian/Ubuntu: `sudo apt install libsdl2-2.0-0 libopenal1`), and for the first start curl or wget, tar and bzip2.
- **Linux ARM64** (for example Raspberry Pi 4/5 or ARM laptops): glibc 2.17 or newer, SDL2 and OpenAL, and the same tools for the first start.
- **macOS:** macOS 11 or newer on Apple silicon or Intel, an internet connection for the first start, and your Nerf Arena Blast folder (System, Maps, Textures, Sounds, and Music if it has one; the installed game or a community pack, copied from a PC).

## Installation

### With RecompLauncher (Windows, Linux, macOS)

1. Add NAB RePumped to [RecompLauncher](https://recomplauncher.com), from this page or from the file for your system.
2. In Easy Setup, choose your Nerf Arena Blast folder, turn on "Download OldUnreal's 469e patch" and press Set Up.
3. Press Play. Everything stays in the launcher's folder for the game; your Nerf Arena Blast folder is only read and has to stay where it is.

Or install it by hand, as below.

### Windows

1. Download the Windows zip of this release.
2. Extract the zip anywhere writable and start `Nerf Arena Blast.exe`.
3. Follow the steps in the window; it needs an internet connection once. Later starts go straight into the game. The zip's `README.txt` has the details.

### Linux

1. Download the zip or the AppImage for your CPU.
2. Extract the zip (or make the AppImage executable) and start it.
3. Follow the steps in the window (or the terminal); it needs an internet connection once. The AppImage without FUSE: `--appimage-extract-and-run`. The zip's `README.txt` has the details.

### macOS

1. Download the disk image (`-macos.dmg`), open it and drag "Nerf Arena Blast" to Applications (or anywhere).
2. The first time, macOS says it cannot check the app for malicious software (it is not signed by a registered Apple developer): open System Settings > Privacy & Security, scroll to the message about "Nerf Arena Blast" and click "Open Anyway".
3. At the first start the app sets the game's engine up, once, in a window that shows each step: it needs an internet connection.
4. Then it asks for your Nerf Arena Blast folder (System, Maps, Textures, Sounds, and Music if it has one; the installed game or a community pack, copied from a PC), unless that folder is beside the app, named "Nerf Arena Blast". The folder is only read. For the Nerf-Materials pack's relief and reflections, copy that pack's System files into `~/Library/Application Support/NAB RePumped/System`.

The disk image's `README.txt` has the details; `open -a "Nerf Arena Blast" --args --choose-game-dir` asks for the game folder again.

### Android

1. Install `NAB-RePumped-v0.1.15-android-arm64-x86_64.apk`.
2. Copy your game's System, Maps, Sounds, Textures (and Music) folders to the device, for example to /sdcard/NerfArenaBlast.
3. Open NAB RePumped: tap Grant "All files access", enter the folder if it is not /sdcard/NerfArenaBlast, tap Save location and check data (it should say READY), then Play.
4. The first Play asks before it downloads OldUnreal's 469e patch (about 71 MB, once, from OldUnreal's GitHub page): tap Accept and download. It is checked and unpacked (about 20 MB), and the game starts. If the download is interrupted, Play continues it.
5. On an Intel or AMD Chromebook (also ARM ones): turn on Android apps, copy the folder into Play files in the Files app (Android sees it as /sdcard), turn on Settings > About ChromeOS > Developers > Linux development environment > Develop Android apps > Enable ADB debugging, and install the APK from the Linux terminal with adb install <apk>.

In [RecompLauncher](https://recomplauncher.com) for Android, add the installed app with Settings > Catalog and Updates > Bring Your Own Recomps; the launcher then keeps copies of your player profiles.

Later starts go straight into the game; the setup screen comes back after a crash, and with a long press on the app icon > Setup. The renderer and the resolution are in Options > General.


## Known issues

- **RecompLauncher support is new:** its setup step was run on Linux x86-64, on a Mac and under Wine, but not yet from RecompLauncher itself. On Android, RecompLauncher's local copies of the player profiles were made and restored on one device (a Retroid Pocket Nova). Cloud saves have not been tried on any system. Reports are welcome.
- **The Mac app was tested on one Mac,** an M1 with macOS 27, natively (arm64), not on an Intel Mac or under Rosetta, nor on macOS 11 to 26. Its Cancel button was not tried on a Mac. Reports are welcome.
- The Mac app is signed ad hoc, not notarized: macOS asks once (step 2 above).
- **A virus scanner may still flag the Windows zip:** the launcher is not signed and downloads OldUnreal's patch, which some scanners distrust. Everything in it can be built from this repository.
- **The first start has not been run on a real Windows PC or on Linux ARM64 hardware:** Windows was run under Wine (this release's 64-bit launcher too: the setup the way RecompLauncher runs it, and a start of the game), and the Linux ARM64 packages are built the same way as the x86-64 ones but were not started. The zenity and kdialog progress dialogs were not looked at (the terminal output was). Reports are welcome.
- **The download from OldUnreal:** if their release page moves or changes a file, the first start stops at the checksum and says so; the package then needs an update.
- **Intel and AMD Chromebooks have not been tried:** the x86-64 build was checked on Android's x86-64 emulator and on a PC, not on a real Chromebook. Reports are welcome.
- A preview release: earlier builds were tested on Linux, under Wine and on Android devices (a Lenovo tablet, a Retroid Pocket, a Xiaomi tablet and an NVIDIA SHIELD TV). The APK of v0.1.14 was run on a Retroid Pocket Nova (Android 13): setup, the menu, the built-in controls, and the start of a match with each of GPU, GPU (pixel lighting) and Software. Windows has not been tested on real hardware, nor its gamepad backend.
- Pixel lighting was looked at in a few arenas on two Android devices, not in long matches; on the desktop it has not been checked in the game, and its Linux ARM64 and Windows libraries have not been run on real hardware.
- XOpenGL on Linux ARM64 is untested on real hardware, so OpenGL is the default there.
- Rumble on the 8BitDo Ultimate 2 over Bluetooth does not work yet.
- **The Android app of this release** was tested as a development build of the same code, installed beside the devices' own app, on a Lenovo tablet (Android 13) and an NVIDIA SHIELD TV (Android 11, with remote keys): a fresh install, the question, the download, a download that was cut off and continued, the game on the GPU renderer, a plain restart, and the on-screen keyboard at the player name. On the tablet also the software renderer, a dedicated server starting, and a start from the storage layout an older app leaves behind. Not tested: the signed APK itself on a device and its install over the app of v0.1.14 (the test devices' apps are signed with another key), Intel and AMD devices, and the on-screen keyboard staying away with a physical keyboard connected (none was at hand).
- Android is experimental: a real mouse's relative motion is untested.
- No video playback: the retail game's Bink clips (intro, credits, championship win) are not shown.
- CD music plays the map's own track in a loop; the retail game moved on through the CD's tracks.
- 4 of the community pack's 706 maps do not load: they need packages the pack never had.
- `WHATS_NEW.md` in every package has the full list.
