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

# TLC and SANY resolve imported modules relative to the working directory and
# the directory of the root file. MC wrappers INSTANCE/EXTENDS a sibling base
# module, so each model must be checked from inside its own example directory.
# That means the jar path has to be absolute before we cd anywhere.
jar="$(cd "$(dirname "$jar")" && pwd)/$(basename "$jar")"

echo "[OK] Java available"
echo "[OK] TLC jar: $jar"

fail=0

# -------------------------------------------------------------------------
# Iterate over all example directories and run SANY + TLC
# -------------------------------------------------------------------------

for example_dir in examples/*/; do
  example="$(basename "$example_dir")"

  # SANY parse check for all .tla files (run from inside the example directory
  # so sibling base modules resolve).
  for tla_file in "$example_dir"*.tla; do
    [[ -f "$tla_file" ]] || continue
    base="$(basename "$tla_file")"
    if (cd "$example_dir" && java -cp "$jar" tla2sany.SANY "$base") >/dev/null 2>&1; then
      echo "[OK] SANY parse: $example/$base"
    else
      echo "[FAIL] SANY parse: $example/$base"
      (cd "$example_dir" && java -cp "$jar" tla2sany.SANY "$base") 2>&1 | sed 's/^/    /'
      fail=1
    fi
  done

  # TLC model check for each MC config. Positive models must pass; *Broken
  # models are negative controls handled separately below.
  for cfg_file in "$example_dir"MC*.cfg; do
    [[ -f "$cfg_file" ]] || continue
    case "$(basename "$cfg_file")" in
      *Broken*) continue ;;
    esac
    mc_module="${cfg_file%.cfg}.tla"
    if [[ ! -f "$mc_module" ]]; then
      echo "[WARN] MC config without module: $cfg_file"
      continue
    fi
    cfg_base="$(basename "$cfg_file")"
    mc_base="$(basename "$mc_module")"

    tlc_args=(-deadlock -workers 1 -config "$cfg_base")

    # Coverage flag support (Foundation TLC discipline)
    if [[ "${TLC_COVERAGE:-0}" == "1" ]]; then
      tlc_args+=(-coverage 1)
    fi

    if (cd "$example_dir" && java -jar "$jar" "${tlc_args[@]}" "$mc_base") >/dev/null 2>&1; then
      echo "[OK] TLC model check: $example"
    else
      echo "[FAIL] TLC model check: $example"
      (cd "$example_dir" && java -jar "$jar" "${tlc_args[@]}" "$mc_base") 2>&1 | tail -20 | sed 's/^/    /'
      fail=1
    fi
  done

  # Negative controls: MC*Broken models deliberately inject a bad transition so
  # that a named invariant MUST be violated. This proves the invariant has
  # teeth — that TLC actually catches the failure it is meant to forbid. A
  # negative control that PASSES is itself a failure (the invariant is vacuous
  # or the mutation was ineffective).
  for cfg_file in "$example_dir"MC*Broken*.cfg; do
    [[ -f "$cfg_file" ]] || continue
    mc_module="${cfg_file%.cfg}.tla"
    if [[ ! -f "$mc_module" ]]; then
      echo "[WARN] Broken config without module: $cfg_file"
      continue
    fi
    cfg_base="$(basename "$cfg_file")"
    mc_base="$(basename "$mc_module")"

    out="$(cd "$example_dir" && java -jar "$jar" -deadlock -workers 1 -config "$cfg_base" "$mc_base" 2>&1 || true)"
    if printf '%s\n' "$out" | grep -q "is violated"; then
      violated="$(printf '%s\n' "$out" | grep -m1 "is violated" | sed 's/^Error: //')"
      echo "[OK] negative control caught: $example/${mc_base} ($violated)"
    else
      echo "[FAIL] negative control did NOT fail (invariant has no teeth): $example/${mc_base}"
      printf '%s\n' "$out" | tail -20 | sed 's/^/    /'
      fail=1
    fi
  done
done

if [[ "$fail" -ne 0 ]]; then
  echo "TLC checks failed"
  exit 1
fi

echo "[OK] All TLC checks passed"
