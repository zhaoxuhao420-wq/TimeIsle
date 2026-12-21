#!/bin/bash
# Build and test with the compiler supplied by Apple's Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build

flags=(-Oz -fobjc-arc -Wall -Wextra -Wno-unused-parameter
       -mmacosx-version-min=13.0 -framework AppKit -framework Foundation)
case "${1:-app}" in
    app)
        app="build/时岛.app"
        mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
        cp src/Info.plist "$app/Contents/"
        cp src/Island.icns "$app/Contents/Resources/"
        exe="$app/Contents/MacOS/TimeIsle"
        xcrun clang "${flags[@]}" -Wl,-dead_strip src/Island.m -o "$exe"
        strip -x "$exe"
        codesign --force --sign - --identifier local.timeisle.desktop "$app"
        codesign --verify --strict "$app"
        echo "Built $app"
        ;;
    check)
        /usr/bin/plutil -lint src/Info.plist
        ./build.sh app
        ./build.sh test
        ./build.sh timing
        ;;
    test)
        mkdir -p build/snapshots
        xcrun clang "${flags[@]}" -DVERIFY -Itests src/Island.m -o build/TimeIsleTests
        build/TimeIsleTests
        ;;
    timing)
        xcrun clang "${flags[@]}" -DMEASURE -Itests src/Island.m -o build/TimeIsleTiming
        build/TimeIsleTiming
        ;;
    icon)
        xcrun clang "${flags[@]}" tools/Icon.m -o build/MakeIcon
        build/MakeIcon
        ;;
    *)
        echo "Usage: $0 [app|check|test|timing|icon]" >&2
        exit 2
        ;;
esac
