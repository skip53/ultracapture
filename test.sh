#!/bin/bash
set -eu
cd "$(dirname "$0")"
bash probe.sh
common=(-target arm64-apple-macosx15.0 -module-cache-path build/modules -import-objc-header Sources/Touch.h)
swiftc "${common[@]}" Sources/Engine.swift Tests/Replay.swift -o build/replay
build/replay
if [[ "${1:-}" == layout ]]; then
  swiftc "${common[@]}" Sources/{Engine,Art,Model,UI}.swift Tests/Layout.swift build/Touch.o -framework IOKit -o build/layout
  build/layout
fi
if [[ "${1:-}" == welcome ]]; then
  swiftc "${common[@]}" Sources/{Engine,Art,Model,UI}.swift Tests/Welcome.swift build/Touch.o -framework IOKit -o build/welcome
  build/welcome
fi
if [[ "${1:-}" == permissions ]]; then
  swiftc -target arm64-apple-macosx15.0 -module-cache-path build/modules Sources/PermissionRefresh.swift Tests/RefreshTests.swift -o build/permissions
  build/permissions
fi
