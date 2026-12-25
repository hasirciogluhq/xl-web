#!/usr/bin/env bash
# Builds every test/*.test.xl at -O0 and -O2 and runs it, then builds the examples (servers: built only).
#   test/run.sh <xlc> <xl-std src dir> <xl-fiber dir> <xl-color dir> <xl-signal dir>
set -u
usage="usage: test/run.sh <xlc> <xl-std src dir> <xl-fiber dir> <xl-color dir> <xl-signal dir>"
root=$(cd "$(dirname "$0")/.." && pwd)
# Git Bash on Windows: xlc is a Windows program and needs `D:/a/...`, not `/d/a/...`.
command -v cygpath >/dev/null 2>&1 && root=$(cygpath -m "$root")
xlc=${1:?$usage}
std=${2:?$usage}
fiber=${3:?$usage}
color=${4:?$usage}
signal=${5:?$usage}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
exe=; case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) exe=.exe ;; esac
pass=0; fail=0
build() {  # source output flags...
  local src=$1 out=$2; shift 2
  "$xlc" "$src" -M "std=$std" --import std -M "github.com/hasirciogluhq/xl-web=$root/src" -M "github.com/hasirciogluhq/xl-fiber=$fiber/src" \
    -M "github.com/hasirciogluhq/xl-color=$color" -M "github.com/hasirciogluhq/xl-signal=$signal/src" -DfeatureDefaultAllocator=true "$@" -o "$out" >"$work/log" 2>&1
}
report() {  # name ok
  if [ "$2" = 0 ]; then echo "ok   [$1]"; pass=$((pass + 1)); else echo "FAIL [$1]"; cat "$work/log"; fail=$((fail + 1)); fi
}

for src in "$root"/test/*.test.xl; do
  for opt in -O0 -O2; do
    name=$(basename "$src" .test.xl)
    build "$src" "$work/$name$exe" "$opt" && timeout 120 "$work/$name$exe" >"$work/log" 2>&1
    report "$name $opt" $?
  done
done
for src in "$root"/examples/*.xl; do
  name=$(basename "$src" .xl)
  build "$src" "$work/ex$name$exe"
  report "examples/$name" $?
done

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
