#!/usr/bin/env python3
"""Make the ini templates of a release package (scripts/package-release.sh).

  release_ini.py <platform> <NAB Nerf.ini (or Default.ini)> <NAB DefUser.ini> <out dir>
  platform: linux-amd64 | linux-arm64 | windows-x86 | macos

Writes <out dir>/RePumpedDefault.ini and RePumpedDefUser.ini. The launcher copies them to Nerf469.ini / User469.ini on the
first start (the player's settings are never overwritten by a newer release).

Release layout (the zip's root is the game folder; the player copies the retail or community pack folders into it):
  <root>/System, Maps, Sounds, Textures, Music   NAB's own files, copied there by the player
  Linux:   <root>/RePumped/System                our rebuilt packages, the 469e packages NAB lacks, the inis
           <root>/RePumped/System64|SystemARM64  the engine (its working folder)
  Windows: <root>/RePumped                       all of that together (see PATHS below for why)
  <root>/RePumped/SystemLocalized/<lang>         469e's text, with NAB's additions merged into the files 469e has
So the package paths list RePumped/System first (our Core/Engine/... win over the retail copies of the same name), then the
player's System, and the localized text is looked up in RePumped/SystemLocalized first, then in the player's System.

The input is NAB's system ini, Nerf.ini as the development runtime (scripts/setup-runtime.sh) and the Android app use it
(Default.ini lacks settings such as the Botmatch screen's TimeLimit); the changes are the ones setup-runtime.sh makes, plus
the paths and the window size.
"""
import os, re, sys

DEVICES = {   # default renderer, the renderers Options > General offers (class names, menu names), viewport manager
    "linux-amd64": ("XOpenGLDrv.XOpenGLRenderDevice",
                    ["OpenGLDrv.OpenGLRenderDevice", "XOpenGLDrv.XOpenGLRenderDevice", "XOpenGLDrvEX.XOpenGLRenderDevice",
                     "VulkanDrv.VulkanRenderDevice", "SoftDrv.SoftwareRenderDevice"],
                    ["OpenGL", "XOpenGL", "XOpenGL (pixel lighting)", "Vulkan", "Software"], "SDLDrv.SDLClient"),     # Software: our port (src/native/SoftDrv)
    "windows-x86": ("XOpenGLDrv.XOpenGLRenderDevice",   # XOpenGL on Windows too (user decision 2026-12-01): the materials need it
                    ["OpenGLDrv.OpenGLRenderDevice", "XOpenGLDrv.XOpenGLRenderDevice", "XOpenGLDrvEX.XOpenGLRenderDevice",
                     "VulkanDrv.VulkanRenderDevice", "SoftDrv.SoftwareRenderDevice"],
                    ["OpenGL", "XOpenGL", "XOpenGL (pixel lighting)", "Vulkan", "Software"], "WinDrv.WindowsClient"),
    # XOpenGLDrvEX: XOpenGL with per-pixel lighting (docs/RENDERERS.md); at its first start it takes XOpenGLDrv's settings
}
# macOS (scripts/package-macos.sh): OldUnreal's 469e app has XOpenGL, OpenGL and FruCoRe (Metal) built in; our
# XOpenGLDrvEX module is the default, as in the Unreal Tournament and Unreal Gold apps for macOS. No software renderer or Vulkan.
DEVICES["macos"] = ("XOpenGLDrvEX.XOpenGLRenderDevice",
                    ["OpenGLDrv.OpenGLRenderDevice", "XOpenGLDrv.XOpenGLRenderDevice", "XOpenGLDrvEX.XOpenGLRenderDevice",
                     "FruCoRe.FruCoReRenderDevice"],
                    ["OpenGL", "XOpenGL", "XOpenGL (pixel lighting)", "Metal"], "SDLDrv.SDLClient")
# ARM64: OpenGLDrv by default. Common ARM64 boards (Raspberry Pi 4/5) offer at most desktop GL 3.1, below what XOpenGL needs;
# XOpenGL stays selectable in Options > General.
DEVICES["linux-arm64"] = ("OpenGLDrv.OpenGLRenderDevice",) + DEVICES["linux-amd64"][1:]

