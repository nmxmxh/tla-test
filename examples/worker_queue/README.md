# Worker Queue Example

This example models a small bounded worker queue with lease acquisition,
retry budgets, idempotent retry tracking, and terminal state stability.

The model is intentionally small:

- finite job set,
- finite worker set,
- bounded queue capacity,
- bounded retry budget,
- explicit lease step between dequeue and execution,
- durable side effect tracking for idempotent retry verification,
- terminal job states.

The goal is not to model a production queue in full detail. The goal is to
capture the behavioral obligations that implementation tests should preserve.

## Specification Template

```text
Visible state:
- Job lifecycle (new, queued, leased, running, succeeded, failed, cancelled).
- Terminal state stability.

Internal state:
- Queue depth and ordering.
- Retry counters.
- Worker ownership assignments.
- Durable side effect counters.

Init:
- Empty queue, all jobs new, zero retries, no owners, no side effects.

Actions:
- Enqueue: enabled when new, changes to queued, leaves retries unchanged.
- Lease: enabled when queued, changes to leased, assigns worker.
- Execute: enabled when leased, changes to running.
- Complete: enabled when running, changes to succeeded, records side effect.
- Retry: enabled when running with budget, changes to queued, clears owner.
- FailExhausted: enabled when running at max retries, changes to failed.
- Cancel: enabled when non-terminal, changes to cancelled, removes from queue.

Invariants:
- QueueBounded: queue depth <= Capacity.
- RetryBudgetBounded: retries <= MaxRetries.
- TerminalStable: terminal jobs unowned, no regression.
- AtLeastTerminal: every job terminal, active, or new.
- NoUnboundedFanout: each enqueue creates one entry.
- IdempotentRetry: side effects <= 1 per job.

Liveness/fairness:
- Queued jobs eventually leased when capacity available.
- Running jobs reach terminal state.

Real-time bounds:
- LeaseTimeout: leased jobs start or release within timeout.
- RetryBackoff: minimum delay between retries.

Refinement:
- Database-backed implementation preserves same terminal state class.

Model-check or test mapping:
- MCWorkerQueue with two jobs, two workers, capacity two, retries two.
```

## Invariants

- `QueueBounded`: the queue never exceeds capacity.
- `RetryBudgetBounded`: retry counts never exceed the configured retry cap.
- `TerminalStable`: terminal jobs do not return to active states.
- `AtLeastTerminal`: every job is terminal, active, or new.
- `NoUnboundedFanout`: each enqueue creates at most one queue entry.
- `IdempotentRetry`: retrying does not duplicate durable side effects.

## Test Mapping

Implementation tests generated or scaffolded from this model should cover:

- enqueue accepts when capacity exists,
- enqueue rejects or sheds when capacity is exhausted,
- lease moves queued work to leased with worker ownership,
- execute moves leased to running,
- success reaches `succeeded` with exactly one side effect,
- retry increments retry count and returns to queued while budget remains,
- retry does not duplicate durable side effects,
- retry exhaustion reaches `failed`,
- cancellation reaches `cancelled`,
- terminal states are stable.

## Running TLC

Local repository checks skip TLC when Java or `tla2tools.jar` is unavailable:

```sh
make check
```

Strict checks download the pinned TLA+ tools jar and require the model check to
pass:

```sh
make check-strict
```

The CI workflow runs the strict path. The model check runs `MCWorkerQueue` with
`MCWorkerQueue.cfg`.
