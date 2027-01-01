#!/usr/bin/env bash
# Build the Android release APK for a release tag:
#   scripts/android-release.sh <tag> <version code>      e.g. scripts/android-release.sh v0.1.0
# -> build/release/NAB-RePumped-<tag>-android-arm64.apk (-android-arm64-x86_64.apk with the x86_64 libraries), signed with the release key (android/app/build.gradle.kts: default
#    ~/.config/nab-repumped/release.jks + release.pass). The version name is the tag without a leading "v"; the version code
#    (default 1) must grow with every published APK, or Android refuses the update.
#    APK_DEBUG=1: a debug build; NAB_DEBUG_SUFFIX=.dl gives it its own app id, so it installs beside the release app.
# Uses the payload already staged in android/ (scripts/android-spike-libs.sh, python3 tools/android_payload.py --with-client), and
# checks the app: every packaged library identical to the staged one, no file of OldUnreal's (the app downloads the engine on the
# device: EngineSetup.java), no path of the build machine, the release key, the version, not debuggable.
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
tag="${1:?usage: scripts/android-release.sh <tag> <version code>}"; code="${2:-}"; name="${tag#v}"
[[ "$code" =~ ^[1-9][0-9]*$ ]] || { echo "usage: scripts/android-release.sh <tag> <version code> (the version code: above the published app's; BUILD.md says how to choose it)" >&2; exit 2; }
. "$repo/scripts/android-env.sh"; sdk="$ANDROID_HOME"; jdk="$JAVA_HOME"     # fetch-android-sdk.sh's SDK, else the environment's
bt="$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)"
key="${NAB_RELEASE_KEYSTORE:-$HOME/.config/nab-repumped/release.jks}"
[[ "${APK_DEBUG:-0}" == 1 ]] || [[ -f "$key" ]] || "$repo/scripts/android-newkey.sh" "$key" nab-repumped "CN=NAB RePumped"     # a clean machine has none: make one (it says what that means)
[[ -f "$GAME_FOLDER/android/app/src/main/assets/nab-payload.txt" ]] || { echo "no staged payload: run tools/android_payload.py --with-client first" >&2; exit 1; }
as="$GAME_FOLDER/android/app/src/main/assets"
[[ -f "$as/oldunreal.txt" && -f "$as/oudelta-arm64-v8a/Engine.so.oudelta" ]] || { echo "no pinned engine download or no delta (assets/oldunreal.txt, assets/oudelta-arm64-v8a): run tools/android_payload.py --with-client" >&2; exit 1; }
[[ ! -d "$as/fonts" && ! -d "$as/locbase" && ! -f "$as/engine/Default.ini" ]] || { echo "assets of an older payload (469e's fonts, text or Default.ini) are staged: run tools/android_payload.py --with-client again" >&2; exit 1; }
# every library the payload manifest names must be staged (a library step run after android_payload.py can leave the manifest without them)
jnir="$GAME_FOLDER/android/app/src/main/jniLibs"; jni="$jnir/arm64-v8a"; miss=0
while read -r _ lib _; do [[ -f "$jni/$lib" ]] || { echo "payload library missing: $lib" >&2; miss=$((miss + 1)); }; done < "$GAME_FOLDER/android/app/src/main/assets/nab-payload.txt"
[[ $miss == 0 ]] || { echo "$miss payload libraries are not staged: run tools/android_payload.py --with-client again" >&2; exit 1; }
if [[ -d "$jnir/x86_64" ]]; then      # x86_64 too (ChromeOS on Intel/AMD): ANDROID_ABI=x86_64 android-libs.sh, then android_payload.py --abi x86_64
  x="$jnir/x86_64"; xm="$GAME_FOLDER/android/app/src/main/assets/nab-payload-x86_64.txt"
  [[ -f "$xm" ]] || { echo "jniLibs/x86_64 without nab-payload-x86_64.txt: run android_payload.py --abi x86_64" >&2; exit 1; }
  [[ -f "$as/oudelta-x86_64/Engine.so.oudelta" ]] || { echo "jniLibs/x86_64 without assets/oudelta-x86_64: run android_payload.py --abi x86_64" >&2; exit 1; }
  for need in libld_so.so libc_so_6.so libm_so_6.so libnabexe.so libnabgpu.so libaxopengl.so; do [[ -f "$x/$need" ]] || { echo "missing x86_64 $need (ANDROID_ABI=x86_64 android-libs.sh)" >&2; exit 1; }; done
  miss=0; while read -r _ lib _; do [[ -f "$x/$lib" ]] || { echo "x86_64 payload library missing: $lib" >&2; miss=$((miss + 1)); }; done < "$xm"
  [[ $miss == 0 ]] || { echo "$miss x86_64 payload libraries are not staged: run android_payload.py --abi x86_64 again" >&2; exit 1; }
  # the same engine modules for both ABIs: a jniLibs/x86_64 left from an older build (it would ship silently) lacks the newer ones
  mods() { awk '$1 == "mod" {sub(/-(arm64|amd64)$/, "", $3); print $3}' "$1" | sort; }
  d="$(diff <(mods "${xm%-x86_64.txt}.txt") <(mods "$xm"))" || { echo "the x86_64 payload's modules differ from arm64's (< arm64, > x86_64): stage both from this build, or remove jniLibs/x86_64 for an arm64-only APK" >&2; echo "$d" >&2; exit 1; }
