#!/bin/bash
# Launcher for the Linux build: read-only game tree next to this script,
# writable state (settings, screenshots, imported game data) in
# ~/.local/share/CS16. On first run, valve/ + cstrike/ are imported once from
# your own Counter-Strike copy: CS16_GAME_DATA, a Steam install, or a folder
# you pick. Extra arguments go to the engine, e.g. `./cs16.sh +connect <ip>:<port>`.
set -e
GAME="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/CS16"
mkdir -p "$DATA/cstrike"

valid() { [ -f "$1/valve/halflife.wad" ] && [ -f "$1/cstrike/liblist.gam" ]; }
ask() { # title message
  if command -v zenity >/dev/null; then zenity --info --title "CS 1.6" --text "$1" 2>/dev/null || true
  elif command -v kdialog >/dev/null; then kdialog --title "CS 1.6" --msgbox "$1" 2>/dev/null || true
  else echo "$1" >&2; fi
}
pick() {
  if command -v zenity >/dev/null; then zenity --file-selection --directory --title "Select your Half-Life folder (contains valve and cstrike)" 2>/dev/null
  elif command -v kdialog >/dev/null; then kdialog --getexistingdirectory "$HOME" 2>/dev/null
  else read -r -p "Path to your Half-Life folder (contains valve and cstrike): " p && echo "$p"; fi
}

if ! valid "$GAME" && ! valid "$DATA"; then
  SRC="${CS16_GAME_DATA:-}"
  if [ -z "$SRC" ]; then
    for d in "$HOME/.steam/steam" "$HOME/.local/share/Steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
      valid "$d/steamapps/common/Half-Life" && SRC="$d/steamapps/common/Half-Life" && break
    done
  fi
  while [ -z "$SRC" ] || ! valid "$SRC"; do
    [ -n "$SRC" ] && ask "That folder does not contain the game files (it needs both a valve and a cstrike folder)."
    ask "CS 1.6 needs the game files from your own copy of Counter-Strike.

Install Counter-Strike in Steam (it downloads even though Steam cannot run it) and start this again, or choose a Half-Life folder copied from any PC — the one containing valve and cstrike."
    SRC="$(pick)" || exit 0
    SRC="${SRC%/}"
    [ -z "$SRC" ] && exit 0
  done
  echo "Importing game files from $SRC ..."
  for mod in valve cstrike; do
    mkdir -p "$DATA/$mod"
    # Valve's own x86 binaries are skipped; the build brings native ones.
    tar -C "$SRC/$mod" --exclude='*.dll' --exclude='*.so' --exclude='./dlls' --exclude='./cl_dlls' \
        --exclude='*.bak' --exclude='./logs' --exclude='.xash_id' -cf - . | tar -C "$DATA/$mod" -xkf - 2>/dev/null || true
  done
fi

[ -f "$DATA/cstrike/userconfig.cfg" ] || cp "$GAME/cstrike/userconfig.cfg" "$DATA/cstrike/"
ln -sf "$GAME/filesystem_stdio.so" "$DATA/filesystem_stdio.so"
cd "$GAME"
export XASH3D_BASEDIR="$DATA" XASH3D_RODIR="$GAME" LD_LIBRARY_PATH="$GAME${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec ./xash3d -game cstrike -console "$@"
