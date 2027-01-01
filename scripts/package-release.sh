#!/usr/bin/env bash
# Build install zips of NAB RePumped: Nerf Arena Blast on the OldUnreal 469e engine, without NAB's own game files and without any of
# OldUnreal's files (these may not be redistributed): the first start downloads OldUnreal's 469e patch (packaging/setup, oldunreal.manifest
# pins its SHA-256), unpacks it into RePumped/, lays our files over it and changes what the port needs changed (tools/ou_patch.py),
# then deletes the download.
#
#   scripts/package-release.sh [--no-build] [platform...]     platforms: linux-amd64 linux-arm64 windows-x64 (default: all three)
#      windows-x64: the launcher and the Kit's Python are 64-bit; the engine is OldUnreal's 32-bit one (469e has no 64-bit Windows
#      engine), so the modules that load into it (NabCompat, XOpenGLDrv, XOpenGLDrvEX) are 32-bit too, built as "windows-x86"
#   -> build/release/NerfArenaBlast-RePumped-<version>-<platform>.zip, and for Linux also ...-<platform>.AppImage
#      (scripts/make-appimage.sh: the same content as the zip in one file that finds the game files in its own folder, or asks)
#
# The player extracts the zip and starts the launcher ("Nerf Arena Blast.exe" on Windows, "Nerf Arena Blast.desktop" / NerfArenaBlast.sh on
# Linux). The first start asks for the folder of their own Nerf Arena Blast (System, Maps, Sounds, Textures, Help; a folder browser), sets
# the engine up and starts the game. Layout and search paths: see tools/release_ini.py.
#
# What a zip contains (our files; scripts/check-no-oldunreal.sh stops the build if one is an OldUnreal file):
#   Linux:   NerfArenaBlast-RePumped/{NerfArenaBlast.sh, "Nerf Arena Blast.desktop", README.txt, recomplauncher.json, app/} (scripts/make-linux-package.sh: app/ is
#            AppRun, the setup library and game/ = the payload; the AppImage is app/ in one file)
#   Windows: NerfArenaBlast-RePumped/{"Nerf Arena Blast.exe" (src/launcher/windows/launcher.c + packaging/setup/ousetup.c: the setup and
#            the start; 64-bit, with version information, an icon and a manifest: packaging/setup/gen-win-rc.py), payload/, Kit/ (python.org's
#            embeddable Python 3.14.4, 64-bit, and the patch tools), README.txt, LICENSE.txt, WHATS_NEW.md}; the setup
#            installs RePumped\ into the player's NAB folder
#   the payload (laid over 469e's files in RePumped/):
#     RePumped/System/ (Windows: RePumped\)   our rebuilt packages (Core Engine Fire IpDrv UWindow UBrowser NerfMenu NabCompat), the texts of
#                       XOpenGLDrvEX, the ini templates (tools/release_ini.py from NAB's Nerf.ini)
#     RePumped/System64 | SystemARM64/ (Windows: RePumped\)   NabCompat, the patched XOpenGLDrv (tools/patch_xopengl.py is applied at build:
#                       the materials' relief and reflections), XOpenGLDrvEX, Linux: the ported software renderer SoftDrv.so (src/native/SoftDrv)
#     RePumped/SoftDrv-source.zip   Linux: the SoftDrv port's source and license (its license requires the source with every copy)
#     RePumped/tools/ (Windows: Kit\tools)   ou_patch.py, ou_delta.py, merge_int.py, nab-has.txt (the 469e packages NAB has too: they go),
#                       Engine.<platform>.oudelta (the change tools/patch_engine.py makes to 469e's Engine library, as a few hundred bytes of
#                       delta: nothing of OldUnreal's is shipped)
#     Windows: RePumped\SystemLocalized\int\NAB-RePumped.int (the window title: the engine reads <exe name>.int)
# What the setup changes of OldUnreal's files, on the player's PC: Default.ini and DefUser.ini and the ut-bin/ucc-bin links go, the 469e
# packages NAB has go, Engine.so/.dll gets the delta, NAB's additions are merged into 469e's localized text, Windows: UnrealTournament.exe
# is unpacked as RePumped\NAB-RePumped.exe. Not unpacked: 469e's Help, Textures, Web and release notes (NAB's own Help is needed on Windows:
# 469e's engine stops without its splash image Help\Logo.bmp).
# Not included: any NAB file the player has (maps, textures, sounds, NAB's own packages and text), and the Nerf-Materials normal maps
# (a separate drop-in: its System folder goes into the player's System folder).
#
# Build steps (skipped with --no-build, which packages what the last run built):
#   64-bit script packages (build/release/ucc469e) and, for Windows, the 32-bit Engine.u (build/release/ucc469e-32);
#   NabCompat, the patched XOpenGLDrv and the SoftDrv port per platform (scripts/build-native.sh, CMake + clang-cl for Windows,
#   scripts/build-xopengl.sh, scripts/build-softdrv.sh); the Windows launcher (clang-cl + lld-link).
#   Linux modules are built against the Ubuntu 20.04 sysroots (build/sysroot-release-*) with libstdc++/libgcc linked in, so
#   they need no newer glibc than 469e itself (2.14 x86-64, 2.17 ARM64); packaging checks this and stops otherwise.
# Needs: NAB's files at $NAB_GAME_DIR (default ~/Games/Nerf Arena Blast; their Nerf.ini (Default.ini if there is none) and
# DefUser.ini become the ini templates, as for the development runtime and the Android app, and their .int text is merged into 469e's by the
# setup on the player's PC), the downloads from scripts/fetch-deps.sh (third_party/oldunreal-469e: only to make the deltas and check the
# modules' glibc, build/tools/lld, build/tools/xwin-splat and xwin-splat-x64, build/sysroot-release-linux-*), zip, readelf, llvm-rc. See README.md.
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
game="${NAB_GAME_DIR:-$HOME/Games/Nerf Arena Blast}"
ou="$repo/third_party/oldunreal-469e"
rel="$repo/build/release"
build=1; plats=()
for a in "$@"; do
  case "$a" in
    --no-build) build=0 ;;
    linux-amd64|linux-arm64|windows-x86) plats+=("$a") ;;
    windows-x64) plats+=(windows-x86) ;;       # the zip's name; inside the script the Windows package keeps the engine's "windows-x86"
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $a (see --help)" >&2; exit 2 ;;
  esac
