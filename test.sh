#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
clang -fobjc-arc -framework WebKit -framework Cocoa test.m -o build/check
build/check docs/index.html tests.js 650 380
build/check docs/index.html tests.js 1050 650
build/check docs/index.html tests.js 1400 880
if command -v node >/dev/null; then node verify.js; fi
