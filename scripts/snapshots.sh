#!/bin/bash
# Draws Pyro's pages to PNGs using throwaway data. Usage: scripts/snapshots.sh <folder> [section,section]
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:?folder needed}"
DATA="$(mktemp -d)"
trap 'rm -rf "$DATA"' EXIT
scripts/sample-data.sh "$DATA"
swift build 2>&1 | grep -E "error:|Build complete"
if [[ -n "${2:-}" ]]; then export PYRO_SECTIONS="$2"; fi
PYRO_DATA_DIR="$DATA" PYRO_SNAPSHOTS="$OUT" .build/debug/Pyro
