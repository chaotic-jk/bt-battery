#!/bin/bash
# BT Battery — inštalátor
# Použitie: curl -fsSL https://raw.githubusercontent.com/chaotic-jk/bt-battery/main/install.sh | bash
set -euo pipefail

REPO="chaotic-jk/bt-battery"
APP_NAME="BT Battery.app"

echo "🔋 BT Battery — inštalácia"

# 1. Xcode Command Line Tools (kompilátor)
if ! xcode-select -p >/dev/null 2>&1; then
    echo "⚠️  Chýbajú Xcode Command Line Tools — macOS ich teraz ponúkne nainštalovať."
    xcode-select --install || true
    echo "➡️  Po dokončení ich inštalácie spusti tento príkaz ešte raz."
    exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 2. Stiahnutie zdrojového kódu
echo "⬇️  Sťahujem zdrojový kód…"
curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP" --strip-components=1

# 3. Lokálna kompilácia (vďaka nej Gatekeeper appku neblokuje)
echo "🔨 Kompilujem…"
cd "$TMP"
./build.sh >/dev/null

# 4. Inštalácia do Applications
DEST="/Applications"
[ -w "$DEST" ] || DEST="$HOME/Applications"
mkdir -p "$DEST"

pkill -f "BT Battery.app/Contents/MacOS" 2>/dev/null || true
rm -rf "$DEST/$APP_NAME"
mv "$APP_NAME" "$DEST/"

# 5. Spustenie
open "$DEST/$APP_NAME"

echo "✅ Hotovo! BT Battery beží — pozri hore do menu baru."
echo "💡 Automatické spúšťanie po štarte Macu: Nastavenia systému → Všeobecné → Prihlasovacie položky → pridaj BT Battery."
