#!/bin/sh
# テスト ROM を test-roms/ に取得する(リポジトリには同梱しない)。
# 期待結果とずれないよう、Mooneye はビルド日付とチェックサム、blargg はコミットで固定する。
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
roms="$root/test-roms"
mooneye=mts-20260714-0944-31510e1
mooneye_sha256=18aa29462dfe1fcd32a2cb3621733abdc72410074918b9245aa99a6920f7d3f2
blargg=c240dd7d700e5c0b00a7bbba52b53e4ee67b5f15

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$roms"

if [ ! -d "$roms/mooneye" ]; then
    curl -fsSL --retry 3 -o "$tmp/mooneye.zip" \
        "https://gekkio.fi/files/mooneye-test-suite/$mooneye/$mooneye.zip"
    echo "$mooneye_sha256  $tmp/mooneye.zip" | shasum -a 256 --check --quiet
    unzip -q "$tmp/mooneye.zip" -d "$tmp"
    mv "$tmp/$mooneye" "$roms/mooneye"
fi
if [ ! -d "$roms/blargg" ]; then
    curl -fsSL --retry 3 -o "$tmp/blargg.zip" \
        "https://codeload.github.com/retrio/gb-test-roms/zip/$blargg"
    unzip -q "$tmp/blargg.zip" -d "$tmp"
    mv "$tmp/gb-test-roms-$blargg" "$roms/blargg"
fi
echo "テスト ROM: $roms"
