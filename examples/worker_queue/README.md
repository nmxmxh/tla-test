# Worker Queue Example

This example models a small bounded worker queue.

The model is intentionally small:

- finite job set,
- finite worker set,
- bounded queue capacity,
- bounded retry budget,
- terminal job states.

The goal is not to model a production queue in full detail. The goal is to
capture the behavioral obligations that implementation tests should preserve.

## Invariants

- `QueueBounded`: the queue never exceeds capacity.
- `RetryBudgetBounded`: retry counts never exceed the configured retry cap.
- `TerminalStable`: terminal jobs do not return to active states.
- `KnownJobStates`: each job state is one of the known states.

## Test Mapping

Implementation tests generated or scaffolded from this model should cover:

- enqueue accepts when capacity exists,
- enqueue rejects or sheds when capacity is exhausted,
- dequeue moves queued work to running,
- success reaches `succeeded`,
- retry increments retry count and returns to queued while budget remains,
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
