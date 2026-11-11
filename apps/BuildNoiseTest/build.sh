#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
BUILD_NOISE_OUT="$HOME/builds/build-noise-test"
BUILD_NOISE_APP="$BUILD_NOISE_OUT/编译异响测试.app"
mkdir -p "$BUILD_NOISE_APP/Contents/MacOS" "$BUILD_NOISE_APP/Contents/Resources"
xcrun clang runner.c -O2 -o "$BUILD_NOISE_APP/Contents/Resources/noise-runner"
python3 - "$BUILD_NOISE_APP/Contents/Resources/workload.cpp" <<'PY'
import sys
with open(sys.argv[1], 'w') as f:
    f.write('template<int N> struct Fold { static double run(double x) { return Fold<N-1>::run(x*1.0001+0.001); } };\ntemplate<> struct Fold<0> { static double run(double x) { return x; } };\n')
    for i in range(1800):
        f.write(f'double build_unit_{i}(double x) {{ return Fold<48>::run(x+{i}.0); }}\n')
PY
xcrun swiftc Main.swift -O -o "$BUILD_NOISE_APP/Contents/MacOS/BuildNoiseTest" -framework AppKit
cat > "$BUILD_NOISE_APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>app.andylei.BuildNoiseTest</string>
<key>CFBundleName</key><string>编译异响测试</string>
<key>CFBundleDisplayName</key><string>编译异响测试</string>
<key>CFBundleExecutable</key><string>BuildNoiseTest</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHumanReadableCopyright</key><string>Local diagnostic utility for Andy</string>
</dict></plist>
PLIST
codesign --force --sign - "$BUILD_NOISE_APP/Contents/Resources/noise-runner"
codesign --force --deep --sign - "$BUILD_NOISE_APP"
codesign --verify --deep --strict "$BUILD_NOISE_APP"
printf '%s\n' "$BUILD_NOISE_APP"
