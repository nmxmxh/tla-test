#!/usr/bin/env bash
set -euo pipefail

version="${TLA2TOOLS_VERSION:-v1.8.0}"
expected_sha1="${TLA2TOOLS_SHA1:-2c490ab410b3e3bd32140aca259d762a3178374c}"
tools_dir="${TLA_TEST_TOOLS_DIR:-.tools}"
jar="$tools_dir/tla2tools.jar"
url="https://github.com/tlaplus/tlaplus/releases/download/${version}/tla2tools.jar"

mkdir -p "$tools_dir"

if [[ -f "$jar" ]]; then
  actual="$(shasum -a 1 "$jar" | awk '{print $1}')"
  if [[ "$actual" == "$expected_sha1" ]]; then
    echo "[OK] $jar already present"
    exit 0
  fi
  echo "[WARN] existing $jar checksum mismatch; downloading again"
fi

curl --fail --location --retry 3 --output "$jar" "$url"

actual="$(shasum -a 1 "$jar" | awk '{print $1}')"
if [[ "$actual" != "$expected_sha1" ]]; then
  echo "[FAIL] tla2tools checksum mismatch"
  echo "  expected: $expected_sha1"
  echo "  actual:   $actual"
  exit 1
fi

echo "[OK] downloaded $jar"
