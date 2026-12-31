#!/usr/bin/env bash
# The NAB RePumped package for macOS: Nerf Arena Blast on OldUnreal's 469e app (universal: Apple silicon and Intel) with the
# rebuilt packages, NabCompat (gamepad, materials, UI scaling, mesh lighting), XOpenGLDrvEX (XOpenGL with per-pixel lighting,
# the default renderer) and a launcher, without NAB's own files (the player supplies their Nerf Arena Blast). Starts on Linux
# (it needs NAB's files for the settings templates and the text, as scripts/package-release.sh), then runs on the Mac
# over SSH (scripts/macos/remote.sh, MAC_HOST) and the package comes back (docs/MACOS.md).
#
#   scripts/package-macos.sh <tag> [--no-build]
#   -> build/macos/nab/release/<tag>/NerfArenaBlast-RePumped-<tag>-macos.dmg and its .sha256
#
# The disk image holds README.txt, LICENSE.txt, WHATS_NEW.md, recomplauncher.json (RecompLauncher installs from the image; this copy has the Mac's renderers), a link to Applications and "Nerf Arena Blast.app": 469e's app from
# OldUnreal's disk image (third_party/oldunreal-469e/dl, scripts/fetch-deps.sh --macos; SHA-256 of the image and of its
# executable checked) with:
#   Contents/MacOS/UnrealTournament   loads native modules (<Package>.dylib), keeps the player's files in ~/Library/Application
#                                     Support/NAB RePumped (tools/macos/mac_engine_patch.py), and tolerates NAB's extra script
#                                     variables on native classes (tools/patch_engine.py, worked out on Linux from the same
#                                     image's executable: the bytes are checked on the Mac before they are changed)
#   Contents/MacOS/UCC                the same folder name
#   Contents/MacOS/Launcher           the app's executable (tools/macos/launcher.c): runs Contents/Resources/launch.sh
#   Contents/MacOS/System/Core.u, Engine.u, Fire.u, IpDrv.u, UWindow.u, UBrowser.u (replaced), NerfMenu.u, NabCompat.u (added):
#                                     the packages we rebuild (build/release/pkg64, as the Linux packages)
#   Contents/MacOS/System/IpServer.u  removed, and every other package of 469e's that NAB has too except Editor.u: NAB's own
#                                     version is used, as in the Linux and Windows packages
#   Contents/MacOS/System/NabCompat.dylib (scripts/build-native.sh), XOpenGLDrvEX.dylib, .int, _Settings.int
#   Contents/MacOS/System/RePumpedDefault.ini, RePumpedDefUser.ini   the settings templates (tools/release_ini.py macos)
#   Contents/MacOS/SystemLocalized/int/*.int   469e's text with NAB's additions merged in (tools/merge_int.py --existing-only) and
#                                              the game's name in UnrealTournament.int (the window title)
#   Contents/Resources/launch.sh      desktop/macos/launch.sh: finds the player's NAB, links its files, makes the
#                                     settings, starts the engine (again after a renderer change)
#   Contents/Resources/NABRelease.txt tag and commit
#   Contents/Info.plist               CFBundleExecutable Launcher, identifier org.nabrepumped (the Android app's), version <tag>
# signed ad hoc (codesign -s -): players open it once with System Settings > Privacy & Security > Open Anyway (README.txt).
# No software renderer of ours (469e's app has FruCoRe on Metal, XOpenGL and OpenGL built in) and no Vulkan.
#
# On Linux it writes build/macos/nab/prep (the templates, the merged text, NAB's package names, the engine patch: made from
# NAB's files, never committed) and builds the script packages unless --no-build (then build/release/pkg64 is taken as it
# is, and the Mac takes build/macos/nab/NabCompat.dylib and build/macos/xopenglex/469/XOpenGLDrvEX.dylib as they are).
# Needs NAB's files at NAB_GAME_DIR (default ~/Games/Nerf Arena Blast), 7z, capstone (tools/patch_engine.py).
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"
tag=""; build=1
for a in "$@"; do
  case "$a" in
    --no-build) build=0 ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option $a" >&2; exit 2 ;;
    *) [[ -z "$tag" ]] || { echo "one tag only" >&2; exit 2; }; tag="$a" ;;
  esac
