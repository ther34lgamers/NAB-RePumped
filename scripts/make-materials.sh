#!/usr/bin/env bash
# Nerf Arena Blast materials (normal maps and reflections), made from your own game's textures or from an upscaled texture set;
# MATERIALS.md says how to install them.
#   scripts/make-materials.sh [--game-dir DIR] [--hd SET [--hd-up N]] [--install DIR]
#     --game-dir DIR   your Nerf Arena Blast folder (default NAB_GAME_DIR, else ~/Games/Nerf Arena Blast): retail textures read from it
#     --hd SET         an upscaled texture set: a folder of pictures named Package.Group.Name.png, of texture packages (the originals'
#                      names, or NabHD_*.u) or the work folder of tools/gen_hd.py. The normal maps are made from its larger pictures
#                      (at N times the original's size, default 2); textures it lacks keep the retail ones' maps. Without --hd: the
#                      retail textures only
#     --install DIR    also copy the result into DIR/System (a Nerf Arena Blast folder; older NabNrm packages there are replaced)
# Needs python3 with NumPy, SciPy and Pillow, and what scripts/fetch-deps.sh fetches (the engine's script compiler). Makes
#   build/out-merged/NabNrm*.u (and NabNrmHD*.u)     the normal maps, as script packages
#   build/materials/System/NabMaterials.txt          the table the engine reads
# Everything made is derived from the game's textures: for your own use, never to be published.
set -euo pipefail
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"
hd=(); installs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --game-dir) NAB_GAME_DIR="${2:?--game-dir needs a folder}"; shift 2 ;;
    --hd) [[ -d "${2:-}" ]] || { echo "--hd: no such folder: ${2:-}" >&2; exit 2; }; hd+=(--hd "$2"); shift 2 ;;
    --hd-up) hd+=(--hd-up "${2:?--hd-up needs 1, 2 or 4}"); shift 2 ;;
    --install) [[ -d "${2:-}/System" ]] || { echo "--install: no System folder in '${2:-}'" >&2; exit 2; }; installs+=("$2"); shift 2 ;;
    *) sed -n '2,/^set -/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
  esac
done
export NAB_GAME_DIR="${NAB_GAME_DIR:-$HOME/Games/Nerf Arena Blast}"
[[ -d "$NAB_GAME_DIR/Textures" ]] || { echo "no Nerf Arena Blast install at $NAB_GAME_DIR (--game-dir): the folder with System, Maps, Textures" >&2; exit 2; }
python3 -c 'import numpy, scipy, PIL' 2> /dev/null || { echo "python3 needs NumPy, SciPy and Pillow (Debian/Ubuntu: sudo apt install python3-numpy python3-scipy python3-pil)" >&2; exit 2; }
python3 -I "$repo/tools/gen_materials.py" generate --game "$NAB_GAME_DIR" --out "$repo/build/materials" ${hd[@]+"${hd[@]}"}
rm -f "$repo"/build/out-merged/NabNrm*.u                     # (the packages of an earlier run: another set, other logos)
"$GAME_FOLDER/scripts/build-all.sh"
for d in ${installs[@]+"${installs[@]}"}; do
  rm -f "$d"/System/NabNrm*.u; cp "$repo"/build/out-merged/NabNrm*.u "$repo/build/materials/System/NabMaterials.txt" "$d/System/"; echo "installed into $d/System"
done
echo; echo "Made: $repo/build/out-merged/NabNrm*.u and $repo/build/materials/System/NabMaterials.txt (MATERIALS.md: where they go)"
