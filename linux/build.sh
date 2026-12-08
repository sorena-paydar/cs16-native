#!/bin/bash
# Build the Linux player tarball(s) into dist/ — works on any machine with
# Docker (buildx). With no argument it builds for the machine's own
# architecture; pass platforms to cross-build under emulation (slow):
#
#   linux/build.sh                          # native
#   linux/build.sh linux/amd64 linux/arm64  # both
#
# Output: dist/CS16-linux-<amd64|arm64>.tar.gz — engine only, no Valve data,
# safe to publish. Extract and run ./cs16.sh (see the launcher for details).
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(cd .. && pwd)"

# The in-game defaults live in src/setup.rs; pull them out rather than copy.
CFG="$(mktemp -d)"
trap 'rm -rf "$CFG"' EXIT
awk '/USERCONFIG: &str = r#"/ {on=1; sub(/.*r#"/, ""); if ($0 != "") print; next}
     on && /^"#;/ {exit}
     on {print}' ../src/setup.rs > "$CFG/userconfig.cfg"
[ -s "$CFG/userconfig.cfg" ] || { echo "could not extract USERCONFIG from src/setup.rs" >&2; exit 1; }

PLATFORMS=("$@")
[ ${#PLATFORMS[@]} -eq 0 ] && PLATFORMS=("")
mkdir -p "$ROOT/dist"
for p in "${PLATFORMS[@]}"; do
  docker buildx build ${p:+--platform "$p"} --target out \
    --build-context cfg="$CFG" \
    --output "type=local,dest=$ROOT/dist" .
done
ls -lh "$ROOT"/dist/CS16-linux-*.tar.gz