done
[[ ${#plats[@]} -gt 0 ]] || plats=(linux-amd64 linux-arm64 windows-x86)
[[ -f "$game/System/Default.ini" && -f "$game/System/NerfI.u" ]] || { echo "NAB's files not found at $game (set NAB_GAME_DIR)" >&2; exit 2; }
command -v zip >/dev/null || { echo "zip is needed" >&2; exit 2; }
for p in "${plats[@]}"; do   # the Linux AppImages (made at the end) need these: fail now, not after the build
  case "$p" in linux-amd64) a=x86_64 ;; linux-arm64) a=aarch64 ;; *) continue ;; esac
  command -v mksquashfs >/dev/null || { echo "mksquashfs is needed for the AppImages (squashfs-tools)" >&2; exit 2; }
  [[ -f "$repo/build/tools/appimage-runtime/runtime-$a" ]] || { echo "no AppImage runtime for $p: run scripts/fetch-deps.sh" >&2; exit 2; }
done
ours=(Core Engine Fire IpDrv UWindow UBrowser NerfMenu NabCompat)        # the packages we rebuild (NerfI/NerfWeapon: NAB's own)
version="$(git -C "$repo" describe --tags --always --dirty 2>/dev/null || echo unknown)"
stamp="$(date +%Y%m%d)"
mkdir -p "$rel"
want() { local p; for p in "${plats[@]}"; do [[ "$p" == "$1" ]] && return 0; done; return 1; }