# Linux: the engine runs in RePumped/System64 (SystemARM64), our packages are in RePumped/System.
# Windows: 469e's UnrealTournament.exe refuses to start without ..\Textures\Palettes.utx (relative to its own folder), so the
# engine, our packages and the inis all live in RePumped\ directly, one level below the game root.
PATHS = {"linux": [r"..\System\*.u", r"..\..\System\*.u", r"..\..\Maps\*.nrf", r"..\..\Textures\*.utx", r"..\..\Sounds\*.uax",
                   r"..\..\Music\*.umx"],
         "windows": [r"..\RePumped\*.u", r"..\System\*.u", r"..\Maps\*.nrf", r"..\Textures\*.utx", r"..\Sounds\*.uax",
                     r"..\Music\*.umx"]}
# macOS: the app's System (469e's packages, ours) and the player's files, which the launcher links into the user folder
# (~/Library/Application Support/NAB RePumped: System, Maps, Textures, Sounds, Music); 469e looks for a relative path in both
PATHS["macos"] = [r"..\System\*.u", r"..\Maps\*.nrf", r"..\Textures\*.utx", r"..\Sounds\*.uax", r"..\Music\*.umx"]
LANGPATHS = {"macos": [r"..\SystemLocalized\<lang>\*.<lang>", r"..\System\*.<lang>"],
             "linux": [r"..\SystemLocalized\<lang>\*.<lang>", r"..\..\System\*.<lang>"],
             "windows": [r"..\RePumped\SystemLocalized\<lang>\*.<lang>", r"..\System\*.<lang>"]}
# master servers: NAB's Default.ini names GameSpy's (shut down in 2014); servers announce themselves to, and the Internet
# server browser lists from, the community masters instead (as in the development runtime)
MASTERS = ["master.oldunreal.com", "master.333networks.com"]
SAVECACHE = {"linux": {}, "macos": {}, "windows": {"SavePath": r"..\RePumped\Save", "CachePath": r"..\RePumped\Cache"}}


def read(p):
    return open(p, encoding="latin-1").read().replace("\r\n", "\n").split("\n")


def section_end(lines, name):
    """Index just past the last key line of section [name] (None if absent)."""
    try: i = lines.index(f"[{name}]")
    except ValueError: return None
    j = i + 1
    while j < len(lines) and not lines[j].startswith("["): j += 1
    while j > i + 1 and not lines[j - 1].strip(): j -= 1
    return j


def set_section(lines, name, values):
    """Set keys of [name] (replacing every existing line of each key); the section is appended when missing."""
    if f"[{name}]" not in lines: lines += ["", f"[{name}]"]
    i = lines.index(f"[{name}]"); j = section_end(lines, name)
    body = [l for l in lines[i + 1:j] if not (re.match(r"(\w+)=", l) and re.match(r"(\w+)=", l).group(1) in values)]
    for k, v in values.items():
        body += [f"{k}={x}" for x in v] if isinstance(v, list) else [f"{k}={v}"]
    lines[i + 1:j] = body


