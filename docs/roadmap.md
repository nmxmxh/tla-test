# Roadmap

## Phase 0: Repository Scaffold ✓

- GitHub-ready repository.
- Project architecture docs.
- Worker queue example.
- Dependency-light hygiene checks.

## Phase 1: Worker Queue Conformance ✓

- Complete `WorkerQueue.tla` with Lease/Execute actions.
- Add Foundation-sourced invariants (AtLeastTerminal, NoUnboundedFanout,
  IdempotentRetry).
- Add model constants and model-checking notes.
- Add mapping document with Foundation specification template.
- Add first Go test skeleton by hand.
- Wire TLC into CI with a pinned tools jar.

## Phase 1.5: Additional Model Families ✓

- WebSocket auth model (authentication, topic authorization, auth token expiry,
  bounded write queues, slow-client policy, disconnect cleanup).
- Cache singleflight model (one producer per key, bounded staleness,
  invalidation during in-flight work, watermark-based freshness).
- Go channel shutdown model (sender/receiver ownership, buffer bounds, close
  authority, context cancellation, select-shutdown priority).
- Each model has MC module, MC config, tla-test.yaml, test_mapping.md, README.

## Phase 2: Mapping Format — in progress

- Define `tla-test.yaml` v0.2 format.
- Add visible_state, hidden_state, liveness, real_time_bounds, refinement
  sections.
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

## Phase 7: Go Concurrency Bug Taxonomy

- Map Foundation's blocking/non-blocking × shared-memory/message-passing
  taxonomy into model families.
- WaitGroup fanout model (producer loop, child goroutines, waiter, Add/Done
  ordering, cancellation).
- Extend Go channel shutdown model with lock/Cond/WaitGroup interactions.
- Add concurrency bug taxonomy dimension to test mapping format.
