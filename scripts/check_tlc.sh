#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

require_tlc="${REQUIRE_TLC:-0}"
jar="${TLA2TOOLS_JAR:-.tools/tla2tools.jar}"

if ! command -v java >/dev/null 2>&1 || ! java -version >/dev/null 2>&1; then
  if [[ "$require_tlc" == "1" ]]; then
    echo "[FAIL] Java is required for TLC checks"
    exit 1
  fi
  echo "[SKIP] TLC checks: Java runtime not found"
  exit 0
fi

if [[ ! -f "$jar" ]]; then
  if [[ "$require_tlc" == "1" ]]; then
    echo "[FAIL] TLC jar missing: $jar"
    echo "  run: ./scripts/download_tla2tools.sh"
    exit 1
  fi
  echo "[SKIP] TLC checks: set TLA2TOOLS_JAR or run ./scripts/download_tla2tools.sh"
  exit 0
fi

echo "[OK] Java available"
echo "[OK] TLC jar: $jar"

fail=0

# -------------------------------------------------------------------------
# Iterate over all example directories and run SANY + TLC
# -------------------------------------------------------------------------

for example_dir in examples/*/; do
  example="$(basename "$example_dir")"

  # SANY parse check for all .tla files
  for tla_file in "$example_dir"*.tla; do
    [[ -f "$tla_file" ]] || continue
    if java -cp "$jar" tla2sany.SANY "$tla_file"; then
      echo "[OK] SANY parse: $tla_file"
    else
      echo "[FAIL] SANY parse: $tla_file"
      fail=1
    fi
  done

  # TLC model check for each MC config
  for cfg_file in "$example_dir"MC*.cfg; do
    [[ -f "$cfg_file" ]] || continue
    mc_module="${cfg_file%.cfg}.tla"
    if [[ ! -f "$mc_module" ]]; then
      echo "[WARN] MC config without module: $cfg_file"
      continue
    fi

    tlc_args=(-deadlock -workers 1 -config "$cfg_file")

    # Coverage flag support (Foundation TLC discipline)
    if [[ "${TLC_COVERAGE:-0}" == "1" ]]; then
      tlc_args+=(-coverage 1)
    fi

    if java -jar "$jar" "${tlc_args[@]}" "$mc_module"; then
      echo "[OK] TLC model check: $example"
    else
      echo "[FAIL] TLC model check: $example"
      fail=1
    fi
  done
done

if [[ "$fail" -ne 0 ]]; then
  echo "TLC checks failed"
  exit 1
fi

echo "[OK] All TLC checks passed"
