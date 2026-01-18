#!/bin/bash

# Build mc-notch.app

set -e

APP_NAME="mc-notch"
BUNDLE_ID="com.mcnotch.app"
VERSION="1.0.0"

echo "Building $APP_NAME..."

# Build release binary
swift build -c release

# Create app bundle structure
APP_DIR="$APP_NAME.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# Copy binary
cp .build/release/mc-notch "$APP_DIR/Contents/MacOS/"

# Copy icon if exists
if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns "$APP_DIR/Contents/Resources/"
    echo "✓ Added app icon"
fi

# Create Info.plist
cat > "$APP_DIR/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>mc-notch</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>mc-notch needs to control media playback and access now playing information.</string>
    <key>NSCalendarsUsageDescription</key>
    <string>mc-notch needs calendar access to show upcoming events.</string>
</dict>
</plist>
EOF

# Create PkgInfo
echo -n "APPL????" > "$APP_DIR/Contents/PkgInfo"

# Ad-hoc sign the app (fixes "damaged" error)
echo "Signing app..."
codesign --force --deep --sign - "$APP_DIR"

echo ""
echo "✅ Built $APP_DIR"
echo ""
echo "To install:"
echo "  cp -r $APP_DIR /Applications/"
echo ""
echo "To run at login:"
echo "  1. Open System Settings > General > Login Items"
echo "  2. Click + and add mc-notch from Applications"
echo ""
echo "Or run now with:"
echo "  open $APP_DIR"
