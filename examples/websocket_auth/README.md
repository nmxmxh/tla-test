# WebSocket Auth Example

This example models WebSocket connection lifecycle with authentication, topic
authorization, bounded write queues, auth token expiry, and disconnect cleanup.

The model is based on Foundation's `WebSocketBackpressure` template and extends
it with `AuthExpire` to cover token/session expiry scenarios.

## Specification Template

```text
Visible state:
- Connection lifecycle (open, authenticated, closed).
- Subscription set per connection.
- Outbound message delivery.

Internal state:
- Per-connection write queue depth.
- Auth token expiry tracking.
- Routing map entries.

Init:
- No connections open, no subscriptions, empty write queues.

Actions:
- Open: new connection accepted.
- Authenticate: token validated, connection gains auth.
- Subscribe: authenticated connection subscribes to topic.
- EnqueueWrite: message queued for subscribed connection.
- FlushWrite: oldest message drained to wire.
- AuthExpire: token expires, auth revoked.
- CloseSlow: write queue saturated, connection closed.
- Disconnect: clean disconnect, state cleared.

Invariants:
- WriteQueueBounded: queue depth <= MaxWriteQueue.
- TopicAuthorized: subscriptions require authentication.
- AuthStateCurrent: expired auth disables privileged actions.
- DisconnectCleansState: closed connections have no residual state.
- ConnectionOwned: connection is open xor closed.

Liveness/fairness:
- Enqueued messages are eventually flushed or connection closes.
- Expired auth leads to re-auth or disconnect.

Real-time bounds:
- WriteDeadline: max write wait before close.
- PingInterval: connection health check interval.

Model-check or test mapping:
- MCWebSocketAuth with two connections, one topic, queue depth two.
```

## Invariants

- `WriteQueueBounded`: outbound queue length never exceeds capacity.
- `TopicAuthorized`: subscriptions require current authentication.
- `AuthStateCurrent`: expired auth disables privileged actions.
- `DisconnectCleansState`: closed connections have no residual routing state.
- `ConnectionOwned`: each connection is open or closed, not both.

## Running TLC

Local checks skip TLC when Java or `tla2tools.jar` is unavailable:

```sh
make check
```

Strict checks:

```sh
make check-strict
```
