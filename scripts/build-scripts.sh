#!/usr/bin/env bash
# Compile a tree of UnrealScript packages with OldUnreal's 469e UCC, fully sandboxed.
#
#   scripts/build-scripts.sh [source-root] [packages...]
#   defaults: source-root=src/scripts/nab-on-469e  packages=Core Engine Fire IpDrv UWindow UBrowser
#
# Needs third_party/oldunreal-469e/patch-linux-amd64 (engine + ucc), a pristine export of the
# shipped 469e packages in build/ut469e-shipped (for asset extraction), and writes everything to
# build/ucc469e/ (git-ignored). Compiled packages end up in build/ucc469e/home/.utpg/System/.
#
# Notes learned the hard way:
#  * `ucc make` is a silent no-op if the .u already exists  -> we delete outputs first.
#  * UCC writes into $HOME/.utpg, so HOME is redirected into the work tree.
#  * Compat prompts are answered with `yes Y`.
#  * Canvas.UglyFontScaling is declared const yet assigned in Canvas.Reset(): the compiler rejects
#    that, so the sandbox copy drops `const` (flag only, no layout change).
set -euo pipefail
HOME_REAL="$HOME"
GAME_FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"   # this game's folder (.; the root in the flat release repo)
repo="$GAME_FOLDER"; [[ "$(basename "$(dirname "$GAME_FOLDER")")" == games && -f "$GAME_FOLDER/../../tools/uepkg.py" ]] && repo="$(cd "$GAME_FOLDER/../.." && pwd)"   # shared tools and sources
src="${1:-$GAME_FOLDER/src/scripts/nab-on-469e}"; shift || true
pkgs=("${@:-Core Engine Fire IpDrv UWindow UBrowser}")
read -r -a pkgs <<<"${pkgs[*]}"
patch="$repo/third_party/oldunreal-469e/patch-linux-amd64"
work="$(realpath -m "${WORK_DIR:-$repo/build/ucc469e}")"   # absolute: ucc runs from inside it, and a relative HOME would not reach home/.utpg
[[ -x "$patch/System64/ucc-bin-amd64" || -f "$patch/System64/ucc-bin-amd64" ]] || { echo "missing $patch" >&2; exit 2; }

if [[ ! -d "$work/System64" ]]; then
  mkdir -p "$work"
  cp -r "$patch/System" "$patch/System64" "$patch/SystemLocalized" "$work/"
  chmod +x "$work/System64/ucc-bin-amd64"
fi
rm -rf "$work/home"; mkdir -p "$work/home"
for p in "${pkgs[@]}"; do [[ -f "$patch/System/$p.u" ]] && cp -f "$patch/System/$p.u" "$work/System/$p.u" || true; done   # shipped copies: asset export needs them
for p in "${pkgs[@]}"; do
  rm -rf "$work/$p"; mkdir -p "$work/$p"
  if [[ "$p" == NabCompat ]]; then cp -r "$GAME_FOLDER/src/scripts/nabcompat/Classes" "$work/$p/Classes"
  elif [[ "$p" == NabNrm* ]]; then cp -r "$repo/build/materials/$p/Classes" "$work/$p/Classes"; cp -r "$repo/build/materials/$p/Textures" "$work/$p/Textures"   # generated normal maps (tools/gen_materials.py)
  elif [[ -d "$src/$p/Classes" ]]; then cp -r "$src/$p/Classes" "$work/$p/Classes"
  else mkdir -p "$work/$p/Classes"; echo "note: $p has no sources here (loaded as a prebuilt dependency)"; fi
