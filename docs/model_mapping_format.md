# Model Mapping Format

`tla-test.yaml` links a TLA+ model to implementation-facing test obligations.
The format is deliberately small while the project is young.

## Root Manifest

The repository-level manifest names available models:

```yaml
version: 0.1
project: tla-test
models:
  - id: worker_queue
    path: examples/worker_queue/WorkerQueue.tla
    model: examples/worker_queue/MCWorkerQueue.tla
    config: examples/worker_queue/MCWorkerQueue.cfg
    invariants:
      - TypeOK
      - QueueBounded
```

## Model Manifest

Each example can also provide a local manifest:

```yaml
model: WorkerQueue
model_check:
  spec: MCWorkerQueue.tla
  config: MCWorkerQueue.cfg
actions:
  Enqueue:
    implementation_tests:
      - accepts when queue capacity is available
invariants:
  QueueBounded:
    implementation_checks:
      - queue depth never exceeds configured capacity
```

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
