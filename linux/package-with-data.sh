#!/bin/bash
# Bake your own Counter-Strike game data into the Linux tarballs, like the
# default macOS DMG: dist/CS16-linux-<arch>.tar.gz (from build.sh) plus
# ../game/{valve,cstrike} -> dist/CS16-linux-<arch>-with-data.tar.gz (~0.5 GB),
# which starts with no first-run import.
#
# That file contains Valve's files: share it privately, never publish it.
#
#   linux/package-with-data.sh [amd64] [arm64]     # default: every tarball in dist/
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME="$ROOT/../game"
for mod in valve cstrike; do
  [ -f "$GAME/valve/halflife.wad" ] && [ -f "$GAME/cstrike/liblist.gam" ] || { echo "no game data in $GAME (needs valve/ and cstrike/)" >&2; exit 1; }
done

ARCHS=("$@")
[ ${#ARCHS[@]} -eq 0 ] && ARCHS=(amd64 arm64)
for arch in "${ARCHS[@]}"; do
  src="$ROOT/dist/CS16-linux-$arch.tar.gz"
  [ -f "$src" ] || { echo "missing $src — run linux/build.sh first" >&2; exit 1; }
  work="$(mktemp -d)"
  tar -xzf "$src" -C "$work"
  for mod in valve cstrike; do
    mkdir -p "$work/CS16/$mod"
    # Valve's own x86/Windows binaries are skipped; the build brings native ones.
    # -k keeps our files (extras.pk3, userconfig.cfg, dlls/) over Valve's.
    tar -C "$GAME/$mod" --exclude='*.dll' --exclude='*.so' --exclude='./dlls' --exclude='./cl_dlls' \
        --exclude='*.bak' --exclude='./logs' --exclude='.xash_id' -cf - . | tar -C "$work/CS16/$mod" -xkf - 2>/dev/null || true
  done
  out="$ROOT/dist/CS16-linux-$arch-with-data.tar.gz"
  tar -C "$work" -czf "$out" CS16
  rm -rf "$work"
  ls -lh "$out"
done
echo "Contains Valve's game files — share privately, never publish it."
