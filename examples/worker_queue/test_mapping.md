# Worker Queue Test Mapping

This is the first hand-written mapping from model concepts to implementation
tests. A later version of `tla-test` should parse a structured mapping file and
generate these skeletons.

## Actions

### `Enqueue`

Implementation tests:

- enqueue succeeds when queue depth is below capacity,
- enqueue rejects or sheds when queue depth equals capacity,
- accepted job state becomes queued.

### `Dequeue`

Implementation tests:

- worker receives the oldest queued job,
- job state becomes running,
- job owner is set to the worker.

### `Complete`

Implementation tests:

- running job reaches succeeded,
- owner is cleared,
- retry count is unchanged.

### `Retry`

Implementation tests:

- running job with retry budget returns to queued,
- retry count increments by one,
- owner is cleared,
- retry does not exceed max attempts.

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
