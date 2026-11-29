#!/bin/bash
# Builds a Release Wiklab.app, publishes it as a GitHub release and updates the Homebrew cask.
# Usage: scripts/release.sh   (the version comes from MARKETING_VERSION in project.yml)
# Needs: xcodegen, gh (logged in), a clean and pushed working tree.
set -euo pipefail
cd "$(dirname "$0")/.."

REPO=wiklapandu/wiklab
TAP=wiklapandu/homebrew-wiklab
VERSION=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' project.yml)
OUT=build/release
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

[ -n "$VERSION" ] || { echo "No MARKETING_VERSION in project.yml" >&2; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Commit your changes first." >&2; exit 1; }
git fetch -q origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse '@{u}')" ] || { echo "Push your commits first." >&2; exit 1; }
if gh release view "v$VERSION" --repo "$REPO" >/dev/null 2>&1; then
  echo "v$VERSION is already released. Bump MARKETING_VERSION in project.yml." >&2; exit 1
fi

echo "==> Building Wiklab $VERSION"
rm -rf "$OUT"; mkdir -p "$OUT"
xcodegen generate >/dev/null
# Universal: Intel Macs on macOS 14-26 can run it too.
xcodebuild -project Wiklab.xcodeproj -scheme Wiklab -configuration Release -destination 'generic/platform=macOS' \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO -derivedDataPath "$OUT/dd" -allowProvisioningUpdates -quiet build
APP="$OUT/dd/Build/Products/Release/Wiklab.app"
ZIP="$OUT/Wiklab-$VERSION.zip"
ditto -c -k --keepParent "$APP" "$ZIP"
SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
# Disk image for people without Homebrew: the app plus an Applications shortcut to drag it onto.
# Named without a version so releases/latest/download/Wiklab.dmg always points at the newest.
DMG="$OUT/Wiklab.dmg"
mkdir -p "$OUT/dmg"
ditto "$APP" "$OUT/dmg/Wiklab.app"
ln -s /Applications "$OUT/dmg/Applications"
hdiutil create -quiet -volname "Wiklab $VERSION" -srcfolder "$OUT/dmg" -fs HFS+ -format UDZO -ov "$DMG"
rm -rf "$OUT/dmg"
# Don't leave a second Wiklab.app around for Spotlight to launch instead of the installed one.
"$LSREGISTER" -u "$APP" 2>/dev/null || true
rm -rf "$OUT/dd"

echo "==> Publishing GitHub release v$VERSION"
gh release create "v$VERSION" "$ZIP" "$DMG" --repo "$REPO" --target "$(git rev-parse HEAD)" \
  --title "Wiklab $VERSION" --notes "**Homebrew:** \`brew install --cask wiklapandu/wiklab/wiklab\`

**Without Homebrew:** download **Wiklab.dmg**, open it and drag Wiklab into Applications.

Wiklab isn't notarized yet: on first launch, go to System Settings › Privacy & Security and click **Open Anyway**."

echo "==> Updating the Homebrew cask"
gh repo clone "$TAP" "$OUT/tap" -- -q
mkdir -p "$OUT/tap/Casks"
sed -e "s/@VERSION@/$VERSION/" -e "s/@SHA256@/$SHA/" -e '1,2d' packaging/wiklab.rb > "$OUT/tap/Casks/wiklab.rb"
git -C "$OUT/tap" add Casks/wiklab.rb
git -C "$OUT/tap" commit -q -m "wiklab $VERSION"
git -C "$OUT/tap" push -q

echo "Released Wiklab $VERSION ($SHA)"
