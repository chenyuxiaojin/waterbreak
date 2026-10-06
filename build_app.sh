#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$ROOT/.build/release"
APP_DIR="$ROOT/WaterBreak.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
MODULE_CACHE="$ROOT/.build/module-cache"

mkdir -p "$BUILD_DIR" "$MODULE_CACHE"
swiftc \
  -swift-version 6 \
  -parse-as-library \
  -module-cache-path "$MODULE_CACHE" \
  -o "$BUILD_DIR/WaterBreak" \
  "$ROOT/Sources/WaterBreak/main.swift" \
  "$ROOT/Sources/WaterBreak/BreakClock.swift" \
  -framework AppKit \
  -framework ServiceManagement

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BUILD_DIR/WaterBreak" "$MACOS_DIR/WaterBreak"
chmod +x "$MACOS_DIR/WaterBreak"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDisplayName</key>
	<string>喝水站立提醒</string>
	<key>CFBundleExecutable</key>
	<string>WaterBreak</string>
	<key>CFBundleIdentifier</key>
	<string>com.chenhuajin.waterbreak</string>
	<key>CFBundleName</key>
	<string>WaterBreak</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>1.0.0</string>
	<key>CFBundleVersion</key>
	<string>1</string>
	<key>LSMinimumSystemVersion</key>
	<string>13.0</string>
	<key>LSUIElement</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "Built: $APP_DIR"
