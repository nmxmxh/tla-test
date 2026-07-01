# Hermes Projection Test Mapping

Mapping from model concepts to implementation evidence. Unlike the template
examples, this maps onto concrete code in the Ovasabi Foundation
(`server-kit/go/hermes`, `runtime-sdk`).

## Visible State

- The currently published projection snapshot a reader can load.
- The projection epoch and source watermark exposed to consumers.

## Hidden State

- The single writer's in-progress build of the next snapshot (never observable:
  publication is one atomic pointer swap).

## Actions

### `Publish`

Implementation: `hermes` apply / bulkLoad builds a new immutable snapshot and
swaps `atomic.Pointer` while bumping the partition epoch.

Implementation tests:

- concurrent readers never observe a torn record
  (`TestStoreConcurrentPatchReadsNeverObserveTornArchiveState`),
- the whole `hermes` package under `go test -race`,
- epoch increases by one per applied batch.

### `Read`

Implementation: a lock-free `cell.ptr.Load()` returning an immutable snapshot.

Implementation tests:

- benchmark `BenchmarkHermesConcurrentReadWrite` (lock-free read under writers),
- readers take no lock and never block a writer.

### `ReadFenced`

Implementation: a `fenced` read-your-write against the source watermark, with
fallback to the source of truth on timeout.

Implementation tests:

- a read after a write observes at least the written watermark,
- fence-timeout falls back and records the fallback metric.

## Invariants

### `TearFreeRead`

Model: the published snapshot's coupled fields are always consistent.

Implementation checks:

- the Go concurrent tear-free test (runtime analogue),
- `go test -race` over `hermes` (dynamic race detection),
- Loom interleaving test over the related SharedArrayBuffer ring (`ovrt-core`).

### `VersionWatermarkConsistent`

Model: version never exceeds the watermark; epoch advances one-per-publish.

Implementation checks:

- epoch/watermark monotonicity assertions in projection tests.

## Refinement

- The optimized lock-free read lane must preserve the same visible record
  contract as a direct source-of-truth read (`FallbackRefinement`).

## Cross-Tool Evidence

This model is one leg of a three-tool triangulation on the same code:

| Tool | Scope | What it proves |
| --- | --- | --- |
| TLC (this model) | design/state space | no reachable state is torn (all interleavings, symbolic) |
| `go test -race` | runtime | no data race on the real atomics under concurrent load |
| Loom (`ovrt-core`) | runtime protocol | the SAB ring publish protocol has no bad interleaving |
