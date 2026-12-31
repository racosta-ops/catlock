#!/bin/sh
# Usage: sudo ./install.sh [part of the keyboard name]
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
cd "$(dirname "$0")"
/usr/bin/python3 -c 'import evdev' 2>/dev/null || {
    echo "python-evdev is missing: sudo apt install python3-evdev" >&2; exit 1; }
if [ ! -e /etc/catlock.conf ] || [ $# -gt 0 ]; then
    printf 'CATLOCK_KEYBOARD="%s"\nCATLOCK_USER="%s"\n' "${1:-}" "${SUDO_USER:-}" > /etc/catlock.conf
fi
install -m755 catlock.py /usr/local/bin/catlock
install -m644 catlock.service /etc/systemd/system/catlock.service
systemctl daemon-reload
systemctl enable catlock
systemctl restart catlock
echo "Installed. Double-tap Esc to lock or unlock."
