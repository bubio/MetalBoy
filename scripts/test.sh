#!/bin/sh
# 単体テストとテスト ROM による精度検査をまとめて実行する。
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root/MetalBoy"
build="$root/build/test"

"$root/scripts/xcodegen.sh" generate
# SYMROOT / OBJROOT は Xcode の個人設定(ビルド場所)に左右されないよう明示する
run() {
    xcodebuild -quiet -project MetalBoy.xcodeproj -derivedDataPath "$build" \
        -destination "platform=macOS,arch=$(uname -m)" "$@" \
        SYMROOT="$build/Products" OBJROOT="$build/Intermediates"
}
run -scheme MetalBoy test
run -scheme metalboy-testrom -configuration Release build ONLY_ACTIVE_ARCH=YES
run -scheme metalboy-mooneye -configuration Release build ONLY_ACTIVE_ARCH=YES

"$root/scripts/fetch_test_roms.sh"
"$root/scripts/run_test_roms.sh" "$build/Products/Release"
