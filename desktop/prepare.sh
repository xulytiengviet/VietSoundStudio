#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
npm ci --ignore-scripts --no-audit --no-fund
node_modules/.bin/tsc --strict --target es2020 --outDir build tools/syllables.ts
node build/syllables.js > build/words.txt
python tools/icon.py
python tools/prepare.py
inc=build/ort/build/native/include
lib=build/ort/runtimes/linux-x64/native
ln -sf libonnxruntime.so "$lib/libonnxruntime.so.1"
mkdir -p build/check
for f in build/assets/vi.*; do cp "$f" build/check/tmp && mv build/check/tmp "build/check/$(basename "$f")"; done
g++ -O2 -std=c++17 -Wall -Wextra -Werror -shared -fPIC -isystem "$inc" native/vss.cpp -L"$lib" -lonnxruntime -o build/check/libvss.tmp
mv build/check/libvss.tmp build/check/libvss.so
LD_LIBRARY_PATH="$PWD/$lib" python tests/smoke.py build/check