# what a Windows program of ours is: version information for llvm-rc (a program that says nothing about itself looks to virus
# scanners like something made to hide what it is). llvm-rc: the llvm package, as llvm-dlltool
llvm_rc() { local rc; rc="$(command -v llvm-rc || ls /usr/lib/llvm-*/bin/llvm-rc 2>/dev/null | sort -V | tail -1)"; [[ -n "$rc" ]] || { echo "no llvm-rc (package llvm)" >&2; exit 2; }; "$rc" "$@"; }
# the Windows launcher (the setup library of packaging/setup and the start): clang-cl + lld-link + the xwin CRT/SDK, 64-bit (the
# 32-bit one was taken for malware by several virus scanners), with version information, an icon and a manifest that asks for no
# administrator rights; it names only the download it uses
winlauncher() {   # <out exe>
  local xw="${XWIN64_DIR:-$repo/build/tools/xwin-splat-x64}" gen="${rel:?}/launcher-gen" o s
  [[ -d "$xw/crt/lib/x86_64" ]] || { echo "missing $xw: run scripts/fetch-deps.sh --accept-microsoft-license" >&2; exit 1; }
  command -v clang-cl >/dev/null || export PATH="$repo/build/tools/clang-cl-bin:$PATH"
  rm -rf "$gen"; mkdir -p "$gen"; python3 -I "$repo/packaging/setup/gen-manifest-h.py" "$repo/packaging/setup/oldunreal.manifest" "$gen/ou-manifest.h" 469e-windows-x86
  python3 -I "$repo/packaging/setup/gen-win-rc.py" "$gen" "$version" "NAB RePumped" "Nerf Arena Blast.exe" "$repo/packaging/appimage/nab.png"
  ( cd "$gen" && llvm_rc /no-preprocess /fo launcher.res launcher.rc )
  local inc=(/imsvc "$xw/crt/include" /imsvc "$xw/sdk/include/ucrt" /imsvc "$xw/sdk/include/um" /imsvc "$xw/sdk/include/shared")
  for o in launcher ousetup; do
    s="$GAME_FOLDER/src/launcher/windows/launcher.c"; [[ $o == ousetup ]] && s="$repo/packaging/setup/ousetup.c"
    clang-cl --target=x86_64-pc-windows-msvc /c /TC /O1 /MT /W3 /DWIN32 /D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH "/DPORT_ID=L\"$version\"" \
      /I"$repo/packaging/setup" /I"$gen" "${inc[@]}" "/Fo$gen/$o.obj" "$s" 2>&1 | grep -E "error" || true
  done
  "$repo/build/tools/lld/lld-link" /nologo /machine:x64 /subsystem:windows /release /manifest:no "/out:$1" /libpath:"$xw/crt/lib/x86_64" /libpath:"$xw/sdk/lib/ucrt/x86_64" \
    /libpath:"$xw/sdk/lib/um/x86_64" "$gen/launcher.obj" "$gen/ousetup.obj" "$gen/launcher.res" user32.lib kernel32.lib gdi32.lib shell32.lib ole32.lib comctl32.lib winhttp.lib bcrypt.lib
  rm -rf "$gen"
}

# ---------------------------------------------------------------- build
if [[ $build == 1 ]]; then
  echo "== script packages (64-bit layout)"
  WORK_DIR="$rel/ucc469e" "$GAME_FOLDER/scripts/build-scripts.sh" "$GAME_FOLDER/src/scripts/nab-on-469e" Core Engine Fire IpDrv UWindow UBrowser NerfI NerfWeapon NabCompat NerfMenu
  mkdir -p "$rel/pkg64"; for n in "${ours[@]}"; do cp -f "$rel/ucc469e/home/.utpg/System/$n.u" "$rel/pkg64/"; done
  if want windows-x86; then
    echo "== Engine.u for the 32-bit Windows engine"
    NAB_BITS=32 WORK_DIR="$rel/ucc469e-32" "$GAME_FOLDER/scripts/build-scripts.sh" "$GAME_FOLDER/src/scripts/nab-on-469e" Core Engine Fire IpDrv UWindow UBrowser
    mkdir -p "$rel/pkg32"; cp -f "$rel/ucc469e-32/home/.utpg/System/Engine.u" "$rel/pkg32/"
  fi
  for p in linux-amd64 linux-arm64; do
    want "$p" || continue
    echo "== native modules: $p"
    # against Ubuntu 20.04's glibc, libstdc++/libgcc linked in: no newer glibc needed than the 469e engine's own (checked below)
    sr="$repo/build/sysroot-release-$p"
    [[ -d "$sr/usr/include/SDL2" ]] || { echo "missing $sr: run scripts/fetch-deps.sh" >&2; exit 1; }
    SYSROOT="$sr" NAB_STATIC_CXX=1 PLATFORM=$p "$GAME_FOLDER/scripts/build-native.sh"
    SYSROOT="$sr" NAB_STATIC_CXX=1 PLATFORM=$p "$repo/scripts/build-xopengl.sh"
    SYSROOT="$sr" NAB_STATIC_CXX=1 "$repo/scripts/build-xopenglex.sh" 469 $p      # XOpenGL with per-pixel lighting (docs/RENDERERS.md)
    SYSROOT="$sr" NAB_STATIC_CXX=1 PLATFORM=$p PKG=SoftDrv "$repo/scripts/build-softdrv.sh"
  done
  if want windows-x86; then
    echo "== native modules: windows-x86"
    mkdir -p "$rel/winres"; python3 -I "$repo/packaging/setup/gen-win-rc.py" "$rel/winres/NabCompat.rc" "$version" "NabCompat: NAB RePumped's module for Unreal Tournament 469 (community port)" NabCompat.dll
    llvm_rc /no-preprocess /fo "$rel/winres/NabCompat.res" "$rel/winres/NabCompat.rc"
    XWIN_DIR="${XWIN_DIR:-$repo/build/tools/xwin-splat}" cmake -S "$GAME_FOLDER/src/native/NabCompat" -B "$rel/cmake-win32" -G Ninja \
      -DCMAKE_TOOLCHAIN_FILE="$GAME_FOLDER/src/native/NabCompat/cmake/windows-x86-clangcl.cmake" -DCMAKE_BUILD_TYPE=Release "-DNAB_WIN_RES=$rel/winres/NabCompat.res" >/dev/null
    cmake --build "$rel/cmake-win32"
    mkdir -p "$repo/build/native/windows-x86"; cp -f "$rel/cmake-win32/NabCompat.dll" "$repo/build/native/windows-x86/NabCompat.dll"
    PLATFORM=windows-x86 "$repo/scripts/build-xopengl.sh"
    "$repo/scripts/build-xopenglex.sh" 469 windows-x86
    PLATFORM=windows-x86 PKG=SoftDrv "$repo/scripts/build-softdrv.sh"     # kept buildable; the zip ships 469e's own SoftDrv.dll
    mkdir -p "$rel/launcher"
    winlauncher "$rel/launcher/Nerf Arena Blast.exe"
  fi
