#!/bin/sh
# Builds and installs for the current user. Do not use sudo.
set -eu
[ "$(id -u)" != 0 ] || { echo "run without sudo" >&2; exit 1; }
cd "$(dirname "$0")"
./build.sh
label=io.github.racosta-ops.catlock
bin="$HOME/Library/Application Support/catlock/catlock"
plist="$HOME/Library/LaunchAgents/$label.plist"
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null && sleep 1 || true
mkdir -p "$(dirname "$bin")" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
rm -f "$bin"
cp build/catlock "$bin"
cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>$label</string>
    <key>ProgramArguments</key><array><string>$bin</string></array>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><true/>
    <key>LimitLoadToSessionType</key><string>Aqua</string>
    <key>StandardOutPath</key><string>$HOME/Library/Logs/catlock.log</string>
    <key>StandardErrorPath</key><string>$HOME/Library/Logs/catlock.log</string>
</dict>
</plist>
EOF
plutil -lint "$plist"
launchctl bootstrap "gui/$(id -u)" "$plist"
echo "Installed. Allow catlock in System Settings > Privacy & Security > Accessibility."
