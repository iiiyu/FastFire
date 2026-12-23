#!/bin/bash
# Builds a signed and notarized universal app and writes dist/FastFire-<version>.zip with its checksum.
#   SIGN_IDENTITY="Developer ID Application: …"  required
#   NOTARY_PROFILE="…"                           required; from `xcrun notarytool store-credentials`
set -euo pipefail
cd "$(dirname "$0")/.."

: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to a Developer ID Application certificate}"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to a notarytool keychain profile}"
if [[ "$SIGN_IDENTITY" != "Developer ID Application:"* ]]; then
    echo "Only a Developer ID Application certificate works for apps outside the App Store." >&2
    exit 1
fi

app="dist/FastFire.app"
version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
archive="FastFire-$version.zip"

ARCHS="arm64 x86_64" ./scripts/bundle.sh

ditto -c -k --keepParent "$app" "dist/$archive"
xcrun notarytool submit "dist/$archive" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$app"
spctl --assess --type execute --verbose "$app"

# Again, now with the notarization ticket inside.
rm "dist/$archive"
ditto -c -k --keepParent "$app" "dist/$archive"
(cd dist && shasum -a 256 "$archive" > "$archive.sha256")
echo "Built dist/$archive"
