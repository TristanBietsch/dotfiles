#!/usr/bin/env bash
# build.sh — build Notify.app into notify/build/ (gitignored). `make notify` runs it.
# macOS only; uses built-in tools: swiftc (Command Line Tools), qlmanage, sips, iconutil, codesign.
# Install (owner step): cp -R notify/build/Notify.app ~/Applications/
set -euo pipefail
cd "$(dirname "$0")"
app=build/Notify.app
rm -rf build
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/AppIcon.iconset

swiftc -O -o "$app/Contents/MacOS/notify" Notify.swift
cp Info.plist "$app/Contents/"

qlmanage -t -s 1024 -o build logo.svg >/dev/null
for s in 16 32 128 256 512; do
	sips -z "$s" "$s" build/logo.svg.png --out "build/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
	sips -z $((s * 2)) $((s * 2)) build/logo.svg.png --out "build/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns -o "$app/Contents/Resources/AppIcon.icns" build/AppIcon.iconset

codesign --force --sign - "$app"
echo "built $PWD/$app"
