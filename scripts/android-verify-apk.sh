#!/usr/bin/env bash
# Verify that every payload library in the built APK is byte-identical to android/app/src/main/jniLibs/arm64-v8a.
# Gradle's incremental native-library merge can keep stale files under reused names after tools/android_payload.py renumbers the payload
# (the symptom was glibc's UTF-16 converter being another module, so iconv failed on the device). If this reports mismatches, run
# `./gradlew clean :app:assembleDebug` in android/.
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
apk="${1:-$GAME_FOLDER/android/app/build/outputs/apk/debug/app-debug.apk}"; bad=0; n=0
for f in "$GAME_FOLDER"/android/app/src/main/jniLibs/*/lib*.so; do      # arm64-v8a, and x86_64 when staged
  b="$(basename "$f")"; abi="$(basename "$(dirname "$f")")"; n=$((n + 1))
  [[ "$(unzip -p "$apk" "lib/$abi/$b" 2>/dev/null | md5sum | cut -c1-32)" == "$(md5sum "$f" | cut -c1-32)" ]] || { echo "MISMATCH $abi/$b"; bad=$((bad + 1)); }
done
for need in libld_so.so libnabexe.so libc_so_6.so libnabgpu.so libaxopengl.so; do [[ -f "$GAME_FOLDER/android/app/src/main/jniLibs/arm64-v8a/$need" ]] || { echo "MISSING $need (run scripts/android-spike-libs.sh)"; bad=$((bad + 1)); }; done   # libs the app cannot start without
unzip -l "$apk" assets/nab-payload.txt assets/oldunreal.txt assets/oudelta-arm64-v8a/Engine.so.oudelta > /dev/null || { echo "MISSING payload assets (run tools/android_payload.py --with-client)"; bad=$((bad + 1)); }
echo "$n libraries checked, $bad mismatches"; [[ $bad == 0 ]]
