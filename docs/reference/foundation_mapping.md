# Foundation Mapping Reference

This document records how the project idea emerged from Foundation-style
architecture practice.

## Extracted Principles

The source architecture practice treats TLA+ thinking as a way to prevent
expensive wrong optimizations. The key split is:

1. correctness properties,
2. worst-case operational properties,
3. statistical performance properties.

`tla-test` focuses on the first two.

## Reusable Invariant Families

Runtime and transport:

- `FrameSizeBound`
- `MetadataPreserved`
- `TenantScopeStable`
- `EpochMonotonic`
- `OutputAfterInput`
- `FallbackRefinement`

Queues and workers:

- `QueueBounded`
- `NoUnboundedFanout`
- `AtLeastTerminal`
- `RetryBudgetBounded`
- `IdempotentRetry`
- `CascadingDurability`

WebSocket:

- `ConnectionOwned`
- `AuthStateCurrent`
- `TopicAuthorized`
- `WriteQueueBounded`
- `DisconnectCleansState`

Cache and database:

- `SingleflightUniqueness`
- `InvalidationCoversWrite`
- `DBUniquenessAuthoritative`
- `TransactionScopeBounded`
- `QueryBounded`

## Translation to Project Work

Foundation practice says every high-risk optimization should answer:

1. What is the visible behavior?
2. What internal state is hidden?
3. Which invariant is preserved?
4. Which liveness rule guarantees progress?
5. Which real-time bound prevents indefinite waiting?
6. Which refinement/parity test proves the optimized path still implements the
   original path?

`tla-test` turns those answers into model and test artifacts.
