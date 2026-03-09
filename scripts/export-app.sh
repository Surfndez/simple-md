#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/Build"
ASSETS_DIR="$ROOT_DIR/Assets"
ICON_SOURCE_SVG="$ASSETS_DIR/AppIcon.svg"
ICON_FILE="$ASSETS_DIR/AppIcon.icns"
ICON_SOURCE_PNG="$BUILD_DIR/AppIcon-1024.png"

APP_NAME="SimpleMD"
APP_BUNDLE="$BUILD_DIR/${APP_NAME}.app"
ZIP_BUNDLE="$BUILD_DIR/${APP_NAME}-macOS.zip"
EXECUTABLE_NAME="simple-md"
RELEASE_BINARY="$ROOT_DIR/.build/release/$EXECUTABLE_NAME"
RELEASE_DIR="$(cd "$(dirname "$RELEASE_BINARY")" && pwd -P)"

mkdir -p "$BUILD_DIR" "$ASSETS_DIR"

if [[ ! -f "$ICON_SOURCE_SVG" ]]; then
  echo "Missing icon source: $ICON_SOURCE_SVG"
  exit 1
fi

if [[ ! -f "$ICON_FILE" || "$ICON_SOURCE_SVG" -nt "$ICON_FILE" ]]; then
  echo "Generating app icon from SVG source..."
  qlmanage -t -s 1024 -o "$BUILD_DIR" "$ICON_SOURCE_SVG" >/dev/null 2>&1
  if [[ ! -f "$BUILD_DIR/AppIcon.svg.png" ]]; then
    echo "Failed to rasterize SVG icon source."
    exit 1
  fi
  mv "$BUILD_DIR/AppIcon.svg.png" "$ICON_SOURCE_PNG"

  python3 - "$ICON_SOURCE_PNG" "$ICON_FILE" <<'PY'
from PIL import Image
import sys

source_png = sys.argv[1]
target_icns = sys.argv[2]
img = Image.open(source_png).convert("RGBA")
img.save(target_icns, format="ICNS", sizes=[(16, 16), (32, 32), (64, 64), (128, 128), (256, 256), (512, 512)])
PY

  rm -f "$ICON_SOURCE_PNG"
fi

echo "Building release binary..."
swift build -c release

echo "Creating app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$RELEASE_BINARY" "$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$EXECUTABLE_NAME"
cp "$ICON_FILE" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

echo "Copying SwiftPM resource bundles..."
find "$RELEASE_DIR" -maxdepth 1 -type d -name '*.bundle' -exec cp -R {} "$APP_BUNDLE/Contents/Resources/" \;

cat > "$APP_BUNDLE/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>simple-md</string>
    <key>CFBundleIdentifier</key>
    <string>com.simplemd.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>SimpleMD</string>
    <key>CFBundleDisplayName</key>
    <string>Simple MD</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

plutil -lint "$APP_BUNDLE/Contents/Info.plist" >/dev/null

echo "Creating GitHub release archive..."
rm -f "$ZIP_BUNDLE"
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_BUNDLE"

echo "Done: $APP_BUNDLE"
echo "Archive: $ZIP_BUNDLE"
