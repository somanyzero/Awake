#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/Awake.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
swift Tools/Icon.swift
iconutil -c icns build/Awake.iconset -o "$app/Contents/Resources/Awake.icns"
cp Info.plist "$app/Contents/Info.plist"
for arch in arm64 x86_64; do
    xcrun swiftc -O -target "$arch-apple-macosx13.0" -module-name Awake -framework IOKit Sources/Awake/*.swift -o "build/Awake-$arch"
done
lipo -create build/Awake-arm64 build/Awake-x86_64 -output "$app/Contents/MacOS/Awake"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent --norsrc "$app" build/Awake-macOS.zip
(cd build && shasum -a 256 Awake-macOS.zip > SHA256SUMS.txt)
