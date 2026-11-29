#!/bin/bash
# Build LTIconSwap.dylib tren macOS co Xcode: bash tweak/libtool-icon/build.sh
# Dat icon.png (vuong, 128-512px) canh file nay de nhung san vao dylib.
set -e
cd "$(dirname "$0")"
rm -f icon_data.h
if [ -f icon.png ]; then xxd -i icon.png > icon_data.h; echo "nhung icon.png"; fi
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
clang++ -std=gnu++17 -arch arm64 -arch arm64e \
  -isysroot "$SDK" -miphoneos-version-min=15.0 \
  -dynamiclib -fobjc-arc \
  -framework UIKit -framework Foundation -framework CoreGraphics \
  -install_name @executable_path/Frameworks/LTIconSwap.dylib \
  -o LTIconSwap.dylib LTIconSwap.mm
echo "OK: LTIconSwap.dylib"; file LTIconSwap.dylib
