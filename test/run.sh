#!/usr/bin/env bash
# The tests at -O0, -O2 and -O3, one file at a time because they measure time, then the programs outside src: the consumer
# (run), and the examples and benchmarks (servers: built only). The TLS test makes its certificate with openssl.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail=0

xl pkg install || exit 1
for opt in -O0 -O2 -O3; do
  echo "== xl test $opt"
  timeout 600 xl test -j 1 "$opt" || fail=1
  echo "== consumer $opt"
  if xl build "$opt" test/consumer/main.xl -o "$work/consumer.exe" && timeout 60 "$work/consumer.exe"; then
    echo "ok   [consumer $opt]"
  else
    echo "FAIL [consumer $opt]"; fail=1
  fi
done
for src in examples/*.xl bench/*.xl; do
  if xl build "$src" -o "$work/example.exe"; then echo "ok   [$src]"; else echo "FAIL [$src]"; fail=1; fi
done
exit $fail
