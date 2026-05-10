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

java -cp "$jar" tla2sany.SANY examples/worker_queue/WorkerQueue.tla
java -cp "$jar" tla2sany.SANY examples/worker_queue/MCWorkerQueue.tla
java -jar "$jar" -deadlock -workers 1 \
  -config examples/worker_queue/MCWorkerQueue.cfg \
  examples/worker_queue/MCWorkerQueue.tla

echo "[OK] TLC worker queue model check passed"
