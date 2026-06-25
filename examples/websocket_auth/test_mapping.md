# WebSocket Auth Test Mapping

Mapping from model concepts to implementation tests, following the Foundation
specification template.

## Visible State

- Connection lifecycle: open, authenticated, closed.
- Subscription set per connection.
- Outbound message delivery.

## Hidden State

- Per-connection write queue depth.
- Auth token expiry tracking.
- Routing map entries (local and Redis).

## Actions

### `Open`

Implementation tests:

- new connection is accepted and added to open set,
- already-closed connection is not reopened.

### `Authenticate`

Implementation tests:

- valid token grants authenticated status,
- invalid or expired token is rejected,
- authentication on a non-open connection fails.

### `Subscribe`

Implementation tests:

- only authenticated connections can subscribe,
- subscription is recorded for the correct topic,
- subscription to an unauthorized topic is rejected.

### `EnqueueWrite`

Implementation tests:

- message is queued for a subscribed, authenticated connection,
- enqueue for an unsubscribed topic is rejected,
- enqueue when write queue is at capacity is rejected.

### `FlushWrite`

Implementation tests:

- oldest message is drained from write queue,
- message is delivered to the wire.

### `AuthExpire`

Implementation tests:

- connection is removed from authenticated set,
- privileged actions (subscribe, enqueue) are disabled,
- connection can re-authenticate or must disconnect.

### `CloseSlow`

Implementation tests:

- connection is closed when write queue saturates,
- subscriptions and write queue are cleared.

### `Disconnect`

Implementation tests:

- connection is removed from open and authenticated sets,
- subscriptions and write queue are cleared,
- local and Redis routing state is removed.

## Invariants

### `WriteQueueBounded`

Implementation checks:

- write queue depth never exceeds configured capacity,
- saturation has a defined close policy.

### `TopicAuthorized`

Implementation checks:

- subscriptions exist only for authenticated connections.

### `AuthStateCurrent`

Implementation checks:

- expired auth disables privileged actions,
- re-authentication restores access.

### `DisconnectCleansState`

Implementation checks:

- closed connections have no residual subscriptions or write queue entries.

### `ConnectionOwned`

Implementation checks:

- connection is either open or closed, never both simultaneously.

## Liveness

- If a message is enqueued and the connection remains open, it is eventually
  flushed or the connection is closed with a controlled error.
- If auth expires, the connection eventually re-authenticates or disconnects.

## Real-Time Bounds

- `WriteDeadline`: write waits at most the configured deadline before
  close/reject.
- `PingInterval`: ping/pong and idle timeout refresh or connection closes.
