#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

fail=0

ok() {
  echo "[OK] $1"
}

fail_msg() {
  echo "[FAIL] $1"
  fail=1
}

check_file() {
  local path="$1"
  if [[ -f "$path" ]]; then
    ok "$path"
  else
    fail_msg "missing $path"
  fi
}

check_contains() {
  local label="$1"
  local file="$2"
  local pattern="$3"
  if [[ -f "$file" ]] && grep -Fq -- "$pattern" "$file"; then
    ok "$label"
  else
    fail_msg "$label — missing pattern: $pattern in ${file#$repo_root/}"
  fi
}

# -------------------------------------------------------------------------
# Repository-level file checks
# -------------------------------------------------------------------------

check_file "README.md"
check_file "LICENSE"
check_file "CONTRIBUTING.md"
check_file "SECURITY.md"
check_file "docs/model_mapping_format.md"
check_file "docs/tooling.md"
check_file "docs/architecture.md"
check_file "tla-test.yaml"

# -------------------------------------------------------------------------
# Per-example structural checks (Foundation formal_methods_check pattern)
# -------------------------------------------------------------------------

for example_dir in examples/*/; do
  example="$(basename "$example_dir")"

  # Required files per example
  check_file "$example_dir/README.md"
  check_file "$example_dir/test_mapping.md"
  check_file "$example_dir/tla-test.yaml"

  # Find all .tla files in the example directory
  for tla_file in "$example_dir"*.tla; do
    [[ -f "$tla_file" ]] || continue
    basename_tla="$(basename "$tla_file")"

    # MC modules are checked for INSTANCE but not for Init/Next/TypeOK
    if [[ "$basename_tla" == MC* ]]; then
      check_contains "$example/$basename_tla defines INSTANCE" "$tla_file" "INSTANCE"
      continue
    fi

    # Main spec modules must define Init, Next, TypeOK, Spec, and THEOREM
    check_contains "$example/$basename_tla defines Init" "$tla_file" "Init =="
    check_contains "$example/$basename_tla defines Next" "$tla_file" "Next =="
    check_contains "$example/$basename_tla defines TypeOK" "$tla_file" "TypeOK =="
    check_contains "$example/$basename_tla defines Spec" "$tla_file" "Spec =="
    check_contains "$example/$basename_tla declares THEOREM" "$tla_file" "THEOREM"
  done

  # Check for MC config
  for cfg_file in "$example_dir"*.cfg; do
    [[ -f "$cfg_file" ]] || continue
    check_contains "$example/$(basename "$cfg_file") declares SPECIFICATION" "$cfg_file" "SPECIFICATION"
    check_contains "$example/$(basename "$cfg_file") declares INVARIANT" "$cfg_file" "INVARIANT"
  done
done

# -------------------------------------------------------------------------
# Formatting checks
# -------------------------------------------------------------------------

if grep -RIn $'\t' docs examples README.md CONTRIBUTING.md SECURITY.md 2>/dev/null; then
  fail_msg "tabs found in docs/examples"
else
  ok "no tabs in docs/examples"
fi

if grep -RIn '[[:blank:]]$' docs examples README.md CONTRIBUTING.md SECURITY.md 2>/dev/null; then
  fail_msg "trailing whitespace found"
else
  ok "no trailing whitespace"
fi

if ! grep -Fq "MIT" LICENSE; then
  fail_msg "LICENSE should be MIT for grant compatibility"
else
  ok "MIT license"
fi

# -------------------------------------------------------------------------
# TLC checks (delegate to check_tlc.sh)
# -------------------------------------------------------------------------

./scripts/check_tlc.sh

# -------------------------------------------------------------------------
# Manifest validation (if script exists)
# -------------------------------------------------------------------------

if [[ -x ./scripts/validate_manifest.sh ]]; then
  ./scripts/validate_manifest.sh
fi

# -------------------------------------------------------------------------
# Result
# -------------------------------------------------------------------------

if [[ "$fail" -ne 0 ]]; then
  echo "repository checks failed"
  exit 1
fi

echo "repository checks passed"
