#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift test
swift build -c release
bin="$(swift build -c release --show-bin-path)"
app="$PWD/.build/Conduit.app"
# Rebuild only the generated app, including any stale root-level resources.
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/Conduit" "$app/Contents/MacOS/"
ditto Sources/ConduitCore/Profiles "$app/Contents/Resources/Profiles"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Conduit</string>
<key>CFBundleIdentifier</key><string>com.resonantecho.Conduit</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleName</key><string>Conduit</string>
<key>CFBundleShortVersionString</key><string>0.3.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
"$app/Contents/MacOS/Conduit" --check-profile
echo "$app"
