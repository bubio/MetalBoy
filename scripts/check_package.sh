#!/bin/sh
# 配布 ZIP を展開し、アーキテクチャ・対応 OS・署名・リンク先を検証する。
# アーキテクチャはファイル名(MetalBoy-<version>-macos-<apple_silicon|intel>.zip)から判断する。
# 用法: check_package.sh <zip> [--min-macos 10.13] [--tag vX.Y.Z] [--smoke <rom>]
set -eu
usage() { echo "用法: $0 <zip> [--min-macos V] [--tag vX.Y.Z] [--smoke <rom>]" >&2; exit 2; }
fail() { echo "NG: $*" >&2; exit 1; }
[ $# -ge 1 ] || usage
zip=$1; shift
min=10.13 tag='' rom=''
while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || usage
    case $1 in
        --min-macos) min=$2 ;;
        --tag) tag=$2 ;;
        --smoke) rom=$2 ;;
        *) usage ;;
    esac
    shift 2
done

name=$(basename "$zip")
case $name in
    *-macos-apple_silicon.zip) label=apple_silicon arch=arm64 ;;
    *-macos-intel.zip) label=intel arch=x86_64 ;;
    *) fail "ファイル名からアーキテクチャを判断できない: $name" ;;
esac

tmp=$(mktemp -d)
pid=''
cleanup() {
    [ -z "$pid" ] || kill -9 "$pid" 2>/dev/null || true
    rm -rf "$tmp"
}
trap cleanup EXIT
ditto -x -k "$zip" "$tmp"
app="$tmp/MetalBoy/MetalBoy.app"
binary="$app/Contents/MacOS/MetalBoy"
plist() { plutil -extract "$1" raw "$app/Contents/Info.plist"; }

version=$(plist CFBundleShortVersionString)
[ "$name" = "MetalBoy-$version-macos-$label.zip" ] || fail "ファイル名とバージョン $version が不一致"
[ -z "$tag" ] || [ "${tag#v}" = "$version" ] || fail "タグ $tag とバージョン $version が不一致"
[ "$(plist LSMinimumSystemVersion)" = "$min" ] || fail "LSMinimumSystemVersion が $min ではない: $(plist LSMinimumSystemVersion)"
[ -f "$tmp/MetalBoy/LICENSE" ] || fail "LICENSE が同梱されていない"
codesign --verify --deep --strict "$app"
[ "$(lipo -archs "$binary" | xargs)" = "$arch" ] || fail "$arch 単独のバイナリではない: $(lipo -archs "$binary")"

# 10.14 未満は LC_VERSION_MIN_MACOSX の version、以降は LC_BUILD_VERSION の minos に入る
actual=$(otool -arch "$arch" -l "$binary" | awk '
    $1 == "cmd" { cmd = $2 }
    (cmd == "LC_BUILD_VERSION" && $1 == "minos") ||
    (cmd == "LC_VERSION_MIN_MACOSX" && $1 == "version") { print $2; exit }')
expected=$min
case "$arch:$min" in arm64:10.*) expected=11.0 ;; esac
[ "$actual" = "$expected" ] || fail "$arch の対応 OS が $expected ではない: $actual"
otool -arch "$arch" -L "$binary" | sed 1d | while read -r library _; do
    case $library in
        /usr/lib/*|/System/Library/*) ;;
        *) fail "システム外のライブラリ: $library" ;;
    esac
done
echo "OK: $name(macOS $expected 以降)"

[ -n "$rom" ] || exit 0
"$binary" --help | grep -qxF "MetalBoy $version" || fail "ヘルプにバージョン $version が表示されない"
# 実際に起動し、描画・音声を動かしたまま SIGINT で正常終了することを確認する
cp "$rom" "$tmp/smoke.gb"
"$binary" --volume 0 "$tmp/smoke.gb" 2> "$tmp/stderr" &
pid=$!
sleep 5
if kill -INT "$pid" 2>/dev/null; then
    (sleep 10; kill -9 "$pid" 2>/dev/null) &
    watchdog=$!
fi
code=0
wait "$pid" || code=$?
pid=''
if [ -n "${watchdog:-}" ]; then
    kill "$watchdog" 2>/dev/null || true
    wait "$watchdog" 2>/dev/null || true
fi
cat "$tmp/stderr" >&2
if [ "$code" -eq 1 ] && grep -q 'Metal を利用できない' "$tmp/stderr"; then
    # 仮想 GPU のない CI ランナーではここまで(バイナリのロードと引数解析は確認済み)
    echo "SKIP: Metal がないため描画の起動確認を省略($arch 版, ホスト $(uname -m))"
    exit 0
fi
[ -n "${watchdog:-}" ] || fail "5 秒以内に終了した(終了コード $code)"
[ "$code" -eq 0 ] || fail "終了コード $code"
echo "OK: 起動確認($arch 版, ホスト $(uname -m), macOS $(sw_vers -productVersion))"