done
# NAB_BITS=32: build the layout variant for the 32-bit Windows engine (uncomments the "//32:" lines, see Pawn.uc)
if [[ "${NAB_BITS:-64}" == 32 ]]; then sed -i -E 's#^//32:##' "$work"/*/Classes/*.uc; fi
[[ -f "$work/Engine/Classes/Canvas.uc" ]] && sed -i -E 's/^(var) const (int +UglyFontScaling)/\1 \2/' "$work/Engine/Classes/Canvas.uc"

# asset files the #exec import lines need (from the shipped packages)
export HOME="$work/home"
( cd "$work/System64" && timeout -s KILL 20 ./ucc-bin-amd64 help >/dev/null 2>&1 || true )
python3 -I "$repo/tools/extract_assets.py" --tree "$work" --pkgs $(for p in "${pkgs[@]}"; do [[ $p == Engine || $p == UWindow || $p == UBrowser ]] && echo $p; done) \
  | grep -v '^UNRESOLVED' || true

# textures/sounds that exist only inside NAB's own compiled Engine.u (imports from a developer's G: drive)
game="${NAB_GAME_DIR:-$HOME_REAL/Games/Nerf Arena Blast}"
if [[ -f "$game/System/Engine.u" ]]; then
  python3 -I "$repo/tools/uepkg_assets.py" export "$game/System/Engine.u" "$work/Engine/NabAssets" | tail -1
  python3 -I "$repo/tools/uepkg_mesh.py" export "$game/System/Engine.u" "$work/Engine/NabAssets" | tail -1
fi
# Engine's Small/Med/Large/BigFont (Canvas.uc #exec Font Import): an exported page texture has lost the 255-outlined glyph
# cells the importer looks for, so it compiled into fonts whose characters are all 0x0 (nothing drawn, e.g. the scores in
# the HUD's ovals). Rebuild importable pages from the shipped font objects: NAB's own fonts (they replaced Unreal's, and
# its HUD and scoreboards were laid out with them), else 469e's.
if [[ " ${pkgs[*]} " == *" Engine "* ]]; then
  fontsrc="$work/System/Engine.u"; [[ -f "$game/System/Engine.u" ]] && fontsrc="$game/System/Engine.u"
  python3 -I "$repo/tools/uepkg_assets.py" fonts "$fontsrc" "$work/Engine/Textures" | tail -1
fi
# NAB's own sound/texture packages (read-only links) so Sound'Pkg.Group.Name' references resolve
if [[ -d "$game/Sounds" ]]; then for d in "$work" "$HOME/.utpg"; do ln -sfn "$game/Sounds" "$d/Sounds"; ln -sfn "$game/Textures" "$d/Textures"; done; fi
for p in "${pkgs[@]}"; do rm -f "$work/System/$p.u"; done   # only after the export above needed them
ini="$HOME/.utpg/System/UnrealTournament.ini"
python3 - "$ini" "${pkgs[@]}" <<'EOF'
import sys
p, keep = sys.argv[1], sys.argv[2:]
t = open(p, encoding="latin-1").read(); out = []; done = False
for l in t.split("\n"):
    if l.startswith("EditPackages="):
        if not done: out += [f"EditPackages={k}" for k in keep]; done = True
        continue
    out.append(l)
open(p, "w", encoding="latin-1", newline="").write("\n".join(out))
EOF
rm -f "$HOME/.utpg/System/"*.u
# NAB's own compiled packages (COPIES, never links: UCC must not be able to write through to the install)
# so NabCompat can reference NerfI / NerfWeapon classes
if [[ " ${pkgs[*]} " == *" NabCompat "* && -d "$game/System" ]]; then
  for f in "$game"/System/*.u; do
    n="$(basename "$f" .u)"
    case "$n" in Core|Engine|Fire|IpDrv|UWindow|UBrowser|Editor) continue;; esac
    [[ -d "$src/$n/Classes" ]] && continue          # compiled from source in this tree: must not exist yet
    for d in "$HOME/.utpg/System" "$work/System"; do [[ -e "$d/$n.u" ]] || cp "$f" "$d/$n.u"; done
  done
fi
cd "$work/System64"
yes Y | timeout -s KILL 300 ./ucc-bin-amd64 make -all > "$work/make.log" 2>&1 || true
echo "parsed: $(grep -c '^Parsing' "$work/make.log")  compiled: $(grep -c '^Compiling' "$work/make.log")"
grep -E ' Error|Critical|Success' "$work/make.log" | cut -c1-220 || true
echo "warnings: $(grep -c ' Warning, ' "$work/make.log")  (log: build/ucc469e/make.log)"
