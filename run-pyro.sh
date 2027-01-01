#!/bin/bash
# Builds Pyro and opens it.
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then echo 'Pyro requires macOS.' >&2; exit 1; fi
swift build -c release
APP="$PWD/.build/Pyro.app"
bash scripts/bundle.sh "$(swift build -c release --show-bin-path)/Pyro" "$APP"
open "$APP"
echo "Pyro launched from $APP. Quit Pyro from its menu before rebuilding."
