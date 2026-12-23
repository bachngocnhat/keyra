#!/bin/zsh
# Draws the app icon (AppIconView) and packs it as Resources/AppIcon.icns.
# Run again after changing the cat or the icon drawing.
set -euo pipefail

cd "$(dirname "$0")/.."
swift build --product Keyra
WORK="$(mktemp -d)"
KEYRA_SNAPSHOTS="$WORK" KEYRA_SNAPSHOT_MASCOT=1 "$(swift build --show-bin-path)/Keyra"
SET="$WORK/AppIcon.iconset"
mkdir -p "$SET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$WORK/icon.png" --out "$SET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$WORK/icon.png" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o Resources/AppIcon.icns
rm -rf "$WORK"
echo "Wrote Resources/AppIcon.icns"
