#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
src="$PWD"
mkdir -p build
cd build
app='JSON Viewer.app'
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" Viewer.iconset
for arch in arm64 x86_64; do
  swiftc -swift-version 6 -warnings-as-errors -module-cache-path "${MODULE_CACHE_PATH:-$PWD/module-cache}" -target "$arch-apple-macos14.0" -O "$src/main.swift" -o "Viewer-$arch"
done
lipo -create Viewer-arm64 Viewer-x86_64 -output "$app/Contents/MacOS/JSONViewer"
swift -module-cache-path "${MODULE_CACHE_PATH:-$PWD/module-cache}" "$src/icon.swift"
iconutil -c icns Viewer.iconset -o "$app/Contents/Resources/Viewer.icns"
cp "$src/Info.plist" "$app/Contents/"
cp "$src/docs/index.html" "$app/Contents/Resources/Viewer.html"
codesign --force --options runtime --entitlements "$src/Entitlements.plist" --sign - "$app"
codesign --verify --deep --strict --verbose=1 "$app"
