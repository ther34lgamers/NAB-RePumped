#!/usr/bin/env bash
# Nerf Arena Blast (NAB RePumped, OldUnreal 469e engine): launcher of the Linux release package (scripts/package-release.sh).
# Double-click "Nerf Arena Blast.desktop" (or this script), or run it from a terminal:
#   ./NerfArenaBlast.sh [map or URL] [engine options]      no map = the Amateur Arena lobby
# It checks that NAB's own files were copied into this folder, creates the settings files on the first start
# (RePumped/<binaries>/../System/Nerf469.ini, User469.ini), starts the engine and starts it again when another renderer was
# picked in Options > General (the menu sets [NabRePumped.Video] Relaunch=True and quits).
set -uo pipefail
root="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
case "$(uname -m)" in
  x86_64|amd64)  bindir=System64;    exe=ut-bin-amd64 ;;
  aarch64|arm64) bindir=SystemARM64; exe=ut-bin-arm64 ;;
  *) bindir=""; exe="" ;;
esac
log="$root/RePumped/launcher.log"

# a message the player sees whether the game was started from a terminal or by double-clicking
say() {
  echo "$1" >&2
  [[ -t 2 ]] && return 0
  if command -v zenity >/dev/null 2>&1; then zenity --error --title="Nerf Arena Blast" --no-wrap --text="$1" 2>/dev/null
  elif command -v kdialog >/dev/null 2>&1; then kdialog --title "Nerf Arena Blast" --error "$1" 2>/dev/null
  elif command -v xmessage >/dev/null 2>&1; then xmessage -center "$1" 2>/dev/null
  elif command -v notify-send >/dev/null 2>&1; then notify-send "Nerf Arena Blast" "$1"
  fi
}

if [[ -z "$bindir" || ! -x "$root/RePumped/$bindir/$exe" ]]; then
  say "This package has no engine for this computer ($(uname -m)).
The Linux packages are for x86-64 (linux-amd64) and ARM64 (linux-arm64): use the matching one, extracted with its folders."
  exit 1
fi
if [[ ! -f "$root/System/NerfI.u" || ! -f "$root/Maps/RR-Amateur.nrf" || ! -d "$root/Textures" || ! -d "$root/Sounds" ]]; then
  say "Nerf Arena Blast's game files were not found.

Copy the System, Maps, Sounds, Textures and Help folders (and Music, if there is one)
from your Nerf Arena Blast installation or community pack into this folder:

$root

Then start the game again."
  exit 1
fi
missing=""
ldc="$(command -v ldconfig || ls /sbin/ldconfig /usr/sbin/ldconfig 2>/dev/null | head -1)"   # not on a user's PATH on Debian
if [[ -n "$ldc" ]]; then
  libs="$("$ldc" -p 2>/dev/null)"           # (not piped into grep -q: with pipefail, its early exit fails the pipeline)
  for lib in libSDL2-2.0.so.0 libopenal.so.1; do
    [[ "$libs" == *"$lib"* ]] || missing+=" $lib"
  done
fi
if [[ -n "$missing" ]]; then
  say "Missing system libraries:$missing

Install SDL2 and OpenAL with your package manager, for example:
  Debian/Ubuntu: sudo apt install libsdl2-2.0-0 libopenal1
  Fedora:        sudo dnf install SDL2 openal-soft
  Arch:          sudo pacman -S sdl2 openal"
  exit 1
fi

sys="$root/RePumped/System"; ini="$sys/Nerf469.ini"; userini="$sys/User469.ini"; userarg=../System/User469.ini
# Under RecompLauncher the player profiles (career progress and high scores are in User469.ini, not in a saved game) have a folder of
# their own, <data>/profile, the same one on Windows: that is what its backups and cloud saves copy (recomplauncher.json, "saves").
if [[ -n "${RECOMPLAUNCHER_DATA:-}" && "$root" -ef "$RECOMPLAUNCHER_DATA/game" ]]; then
  userini="$root/../profile/User469.ini"; userarg=../../../profile/User469.ini; mkdir -p "$root/../profile"
  [[ -f "$userini" || ! -f "$sys/User469.ini" ]] || cp "$sys/User469.ini" "$userini"      # (from a zip install in the game folder: AppRun)
