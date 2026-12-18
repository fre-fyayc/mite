#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

tools/make_app.sh "dist/Mite Menu.app"

APP="$HOME/Applications/Mite Menu.app"
mkdir -p "$HOME/Applications"

# Quit a running copy first, so open starts the binary just built.
if pgrep -x "Mite Menu" >/dev/null; then
  killall "Mite Menu" || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x "Mite Menu" >/dev/null || break
    sleep 0.2
  done
fi

rm -rf "$APP"
ditto "dist/Mite Menu.app" "$APP"
# Finder and the Login Items list cache icons; touching the bundle makes them look again.
touch "$APP"
open "$APP"
