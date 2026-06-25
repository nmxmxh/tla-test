# Cache Singleflight Test Mapping

Mapping from model concepts to implementation tests, following the Foundation
specification template.

## Visible State

- Cached value per key.
- Staleness window (gap between watermark and cache version).

## Hidden State

- Inflight producer slots (singleflight coordination).
- Watermark counters.
- Time counter.

## Actions

### `WriteTruth`

Implementation tests:

- updates the authoritative data source,
- advances the watermark for the affected key.

### `ReadCache`

Implementation tests:

- returns cached value when staleness is within bounds,
- triggers miss or refresh when staleness exceeds bounds.

### `ProducerStart`

Implementation tests:

- starts a producer only when no inflight producer exists for the key,
- concurrent cache misses for one key coalesce to a single producer.

### `ProducerSucceed`

Implementation tests:

- refreshes cache to current truth value and watermark,
- releases the singleflight slot for the key.

### `ProducerFail`

Implementation tests:

- releases the singleflight slot without updating cache,
- subsequent callers can start a new producer.

### `Invalidate`

Implementation tests:

- refreshes stale cache entries to current truth,
- covers all keys affected by the triggering write.

## Invariants

### `ProjectionVersionMonotonic`

Implementation checks:

- cache version never exceeds the watermark.

### `SingleflightUniqueness`

Implementation checks:

- at most one producer per key is in flight at any time.

### `BoundedStalenessForReads`

Implementation checks:

- served reads are within the configured staleness window.

## Liveness

- If a cache entry is stale and a producer is enabled, it eventually refreshes
  or reports failure visibly.

## Real-Time Bounds

- `CacheTTL`: cache entries expire after the configured TTL.
- `StaleWhileRevalidate`: stale reads are allowed during the revalidation
  window.
