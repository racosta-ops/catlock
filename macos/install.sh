#!/bin/sh
# Builds catlock and installs it in /Applications. Do not use sudo.
set -eu
[ "$(id -u)" != 0 ] || { echo "run without sudo" >&2; exit 1; }
cd "$(dirname "$0")"
./build.sh
# Remove the background agent used before catlock was an app
old=io.github.racosta-ops.catlock
launchctl bootout "gui/$(id -u)/$old" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$old.plist"
rm -rf "$HOME/Library/Application Support/catlock"
pkill -x catlock && sleep 1 || true
rm -rf /Applications/catlock.app
cp -R build/catlock.app /Applications/
open /Applications/catlock.app
echo "Installed. Allow catlock in System Settings > Privacy & Security > Accessibility."
