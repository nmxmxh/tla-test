# Model Mapping Format

`tla-test.yaml` links a TLA+ model to implementation-facing test obligations.

## Format Version

Current version: `0.2`.

Changes from `0.1`:

- Added `visible_state`, `hidden_state`, `liveness`, `real_time_bounds`, and
  `refinement` sections to model manifests.
- These sections follow the Foundation specification template.
- Version `0.1` manifests remain valid; new sections are optional.

## Root Manifest

The repository-level manifest names available models:

```yaml
version: 0.2
project: tla-test
models:
  - id: worker_queue
    path: examples/worker_queue/WorkerQueue.tla
    model: examples/worker_queue/MCWorkerQueue.tla
    config: examples/worker_queue/MCWorkerQueue.cfg
    invariants:
      - TypeOK
      - QueueBounded
      - AtLeastTerminal
      - IdempotentRetry
```

## Model Manifest

Each example provides a local manifest:

```yaml
model: WorkerQueue
model_check:
  spec: MCWorkerQueue.tla
  config: MCWorkerQueue.cfg
visible_state:
  - job lifecycle (new, queued, leased, running, succeeded, failed, cancelled)
  - terminal state stability
hidden_state:
  - queue depth and ordering
  - retry counters
  - worker ownership assignments
  - durable side effect counters
actions:
  Enqueue:
    implementation_tests:
      - accepts when queue capacity is available
      - rejects or sheds when capacity is exhausted
invariants:
  QueueBounded:
    implementation_checks:
      - queue depth never exceeds configured capacity
liveness:
  - if a queued job remains enabled and capacity is available, it is eventually leased
real_time_bounds:
  - name: LeaseTimeout
    max_delay: configurable
    description: leased job must start executing or release within timeout
refinement:
  - higher_level: job lifecycle contract
    lower_level: database-backed worker implementation
    parity_test: same job input yields same terminal state class
```

## Sections

### `visible_state`

External state that matters to users or operators. This is the state that
should be stable even when internal implementation changes.

### `hidden_state`

Internal queues, caches, locks, epochs, buffers, retries, or pool counters
that exist only to implement behavior. Document when they affect correctness
or performance, but keep the public contract expressed in visible-state terms.

### `actions`

Implementation behaviors that should be tested directly. Each action maps to
one or more implementation tests.

### `invariants`

State properties that must hold across all supported implementation paths.
Each invariant maps to one or more implementation checks.

### `liveness`

Weak fairness conditions: if work remains enabled, what eventually happens?
Use strong fairness only when repeated intermittent enablement must still
progress.

### `real_time_bounds`

Time budgets expressed as spec properties, not incidental constants:

- `name`: identifier for the bound.
- `min_delay`: lower bound before action may execute (default `0`).
- `max_delay`: upper bound before action must execute, reject, or fail.
- `clock`: `monotonic` for durations, `wall` for calendar semantics.
- `description`: what the bound protects.

### `refinement`

Links a lower-level implementation to a higher-level contract:

- `higher_level`: the contract being refined.
- `lower_level`: the implementation that refines it.
- `parity_test`: how to verify behavioral equivalence.

## Semantics

Actions describe implementation behaviors that should be tested directly.
Invariants describe state properties that must hold across all supported
implementation paths.

The manifest does not claim proof. It creates a reviewable bridge from model
terms to tests, integration flows, runtime assertions, or generated skeletons.

## Generator Direction

The first generator should:

- parse the model manifest,
- emit deterministic Go test skeletons,
- preserve action and invariant names in test names,
- keep generated code readable,
- require humans to fill service-specific setup and assertions.
