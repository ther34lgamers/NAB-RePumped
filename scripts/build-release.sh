#!/usr/bin/env bash
# Build everything a NAB RePumped release holds, from a clean clone, in one command (BUILD.md has the details):
#   scripts/build-release.sh <tag> [--code N] [--desktop] [--android] [--macos] [--game-dir DIR]
#                            [--accept-microsoft-license] [--accept-android-sdk-license] [--no-fetch] [--any-tag]
# -> build/release/NerfArenaBlast-RePumped-<date>-<tag>-{linux-amd64,linux-arm64,windows-x64}.zip, the two Linux AppImages and
#    NAB-RePumped-<tag>-android-arm64-x86_64.apk. The tag must already exist in git when the zips are named after `git describe`
#    (tag the commit first); without a tag the zips carry the commit's description.
# --game-dir: your Nerf Arena Blast install (default NAB_GAME_DIR, else ~/Games/Nerf Arena Blast): its Default.ini, DefUser.ini, .int text
#   and compiled packages are read to build the rebuilt script packages and the ini templates; no game file goes into a release.
# The app carries none of OldUnreal's files (it downloads the patch on the device); the build reads the patch to make the delta of the
# port's change to Engine.so and to find the libraries the engine needs, and scripts/android-release.sh checks the APK against it.
# --code: the Android version code (required with --android). Without --accept-microsoft-license there is no Windows zip.
# The materials generator (gen_materials.py, MATERIALS.md) makes normal maps from your install; the zips and the app carry no maps.
# The first run downloads about 2 GB (469e, sysroots, the Microsoft C runtime and SDK, the Android SDK and NDK).
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"
cd "$repo"; . scripts/lib-build.sh; build_args "$@"
export NAB_GAME_DIR="${game_dir:-${NAB_GAME_DIR:-$HOME/Games/Nerf Arena Blast}}"
[[ -d "$NAB_GAME_DIR/System" ]] || { echo "no Nerf Arena Blast install at $NAB_GAME_DIR (--game-dir): the folder with System, Maps, Textures, Sounds, Help" >&2; exit 2; }
APT="clang llvm lld g++ binutils cmake ninja-build gcc-mingw-w64-i686 file python3 python3-numpy python3-scipy python3-pil python3-capstone squashfs-tools zip unzip rsync curl xz-utils bzip2 git"
host_check "$APT" clang g++ cmake ninja i686-w64-mingw32-gcc python3 zip unzip rsync curl xz ar file mksquashfs git; py_check "$APT" numpy scipy PIL
[[ $want_android == 0 ]] || { py_check "$APT" capstone; }

if [[ $do_fetch == 1 ]]; then
  step "fetching 469e, sysroots and tools"
  scripts/fetch-deps.sh --skip-227k $ms $( [[ $want_macos == 1 ]] && echo --macos )
  [[ $want_android == 0 ]] || scripts/fetch-deps.sh --skip-windows --skip-227k --ds9-android --android-x86_64     # (--ds9-android: with OpenAL and the libraries SDL2 links, which the app packages)
fi
if [[ $want_desktop == 1 ]]; then
  step "desktop zips and AppImages"
  plats=(linux-amd64 linux-arm64 windows-x64)
  [[ -n "$ms" ]] || { echo "no --accept-microsoft-license: no Windows zip" >&2; plats=(linux-amd64 linux-arm64); }
  scripts/package-release.sh "${plats[@]}"
fi
[[ $want_macos == 0 ]] || macos_image    # (scripts/lib-build.sh: scripts/package-macos.sh on MAC_HOST)
if [[ $want_android == 1 ]]; then
  android_sdk; export ANDROID_NDK
  R64="$repo/build/sysroot-release-linux-arm64"; RAM="$repo/build/sysroot-release-linux-amd64"
  step "Android: the script packages and the arm64 engine folder"
  scripts/build-all.sh
  PLATFORM=linux-arm64 SYSROOT="$R64" NAB_STATIC_CXX=1 scripts/build-native.sh
  for d in SoftDrv NabSoftDrv NabGpuDrv; do PKG=$d PLATFORM=linux-arm64 SYSROOT="$R64" NAB_STATIC_CXX=1 scripts/build-softdrv.sh; done
  scripts/build-gpudrv.sh 469 linux-arm64; scripts/build-gpudrv.sh android; scripts/build-axopengl.sh 469 linux-arm64
  PLATFORM=linux-arm64 scripts/setup-runtime.sh
  step "Android: the app's libraries and the payload (arm64)"
  scripts/android-spike-libs.sh; python3 -I tools/android_payload.py --with-client
  step "Android: the x86-64 side (Intel and AMD Chromebooks)"
  SYSROOT="$RAM" NAB_STATIC_CXX=1 scripts/build-native.sh
  scripts/build-gpudrv.sh 469 linux-amd64; scripts/build-axopengl.sh 469 linux-amd64
  for d in SoftDrv NabSoftDrv NabGpuDrv; do PKG=$d PLATFORM=linux-amd64 SYSROOT="$RAM" NAB_STATIC_CXX=1 scripts/build-softdrv.sh; done
  scripts/setup-runtime.sh
  ANDROID_ABI=x86_64 scripts/android-spike-libs.sh; python3 -I tools/android_payload.py --abi x86_64 --with-client
  step "Android: the signed APK"
  scripts/android-release.sh "$tag" "$code"
fi
step "checksums"
( cd build/release && { ls NerfArenaBlast-RePumped-* NAB-RePumped-"$tag"-* 2> /dev/null || true; } | xargs -r sha256sum )
echo; echo "done: build/release/"
