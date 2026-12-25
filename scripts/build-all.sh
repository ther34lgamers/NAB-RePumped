#!/usr/bin/env bash
# Build every script package the runtime needs: the merged base packages, the NAB compat packages and the generated normal-map
# packages (NabNrm0..N from tools/gen_materials.py). Output: build/ucc469e/home/.utpg/System/*.u; then copies the results to
# build/out-merged (what scripts/setup-runtime.sh installs).
#   scripts/build-all.sh            (NAB_BITS=32 builds the 32-bit Windows variant; see build-scripts.sh)
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
nrm=(); for d in "$repo"/build/materials/NabNrm*; do [[ -d "$d" ]] && nrm+=("$(basename "$d")"); done
"$GAME_FOLDER/scripts/build-scripts.sh" "$GAME_FOLDER/src/scripts/nab-on-469e" Core Engine Fire IpDrv UWindow UBrowser NerfI NerfWeapon NabCompat NerfMenu "${nrm[@]}"
out="$repo/build/out-merged"; [[ "${NAB_BITS:-64}" == 32 ]] && out="$repo/build/out-merged-32"; mkdir -p "$out"
work="${WORK_DIR:-$repo/build/ucc469e}"
for n in Core Engine Fire IpDrv UWindow UBrowser NerfMenu NabCompat "${nrm[@]}"; do cp -f "$work/home/.utpg/System/$n.u" "$out/$n.u"; done
echo "copied packages to $out"
