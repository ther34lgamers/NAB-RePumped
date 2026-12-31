#!/usr/bin/env bash
# Build the GPU executor.
#   scripts/build-gpuexec.sh              -> build/native/linux-amd64/nabgpu_harness  (desktop test harness, Mesa EGL + GLES 3)
#   scripts/build-gpuexec.sh android      -> android/app/src/main/jniLibs/arm64-v8a/libnabgpu.so (NDK, bionic; JNI entry points in src/native/NabGpuExec/nabgpu_jni.cpp)
#                                                      and libaxopengl.so (AXOpenGLDrv's executor, src/native/AXOpenGLExec: the GPU renderer with per-pixel lighting)
#                                                      (ANDROID_ABI=x86_64: both in jniLibs/x86_64/)
# NABGPU_RING_DEFAULT=0: per-draw vertex uploads, not The Fallen's ring buffer (NAB's many small draws ran at 10 fps on an Adreno 650 with it).
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
src="$repo/src/native/NabGpuExec"
if [[ "${1:-}" == android ]]; then
  ndk="${ANDROID_NDK:-$(. "$repo/scripts/android-env.sh" 2> /dev/null; echo "$ANDROID_NDK")}"; tc="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin"
  abi="${ANDROID_ABI:-arm64-v8a}"; case "$abi" in arm64-v8a) cxx=aarch64-linux-android29-clang++ ;; x86_64) cxx=x86_64-linux-android29-clang++ ;; *) echo "unknown ANDROID_ABI $abi" >&2; exit 2 ;; esac
  out="$GAME_FOLDER/android/app/src/main/jniLibs/$abi"; mkdir -p "$out"
  "$tc/$cxx" -std=c++17 -O2 -ffile-prefix-map="$repo/=" -DNABGPU_RING_DEFAULT=0 -fPIC -shared -static-libstdc++ "$src/NabGpuExec.cpp" "$src/nabgpu_jni.cpp" -o "$out/libnabgpu.so" -lEGL -lGLESv3 -landroid -llog -Wl,-z,max-page-size=16384
  echo "built $out/libnabgpu.so"
  ax="$repo/src/native/AXOpenGLExec"
  "$tc/$cxx" -std=c++17 -O2 -ffile-prefix-map="$repo/=" -DNABGPU_RING_DEFAULT=0 -fPIC -shared -static-libstdc++ "$ax/AXOpenGLExec.cpp" "$ax/axopengl_jni.cpp" -o "$out/libaxopengl.so" -lEGL -lGLESv3 -landroid -llog -Wl,-z,max-page-size=16384
  echo "built $out/libaxopengl.so"
else
  out="$repo/build/native/linux-amd64"; mkdir -p "$out"
  g++ -std=c++17 -O2 -ffile-prefix-map="$repo/=" -DNABGPU_RING_DEFAULT=0 "$src/NabGpuExec.cpp" "$src/nabgpu_harness.cpp" -o "$out/nabgpu_harness" -lEGL -lGLESv2
  echo "built $out/nabgpu_harness"
fi
