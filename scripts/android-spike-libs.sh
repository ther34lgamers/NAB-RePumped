#!/usr/bin/env bash
# Build the glibc payload of the Android feasibility spike for arm64 (the real ABI): the test binaries (hello, probe) cross-compiled
# against the arm64 glibc sysroot, and the glibc loader/libraries patched to survive Android's seccomp filter
# (tools/patch_glibc_android.py), all named lib*.so so Android extracts them to the executable native library directory.
#   scripts/android-spike-libs.sh            -> android/app/src/main/jniLibs/arm64-v8a/   (git-ignored)
#   ANDROID_ABI=x86_64 scripts/android-spike-libs.sh -> jniLibs/x86_64/ (ChromeOS on Intel/AMD, the x86_64 emulator): the same from
#                                                    build/sysroot-x86_64 (scripts/fetch-deps.sh --android-x86_64); the shim also carries
#                                                    tools/shims/android_sigsys.c (Android's x86_64 filter blocks the old x86-64 calls glibc makes)
# Needs build/sysroot-arm64 and build/tools/lld (scripts/fetch-deps.sh --android-sysroot).
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
abi="${ANDROID_ABI:-arm64-v8a}"; extra=()
case "$abi" in
  arm64-v8a) sr="$repo/build/sysroot-arm64"; t=aarch64-linux-gnu; ld="$sr/lib/ld-linux-aarch64.so.1" ;;
  x86_64)    sr="$repo/build/sysroot-x86_64"; t=x86_64-linux-gnu; ld="$sr/usr/lib64/ld-linux-x86-64.so.2"; extra=("$repo/tools/shims/android_sigsys.c")
             [[ -f "${extra[0]}" ]] || extra=("$GAME_FOLDER/tools/shims/android_sigsys.c") ;;                                  # (the release repo's place)
  *) echo "unknown ANDROID_ABI $abi (arm64-v8a | x86_64)" >&2; exit 2 ;;
esac
lld="$repo/build/tools/lld"; out="$GAME_FOLDER/android/app/src/main/jniLibs/$abi"
gcc="$(ls -d "$sr"/usr/lib/gcc/$t/* | sort -V | tail -1)"
mkdir -p "$out"; rm -f "$out"/*.so
cc=(clang -ffile-prefix-map="$repo/=" --target=$t --sysroot="$sr" --gcc-install-dir="$gcc" -fuse-ld=lld ${lld:+--ld-path="$lld/ld.lld"})
[[ -f "$GAME_FOLDER/android/spike-src/hello.c" ]] && "${cc[@]}" -O2 "$GAME_FOLDER/android/spike-src/hello.c" -o "$out/libhello_bin.so" -lpthread -ldl
[[ -f "$GAME_FOLDER/android/spike-src/probe.c" ]] && "${cc[@]}" -O2 -static -nostdlib -ffreestanding "$GAME_FOLDER/android/spike-src/probe.c" -o "$out/libprobe_bin.so"
"${cc[@]}" -shared -fPIC -O2 "$GAME_FOLDER/android/shim/nabexe.c" "${extra[@]}" -o "$out/libnabexe.so"      # /proc/self/exe shim (see android/shim/nabexe.c)
lib="$sr/lib/$t"
python3 -I "$repo/tools/patch_glibc_android.py" "$ld" "$out/libld_so.so"
python3 -I "$repo/tools/patch_glibc_android.py" "$lib/libc.so.6" "$out/libc_so_6.so"
python3 -I "$repo/tools/patch_glibc_android.py" "$lib/libm.so.6" "$out/libm_so_6.so"
chmod 755 "$out"/*.so
file "$out"/*.so | sed "s|$out/||"
ANDROID_ABI="$abi" "$GAME_FOLDER/scripts/build-gpuexec.sh" android                                      # the GPU executor (NDK, bionic) lives in the same folder and was just wiped with it
