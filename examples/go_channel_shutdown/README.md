# Go Channel Shutdown Example

This example models Go channel shutdown patterns from the Foundation
concurrency bug taxonomy. It covers sender/receiver ownership, buffer bounds,
close authority, context cancellation, and select-shutdown priority.

## Concurrency Bug Taxonomy

The Foundation Go concurrency study classifies bugs along two dimensions:

- **Behavior**: `blocking` (goroutine cannot make progress) vs `non-blocking`
  (visible state or order is wrong).
- **Cause**: `shared memory` (locks, atomics, close state) vs `message passing`
  (channels, select, context, timers).

This model targets the `message passing` cause dimension with both `blocking`
and `non-blocking` behavior outcomes.

## Specification Template

```text
Visible state:
- Message delivery count.
- Shutdown completion.

Internal state:
- Channel buffer contents.
- Sender/receiver done flags.
- Context cancellation state.
- Shutdown request flag.

Init:
- Empty buffer, no senders/receivers done, no cancellation, no shutdown.

Actions:
- Send: message to buffer if open and has space.
- Receive: message from buffer.
- SenderDone: sender finishes work.
- Close: channel closed after all senders done.
- CancelContext: context cancellation propagates.
- RequestShutdown: graceful shutdown signal.
- SelectShutdown: receiver observes shutdown/cancel in select.
- DropOnFull: overflow policy when buffer is at capacity.

Invariants:
- ChannelOwnerKnown: close authority defined and enforced.
- BufferBounded: buffer <= BufCapacity.
- NoLockAcrossBlockingMessage: no lock across channel ops.

Liveness/fairness:
- Shutdown leads to all receivers stopping.
- Cancellation unblocks all goroutines.

Real-time bounds:
- ShutdownTimeout: graceful shutdown within bounded timeout.

Model-check or test mapping:
- MCGoChannelShutdown with two procs, buffer capacity one.
```

## Invariants

- `ChannelOwnerKnown`: close authority is defined and enforced.
- `BufferBounded`: buffer never exceeds capacity.
- `NoLockAcrossBlockingMessage`: no lock held across channel operations.

## Running TLC

```sh
make check
make check-strict
```
