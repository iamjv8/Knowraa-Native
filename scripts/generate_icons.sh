#!/bin/bash
set -e

SOURCE=$1
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ICONSET="$ROOT/KnowraaDesktop.iconset"
DEST="$ROOT/KnowraaDesktop/KnowraaDesktop/Assets.xcassets/AppIcon.appiconset"

if [[ -z "$SOURCE" || ! -f "$SOURCE" ]]; then
  echo "Usage: $0 <1024x1024-source.png>"
  exit 1
fi

mkdir -p "$ICONSET"

sizes=(16 32 64 128 256 512 1024)
for size in "${sizes[@]}"; do
  sips -z $size $size "$SOURCE" --out "$ICONSET/icon_${size}x${size}.png"
  double=$((size * 2))
  sips -z $double $double "$SOURCE" --out "$ICONSET/icon_${size}x${size}@2x.png"
done

iconutil -c icns "$ICONSET"
mv "$ROOT/KnowraaDesktop.icns" "$DEST/"

# Copy the 10 PNGs required by AppIcon.appiconset/Contents.json
required=(
  icon_16x16.png
  icon_16x16@2x.png
  icon_32x32.png
  icon_32x32@2x.png
  icon_128x128.png
  icon_128x128@2x.png
  icon_256x256.png
  icon_256x256@2x.png
  icon_512x512.png
  icon_512x512@2x.png
)
for png in "${required[@]}"; do
  cp "$ICONSET/$png" "$DEST/$png"
done

rm -rf "$ICONSET"

echo "✓ App icon generated"
