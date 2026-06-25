# Foundation Mapping Reference

This document records how the project idea emerged from Foundation-style
architecture practice and maps Foundation concepts to `tla-test` artifacts.

## Extracted Principles

The source architecture practice treats TLA+ thinking as a way to prevent
expensive wrong optimizations. The key split is:

1. correctness properties,
2. worst-case operational properties,
3. statistical performance properties.

`tla-test` focuses on the first two.

## Reusable Invariant Families

### Runtime and transport

- `FrameSizeBound`
- `MetadataPreserved`
- `TenantScopeStable`
- `EpochMonotonic`
- `OutputAfterInput`
- `OwnedDecodeLifetime`
- `FallbackRefinement`

### Queues and workers

- `QueueBounded`
- `NoUnboundedFanout`
- `AtLeastTerminal`
- `RetryBudgetBounded`
- `IdempotentRetry`
- `PerRecordDiagnosis`
- `CascadingDurability`

### Go concurrency

- `GoroutineOwned`: every goroutine has an owner, cancellation source, bounded
  wait/send behavior, and a terminal observation path.
- `NoPartialHang`: a component is unhealthy if required goroutines are blocked,
  even when unrelated goroutines still run.
- `ChannelOwnerKnown`: send ownership, receive ownership, close authority,
  buffer capacity, and overflow policy are defined for every channel.
- `WaitGroupAddBeforeWait`: all intended `Add` transitions occur before a
  waiter can observe completion.
- `NoLockAcrossBlockingMessage`: lock ownership cannot depend on a channel
  operation, Cond wait, WaitGroup wait, network call, or unbounded callback.
- `ContextCancelObserved`: cancel/timeout eventually unblocks owned listener,
  worker, runtime, and transport goroutines.
- `SelectShutdownWins`: terminal shutdown/cancel actions cannot indefinitely
  lose to ready work actions.

### WebSocket

- `ConnectionOwned`
- `AuthStateCurrent`
- `TopicAuthorized`
- `WriteQueueBounded`
- `DeadlineMaintained`
- `DisconnectCleansState`

### Cache and database

- `CacheCoherence`
- `SingleflightUniqueness`
- `InvalidationCoversWrite`
- `DBUniquenessAuthoritative`
- `TransactionScopeBounded`
- `QueryBounded`

## Go Concurrency Bug Taxonomy

The Foundation Go concurrency study classifies bugs along two dimensions:

- **Behavior**: `blocking` (at least one required goroutine cannot make
  progress) vs `non-blocking` (all goroutines may finish but the visible state,
  order, or side effect is wrong).
- **Cause**: `shared memory` (locks, RWMutex, atomics, WaitGroup, Cond, shared
  variables) vs `message passing` (channels, select, context cancellation,
  timers/tickers, Pipe-like streams, mixed channel/lock paths).

Modeling implication: `DeadlockFree` is too weak. We also need
`NoPartialHang`, terminal-state reachability, goroutine ownership, channel
ownership, cancellation observation, and shutdown-priority invariants.

## Composition Patterns

### Disjoint-state composition

Use when components own separate state. Each gets its own Init, Next,
invariants. Examples: independent worker queues, separate runtime units.

### Shared-state composition

Use when components mutate a shared resource. Document which component may
change which field. Examples: DB-backed workers sharing job rows, WebSocket
local map plus Redis routing.

### Joint actions

Use when a state transition requires both sides. Document ownership: who
enables, who chooses payload, who records result, who cleans up. Examples:
WebSocket authenticated upgrade, runtime epoch handoff, worker lease.

## Commutativity Test for Safe Coarsening

1. Can two operations run in either order and produce the same visible state?
2. Does either operation enable, disable, or change the deadline of the other?
3. Does either operation mutate a field the other reads for authorization,
   idempotency, routing, or capacity?
4. Does moving the operations together hide an intermediate state that
   operators or retry logic rely on?

If 1 is yes and 2-4 are no, coarsening may be safe.

## Translation to Project Work

Foundation practice says every high-risk optimization should answer:

1. What is the visible behavior?
2. What internal state is hidden?
3. Which invariant is being preserved?
4. Which liveness/fairness rule guarantees progress?
5. Which real-time bound prevents indefinite waiting?
6. Which refinement/parity test proves the optimized path still implements the
   original path?

`tla-test` turns those answers into model and test artifacts.
