#!/bin/bash
# Nerf Arena Blast (NAB RePumped, OldUnreal 469e) on macOS: the app's start script (Contents/Resources/launch.sh, run by the
# app's launcher stub tools/macos/launcher.c), packaged by scripts/package-macos.sh.
#
# The engine keeps the player's settings, saves and logs in ~/Library/Application Support/NAB RePumped (the app's executables
# are patched to that name by package-macos.sh). The game's files come from the player's own Nerf Arena Blast folder (System
# with NerfI.u, Maps, Textures, Sounds, and Music if there is one: the retail install or a community pack, copied from a PC):
# remembered from an earlier start, found beside the app (a folder named "Nerf Arena Blast" or NerfArenaBlast), or asked for.
# Its files are linked into the folder above, never copied or changed: System's packages and text (not the ones the app
# brings: our rebuilt Core, Engine, Fire, IpDrv, UWindow, UBrowser, NerfMenu, 469e's Editor and the rest of 469e's), the
# .nrf maps, Textures, Sounds and Music (.umx and the .ogg CD music). The settings of NAB's game types and mutators (CTF.ini,
# KingOfTheHill.ini, ...) are copied there once.
#
#   open "Nerf Arena Blast.app" --args --choose-game-dir     forget the remembered folder and ask again
#   ... --game-dir=DIR                                       use this folder, without asking
# Every other argument goes to the engine (default: the Arena lobby, RR-Amateur).
#
# The settings (Nerf469.ini, User469.ini) are made from the app's templates (tools/release_ini.py macos) at the first
# start; sections a newer app's template has and the player's file lacks are added, nothing else is touched. Choosing another
# renderer in Options sets [NabRePumped.Video] Relaunch=True and quits: the game is started again, in the lobby.
#
# Under RecompLauncher (recomplauncher.json) everything goes into the one folder RECOMPLAUNCHER_DATA names, laid out as on Linux and Windows:
# <data>/game/RePumped is the folder above, and the player profiles (career progress and high scores) are <data>/profile/User469.ini.
# The engine finds its folder through HOME, so it gets <data>/engine-home, where Library/Application Support/NAB RePumped is a link to the former.
# --prepare is the launcher's setup step (scripts/macos/ou-setup.sh): the work below without a window, then <data>/game/setup-done.txt.
contents="$(cd "$(dirname "$0")/.." && pwd)"
appdir="$(dirname "$(dirname "$contents")")"   # the folder the app is in (the setup app, scripts/macos/ou-setup.sh, names its own: --app-dir)
. "$contents/Resources/progress.sh"             # the first start's window (tools/macos/progress.sh)
engine="$contents/MacOS/UnrealTournament"; appsys="$contents/MacOS/System"
data="$HOME/Library/Application Support/NAB RePumped"
rl="${RECOMPLAUNCHER_DATA:-}"; rl="${rl%/}"; prepare=0
[[ -n "$rl" ]] && data="$rl/game/RePumped"
stamp="$data/System/MacGameFolder.txt"; ini="$data/System/Nerf469.ini"; userini="$data/System/User469.ini"
[[ -n "$rl" ]] && userini="$rl/profile/User469.ini"
TITLE="Nerf Arena Blast"

say() {
  [[ $prepare == 1 ]] && { echo "$1"; return 0; }              # (the launcher shows what the step printed last)
  [[ -n "${UEM_TEST_INSERT:-}" ]] && { echo "dialog: ${1:-choose folder}" >&2; return 1; }   # (tests: no dialogs on the screen)
  osascript - "$1" >/dev/null 2>&1 <<'EOF' || echo "$1" >&2
on run argv
  display dialog (item 1 of argv) buttons {"OK"} default button 1 with title "Nerf Arena Blast" with icon caution
end run
EOF
}
# ask_choose <text>: true when the player wants to choose a folder
ask_choose() {
  [[ -n "${UEM_TEST_INSERT:-}" ]] && { echo "dialog: ${1:-choose folder}" >&2; return 1; }   # (tests: no dialogs on the screen)
  osascript - "$1" >/dev/null 2>&1 <<'EOF'
on run argv
  display dialog (item 1 of argv) buttons {"Quit", "Choose Folder…"} default button 2 cancel button 1 with title "Nerf Arena Blast"
end run
EOF
}
choose_folder() {
  [[ -n "${UEM_TEST_INSERT:-}" ]] && { echo "dialog: ${1:-choose folder}" >&2; return 1; }   # (tests: no dialogs on the screen)
  osascript -e 'POSIX path of (choose folder with prompt "Choose your Nerf Arena Blast folder (the one with System, Maps, Textures and Sounds)")' 2>/dev/null
}
# names compare without case, in the shell itself: NAB's System folder has a thousand files, and starting a program for each
# one took most of a minute under Rosetta
shopt -s nocasematch
# ci <dir> <name>: every entry of <dir> named <name> in any case
ci() {
  local e
  for e in "$1"/*; do [[ -e "$e" && "${e##*/}" == "$2" ]] && printf '%s\n' "$e"; done
}
# valid <dir>: a Nerf Arena Blast folder: System with NerfI.u, Maps with RR-Amateur.nrf, Textures, Sounds
valid() {
  local d="${1%/}" sys maps
  [[ -d "$d" && -n "$(ci "$d" textures)" && -n "$(ci "$d" sounds)" ]] || return 1
  sys="$(ci "$d" system | head -1)"; maps="$(ci "$d" maps | head -1)"
  [[ -n "$sys" && -n "$maps" && -n "$(ci "$sys" nerfi.u)" && -n "$(ci "$maps" rr-amateur.nrf)" ]]
}

