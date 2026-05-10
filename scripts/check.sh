#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

fail=0

check_file() {
  local path="$1"
  if [[ -f "$path" ]]; then
    echo "[OK] $path"
  else
    echo "[FAIL] missing $path"
    fail=1
  fi
}

check_file "README.md"
check_file "LICENSE"
check_file "CONTRIBUTING.md"
check_file "SECURITY.md"
check_file "docs/model_mapping_format.md"
check_file "docs/tooling.md"
check_file "examples/worker_queue/WorkerQueue.tla"
check_file "examples/worker_queue/MCWorkerQueue.tla"
check_file "examples/worker_queue/MCWorkerQueue.cfg"
check_file "examples/worker_queue/tla-test.yaml"
check_file "examples/worker_queue/go/worker_queue_conformance_test.go.tmpl"
check_file "tla-test.yaml"

if grep -RIn $'\t' docs examples README.md CONTRIBUTING.md SECURITY.md 2>/dev/null; then
  echo "[FAIL] tabs found in docs/examples"
  fail=1
else
  echo "[OK] no tabs in docs/examples"
fi

if grep -RIn '[[:blank:]]$' docs examples README.md CONTRIBUTING.md SECURITY.md 2>/dev/null; then
  echo "[FAIL] trailing whitespace found"
  fail=1
else
  echo "[OK] no trailing whitespace"
fi

if ! grep -Fq "MIT" LICENSE; then
  echo "[FAIL] LICENSE should be MIT for grant compatibility"
  fail=1
else
  echo "[OK] MIT license"
fi

./scripts/check_tlc.sh

if [[ "$fail" -ne 0 ]]; then
  echo "repository checks failed"
  exit 1
fi

echo "repository checks passed"
