#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
tag="v$version"
git diff --quiet HEAD -- || { echo "Commit changes first"; exit 1; }
test "$(git rev-parse HEAD)" = "$(git rev-parse "$tag^{commit}")"
swift test
./build.sh
gh release create "$tag" build/Awake-macOS.zip build/SHA256SUMS.txt --verify-tag --title "Awake $version" --notes-file CHANGELOG.md
