#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source Tools/signing.sh
old="${1:?用法: bash Tests/Signing.sh 旧版.app 新版.app}"
new="${2:?需要新版应用路径}"
verify_release "$old"
verify_release "$new"
hash() { codesign -dv --verbose=4 "$1" 2>&1 | sed -n 's/^CDHash=//p'; }
[[ -n "$(hash "$new")" && "$(hash "$old")" != "$(hash "$new")" ]]
codesign --verify --strict -R "=$(requirement "$old")" "$new"
codesign --verify --strict -R "=$(requirement "$new")" "$old"
echo "两个构建的代码哈希不同，双向指定要求验证通过。"
