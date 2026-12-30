#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source Tools/signing.sh
identity=$SIGN_IDENTITY
if [[ ! "$identity" =~ ^[0-9A-Fa-f]{40}$ ]] || ! security find-identity -v -p codesigning | grep -iF " $identity " >/dev/null; then
  echo "未找到有效的开发签名证书。已停止构建，不回退到临时签名。" >&2
  exit 1
fi
export MACOSX_DEPLOYMENT_TARGET=15.0
mkdir -p build/modules
stage=$(mktemp -d build/release.XXXXXX)
trap 'rm -rf "$stage"' EXIT
target="$stage/ultracapture.app"
app="$target/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
clang -target arm64-apple-macosx15.0 -Os -c Sources/Touch.c -o "$stage/Touch.o"
swiftc -target arm64-apple-macosx15.0 -Osize -module-cache-path build/modules -import-objc-header Sources/Touch.h Sources/*.swift "$stage/Touch.o" -framework IOKit -o "$app/MacOS/ultracapture"
cp Info.plist "$app/"
cp Icon.icns "$app/Resources/"
codesign --force --sign "$identity" "$target"
verify_release "$target"
if [[ -e ultracapture.app ]]; then
  mv ultracapture.app "$stage/previous.app"
fi
if ! mv "$target" ultracapture.app; then
  if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" ultracapture.app; fi
  exit 1
fi
echo "签名验证通过，已生成 ultracapture.app"
