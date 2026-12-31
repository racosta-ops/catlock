#!/bin/sh
set -eu
label=io.github.racosta-ops.catlock
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$label.plist" "$HOME/Library/Logs/catlock.log"
rm -rf "$HOME/Library/Application Support/catlock"
echo "Removed. You can also delete catlock from the Accessibility list."