def main(a):
    if len(a) != 4 or a[0] not in DEVICES: print(__doc__); return 2
    platform, default_ini, defuser_ini, out = a
    dev, devices, names, viewport = DEVICES[platform]
    lines = read(default_ini)
    sub = {"GameRenderDevice": dev, "WindowedRenderDevice": dev, "RenderDevice": dev, "AudioDevice": "ALAudio.ALAudioSubsystem",
           "ViewportManager": viewport,
           "GameSpeed": "1.000000"}      # NAB ships 0.2; 469e applies TimeDilation literally (see DECISIONS.md)
    for n, l in enumerate(lines):
        m = re.match(r"(\w+)=", l)
        if m and m.group(1) in sub: lines[n] = f"{m.group(1)}={sub[m.group(1)]}"
    os_ = "windows" if platform.startswith("windows") else "macos" if platform == "macos" else "linux"
    set_section(lines, "Core.System", {"Paths": PATHS[os_], "LangPaths": LANGPATHS[os_], **SAVECACHE[os_]})
    lines[:] = [l for l in lines if not l.startswith("ServerActors=IpServer.UdpServerUplink")]
    i = max(n for n, l in enumerate(lines) if l.startswith("ServerActors=")) + 1
    lines[i:i] = [f"ServerActors=IpServer.UdpServerUplink MasterServerAddress={m} MasterServerPort=27900" for m in MASTERS]
    i = lines.index("[UBrowserAll]"); j = section_end(lines, "UBrowserAll")
    lines[i + 1:j] = [l for l in lines[i + 1:j] if not l.startswith("ListFactories")] + [
        f"ListFactories[{k}]=UBrowser.UBrowserGSpyFact,MasterServerAddress={m},MasterServerTCPPort=28900,MasterServerTimeout=20,"
        f"Region=0,GameName=nerfarena,bCompatibleServersOnly=True" for k, m in enumerate(MASTERS)]
    # load NabCompat (script package + native module) at engine start
    i = lines.index("[Engine.GameEngine]") + 1
    if "ServerPackages=NabCompat" not in lines: lines.insert(i, "ServerPackages=NabCompat")
    # the pad is handled by NabGamepad, not the viewport's raw joystick support
    # window: 1024x768 on every desktop platform (the community pack's Nerf.ini has 512x384 at 16-bit colour for WinDrv)
    set_section(lines, viewport, {"WindowedViewportX": 1024, "WindowedViewportY": 768, "FullscreenViewportX": 1024,
                                  "FullscreenViewportY": 768, "UseJoystick": "False",
                                  **({"WindowedColorBits": 32, "FullscreenColorBits": 32} if viewport == "WinDrv.WindowsClient" else {})})
    set_section(lines, "XOpenGLDrv.XOpenGLRenderDevice", {"UseHWLighting": "False", "BumpMaps": "True", "BumpIntensity": "1.5",
                "SpecularIntensity": "1.0", "UseEnhancedLightmaps": "True", "MaxAnisotropy": 8})
    # audio: NAB shipped Galaxy; 469e's ALAudio replaces it and reads its own section, so without this the player gets
    # ALAudio's built-in mix (music 60, sound 100) instead of NAB's. Both scale volumes linearly over 0-255 (ALAudio:
    # AL_GAIN = Volume/255), so NAB's numbers carry over as they are. Galaxy's 22050 Hz / 16 channels are not carried over
    # (ALAudio's 44100 Hz / 64 channels only add headroom); UseSpatial=False has no ALAudio twin (UseHRTF=Autodetect only
    # turns HRTF on for headphones); NAB's CD music (UseCDMusic, TrackSeconds) has no 469 path at all (docs/AUDIO_VIDEO.md).
    galaxy = {}
    if "[Galaxy.GalaxyAudioSubsystem]" in lines:
        i = lines.index("[Galaxy.GalaxyAudioSubsystem]")
        for l in lines[i + 1:section_end(lines, "Galaxy.GalaxyAudioSubsystem")]:
            if m := re.match(r"(\w+)=(.*)", l): galaxy[m.group(1)] = m.group(2)
    set_section(lines, "ALAudio.ALAudioSubsystem",
                {k: galaxy[k] for k in ("MusicVolume", "SoundVolume", "UseReverb", "UseDigitalMusic") if k in galaxy})
    set_section(lines, "FirstRun", {"FirstRun": 469})     # no first-run video wizard: the renderer is chosen above
    # the renderers the menu offers; choosing one saves it, sets Relaunch=True and quits: the launcher starts the game again
    set_section(lines, "NabRePumped.Video", {"Platform": "Desktop", "Devices": ",".join(devices), "DeviceNames": ",".join(names),
                                             "Relaunch": "False"})
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, "RePumpedDefault.ini"), "w", encoding="latin-1", newline="").write("\r\n".join(lines).rstrip("\r\n") + "\r\n")
    open(os.path.join(out, "RePumpedDefUser.ini"), "wb").write(open(defuser_ini, "rb").read())
    print(f"ini templates for {platform}: renderer {dev}, viewport {viewport}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
