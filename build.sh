#!/bin/zsh
# Skompiluje main.swift a zabalí ho do BT Battery.app
set -e
cd "$(dirname "$0")"

APP="BT Battery.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"

swiftc -O main.swift -o "$APP/Contents/MacOS/BT Battery" \
    -framework AppKit

codesign --force --sign - "$APP"
echo "Hotovo: $PWD/$APP"
