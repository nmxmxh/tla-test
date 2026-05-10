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

## Test Mapping Layer

The mapping layer links model concepts to implementation checks.

Example mapping fields:

```yaml
model: WorkerQueue
invariants:
  QueueBounded:
    implementation_checks:
      - queue depth never exceeds configured capacity
      - enqueue rejects or sheds when capacity is exhausted
  RetryBudgetBounded:
    implementation_checks:
      - retry count never exceeds max_attempts
      - exhausted retry reaches failed terminal state
actions:
  Enqueue:
    tests:
      - accepts when capacity is available
      - rejects when full
  Complete:
    tests:
      - accepted job reaches succeeded terminal state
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
