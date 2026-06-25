# Go Channel Shutdown Test Mapping

Mapping from model concepts to implementation tests, following the Foundation
Go concurrency bug taxonomy.

## Bug Taxonomy Dimension

- **Behavior**: blocking (goroutine cannot make progress) and non-blocking
  (visible state or order is wrong).
- **Cause**: message passing (channels, select, context, timers) and shared
  memory (close state mutation).

## Visible State

- Message delivery count.
- Shutdown completion (all receivers done).

## Hidden State

- Channel buffer contents.
- Sender/receiver done flags.
- Context cancellation state.
- Shutdown request flag.

## Actions

### `Send`

Implementation tests:

- sends message when buffer has space,
- blocks or drops when buffer is full,
- does not send after context cancellation.

### `Receive`

Implementation tests:

- receives message from buffer,
- increments delivery count.

### `SenderDone`

Implementation tests:

- marks sender as finished,
- does not affect other senders.

### `Close`

Implementation tests:

- closes channel only after all senders are done,
- does not close while senders are active (panic guard).

### `CancelContext`

Implementation tests:

- cancellation propagates to all goroutines,
- no new sends after cancellation.

### `RequestShutdown`

Implementation tests:

- sets shutdown flag,
- does not immediately stop receivers.

### `SelectShutdown`

Implementation tests:

- receiver observes shutdown or cancellation in select,
- receiver stops processing work.

### `DropOnFull`

Implementation tests:

- drops message when buffer is at capacity,
- increments drop counter for observability.

## Invariants

### `ChannelOwnerKnown`

Implementation checks:

- send ownership, receive ownership, close authority, buffer capacity, and
  overflow policy are defined for every channel.

### `BufferBounded`

Implementation checks:

- buffer never exceeds configured capacity.

### `NoLockAcrossBlockingMessage`

Implementation checks:

- lock ownership does not depend on a channel operation, Cond wait,
  WaitGroup wait, network call, or unbounded callback.

### `NoPartialHangApprox`

Implementation checks:

- component is unhealthy if required goroutines are blocked, even when
  unrelated goroutines still run.

### `SelectShutdownWinsApprox`

Implementation checks:

- terminal shutdown/cancel actions cannot indefinitely lose to ready work.

### `ContextCancelObserved`

Implementation checks:

- cancel/timeout eventually unblocks owned goroutines.

## Liveness

- If shutdown is requested, all receivers eventually stop.
- If context is cancelled, all goroutines eventually unblock.

## Real-Time Bounds

- `ShutdownTimeout`: graceful shutdown completes within a bounded timeout.
