#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p build
clang -target arm64-apple-macosx15.0 -DPROBE -c Sources/Touch.c -o build/Touch.o
swiftc -target arm64-apple-macosx15.0 -module-cache-path build/modules -import-objc-header Sources/Touch.h Sources/Engine.swift Tests/Probe.swift build/Touch.o -framework IOKit -o build/verify
