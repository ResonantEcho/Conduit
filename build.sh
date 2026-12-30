#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift test
swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="$PWD/.build/Conduit.app"
mkdir -p "$app/Contents/MacOS"
cp "$bin/Conduit" "$app/Contents/MacOS/"
ditto "$bin/Conduit_ConduitCore.bundle" "$app/Conduit_ConduitCore.bundle"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Conduit</string>
<key>CFBundleIdentifier</key><string>com.resonantecho.Conduit</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleName</key><string>Conduit</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
