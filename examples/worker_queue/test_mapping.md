# Worker Queue Test Mapping

Mapping from model concepts to implementation tests, following the Foundation
specification template.

## Visible State

- Job lifecycle: new, queued, leased, running, succeeded, failed, cancelled.
- Terminal state stability: terminal jobs never regress.

## Hidden State

- Queue depth and ordering.
- Retry counters.
- Worker ownership assignments.
- Durable side effect counters.

## Actions

### `Enqueue`

Implementation tests:

- enqueue succeeds when queue depth is below capacity,
- enqueue rejects or sheds when queue depth equals capacity,
- accepted job state becomes queued.

### `Lease`

Implementation tests:

- worker receives the oldest queued job,
- job state becomes leased,
- job owner is set to the worker.

### `Execute`

Implementation tests:

- leased job transitions to running,
- requires valid worker ownership.

### `Complete`

Implementation tests:

- running job reaches succeeded,
- owner is cleared,
- durable side effect is recorded (exactly once).

### `Retry`

Implementation tests:

- running job with retry budget returns to queued,
- retry count increments by one,
- owner is cleared,
- retry does not exceed max attempts,
- retry does not duplicate durable side effects (IdempotentRetry).

### `FailExhausted`

Implementation tests:

- running job at max retries reaches failed,
- owner is cleared,
- job is not requeued.

### `Cancel`

Implementation tests:

- non-terminal job reaches cancelled,
- owner is cleared,
- terminal job remains terminal.

## Invariants

### `QueueBounded`

Implementation checks:

- queue depth never exceeds configured capacity,
- enqueue at capacity has a defined rejection or shedding behavior.

### `RetryBudgetBounded`

Implementation checks:

- retry count never exceeds max attempts,
- exhausted retries become failed.

### `TerminalStable`

Implementation checks:

- succeeded, failed, and cancelled jobs do not return to queued or running.

### `AtLeastTerminal`

Implementation checks:

- every accepted job is either terminal, actively in the pipeline, or new,
- no job silently vanishes from the system.

### `NoUnboundedFanout`

Implementation checks:

- each enqueue event creates exactly one queue entry,
- queue depth is bounded by capacity.

### `IdempotentRetry`

Implementation checks:

- retrying a job does not duplicate durable side effects,
- side effects are recorded at most once per job.

## Liveness

- If a queued job remains enabled and capacity is available, it is eventually
  leased by a worker.
- If a running job completes or fails, it reaches a terminal state.
- If a job is cancelled, it is removed from the queue.

## Real-Time Bounds

- `LeaseTimeout`: leased job must start executing or release within timeout.
- `RetryBackoff`: minimum delay between retry attempts.

## Refinement

- A database-backed worker implementation must produce the same terminal state
  class for the same job input as the spec prescribes.

## Goroutine Ownership (Go Implementation)

- `Enqueue`: caller goroutine; may block on capacity.
- `Lease`: worker goroutine; dequeue + acquire ownership.
- `Execute`: worker goroutine; transitions leased to running.
- `Complete`: worker goroutine; records durable side effect, releases.
- `Retry`: worker goroutine; re-enqueues, clears ownership.
- `FailExhausted`: worker goroutine; terminal, clears ownership.
- `Cancel`: external goroutine; may race with worker actions.
