#!/bin/sh
# Builds a universal (Intel + Apple Silicon) binary at macos/build/catlock
set -eu
cd "$(dirname "$0")"
command -v swiftc >/dev/null || { echo "missing compiler: xcode-select --install" >&2; exit 1; }
mkdir -p build
for arch in x86_64 arm64; do
    swiftc -O -target "$arch-apple-macos11" main.swift -o "build/catlock-$arch"
done
lipo -create build/catlock-x86_64 build/catlock-arm64 -output build/catlock
codesign --force -s - --identifier io.github.racosta-ops.catlock build/catlock
lipo -archs build/catlock
