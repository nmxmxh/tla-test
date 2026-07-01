# hermes_projection

Lock-free projection publish path — an **implementation-mapped** example.

Unlike the other examples, which are reusable templates for a pattern, this one
is mapped directly onto a real implementation: the Hermes hotplane in the
Ovasabi Foundation (`server-kit/go/hermes`). It is the TLA+ companion to two
runtime checks on the same code:

- the Go data-race detector (`go test -race`) over the concurrent projection
  test, and
- a Rust Loom interleaving test over the related SharedArrayBuffer ring.

## What it models

A single-writer, many-reader projection where the writer publishes an immutable
snapshot with one atomic pointer swap, and readers load that pointer without a
lock.

| Spec symbol | Implementation |
| --- | --- |
| `snapshot` | immutable value behind `atomic.Pointer[recordEntry]` / `atomic.Pointer[indexSnapshot]` |
| `epoch` | `partition.epoch` (`atomic.Uint64`), one bump per applied batch |
| `watermark` | `partition.watermark` / `source_watermark`, the fence for `fenced` reads |
| `Publish` | `cell.ptr.Store(entry)` — the atomic swap of a fully-formed snapshot |
| `Read` | a lock-free `cell.ptr.Load()` |
| `ReadFenced(f)` | a read-your-write `fenced` read against the watermark |

The record carries two **coupled** fields (`status`, `bucket`) so that a torn
read is representable: a consistent record is `(active, 1)` or `(archived, 2)`;
anything else is torn.

## Invariants

- `TearFreeRead` — every reachable snapshot has consistent coupled fields. This
  is the same property the Go test
  `TestStoreConcurrentPatchReadsNeverObserveTornArchiveState` asserts at runtime.
- `VersionWatermarkConsistent` — the published version never exceeds the
  watermark, and the epoch advances one-per-publish.
- `TypeOK` — structural typing.

## Run it

```sh
# from the repo root, with the tools jar downloaded
make tlc            # runs every example, including this one
```

Or directly:

```sh
cd examples/hermes_projection
java -jar ../../.tools/tla2tools.jar -deadlock -config MCHermesProjection.cfg MCHermesProjection.tla
```

## Negative control (proving the invariant has teeth)

`MCHermesProjectionBroken.tla` injects a `BadPublish` that decouples `bucket`
from `status`. The runner asserts TLC **finds** the `TearFreeRead` violation and
prints a counterexample trace (e.g. `status = "archived"` with `bucket = 1`). A
negative control that passed would mean the invariant was vacuous.

See [`test_mapping.md`](test_mapping.md) for the full property-to-evidence map.
