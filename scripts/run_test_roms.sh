#!/bin/sh
# blargg は全件合格、Mooneye acceptance は不合格の集合が mooneye-expected-failures.txt と
# 完全一致することを要求する(新たな合格もファイルの更新を促すため失敗にする)。
# 用法: run_test_roms.sh <metalboy-testrom と metalboy-mooneye のあるディレクトリ>
set -eu
[ $# -eq 1 ] || { echo "用法: $0 <products-dir>" >&2; exit 2; }
bin=$(CDPATH='' cd -- "$1" && pwd)
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
roms="$root/test-roms"
jobs=$(sysctl -n hw.ncpu)
export LC_ALL=C MB_BIN="$bin"
[ -x "$bin/metalboy-testrom" ] && [ -x "$bin/metalboy-mooneye" ] ||
    { echo "判定ツールがありません: $bin" >&2; exit 2; }
[ -d "$roms/mooneye/acceptance" ] && [ -d "$roms/blargg" ] ||
    { echo "先に scripts/fetch_test_roms.sh を実行してください" >&2; exit 2; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
status=0

# シェル変数は xargs が起動する sh の中で展開する
# shellcheck disable=SC2016
(cd "$roms/blargg" && find cpu_instrs/individual instr_timing mem_timing -name '*.gb' -print0) |
    (cd "$roms/blargg" && xargs -0 -n 1 -P "$jobs" sh -c '
        if "$MB_BIN/metalboy-testrom" "$1" --frames 1800 2>&1 | grep -q Passed
        then echo "PASS $1"; else echo "FAIL $1"; fi' _) | sort > "$tmp/blargg"
echo "blargg: $(grep -c '^PASS' "$tmp/blargg" || true)/$(wc -l < "$tmp/blargg" | tr -d ' ')"
if [ ! -s "$tmp/blargg" ] || grep '^FAIL' "$tmp/blargg"; then
    echo "blargg に不合格があります" >&2
    status=1
fi

# PASS 以外(FAIL / TIMEOUT / クラッシュ)はすべて不合格として扱う
# shellcheck disable=SC2016
(cd "$roms/mooneye/acceptance" && find . -name '*.gb' -print0) |
    (cd "$roms/mooneye/acceptance" && xargs -0 -n 1 -P "$jobs" sh -c '
        if "$MB_BIN/metalboy-mooneye" "$1" --seconds 60 > /dev/null 2>&1
        then echo "PASS ${1#./}"; else echo "FAIL ${1#./}"; fi' _) | sort > "$tmp/mooneye"
echo "Mooneye acceptance: $(grep -c '^PASS' "$tmp/mooneye" || true)/$(wc -l < "$tmp/mooneye" | tr -d ' ')"
sed -n 's/^FAIL //p' "$tmp/mooneye" > "$tmp/failures"
sort "$root/scripts/mooneye-expected-failures.txt" > "$tmp/expected"
if ! diff -u "$tmp/expected" "$tmp/failures"; then
    echo "Mooneye の結果が変わりました(+ は新たな不合格、- は新たな合格)" >&2
    status=1
fi
exit $status
