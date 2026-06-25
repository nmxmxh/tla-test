# Cache Singleflight Example

This example models cache-aside with singleflight producer coordination,
bounded staleness, and invalidation.

The model is based on Foundation's `CacheProjectionFreshness` template and
extends it with explicit singleflight producer tracking, caller identity, and
producer failure paths.

## Specification Template

```text
Visible state:
- Cached value per key.
- Staleness window.

Internal state:
- Inflight producer slots.
- Watermark counters.
- Time counter.

Init:
- Truth initialized, cache at version 0, no inflight producers, time 0.

Actions:
- WriteTruth: external write advances truth and watermark.
- ReadCache: read succeeds when staleness is within bounds.
- ProducerStart: cache miss starts single producer per key.
- ProducerSucceed: producer refreshes cache to current truth.
- ProducerFail: producer fails, releases singleflight slot.
- Invalidate: stale cache entry repaired to current truth.
- Tick: time advances.

Invariants:
- ProjectionVersionMonotonic: cache version <= watermark.
- SingleflightUniqueness: at most one producer per key.
- BoundedStalenessForReads: served reads within staleness window.

Liveness/fairness:
- Stale entries with enabled producers eventually refresh or fail visibly.

Real-time bounds:
- CacheTTL: entries expire after TTL.
- StaleWhileRevalidate: stale reads during revalidation window.

Model-check or test mapping:
- MCCacheSingleflight with one key, two values, two callers, staleness 2.
```

## Invariants

- `ProjectionVersionMonotonic`: cache version never exceeds watermark.
- `SingleflightUniqueness`: at most one producer per key in flight.
- `BoundedStalenessForReads`: served reads within staleness bounds.

## Running TLC

```sh
make check
make check-strict
```
