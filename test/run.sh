#!/usr/bin/env bash
# The tests at -O0 and -O2, one file at a time because they measure time, then the examples (servers: built only).
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0

xl pkg install || exit 1
for opt in -O0 -O2; do
  echo "== xl test $opt"
  timeout 600 xl test -j 1 "$opt" || fail=1
done
for src in examples/*.xl; do
  if xl build "$src" -o "$work/example.exe"; then echo "ok   [$src]"; else echo "FAIL [$src]"; fail=1; fi
done
exit $fail
