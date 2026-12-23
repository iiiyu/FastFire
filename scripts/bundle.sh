#!/bin/bash
# Builds dist/FastFire.app.
#   ARCHS="arm64 x86_64"  architectures to build (default: this machine's)
#   SIGN_IDENTITY="…"     code signing identity (default: "-", ad hoc)
set -euo pipefail
cd "$(dirname "$0")/.."

app="dist/FastFire.app"
arch_flags=()
for arch in ${ARCHS:-$(uname -m)}; do arch_flags+=(--arch "$arch"); done

swift build -c release --product FastFire "${arch_flags[@]}"
binaries="$(swift build -c release "${arch_flags[@]}" --show-bin-path)"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binaries/FastFire" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"

codesign --force --options runtime --sign "${SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
echo "Built $app"