done
[[ -n "$tag" ]] || { echo "usage: $0 <tag> [--no-build]" >&2; exit 2; }
dmg=third_party/oldunreal-469e/dl/OldUnreal-UTPatch469e-macOS.dmg
DMG_SHA=b6b3a1f462e4b702df0eecf90d663ef1f847cc36aadca1ec6dd35278d091fa0d
EXE_SHA=49cdda6f3f25955906ff6b9a542d3b65afd8fd8d26a6273c0c47702b4f98b9ae
FOLDER="NAB RePumped"
ours=(Core Engine Fire IpDrv UWindow UBrowser NerfMenu NabCompat)        # the packages we rebuild (as package-release.sh)
prep=build/macos/nab/prep
ICON=packaging/appimage/nab.png   # the game's icon (the Android app's launcher icon, as the AppImage's)
inputs=(build/xopenglex/469/linux-amd64/XOpenGLDrvEX.int build/xopenglex/469/linux-amd64/XOpenGLDrvEX_Settings.int "$dmg")

if [[ $(uname) != Darwin ]]; then
  cd "$repo"
  game="${NAB_GAME_DIR:-$HOME/Games/Nerf Arena Blast}"
  [[ -f "$game/System/NerfI.u" && -f "$game/System/DefUser.ini" ]] || { echo "NAB's files not found at $game (set NAB_GAME_DIR)" >&2; exit 2; }
  for f in "${inputs[@]}"; do
    [[ -f "$f" ]] || { echo "no $f (scripts/build-xopenglex.sh 469 linux-amd64, scripts/fetch-deps.sh --macos)" >&2; exit 2; }
  done
  echo "$DMG_SHA  $dmg" | sha256sum -c --quiet - || { echo "$dmg: SHA-256 differs" >&2; exit 2; }
  rel=build/release
  if [[ $build == 1 ]]; then
    echo "== script packages (64-bit layout)"
    WORK_DIR="$repo/$rel/ucc469e" "$GAME_FOLDER/scripts/build-scripts.sh" "$GAME_FOLDER/src/scripts/nab-on-469e" Core Engine Fire IpDrv UWindow UBrowser NerfI NerfWeapon NabCompat NerfMenu
    mkdir -p "$rel/pkg64"; for n in "${ours[@]}"; do cp -f "$rel/ucc469e/home/.utpg/System/$n.u" "$rel/pkg64/"; done
  fi
  rm -rf "$prep"; mkdir -p "$prep/pkg" "$prep/SystemLocalized"
  for n in "${ours[@]}"; do
    [[ -f "$rel/pkg64/$n.u" ]] || { echo "no $rel/pkg64/$n.u (run without --no-build)" >&2; exit 2; }
    cp "$rel/pkg64/$n.u" "$prep/pkg/"
  done
  # settings templates, text (469e's Linux text, which the Mac checks is its own, NAB's additions merged in)
  sysini="$game/System/Nerf.ini"; [[ -f "$sysini" ]] || sysini="$game/System/Default.ini"
  python3 -I "$GAME_FOLDER/tools/release_ini.py" macos "$sysini" "$game/System/DefUser.ini" "$prep" >/dev/null
  cp -r third_party/oldunreal-469e/patch-linux-amd64/SystemLocalized/int "$prep/SystemLocalized/int-469e"
  cp -r "$prep/SystemLocalized/int-469e" "$prep/SystemLocalized/int"
  python3 -I tools/merge_int.py --existing-only "$game/System" "$prep/SystemLocalized/int" >/dev/null
  # the window title: the Mac engine reads it from UnrealTournament.int (Product), as on Linux (tools/ou_patch.py)
  python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); import ou_patch; ou_patch.set_title(sys.argv[2])' tools "$prep/SystemLocalized/int"
  # NAB's package names (lower case): 469e's packages of these names leave the app
  for f in "$game"/System/*.u; do basename "$f" .u; done | tr '[:upper:]' '[:lower:]' | sort > "$prep/nab-packages.txt"
  # the class size check: patched in a copy of the image's executable, the changed bytes written down
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  7z e -y -o"$tmp" "$dmg" "OldUnreal-UTPatch-469e/UnrealTournament.app/Contents/MacOS/UnrealTournament" >/dev/null
  echo "$EXE_SHA  $tmp/UnrealTournament" | sha256sum -c --quiet -
  cp "$tmp/UnrealTournament" "$tmp/patched"; python3 -I tools/patch_engine.py "$tmp/patched" | tail -1
  python3 -I - "$tmp/UnrealTournament" "$tmp/patched" "$prep/engine-patch.txt" <<'PY'
import sys
a = open(sys.argv[1], "rb").read(); b = open(sys.argv[2], "rb").read(); assert len(a) == len(b)
runs = []; i = 0
while i < len(a):
    if a[i] != b[i]:
        j = i
        while j < len(a) and (a[j] != b[j] or (j + 1 < len(a) and a[j + 1] != b[j + 1])): j += 1
        runs.append((i, a[i:j].hex(), b[i:j].hex())); i = j
    else: i += 1
assert 1 <= len(runs) <= 8, runs
open(sys.argv[3], "w").write("".join(f"{o} {x} {y}\n" for o, x, y in runs))
print(f"engine patch: {len(runs)} changes, {sum(len(x) // 2 for _, x, _ in runs)} bytes")
PY
  commit="$(git rev-parse --short HEAD)"; [[ -z "$(git status --porcelain)" ]] || commit+="+changes"
  exec env MAC_SYNC="${inputs[*]} $prep WHATS_NEW.md LICENSE recomplauncher.json" MAC_ENV="UEM_COMMIT=$commit" \
    "$repo/scripts/macos/remote.sh" scripts/package-macos.sh "$@"
fi

cd "$repo"; source scripts/macos/package.sh
for f in "${inputs[@]}" "$prep/engine-patch.txt" "$prep/RePumpedDefault.ini" "$prep/nab-packages.txt"; do [[ -f "$f" ]] || { echo "no $f" >&2; exit 2; }; done
if [[ $build == 1 ]]; then
  PLATFORM=macos scripts/build-native.sh | grep -E '^built|rror'
  EX=1 PLATFORM=macos scripts/build-xopengl.sh | grep -E '^built|rror'
fi
nab=build/macos/nab/NabCompat.dylib; xgl=build/macos/xopenglex/469/XOpenGLDrvEX.dylib
for f in "$nab" "$xgl"; do
  [[ -f "$f" ]] || { echo "no $f" >&2; exit 2; }
  [[ "$(lipo -archs "$f")" == "x86_64 arm64" ]] || { echo "$f: $(lipo -archs "$f"), not x86_64 + arm64" >&2; exit 2; }
done
commit="${UEM_COMMIT:-unknown}"

out="build/macos/nab/release/$tag"; stage="build/macos/nab/stage-$tag"; top="$stage/NerfArenaBlast-RePumped"
rm -rf "$stage"; mkdir -p "$out" "$top"
app="$top/Nerf Arena Blast.app"; C="$app/Contents"; S="$C/MacOS/System"; L="$C/MacOS/SystemLocalized/int"
mac_app_from_dmg "$dmg" "$DMG_SHA" UnrealTournament.app Contents/MacOS/UnrealTournament "$EXE_SHA" "$app"
mac_snapshot "$app" "$stage/stock"

# the engine: the class size check (the bytes worked out on Linux, checked here), modules and the settings folder; UCC: the folder
python3 -I - "$C/MacOS/UnrealTournament" "$prep/engine-patch.txt" <<'PY'
import sys
p = sys.argv[1]; d = bytearray(open(p, "rb").read())
for l in open(sys.argv[2]):
    o, x, y = l.split(); o = int(o); x = bytes.fromhex(x); y = bytes.fromhex(y)
    if d[o:o + len(x)] != x: sys.exit(f"engine patch: unexpected bytes at {o:#x}")
    d[o:o + len(y)] = y
open(p, "wb").write(d)
PY
python3 tools/macos/mac_engine_patch.py --user-folder "$FOLDER" "$C/MacOS/UnrealTournament"
python3 tools/macos/mac_engine_patch.py --folder-only --user-folder "$FOLDER" "$C/MacOS/UCC"
python3 tools/macos/mac_engine_patch.py --check "$C/MacOS/UnrealTournament" >/dev/null

# packages: ours in, 469e's that NAB has too out (Editor.u stays: 469e's)
added=(); changed=(); removed=()
for n in "${ours[@]}"; do
  if [[ -f "$S/$n.u" ]]; then changed+=("./Contents/MacOS/System/$n.u"); else added+=("./Contents/MacOS/System/$n.u"); fi
  install -m 644 "$prep/pkg/$n.u" "$S/"
done
for f in "$S"/*.u; do
  n="$(basename "$f" .u)"; l="$(printf '%s' "$n" | tr '[:upper:]' '[:lower:]')"
  [[ $l == editor ]] && continue
  for o in "${ours[@]}"; do [[ "$(printf '%s' "$o" | tr '[:upper:]' '[:lower:]')" == "$l" ]] && continue 2; done
  grep -qx "$l" "$prep/nab-packages.txt" && { rm -f "$f"; removed+=("./Contents/MacOS/System/$n.u"); }
done
install -m 755 "$nab" "$xgl" "$S/"
install -m 644 build/xopenglex/469/linux-amd64/XOpenGLDrvEX.int build/xopenglex/469/linux-amd64/XOpenGLDrvEX_Settings.int \
  "$prep/RePumpedDefault.ini" "$prep/RePumpedDefUser.ini" "$S/"
added+=(./Contents/MacOS/System/NabCompat.dylib ./Contents/MacOS/System/XOpenGLDrvEX.dylib ./Contents/MacOS/System/XOpenGLDrvEX.int
        ./Contents/MacOS/System/XOpenGLDrvEX_Settings.int ./Contents/MacOS/System/RePumpedDefault.ini ./Contents/MacOS/System/RePumpedDefUser.ini)
# text: the merged files, where the app's file is the 469e text they were merged into
for f in "$prep/SystemLocalized/int"/*; do
  b="$(basename "$f")"; cmp -s "$f" "$prep/SystemLocalized/int-469e/$b" && continue
  [[ -f "$L/$b" ]] || { echo "the app has no SystemLocalized/int/$b" >&2; exit 2; }
  cmp -s "$L/$b" "$prep/SystemLocalized/int-469e/$b" || { echo "SystemLocalized/int/$b: the app's differs from 469e's Linux text" >&2; exit 2; }
  install -m 644 "$f" "$L/$b"; changed+=("./Contents/MacOS/SystemLocalized/int/$b")
done

mac_launcher "$app"
install -m 755 desktop/macos/launch.sh "$C/Resources/launch.sh"
printf 'NAB RePumped for macOS %s (commit %s): OldUnreal 469e with the rebuilt packages, NabCompat, XOpenGLDrvEX\n' "$tag" "$commit" > "$C/Resources/NABRelease.txt"
mac_plist "$app" org.nabrepumped "Nerf Arena Blast" "$tag"
mac_icon "$app" "$ICON"
added+=(./Contents/MacOS/Launcher ./Contents/Resources/NABRelease.txt ./Contents/Resources/launch.sh ./Contents/Resources/AppIcon.icns)
changed+=(./Contents/Info.plist ./Contents/MacOS/UCC ./Contents/MacOS/UnrealTournament)

mac_check_changes "$app" "$stage/stock" "${added[*]}" "${changed[*]}" "${removed[*]}"
echo "app: ${#added[@]} files added, ${#changed[@]} changed, ${#removed[@]} removed ($(printf '%s ' "${removed[@]##*/}"))"
codesign --force -s - --identifier org.nabrepumped.ucc "$C/MacOS/UCC"
codesign --force -s - --identifier org.nabrepumped.engine "$C/MacOS/UnrealTournament"
sign=(); for f in "${added[@]}" "${changed[@]}"; do
  case "$f" in ./Contents/MacOS/Launcher|./Contents/MacOS/UCC|./Contents/MacOS/UnrealTournament|./Contents/Info.plist|./Contents/Resources/*) ;;
               *) sign+=("$app/${f#./}") ;; esac
done
mac_sign "$app" "${sign[@]}"

cp WHATS_NEW.md "$top/WHATS_NEW.md"; cp LICENSE "$top/LICENSE.txt"
cp third_party/oldunreal-469e/sdk/LICENSE.md "$top/OldUnreal-LICENSE.md"       # (XOpenGLDrvEX is built from the source of its SDK)
python3 -I - recomplauncher.json "$top/recomplauncher.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
r = next(s for s in d["settings"] if s["id"] == "renderer")
keep = [c for c in r["choices"] if not any(v.startswith(("SoftDrv.", "VulkanDrv.")) for v in c["set"].values())]      # not in the app
metal = {k: "FruCoRe.FruCoReRenderDevice" for k in keep[0]["set"]}
assert len(keep) == 3
r["choices"] = keep + [{"label": "Metal", "set": metal}]
r["help"] = "XOpenGL (pixel lighting) is the default. Metal is OldUnreal's own renderer for the Mac."
with open(sys.argv[2], "w", encoding="utf-8", newline="\n") as f: f.write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
PY
cat > "$top/README.txt" <<EOF
NAB RePumped for macOS ($tag): Nerf Arena Blast on OldUnreal's Unreal Tournament 469e engine
==============================================================================================

The same game as NAB RePumped for Linux, Windows and Android (WHATS_NEW.md has what is different from the original game), for
Apple silicon and Intel Macs, macOS 11 or newer. It has no files of Nerf Arena Blast: you need your own (the installed game
or a community pack), copied from a PC.

Installation
  1. Drag "Nerf Arena Blast.app" to Applications (or anywhere).
  2. The first time, macOS says it cannot check the app for malicious software (it is not signed by a registered Apple
     developer). Open System Settings > Privacy & Security, scroll down to the message about "Nerf Arena Blast" and click
     "Open Anyway". Later starts open normally.
  3. At the first start the app sets up the game's engine, once, in a window that shows each step and the progress: it
     downloads OldUnreal's Unreal Tournament patch 469e for macOS from github.com/OldUnreal (about 94 MB) and checks it against its
     checksum (this disk image carries none of OldUnreal's files: they may not be redistributed), installs it with this
     app's files into ~/Library/Application Support/NAB RePumped Engine and deletes the download. It needs an internet connection,
     once; a newer version of this app adds its own files again without a new download.
  4. Then the app asks for your Nerf Arena Blast folder: the one with System, Maps, Textures and Sounds (and
     Music, if it has one). It is not asked when that folder is beside the app, named "Nerf Arena Blast". The folder is only
     read.

Playing
  Gamepads work from the start (Options > Gamepad). The renderer is XOpenGL with per-pixel lighting; Options > General offers
  OpenGL, XOpenGL and Metal too (the game starts again with the one chosen). For the relief and reflections of the
  Nerf-Materials pack, copy that pack's System files into ~/Library/Application Support/NAB RePumped/System.

Where things are
  Settings (Nerf469.ini, User469.ini), saves, logs and screenshots: ~/Library/Application Support/NAB RePumped. The game's
  files are linked from your folder into it.
  Under RecompLauncher all of this is in its own folder for the game instead.
  To choose another game folder: open -a "Nerf Arena Blast" --args --choose-game-dir

The license of our own work is in LICENSE.txt (noncommercial).
Built from commit $commit of the port source. OldUnreal's 469e: https://www.oldunreal.com
EOF

# OldUnreal's files out: the image carries the setup app, which makes this app at the first start (scripts/macos/package.sh)
mac_ou_wrap "$app" "NAB RePumped Engine" "Unreal Tournament patch 469e" "$(printf './Contents/MacOS/System/%s.u ' "${ours[@]}")"   # (the rebuilt packages: ours)
scripts/check-no-private-paths.sh "$top"
dmg_out="$out/NerfArenaBlast-RePumped-$tag-macos.dmg"
mac_dmg "$top" "NAB RePumped" "$dmg_out"
rm -rf "$stage"   # (the image has it all)
echo "built $repo/$dmg_out ($(du -h "$dmg_out" | cut -f1))"
