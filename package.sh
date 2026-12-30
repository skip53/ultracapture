#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source Tools/signing.sh
verify_release ultracapture.app
mkdir -p build
stage=$(mktemp -d build/package.XXXXXX)
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/volume"
ditto ultracapture.app "$stage/volume/ultracapture.app"
ln -s /Applications "$stage/volume/Applications"
verify_release "$stage/volume/ultracapture.app"
hdiutil create -fs HFS+ -format UDZO -volname ultracapture -srcfolder "$stage/volume" "$stage/ultracapture.dmg"
hdiutil verify "$stage/ultracapture.dmg"
mv -f "$stage/ultracapture.dmg" ultracapture.dmg