fi

variant=Release; sfx=""; [[ "${APK_DEBUG:-0}" == 1 ]] && { variant=Debug; sfx="-debug"; }      # APK_DEBUG=1: a debug build (debug-signed by Gradle, debuggable)
cd "$GAME_FOLDER/android"
JAVA_HOME="$jdk" ANDROID_HOME="$sdk" GRADLE_USER_HOME="$repo/build/gradle-home" ./gradlew --no-daemon -q \
  -PnerfVersionName="$name" -PnerfVersionCode="$code" ${NAB_DEBUG_SUFFIX:+-PnerfDebugSuffix="$NAB_DEBUG_SUFFIX"} :app:assemble${variant}
apk="$GAME_FOLDER/android/app/build/outputs/apk/${variant,,}/app-${variant,,}.apk"
"$GAME_FOLDER/scripts/android-verify-apk.sh" "$apk" | tail -1
"$repo/scripts/check-no-private-paths.sh" "$apk"
# none of OldUnreal's files: the app downloads the patch on the device (EngineSetup.java). The check needs the archives in third_party
# (they are there: android_payload.py compared the engine with them)
ouc="$(mktemp -d)"; unzip -q "$apk" -d "$ouc"; OU_CHECK_STRICT=1 "$repo/scripts/check-no-oldunreal.sh" "$ouc" || { rm -rf "$ouc"; echo "$apk carries OldUnreal files" >&2; exit 1; }; rm -rf "$ouc"
# the signature must be the release key's, and the version the tag's
# (outputs read whole: `tool | grep -q` under pipefail fails whenever grep stops reading before the tool is done, SIGPIPE)
certs="$(JAVA_HOME="$jdk" "$bt/apksigner" verify --print-certs "$apk")"; badging="$("$bt/aapt2" dump badging "$apk")"
[[ "${APK_DEBUG:-0}" == 1 ]] || grep -q "Signer #1 certificate DN: CN=NAB RePumped" <<< "$certs" \
  || { echo "$apk is not signed with the NAB RePumped release key" >&2; exit 1; }
grep -q "versionName='$name'" <<< "$badging" || { echo "$apk does not have version $name" >&2; exit 1; }
grep -q "versionCode='$code'" <<< "$badging" || { echo "$apk does not have version code $code" >&2; exit 1; }
[[ "${APK_DEBUG:-0}" == 1 ]] || { grep -q "application-debuggable" <<< "$badging" && { echo "$apk is debuggable" >&2; exit 1; }; }
abis=arm64; [[ -d "$jnir/x86_64" ]] && abis=arm64-x86_64
out="$repo/build/release/NAB-RePumped-$tag-android-$abis$sfx.apk"; mkdir -p "$(dirname "$out")"; cp -f "$apk" "$out"
echo "$(du -h "$out" | cut -f1)  $out  (version $name, code $code, release-signed)"
