# Architecture

`tla-test` has three layers:

1. TLA+ model layer.
2. Test mapping layer.
3. Implementation conformance layer.

## Model Layer

The model layer contains small finite specifications. Each model should be
readable before it is clever.

A model should define:

- `Init`
- `Next`
- type invariants
- safety invariants
- selected liveness or terminal-state properties
- finite model-checking constants

### Specification Template

Use the Foundation specification template for all models:

```text
Visible state:
- What external state matters to users/operators?

Internal state:
- What queues, caches, locks, epochs, buffers, retries, or pool counters exist?

Init:
- What must be true before the component starts accepting work?

Actions:
- ActionName: enabled when ..., changes ..., leaves ... unchanged.

Invariants:
- Always true properties.

Liveness/fairness:
- If work remains enabled, what eventually happens?

Real-time bounds:
- Upper/lower bounds, deadlines, TTLs, p99 budgets, retry ceilings.

Refinement:
- Which higher-level contract does this implementation preserve?

Model-check or test mapping:
- Unit/integration/load tests, benchmark, or TLC model that checks each property.
```

### Abstraction and Atomicity

Choose the coarsest action step that still exposes the failure modes that matter.

Use the commutativity test for safe coarsening:

1. Can two operations run in either order and produce the same visible state?
2. Does either operation enable, disable, or change the deadline of the other?
3. Does either operation mutate a field the other reads for authorization,
   idempotency, routing, or capacity?
4. Does moving the operations together hide an intermediate state that operators
   or retry logic rely on?

If the answer to 1 is yes and 2-4 are no, coarsening may be safe. If not, keep
the actions separate in docs and tests.

### Invariant Naming

Use Foundation's named invariant families as a reusable vocabulary:

Runtime and transport:

- `FrameSizeBound`, `MetadataPreserved`, `TenantScopeStable`
- `EpochMonotonic`, `OutputAfterInput`, `FallbackRefinement`

Queues and workers:

- `QueueBounded`, `NoUnboundedFanout`, `AtLeastTerminal`
- `RetryBudgetBounded`, `IdempotentRetry`, `CascadingDurability`

WebSocket:

- `ConnectionOwned`, `AuthStateCurrent`, `TopicAuthorized`
- `WriteQueueBounded`, `DisconnectCleansState`

Cache and database:

- `SingleflightUniqueness`, `InvalidationCoversWrite`
- `DBUniquenessAuthoritative`, `TransactionScopeBounded`, `QueryBounded`

Go concurrency:

- `GoroutineOwned`, `NoPartialHang`, `ChannelOwnerKnown`
- `WaitGroupAddBeforeWait`, `NoLockAcrossBlockingMessage`
- `ContextCancelObserved`, `SelectShutdownWins`

### Lightweight Methods Ladder

TLA+ is one tool in a spectrum. Use the lightest method that exposes the
state-space risk:

1. **TLA+ or PlusCal** for queues, retries, caches, sockets, projection
   freshness, idempotency, fallback ladders, leases, and distributed worker
   behavior.
2. **Alloy** for relational constraints: ownership, tenant scope, schema
   compatibility, capability matrices, and invalid state combinations.
3. **P state machines** for asynchronous event protocols where machines, events,
   timers, and failure actions map closely to the implementation.
4. **Deterministic simulation** for queue, retry, cache, worker, socket, and
   projection code when implementation-level scheduling, message ordering, and
   fault injection matter more than a separate spec language.

## Test Mapping Layer

The mapping layer links model concepts to implementation checks.

Example mapping fields (v0.2 format):

```yaml
model: WorkerQueue
model_check:
  spec: MCWorkerQueue.tla
  config: MCWorkerQueue.cfg
visible_state:
  - job lifecycle
hidden_state:
  - queue depth and ordering
  - retry counters
actions:
  Enqueue:
    implementation_tests:
      - accepts when capacity is available
      - rejects when full
invariants:
  QueueBounded:
    implementation_checks:
      - queue depth never exceeds configured capacity
liveness:
  - queued jobs eventually leased
real_time_bounds:
  - name: LeaseTimeout
    max_delay: configurable
refinement:
  - higher_level: job lifecycle contract
    lower_level: database-backed implementation
```

## Conformance Layer

The conformance layer creates implementation-facing evidence:

- generated test skeletons,
- integration test templates,
- CI checks,
- runtime assertions or probes where appropriate.

The first implementation target is Go/protobuf because it is common in service
backends and maps cleanly to typed request/response contracts.

## Design Principles

- TLA+ remains the behavioral source of truth.
- Generated tests should be readable and reviewable.
- The tool should not claim proof where it only generates tests.
- Fast paths must refine the same visible contract as slow paths.
- Hidden implementation state should be documented, not leaked into public
  semantics.
- Bounded resources are correctness boundaries.
- Correctness properties come first; liveness is subtler and should follow.
- A type invariant is not an assumption; code, tests, and telemetry must prove
  it remains true.

## Non-Goals

- Replacing TLC or TLAPS.
- Building a full formal verification environment.
- Generating complete production test suites automatically.
- Modeling every field of a real production database.

## First Workflow

1. Write or choose a small TLA+ model.
2. Name invariants and actions.
3. Write a mapping file from spec concepts to implementation checks.
4. Generate/scaffold tests.
5. Fill implementation-specific setup.
6. Run tests in CI.
7. Keep model, mapping, and tests reviewed together.
