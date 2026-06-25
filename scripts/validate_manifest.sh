#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

manifest="tla-test.yaml"
fail=0

ok() {
  echo "[OK] $1"
}

fail_msg() {
  echo "[FAIL] $1"
  fail=1
}

if [[ ! -f "$manifest" ]]; then
  fail_msg "root manifest missing: $manifest"
  exit 1
fi

ok "root manifest exists"

# -------------------------------------------------------------------------
# Validate version field
# -------------------------------------------------------------------------

if grep -Fq "version:" "$manifest"; then
  ok "manifest has version field"
else
  fail_msg "manifest missing version field"
fi

# -------------------------------------------------------------------------
# Validate each model entry by parsing the YAML line by line
# -------------------------------------------------------------------------

current_id=""
current_path=""
current_model=""
current_config=""
in_invariants=0
invariants=()

process_model() {
  local id="$1"
  [[ -z "$id" ]] && return

  ok "model entry: $id"

  # Check referenced files exist
  if [[ -n "$current_path" && -f "$current_path" ]]; then
    ok "$id: spec file exists ($current_path)"
  elif [[ -n "$current_path" ]]; then
    fail_msg "$id: spec file missing ($current_path)"
  fi

  if [[ -n "$current_model" && -f "$current_model" ]]; then
    ok "$id: MC module exists ($current_model)"
  elif [[ -n "$current_model" ]]; then
    fail_msg "$id: MC module missing ($current_model)"
  fi

  if [[ -n "$current_config" && -f "$current_config" ]]; then
    ok "$id: MC config exists ($current_config)"
  elif [[ -n "$current_config" ]]; then
    fail_msg "$id: MC config missing ($current_config)"
  fi

  # Check invariants appear in the spec file
  if [[ -n "$current_path" && -f "$current_path" && ${#invariants[@]} -gt 0 ]]; then
    for inv in "${invariants[@]}"; do
      if grep -Fq "$inv" "$current_path"; then
        ok "$id: invariant $inv found in spec"
      else
        fail_msg "$id: invariant $inv not found in $current_path"
      fi
    done
  fi

  if [[ ${#invariants[@]} -gt 0 ]]; then
    ok "$id: has invariants (${#invariants[@]})"
  else
    fail_msg "$id: no invariants listed"
  fi
}

while IFS= read -r line; do
  # Detect new model entry
  if echo "$line" | grep -qE '^\s+- id:'; then
    # Process previous model if any
    process_model "$current_id"
    current_id="$(echo "$line" | sed 's/.*id: *//' | tr -d '[:space:]')"
    current_path=""
    current_model=""
    current_config=""
    in_invariants=0
    invariants=()
    continue
  fi

  # Skip lines before first model entry
  [[ -z "$current_id" ]] && continue

  # Detect field values for current model
  if echo "$line" | grep -qE '^\s+path:'; then
    current_path="$(echo "$line" | sed 's/.*path: *//' | tr -d '[:space:]')"
    in_invariants=0
    continue
  fi

  if echo "$line" | grep -qE '^\s+model:'; then
    current_model="$(echo "$line" | sed 's/.*model: *//' | tr -d '[:space:]')"
    in_invariants=0
    continue
  fi

  if echo "$line" | grep -qE '^\s+config:'; then
    current_config="$(echo "$line" | sed 's/.*config: *//' | tr -d '[:space:]')"
    in_invariants=0
    continue
  fi

  if echo "$line" | grep -qE '^\s+invariants:'; then
    in_invariants=1
    continue
  fi

  # Collect invariant names
  if [[ "$in_invariants" -eq 1 ]]; then
    if echo "$line" | grep -qE '^\s+- [A-Z]'; then
      inv="$(echo "$line" | sed 's/.*- //' | tr -d '[:space:]')"
      [[ -n "$inv" ]] && invariants+=("$inv")
    else
      in_invariants=0
    fi
  fi
done < "$manifest"

# Process last model
process_model "$current_id"

# -------------------------------------------------------------------------
# Result
# -------------------------------------------------------------------------

if [[ "$fail" -ne 0 ]]; then
  echo "manifest validation failed"
  exit 1
fi

echo "manifest validation passed"
