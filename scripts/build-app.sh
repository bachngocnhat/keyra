#!/bin/zsh
# Builds Keyra.app in .build/app from the Swift package.
# Usage: scripts/build-app.sh [signing identity]
# Without an identity the app is signed ad hoc, which is enough to run it on this Mac.
set -euo pipefail

cd "$(dirname "$0")/.."
IDENTITY="${1:--}"
VERSION="$(git describe --tags --always 2>/dev/null || echo 1.0)"
APP=".build/app/Keyra.app"

swift build -c release --product Keyra
BIN="$(swift build -c release --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Keyra" "$APP/Contents/MacOS/Keyra"
# The tuxedo cat; redraw it with scripts/make-icon.sh.
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Keyra</string>
    <key>CFBundleDisplayName</key><string>Keyra</string>
    <key>CFBundleIdentifier</key><string>app.keyra.Keyra</string>
    <key>CFBundleExecutable</key><string>Keyra</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${VERSION}</string>
    <key>CFBundleDevelopmentRegion</key><string>vi</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign "$IDENTITY" --options runtime "$APP"
echo "Built $APP"
