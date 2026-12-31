#!/usr/bin/env bash
# Build NAB RePumped's native module against the OldUnreal 469e SDK headers.
#   scripts/build-native.sh                       -> build/native/NabCompat.so  (+ build/native/linux-amd64/)
#   PLATFORM=linux-arm64 scripts/build-native.sh  -> build/native/linux-arm64/NabCompat.so (cross: clang + lld + arm64 sysroot)
#   PLATFORM=macos scripts/build-native.sh        -> build/macos/nab/NabCompat.dylib (universal, for OldUnreal's statically
#     linked 469e app; on a Mac, or from Linux through scripts/macos/remote.sh on MAC_HOST; docs/MACOS.md)
#   SYSROOT=<dir> builds against that sysroot (x86-64 too: clang + lld); NAB_STATIC_CXX=1 links libstdc++/libgcc statically.
#   scripts/package-release.sh uses both (the build/sysroot-release-* sysroots from scripts/fetch-deps.sh: Ubuntu 20.04 glibc).
# Flags follow the SDK's CMakeLists.txt for Linux (UNICODE, -fsigned-char, ...).
# The arm64 cross build needs: clang, an lld (build/tools/lld/ld.lld or on PATH) and a sysroot with the arm64
# glibc/libstdc++/SDL2 development files (default build/sysroot-arm64; release builds use build/sysroot-release-linux-arm64,
# which scripts/fetch-deps.sh makes from Ubuntu 20.04 .debs).
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
sdk="$repo/third_party/oldunreal-469e/sdk"
platform="${PLATFORM:-linux-amd64}"
src="$GAME_FOLDER/src/native/NabCompat"
out="$repo/build/native/$platform"; mkdir -p "$out"
common=(-std=gnu++11 -ffile-prefix-map="$repo/=" -fPIC -O2 -fsigned-char -fno-strict-aliasing -Wno-inline-new-delete -DMOD_BUILD=1 -DUNICODE=1 -D_UNICODE=1 -D_REENTRANT=1
        -DHAVE_PRAGMA_PACK=1 -DRELEASE -D_RELEASE -DNDEBUG -I"$sdk/Core/Inc" -I"$sdk/Engine/Inc" -I"$src" -I"$repo/src/native/common")
if [[ "$platform" == macos ]]; then
  [[ $(uname) == Darwin ]] || exec "$repo/scripts/macos/remote.sh" scripts/build-native.sh
  source "$repo/scripts/macos/module.sh"
  mac_module 469 "$repo/build/macos/nab/NabCompat.dylib" -std=gnu++11 -I"$src" -I"$(mac_sdl2_include)" -- \
    "$src/NabNatives.cpp" "$src/NabUIScale.cpp" "$src/NabMusic.cpp" "$src/GamepadSDL.cpp"
  exit 0
fi
case "$platform" in
  linux-amd64)
    core="$repo/third_party/oldunreal-469e/patch-linux-amd64/System64/Core.so"
    arch=(-msse -msse2 -D__LINUX_X86__=1 -DENGINE_ARCHITECTURE='"amd64"')
    if [[ -n "${SYSROOT:-}" ]]; then        # against a sysroot (release builds: old glibc), clang + lld
      sr="$SYSROOT"; lld="$repo/build/tools/lld"; [[ -x "$lld/ld.lld" ]] || lld=""; CXX="${CXX:-clang++}"
      gcc="$(ls -d "$sr"/usr/lib/gcc/x86_64-linux-gnu/* | sort -V | tail -1)"
      arch=(--target=x86_64-linux-gnu --sysroot="$sr" --gcc-install-dir="$gcc" "${arch[@]}")
      sdlc=(-I"$sr/usr/include/SDL2"); sdll=("$sr/usr/lib/x86_64-linux-gnu/libSDL2-2.0.so"); link=(-fuse-ld=lld ${lld:+--ld-path="$lld/ld.lld"})
    else CXX="${CXX:-g++}"; sdlc=($(pkg-config --cflags sdl2)); sdll=($(pkg-config --libs sdl2)); link=(); fi ;;
  linux-arm64)
    sr="${SYSROOT:-$repo/build/sysroot-arm64}"; lld="$repo/build/tools/lld"; [[ -x "$lld/ld.lld" ]] || lld=""
    CXX="${CXX:-clang++}"; core="$repo/third_party/oldunreal-469e/patch-linux-arm64/SystemARM64/Core.so"
    gcc="$(ls -d "$sr"/usr/lib/gcc/aarch64-linux-gnu/* | sort -V | tail -1)"
    arch=(--target=aarch64-linux-gnu --sysroot="$sr" --gcc-install-dir="$gcc" -D__LINUX_ARM__=1 -DENGINE_ARCHITECTURE='"arm64"')
    sdlc=(-I"$sr/usr/include/SDL2"); sdll=("$sr/usr/lib/aarch64-linux-gnu/libSDL2-2.0.so")
    link=(-fuse-ld=lld ${lld:+--ld-path="$lld/ld.lld"}) ;;
  *) echo "unknown PLATFORM $platform" >&2; exit 2 ;;
esac
# NAB_STATIC_CXX=1: libstdc++ and libgcc linked in, as in 469e's own modules (no dependency on the player's libstdc++)
[[ "${NAB_STATIC_CXX:-0}" == 1 ]] && link+=(-static-libstdc++ -static-libgcc)
$CXX "${arch[@]}" -std=gnu++11 -ffile-prefix-map="$repo/=" -fPIC -O2 -c "${sdlc[@]}" -I"$src" "$src/GamepadSDL.cpp" -o "$out/GamepadSDL.o"
$CXX "${arch[@]}" "${common[@]}" -shared -pipe "${link[@]}" "$src/NabNatives.cpp" "$src/NabUIScale.cpp" "$src/NabMusic.cpp" "$out/GamepadSDL.o" -o "$out/NabCompat.so" \
  -Wl,--no-undefined "$core" "${sdll[@]}" -ldl -Wl,-rpath,'$ORIGIN'
[[ "$platform" == linux-amd64 ]] && cp -f "$out/NabCompat.so" "$repo/build/native/NabCompat.so"
echo "built $out/NabCompat.so"
