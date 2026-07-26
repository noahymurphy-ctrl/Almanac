#!/bin/zsh
# Builds Almanac.app from the Swift package and drops it in the project root.
set -e
cd "$(dirname "$0")/.."

swift build -c release

APP="Almanac.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/Almanac "$APP/Contents/MacOS/Almanac"
cp scripts/mail_bridge.py "$APP/Contents/Resources/mail_bridge.py"
cp Resources/mail_send.applescript "$APP/Contents/Resources/mail_send.applescript"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Almanac</string>
    <key>CFBundleIdentifier</key><string>com.noahmurphy.almanac</string>
    <key>CFBundleName</key><string>Almanac</string>
    <key>CFBundleDisplayName</key><string>Almanac</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>ATSApplicationFontsPath</key><string>Fonts</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSCalendarsFullAccessUsageDescription</key>
    <string>Almanac includes today's calendar in your morning brief.</string>
    <key>NSRemindersFullAccessUsageDescription</key>
    <string>Almanac includes reminders due today — and anything overdue — in your morning brief.</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>Almanac asks Mail to send your morning brief when Gmail isn't connected directly.</string>
    <key>NSHumanReadableCopyright</key><string>Built with Claude Code.</string>
</dict>
</plist>
PLIST

# App icon
if [ ! -f "Resources/AppIcon.icns" ]; then
    ICONSET=$(mktemp -d)/AppIcon.iconset
    mkdir -p "$ICONSET" Resources
    swift scripts/make_icon.swift "$ICONSET"
    iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# Carbide fonts (Barlow Condensed / IBM Plex Mono)
if [ -d "Resources/Fonts" ]; then
    mkdir -p "$APP/Contents/Resources/Fonts"
    cp Resources/Fonts/*.ttf "$APP/Contents/Resources/Fonts/"
fi

# Prefer a stable Apple Development identity so TCC grants survive rebuilds.
IDENTITY=$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/{print $2; exit}')
if [ -n "$IDENTITY" ]; then
    codesign --force --deep --sign "$IDENTITY" "$APP"
    echo "Signed with: $IDENTITY"
else
    codesign --force --deep --sign - "$APP"
    echo "Signed ad-hoc (permission re-grant needed after rebuilds)"
fi
echo "Built $APP"
