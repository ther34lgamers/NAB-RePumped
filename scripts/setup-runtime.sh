#!/usr/bin/env bash
# Assemble build/run469e: the OldUnreal 469e engine running NAB's content with our rebuilt script packages.
#   scripts/setup-runtime.sh                      (needs scripts/build-scripts.sh output in build/out-merged and NAB at $NAB_GAME_DIR)
#   NAB_RENDERER=xopengl scripts/setup-runtime.sh   XOpenGLDrv (patched driver: bump relief, enhanced lightmaps, 8x aniso; HW lighting stays OFF: it over-exposes NAB maps)
#   PLATFORM=linux-arm64 scripts/setup-runtime.sh   -> build/run469e-arm64 (PLATFORM: linux-amd64 (default) | linux-arm64 | windows-x86)
# Game data is linked/copied from the player's install; nothing here is tracked by git.
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
game="${NAB_GAME_DIR:-$HOME/Games/Nerf Arena Blast}"
platform="${PLATFORM:-linux-amd64}"
case "$platform" in
  linux-amd64) sysdir=System64;    ucc=ucc-bin-amd64; suffix="" ;;
  linux-arm64) sysdir=SystemARM64; ucc=ucc-bin-arm64; suffix="-arm64" ;;
  windows-x86) sysdir=System;      ucc=UCC.exe;        suffix="-win32" ;;
  *) echo "unknown PLATFORM $platform" >&2; exit 2 ;;
esac
patchdir="${platform/-x86/}"; patch="$repo/third_party/oldunreal-469e/patch-$patchdir"
nativeext=so; [[ "$platform" == windows-* ]] && nativeext=dll
native="$repo/build/native/$platform/NabCompat.$nativeext"; [[ "$platform" == linux-amd64 && ! -f "$native" ]] && native="$repo/build/native/NabCompat.so"
run="${RUN_DIR:-$repo/build/run469e$suffix}"
built="${BUILT_DIR:-$repo/build/out-merged}"
keep=""; if [[ -f "$run/System/User469.ini" ]]; then keep="$(mktemp)"; cp "$run/System/User469.ini" "$keep"; fi
rm -rf "$run"; mkdir -p "$run/home"
for d in System "$sysdir" SystemLocalized; do [[ -d "$patch/$d" && ! -d "$run/$d" ]] && cp -r "$patch/$d" "$run/"; done
chmod +x "$run/$sysdir/$ucc" "$run/$sysdir/"ut-bin* 2>/dev/null || true
# NAB's packages (copies: the engine may write next to them), then our rebuilt engine-side packages on top
for f in "$game"/System/*.u; do n="$(basename "$f" .u)"; [[ $n == Editor ]] && continue; cp -f "$f" "$run/System/$n.u"; done
for n in Core Engine Fire IpDrv UWindow UBrowser NerfMenu NabCompat; do [[ -f "$built/$n.u" ]] && cp -f "$built/$n.u" "$run/System/$n.u"; done
# materials layer: generated normal-map packages and the diffuse->normal-map table read by the NabCompat native (tools/gen_materials.py)
for f in "$built"/NabNrm*.u; do [[ -f "$f" ]] && cp -f "$f" "$run/System/"; done
[[ -f "$repo/build/materials/System/NabMaterials.txt" ]] && cp -f "$repo/build/materials/System/NabMaterials.txt" "$run/System/NabMaterials.txt"
# 32-bit engines (Windows x86) have a different native layout: Engine.u needs the 3 padding vars (see Pawn.uc, "//32:" lines).
# Build it with: NAB_BITS=32 WORK_DIR=build/ucc469e-32 scripts/build-scripts.sh   then copy Engine.u to build/out-merged-32/
if [[ "$platform" == windows-* ]]; then
  if [[ -f "$repo/build/out-merged-32/Engine.u" ]]; then cp -f "$repo/build/out-merged-32/Engine.u" "$run/System/Engine.u"
  else echo "WARNING: build/out-merged-32/Engine.u missing: the 64-bit Engine.u has the wrong native layout for a 32-bit engine" >&2; fi
fi
cp -f "$game"/System/*.int "$run/System/" 2>/dev/null || true
# NAB's game types and mutators read their own ini files (CTF.ini, KingOfTheHill.ini, arena mutators: config(<Name>)
# classes) from the engine's folder, not from System: copy them there (the release launchers do the same when missing)
for f in "$game"/System/*.ini; do
  n="${f##*/}"
  case "${n,,}" in nerf.ini|user.ini|default.ini|defuser.ini|detected.ini|running.ini|launch.ini|manifest.ini|vnerf.ini|opengldrv.ini) continue ;; esac
  cp -f "$f" "$run/$sysdir/$n"