fi
# The releases before the project became NAB RePumped kept settings and saved games in NextGen/. When this install has no
# settings yet and that folder has, carry them over once (the menu's section renamed); the new package's own files win.
old="$root/NextGen"
if [[ ! -f "$ini" && -f "$old/System/Nerf469.ini" ]]; then
  sed -e 's/^\[NabNextGen\.Video\]/[NabRePumped.Video]/' -e 's#NextGen/#RePumped/#g' "$old/System/Nerf469.ini" > "$ini"
  keep() { [[ -e "$1" && ! -e "$2" ]] && cp -r "$1" "$2" 2>/dev/null; return 0; }      # copy unless already there
  keep "$old/System/User469.ini" "$userini"
  for f in "$old/$bindir"/*.ini; do keep "$f" "$root/RePumped/$bindir/${f##*/}"; done
  if [[ -d "$old/Save" ]]; then mkdir -p "$root/RePumped/Save"; for f in "$old/Save"/*; do keep "$f" "$root/RePumped/Save/${f##*/}"; done; fi
fi
[[ -f "$ini" ]] || cp "$sys/RePumpedDefault.ini" "$ini" || { say "Could not create $ini: is the game folder writable?"; exit 1; }
[[ -f "$userini" ]] || cp "$sys/RePumpedDefUser.ini" "$userini" || { say "Could not create $userini: is the game folder writable?"; exit 1; }
# Settings a newer package's template has and this install's settings file lacks (a section added in a later release, e.g. the
# PDA Botmatch screen's TimeLimit that lobby matches use): append those whole sections from the template. Sections the file
# already has are never touched, so the player's settings stay; section names compare without case, as the engine's do.
add_missing_sections() {      # <template> <settings file>
  local add; add="$(mktemp)" || return 0
  awk 'NR == FNR { if ($0 ~ /^\[/) { s = tolower($0); sub(/\r$/, "", s); have[s] = 1 } next }
       /^\[/ { s = tolower($0); sub(/\r$/, "", s); take = !(s in have) }
       take' "$2" "$1" > "$add" 2>/dev/null
  [[ -s "$add" ]] && { printf '\r\n'; cat "$add"; } >> "$2"
  rm -f "$add"
}
add_missing_sections "$sys/RePumpedDefault.ini" "$ini"
# NAB's game types and mutators keep their settings in their own ini files (CTF.ini, KingOfTheHill.ini, the arena mutators'
# inis, ...: config(<Name>) classes). The engine reads those from its own folder, not from System: copy the player's ones
# there when missing (an existing copy, with the player's changes, is never overwritten). The main settings files stay.
for f in "$root"/System/*.ini; do
  [[ -f "$f" ]] || continue; n="${f##*/}"
  case "${n,,}" in nerf.ini|user.ini|default.ini|defuser.ini|detected.ini|running.ini|launch.ini|manifest.ini|vnerf.ini|opengldrv.ini) continue ;; esac
  [[ -e "$root/RePumped/$bindir/$n" ]] || cp "$f" "$root/RePumped/$bindir/$n" 2>/dev/null
done

# [NabRePumped.Video] Relaunch: read it, or set it to False
relaunch_set() {
  awk 'BEGIN{s=0} /^\[/{s=($0 ~ /^\[NabRePumped\.Video\]/)} s && /^Relaunch=/{print; exit}' "$ini" | grep -qi '^Relaunch=True'
}
relaunch_clear() { sed -i '/^\[NabRePumped\.Video\]/,/^\[/ s/^Relaunch=.*/Relaunch=False/' "$ini"; }

args=("$@"); [[ ${#args[@]} -eq 0 ]] && args=(RR-Amateur)
cd "$root/RePumped/$bindir" || exit 1
while :; do
  relaunch_clear
  # -nohomedir: settings, logs and saves stay in the game folder (not ~/.utpg). -NoForceSDLDrv: 469e's Linux engine would
  # otherwise replace the software renderer (SoftDrv, a "Windows" device to it) with OpenGL; the ini already names SDLDrv and
  # ALAudio, the other things that switch corrects.
  "./$exe" "${args[@]}" ini=../System/Nerf469.ini userini="$userarg" -nohomedir -NoForceSDLDrv >"$log" 2>&1
  code=$?
  relaunch_set || break
  args=(RR-Amateur)                       # a renderer change restarts in the lobby
done
if [[ $code -ne 0 ]]; then
  say "The game stopped with an error (exit code $code).
The log is in $log"
fi
exit $code
