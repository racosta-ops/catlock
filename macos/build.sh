#!/bin/sh
# Builds a universal (Intel + Apple Silicon) macos/build/catlock.app and catlock.dmg
set -eu
cd "$(dirname "$0")"
command -v swiftc >/dev/null || { echo "missing compiler: xcode-select --install" >&2; exit 1; }
rm -rf build
app=build/catlock.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/catlock.iconset build/dmg

swiftc -O -target x86_64-apple-macos11 main.swift -o build/catlock-x86_64 &
intel=$!
swiftc -O -target arm64-apple-macos11 main.swift -o build/catlock-arm64
wait "$intel"
lipo -create build/catlock-x86_64 build/catlock-arm64 -output "$app/Contents/MacOS/catlock"

for s in 16 32 128 256 512; do
    sips -z $s $s ../assets/logo.png --out "build/catlock.iconset/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) ../assets/logo.png --out "build/catlock.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns build/catlock.iconset -o "$app/Contents/Resources/catlock.icns"
cp Info.plist "$app/Contents/Info.plist"
codesign --force -s - "$app"

cp -R "$app" build/dmg/
ln -s /Applications build/dmg/Applications
# hdiutil sometimes fails with "Resource busy", so allow a few tries
n=0
until hdiutil create -volname catlock -srcfolder build/dmg -format UDZO -ov build/catlock.dmg; do
    n=$((n + 1)); [ $n -lt 4 ] || exit 1; sleep 3
done