done
# 469e reads localized text from SystemLocalized/<lang>/, not System/: install NAB's .int files there (see tools/merge_int.py)
python3 -I "$repo/tools/merge_int.py" "$game/System" "$run/SystemLocalized/int"
for d in Maps Sounds Textures Music; do [[ -d "$game/$d" ]] && ln -sfn "$game/$d" "$run/$d"; done
# ini: NAB's own settings, with the 1999 renderer/audio devices swapped for what 469e provides
python3 - "$game/System/Nerf.ini" "$run/System/Nerf469.ini" "$([[ -f "$native" ]] && echo native || echo none)" "$platform" <<'PY'
import sys, re
src, dst = sys.argv[1:3]; platform = sys.argv[4]
t = open(src, encoding="latin-1").read().replace("\r\n", "\n")
import os
dev = "XOpenGLDrv.XOpenGLRenderDevice" if os.environ.get("NAB_RENDERER", "").lower() == "xopengl" else "OpenGLDrv.OpenGLRenderDevice"
sub = {"GameRenderDevice": dev, "WindowedRenderDevice": dev, "RenderDevice": dev, "AudioDevice": "ALAudio.ALAudioSubsystem"}
if platform.startswith("linux"):      # run with -NoForceSDLDrv (keeps SoftDrv), which also stops the engine's WinDrv -> SDLDrv swap
    sub["ViewportManager"] = "SDLDrv.SDLClient"
out = []
for l in t.split("\n"):
    m = re.match(r"(\w+)=", l)
    if m and m.group(1) == "GameSpeed":      # NAB ships 0.2; 469e applies TimeDilation literally (see DECISIONS.md)
        l = "GameSpeed=1.000000"
    out.append(f"{m.group(1)}={sub[m.group(1)]}" if m and m.group(1) in sub else l)
# load NabCompat (script package + native module with natives 737-740) at server start
i = out.index("[Engine.GameEngine]") + 1
if len(sys.argv) > 3 and sys.argv[3] == "native":      # only when this platform has the native module built
    out.insert(i, "ServerPackages=NabCompat")
if not any(l.startswith("[SDLDrv.SDLClient]") for l in out):      # the engine creates it with 1024x768 otherwise
    out += ["", "[SDLDrv.SDLClient]", "WindowedViewportX=1024", "WindowedViewportY=768", "FullscreenViewportX=1024", "FullscreenViewportY=768", "UseJoystick=False"]
if dev.startswith("XOpenGL"):
    out += ["", "[XOpenGLDrv.XOpenGLRenderDevice]", "UseHWLighting=False", "BumpMaps=True", "BumpIntensity=1.5", "SpecularIntensity=1.0", "UseEnhancedLightmaps=True", "MaxAnisotropy=8"]
# the renderers the menu offers (Options > General > Renderer); choosing one restarts the game through scripts/run-desktop.sh
out += ["", "[NabRePumped.Video]", "Platform=Desktop",
        "Devices=OpenGLDrv.OpenGLRenderDevice,XOpenGLDrv.XOpenGLRenderDevice,VulkanDrv.VulkanRenderDevice,SoftDrv.SoftwareRenderDevice",
        "DeviceNames=OpenGL,XOpenGL,Vulkan,Software", "Relaunch=False"]
open(dst, "w", encoding="latin-1", newline="").write("\n".join(out))
PY
# user ini from NAB's own defaults (UT's would select Botpack player classes)
if [[ -f "$game/System/DefUser.ini" ]]; then
  cp "$game/System/DefUser.ini" "$run/System/UserDefault.ini"                     # template for fresh profiles (tests)
  [[ -f "$run/System/User469.ini" ]] || cp "$game/System/DefUser.ini" "$run/System/User469.ini"   # the real user ini is never overwritten
fi
[[ -n "$keep" ]] && { cp "$keep" "$run/System/User469.ini"; rm -f "$keep"; }   # restore the player's gamepad/controls settings
echo "runtime ready: $run"
# native module (natives NAB's Core.dll had): build it first with scripts/build-native.sh
# NAB RePumped's patched XOpenGLDrv (BumpIntensity): scripts/build-xopengl.sh; replaces the shipped driver when built
drv=XOpenGLDrv.so; [[ "$platform" == windows-* ]] && drv=XOpenGLDrv.dll
[[ -f "$repo/build/native/$platform/$drv" ]] && cp -f "$repo/build/native/$platform/$drv" "$run/$sysdir/$drv"
# the ported software renderer (scripts/build-softdrv.sh with PKG=SoftDrv); Windows keeps 469e's own SoftDrv.dll
[[ "$platform" == linux-* && -f "$repo/build/native/$platform/SoftDrv.so" ]] && cp -f "$repo/build/native/$platform/SoftDrv.so" "$run/$sysdir/SoftDrv.so"
if [[ -f "$native" ]]; then cp -f "$native" "$run/$sysdir/NabCompat.$nativeext"; else echo "note: no native module for $platform (build/native/$platform/NabCompat.$nativeext): NAB config natives unavailable"; fi
# NAB adds script variables to native classes; the stock engine aborts on its C++/script size check (see DECISIONS.md)
engine="$run/$sysdir/Engine.so"; [[ "$platform" == windows-* ]] && engine="$run/$sysdir/Engine.dll"
python3 -I "$repo/tools/patch_engine.py" "$engine"