choose=0; explicit=""; args=()
for a in "$@"; do
  case "$a" in
    --choose-game-dir) choose=1 ;;
    --game-dir=*) explicit="${a#--game-dir=}" ;;
    --prepare) prepare=1; export OU_PLAIN=1 ;;
    --accept-download) ;;                          # (scripts/macos/ou-setup.sh)
    --app-dir=*) appdir="${a#--app-dir=}" ;;
    -psn_*) ;;                                     # (old Finder's process serial number)
    *) args+=("$a") ;;
  esac
done
mkdir -p "$data/System" "$data/Maps" "$data/Textures" "$data/Sounds" "$data/Music" || { say "Cannot create $data."; exit 1; }
if [[ -n "$rl" ]]; then
  support="$rl/engine-home/Library/Application Support"
  mkdir -p "$support" "$rl/profile" && ln -sfn "../../../game/RePumped" "$support/NAB RePumped" || { say "Cannot create $support."; exit 1; }
fi

# ---- the player's game folder
gamedir=""
if [[ -n "$explicit" ]]; then
  gamedir="${explicit%/}"
  valid "$gamedir" || {
    [[ $prepare == 1 ]] && { echo "wrong-input game That folder doesn't have Nerf Arena Blast's files. Choose the one with System, Maps, Textures and Sounds."; exit 1; }
    say "$explicit has no Nerf Arena Blast (System with NerfI.u, Maps with RR-Amateur.nrf, Textures, Sounds)."; exit 1; }
elif [[ $prepare == 1 ]]; then say "No game folder: the setup step needs --game-dir=<folder with System, Maps, Textures and Sounds>."; exit 1; fi
[[ "${OU_CHECK_ONLY:-0}" == 1 ]] && exit 0         # (ou-setup.sh --prepare: only whether the folder is the game)
[[ -z "$gamedir" && $choose == 0 && -f "$stamp" ]] && gamedir="$(head -1 "$stamp")"
if [[ -n "$gamedir" ]] && ! valid "$gamedir"; then gamedir=""; fi
if [[ -z "$gamedir" && $choose == 0 ]]; then
  for b in "Nerf Arena Blast" NerfArenaBlast; do
    beside="$appdir/$b"
    valid "$beside" && { gamedir="$beside"; break; }
  done
fi
if [[ -z "$gamedir" ]]; then
  ask_choose "This app needs your own Nerf Arena Blast (it has no game files).

Choose the folder it is in: the one with System, Maps, Textures and Sounds (the installed game or a community pack, copied from a PC).

Or put that folder beside this app, named \"Nerf Arena Blast\"." || exit 1
  while :; do
    pick="$(choose_folder)" || exit 1
    pick="${pick%/}"
    valid "$pick" && { gamedir="$pick"; break; }
    ask_choose "That folder has no Nerf Arena Blast (System with NerfI.u, Maps with RR-Amateur.nrf, Textures, Sounds). Choose another?" || exit 1
  done
fi

