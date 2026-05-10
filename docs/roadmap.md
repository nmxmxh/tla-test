# Roadmap

## Phase 0: Repository Scaffold

- GitHub-ready repository.
- Project architecture docs.
- Worker queue example.
- Dependency-light hygiene checks.

## Phase 1: Worker Queue Conformance

- Complete `WorkerQueue.tla`.
- Add model constants and model-checking notes.
- Add mapping document.
- Add first Go test skeleton by hand.
- Wire TLC into CI with a pinned tools jar.

## Phase 2: Mapping Format

- Define `tla-test.yaml`.
- Validate mapping file shape.
- Support action-to-test and invariant-to-test sections.

## Phase 3: Test Scaffolder

- Generate Go test skeletons from mapping files.
- Preserve deterministic output.
- Keep generated output readable.

## Phase 4: Transport Refinement

- Model direct/protobuf/frame/fallback lanes.
- Add metadata preservation invariants.
- Add parity test examples.

## Phase 5: Runtime Epochs and Outbox

- Model input/output epoch ordering.
- Model diagnostics and timeout behavior.
- Model DB write plus outbox enqueue plus publish/retry.

## Phase 6: Practitioner Guide

- Write a guide for using TLA+ specs in production CI.
- Add examples for review checklists.
- Publish a final release and report.
