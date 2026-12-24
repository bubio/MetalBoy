#!/bin/sh
# 固定バージョンの XcodeGen を .tools/ に取得(チェックサム検証)し、引数をそのまま渡して実行する。
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
version=2.49.1
sha256=85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b
dir="$root/.tools/xcodegen-$version"

if [ ! -x "$dir/xcodegen/bin/xcodegen" ]; then
    mkdir -p "$dir"
    curl -fsSL --retry 3 -o "$dir/xcodegen.zip" \
        "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
    echo "$sha256  $dir/xcodegen.zip" | shasum -a 256 --check --quiet
    unzip -q -o "$dir/xcodegen.zip" -d "$dir"
    rm "$dir/xcodegen.zip"
fi
exec "$dir/xcodegen/bin/xcodegen" "$@"
