#!/bin/sh
set -eu
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
systemctl disable --now catlock || true
rm -f /usr/local/bin/catlock /etc/systemd/system/catlock.service /etc/catlock.conf
systemctl daemon-reload
echo "Removed."