# ---- link its files (again when the folder or this app changed)
version="$(head -1 "$contents/Resources/NABRelease.txt" 2>/dev/null)"
if [[ "$(cat "$stamp" 2>/dev/null)" != "$gamedir
$version" ]]; then
  prog 5 "Linking your game's files"
  for k in System Textures Sounds Music Maps; do find "$data/$k" -maxdepth 1 -type l -delete 2>/dev/null; done
  # the app's own file names: those stay the app's
  have=" $(ls "$appsys" "$contents/MacOS/Textures" 2>/dev/null | tr '\n' ' ') "
  have="${have/ UWindowFonts.utx / }"   # (NAB's own UWindowFonts, as in the Linux and Windows packages)
  link_kind() {   # link_kind <Kind> <extension>...: every such file of the game's <kind> folders, the first one of a name wins
    local kind="$1" src f b e ok; shift
    while IFS= read -r src; do
      for f in "$src"/*; do
        [[ -f "$f" ]] || continue
        b="${f##*/}"; ok=0
        for e in "$@"; do [[ "$b" == *."$e" ]] && ok=1; done
        [[ $ok == 1 && "$have" != *" $b "* ]] || continue
        [[ -e "$data/$kind/$b" || -L "$data/$kind/$b" ]] || ln -s "$f" "$data/$kind/$b"
      done
    done < <(ci "$gamedir" "$kind")
  }
  link_kind System u int; prog 40 "Linking your game's maps"; link_kind Maps nrf; prog 60 "Linking your game's textures, sounds and music"
  link_kind Textures utx; link_kind Sounds uax; link_kind Music umx ogg
  # the larger textures (NabHD.txt, beside its NabHD_* packages) and Nerf-Materials (NabMaterials.txt, beside its NabNrm_* packages)
  # when the game's System folder has them (the full packages of scripts/make-full-packages.sh do): NabCompat reads the two lists from
  # the engine's System folder, which on the Mac is this one
  while IFS= read -r src; do
    for f in "$src"/NabHD.txt "$src"/NabMaterials.txt; do [[ -f "$f" && ! -e "$data/System/${f##*/}" ]] && ln -s "$f" "$data/System/${f##*/}"; done
  done < <(ci "$gamedir" system)
  printf '%s\n%s\n' "$gamedir" "$version" > "$stamp"
fi

# ---- settings
[[ -f "$ini" ]] || cp "$appsys/RePumpedDefault.ini" "$ini" || { say "Could not create $ini."; exit 1; }
# (not in the setup step: RecompLauncher brings a cloud save back only where there is no profile yet)
[[ -f "$userini" || $prepare == 1 ]] || cp "$appsys/RePumpedDefUser.ini" "$userini" || { say "Could not create $userini."; exit 1; }
# sections a newer template has and the player's file lacks: added whole (as the Linux launcher does)
add=$(awk 'NR == FNR { if ($0 ~ /^\[/) { s = tolower($0); sub(/\r$/, "", s); have[s] = 1 } next }
           /^\[/ { s = tolower($0); sub(/\r$/, "", s); take = !(s in have) }
           take' "$ini" "$appsys/RePumpedDefault.ini")
[[ -n "$add" ]] && printf '\r\n%s\n' "$add" >> "$ini"
# NAB's game types' and mutators' own settings files, once
while IFS= read -r sysd; do
  for f in "$sysd"/*.ini "$sysd"/*.INI; do
    [[ -f "$f" ]] || continue; n="${f##*/}"
    case "$n" in nerf.ini|user.ini|default.ini|defuser.ini|detected.ini|running.ini|launch.ini|manifest.ini|vnerf.ini|opengldrv.ini) continue ;; esac
    [[ -e "$data/System/$n" ]] || cp "$f" "$data/System/$n" 2>/dev/null
  done
done < <(ci "$gamedir" system)

if [[ $prepare == 1 ]]; then
  printf '%s\n' "${OU_SETUP_ID:-}" > "$rl/game/setup-done.txt" || { say "Could not write $rl/game/setup-done.txt."; exit 1; }
  echo "progress 1 Ready"; exit 0
fi

# [NabRePumped.Video] Relaunch: read it, or set it to False
relaunch_set() {
  awk 'BEGIN{s=0} /^\[/{s=($0 ~ /^\[NabRePumped\.Video\]/)} s && /^Relaunch=/{print; exit}' "$ini" | grep -qi '^Relaunch=True'
}
relaunch_clear() {
  awk 'BEGIN{s=0} /^\[/{s=($0 ~ /^\[NabRePumped\.Video\]/)} s && /^Relaunch=/{sub(/=.*/, "=False")} {print}' "$ini" > "$ini.mac" &&
    mv -f "$ini.mac" "$ini"
}

[[ -n "${UEM_TEST_INSERT:-}" ]] && export DYLD_INSERT_LIBRARIES="$UEM_TEST_INSERT"   # (tests: /bin/bash drops DYLD_ variables)
[[ ${#args[@]} -eq 0 ]] && args=(RR-Amateur)
prog_done
[[ -n "$rl" ]] && export HOME="$rl/engine-home"      # (the engine's folder: above)
while :; do
  relaunch_clear
  # (quoted: the engine joins its arguments into one command line, and ~/Library/Application Support has a space)
  "$engine" "${args[@]}" "ini=\"$ini\"" "userini=\"$userini\""
  code=$?
  relaunch_set || break
  args=(RR-Amateur)                       # a renderer change restarts in the lobby
done
exit $code
