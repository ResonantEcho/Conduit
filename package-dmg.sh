#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
bash build.sh
app="$PWD/.build/Conduit.app"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
image="$PWD/.build/Conduit-$version-arm64.dmg"
lipo "$app/Contents/MacOS/Conduit" -verify_arch arm64
work=$(mktemp -d)
stage="$work/stage"
mount="$work/mount"
mkdir "$stage" "$mount"
trap 'rmdir "$mount" 2>/dev/null && rm -rf "$work" || true' EXIT
ditto "$app" "$stage/Conduit.app"
ln -s /Applications "$stage/Applications"
hdiutil create -ov -volname Conduit -srcfolder "$stage" -fs HFS+ -format UDZO "$image"
hdiutil verify "$image"
hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$image"
trap 'hdiutil detach "$mount" && rm -rf "$work"' EXIT
test "$(readlink "$mount/Applications")" = /Applications
codesign --verify --strict "$mount/Conduit.app"
"$mount/Conduit.app/Contents/MacOS/Conduit" --check-profile
shasum -a 256 "$image"