fi

# ---------------------------------------------------------------- package
dl="$repo/build/dl/nab-windows"
for p in "${plats[@]}"; do
  case "$p" in
    linux-amd64) patch="$ou/patch-linux-amd64"; bindir=System64;    natext=so; arch=amd64; engsrc="$patch/System64/Engine.so" ;;
    linux-arm64) patch="$ou/patch-linux-arm64"; bindir=SystemARM64; natext=so; arch=arm64; engsrc="$patch/SystemARM64/Engine.so" ;;
    windows-x86) patch="$ou/patch-windows";     bindir=System;      natext=dll; engsrc="$patch/System/Engine.dll" ;;
  esac
  label="$p"; [[ $p == windows-x86 ]] && label=windows-x64       # the zip's name: its launcher and Python are 64-bit (the engine in it is not)
  name="NerfArenaBlast-RePumped-$stamp-$version-$label"
  stage="${rel:?}/stage/${name:?}"; top="$stage/NerfArenaBlast-RePumped"; pay="$stage/payload"
  # Linux: packages + inis in RePumped/System, engine in RePumped/System64|SystemARM64. Windows: all in RePumped\ (469e's
  # UnrealTournament.exe needs ..\Textures\Palettes.utx next to its own folder, i.e. the player's Textures folder)
  ng="$pay/RePumped"; if [[ $p == windows-* ]]; then pk="$ng"; bin="$ng"; else pk="$ng/System"; bin="$ng/$bindir"; fi
  echo "== $name"
  rm -rf "$stage"; mkdir -p "$pk" "$bin" "$top"
  # the 469e packages NAB has too are read from the player's System (NAB's versions win, as in the development runtime) -- except
  # Editor.u (469e's) and the ones we rebuild, which RePumped provides and the search paths list first: the setup removes them
  mkdir -p "$ng/tools"; : > "$ng/tools/nab-has.txt"
  for f in "$patch/System"/*.u; do
    n="$(basename "$f" .u)"; [[ $n == Editor ]] && continue
    [[ " ${ours[*]} " == *" $n "* ]] && continue         # ours are laid over 469e's: they stay
    [[ -f "$game/System/$n.u" ]] && echo "$n" >> "$ng/tools/nab-has.txt"
  done
  for n in "${ours[@]}"; do
    [[ -f "$rel/pkg64/$n.u" ]] || { echo "missing $rel/pkg64/$n.u: run without --no-build" >&2; exit 1; }
    cp -f "$rel/pkg64/$n.u" "$pk/"
  done
  if [[ $p == windows-x86 ]]; then
    [[ -f "$rel/pkg32/Engine.u" ]] || { echo "missing $rel/pkg32/Engine.u: run without --no-build" >&2; exit 1; }
    cp -f "$rel/pkg32/Engine.u" "$pk/Engine.u"         # 32-bit native layout (Pawn padding vars)
  fi
  # native modules (Linux also the SoftDrv port: 469e has no software renderer there)
  mods=("NabCompat.$natext" "XOpenGLDrv.$natext"); [[ $p == linux-* ]] && mods+=(SoftDrv.so)
  for f in "${mods[@]}"; do
    [[ -f "$repo/build/native/$p/$f" ]] || { echo "missing build/native/$p/$f: run without --no-build" >&2; exit 1; }
    cp -f "$repo/build/native/$p/$f" "$bin/$f"
  done
  # XOpenGLDrvEX: XOpenGL with per-pixel lighting (scripts/build-xopenglex.sh; docs/RENDERERS.md), its texts with our packages
  ex="$repo/build/xopenglex/469/$p"
  [[ -f "$ex/XOpenGLDrvEX.$natext" ]] || { echo "missing $ex/XOpenGLDrvEX.$natext: run without --no-build" >&2; exit 1; }
  cp -f "$ex/XOpenGLDrvEX.$natext" "$bin/"; cp -f "$ex/XOpenGLDrvEX.int" "$ex/XOpenGLDrvEX_Settings.int" "$pk/"
  # the SoftDrv port's license: its complete source travels with the binary (scripts/softdrv-source.sh)
  if [[ $p == linux-* ]]; then
    rm -rf "${rel:?}/softdrv-source"; "$repo/scripts/softdrv-source.sh" "$rel/softdrv-source/Unreal-SoftDrv"
    ( cd "$rel/softdrv-source" && zip -q -r -X "$ng/SoftDrv-source.zip" Unreal-SoftDrv )
  fi
  # Linux: our modules may not need a newer glibc than the engine (469e: 2.14 on x86-64, 2.17 on ARM64), nor libstdc++
  if [[ $p == linux-* ]]; then
    glibc_max() { readelf -V --wide "$1" | grep -oE 'Name: GLIBC_[0-9.]+' | sed 's/.*_//' | sort -V | tail -1; }
    limit="$(glibc_max "$patch/$bindir/Core.so")"
    for f in "${mods[@]}"; do
      need="$(glibc_max "$bin/$f")"
      if [[ "$(printf '%s\n%s\n' "$need" "$limit" | sort -V | tail -1)" != "$limit" ]] || grep -q 'libstdc++' <<< "$(readelf -d "$bin/$f")"; then
        echo "$f needs glibc $need (engine: $limit) or libstdc++: build it with the release sysroot (no --no-build after a dev build)" >&2; exit 1
      fi
    done
    echo "   glibc needed: $limit (engine and our modules)"
  fi
  # the change to 469e's Engine library as a delta (patch_engine.py on a copy of the pinned file; nothing of OldUnreal's is shipped)
  work="$stage/delta"; mkdir -p "$work"; cp "$engsrc" "$work/Engine.orig"; cp "$engsrc" "$work/Engine.patched"
  python3 -I "$repo/tools/patch_engine.py" "$work/Engine.patched" >/dev/null; rm -f "$work/Engine.patched.orig"
  python3 -I "$repo/packaging/setup/ou_delta.py" make "$work/Engine.orig" "$work/Engine.patched" "$ng/tools/Engine.$p.oudelta"; rm -rf "${work:?}"
  cp "$GAME_FOLDER/tools/ou_patch.py" "$repo/tools/merge_int.py" "$repo/packaging/setup/ou_delta.py" "$ng/tools/"
  # the Windows engine reads its window title from <exe name>.int (the exe is unpacked as RePumped\NAB-RePumped.exe)
  if [[ $p == windows-* ]]; then
    mkdir -p "$ng/SystemLocalized/int"
    printf '\xef\xbb\xbf[General]\r\nStart="Nerf Arena Blast (Starting)"\r\nExit="Nerf Arena Blast (Exiting)"\r\nRun="Nerf Arena Blast"\r\nProduct="Nerf Arena Blast"\r\n' > "$ng/SystemLocalized/int/NAB-RePumped.int"
  fi
  # settings templates and launcher
  # Nerf.ini, not Default.ini: the community pack's Nerf.ini holds settings Default.ini lacks, e.g. the Botmatch screen's
  # TimeLimit=10 that matches started from the Arena lobby use (without it they had no time limit and no clock)
  sysini="$game/System/Nerf.ini"; [[ -f "$sysini" ]] || { sysini="$game/System/Default.ini"; echo "   no Nerf.ini: ini template from Default.ini"; }
  python3 -I "$GAME_FOLDER/tools/release_ini.py" "$p" "$sysini" "$game/System/DefUser.ini" "$pk" >/dev/null
  cp "$GAME_FOLDER/WHATS_NEW.md" "$top/WHATS_NEW.md"; cp "$GAME_FOLDER/LICENSE" "$top/LICENSE.txt"
  cp "$ou/sdk/LICENSE.md" "$ng/OldUnreal-LICENSE.md"       # the SDK's license: our builds of its source stay under it
  printf 'NAB RePumped %s (%s), built %s\nEngine: OldUnreal Unreal Tournament patch 469e (downloaded at the first start)\n' "$version" "$label" "$(date -u +%Y-%m-%dT%H:%MZ)" > "$ng/VERSION.txt"
  python3 -I - "$GAME_FOLDER/packaging/README.txt" "$top/README.txt" "$label" "$version" <<'PY'
import re, sys
src, dst, plat, ver = sys.argv[1:5]
win = plat.startswith("windows")
out = []
for l in open(src, encoding="utf-8").read().split("\n"):
    m = re.match(r"^\{(windows|linux)\}(.*)$", l)
    if m:
        if (m.group(1) == "windows") != win: continue
        l = m.group(2)
    l = l.replace("@VERSION@", ver).replace("@PLATFORM@", plat).replace("@SETTINGS@", "RePumped" if win else "RePumped/System")
    out.append(l if win else l.replace("\\", "/"))
open(dst, "w", encoding="utf-8", newline="\r\n" if win else "\n").write("\n".join(out))
PY
  rm -f "${rel:?}/${name:?}.zip"
  if [[ $p == windows-x86 ]]; then
    [[ -f "$rel/launcher/Nerf Arena Blast.exe" ]] || { echo "missing the Windows launcher: run without --no-build" >&2; exit 1; }
    cp "$rel/launcher/Nerf Arena Blast.exe" "$GAME_FOLDER/recomplauncher.json" "$top/"
    # the Kit: python.org's embeddable Python (the patch tools are Python) and the tools; the payload stays beside the launcher
    mkdir -p "$dl" "$top/Kit/python" "$top/Kit/tools"
    pyz=python-3.14.4-embed-amd64.zip
    [[ -f "$dl/$pyz" ]] || { curl -sSfL -o "$dl/$pyz.part" "https://www.python.org/ftp/python/3.14.4/$pyz"; mv "$dl/$pyz.part" "$dl/$pyz"; }
    echo "cda80a9b1e75c0f1b4f9872ca1b417f0d19bce32facc811aea9180e70fad5fb9  $dl/$pyz" | sha256sum -c --quiet - || { echo "checksum mismatch: $dl/$pyz" >&2; exit 1; }
    ( cd "$top/Kit/python" && unzip -q "$dl/$pyz" )
    mv "$ng/tools/"* "$top/Kit/tools/"; rmdir "$ng/tools"
    "$repo/scripts/check-no-oldunreal.sh" "$pay" "$top"
    "$repo/scripts/check-no-private-paths.sh" "$pay" "$top"
    mv "$pay" "$top/payload"
    (cd "$stage" && zip -r -9 -q -X "$rel/$name.zip" NerfArenaBlast-RePumped)
  else
    "$repo/scripts/check-no-oldunreal.sh" "$pay"
    cp "$GAME_FOLDER/src/launcher/linux/NerfArenaBlast.sh" "$pay/"; chmod 755 "$pay/NerfArenaBlast.sh"
    cp "$GAME_FOLDER/WHATS_NEW.md" "$pay/WHATS_NEW.md"; cp "$GAME_FOLDER/LICENSE" "$pay/LICENSE.txt"     # (the AppImage has them there)
    "$repo/scripts/make-linux-package.sh" --game nab --arch "$arch" --payload "$pay" --top NerfArenaBlast-RePumped --start NerfArenaBlast.sh \
      --desktop "Nerf Arena Blast.desktop" --id "$version" --out "$rel/$name.zip" --readme "$top/README.txt" --extra "$top/LICENSE.txt" --recomplauncher "$GAME_FOLDER/recomplauncher.json"
  fi
  echo "   $(du -h "$rel/$name.zip" | cut -f1)  build/release/$name.zip"
  # Linux: the same as an AppImage (build/release/$name.AppImage)
  if [[ $p == linux-* ]]; then "$repo/scripts/make-appimage.sh" "$rel/$name.zip" | sed 1d; fi
done
