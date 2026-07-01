# tla-test

Practical TLA+ conformance testing for production systems.

`tla-test` is an open-source toolkit and documentation project for turning
lightweight TLA+ specifications into implementation-facing tests, checks, and
conformance evidence. The target audience is practitioners building distributed
systems who need TLA+ to reach code, CI, and runtime behavior without becoming
a separate academic artifact.

## Why This Exists

Many teams can write useful TLA+ models, but the model often stops at design
review. Production systems still regress when:

- a queue silently becomes unbounded,
- a retry duplicates a durable side effect,
- a faster transport lane drops metadata,
- a WebSocket accepts stale authorization,
- a runtime buffer advances output before input is visible,
- a DB transaction and outbox publish stop refining the same visible contract,
- a channel close races with a send,
- a goroutine hangs while unrelated goroutines still run.

`tla-test` focuses on the missing middle: mapping formal or lightweight TLA+
properties to generated or scaffolded tests that run in normal engineering
workflows.

## Three-Layer Correctness Model

`tla-test` separates three layers that are often blurred in production systems:

1. **Correctness properties**: invariants, allowed transitions, forbidden
   states, visible semantics.
2. **Worst-case operational properties**: deadlines, queue bounds, retry caps,
   acquire timeouts, overload behavior.
3. **Statistical performance properties**: RPS, p95/p99 latency, allocation
   counts, CPU/memory profiles, benchmark deltas.

Only the first two belong in TLA-style specs and conformance tests. The third
belongs in benchmarks, load-test reports, and production telemetry.

## Project Goals

- Provide reusable TLA+ models for common distributed application patterns.
- Generate or scaffold Go/protobuf integration tests from model actions and
  invariants.
- Check implementation conformance against selected TLA+ invariants.
- Document a practical workflow for using TLA+ in production scaffolds.
- Keep the first version small enough that new users can run it locally and in
  GitHub Actions.

## Model Families

- **Worker queues**: bounded capacity, lease acquisition, retry caps, terminal
  states, cascading jobs, idempotent retry tracking.
- **WebSocket auth**: authentication, topic authorization, auth token expiry,
  bounded write queues, slow-client policy, disconnect cleanup.
- **Cache singleflight**: one producer per key, bounded staleness, invalidation
  during in-flight work, watermark-based freshness.
- **Go channel shutdown**: sender/receiver ownership, buffer bounds, close
  authority, context cancellation, select-shutdown priority, overflow policy.
- **Hermes projection** (implementation-mapped): single-writer copy-on-write
  publish, lock-free tear-free reads, and epoch/watermark monotonicity. Mapped
  directly onto the Ovasabi Foundation `hermes` package and cross-checked by
  `go test -race` and a Rust Loom test — see
  [`examples/hermes_projection`](examples/hermes_projection/).

Future model families (from Foundation MC model list):

- Transport refinement: direct dispatch, protobuf frames, fallback lanes,
  metadata preservation.
- Runtime epochs: input/output epoch ordering, diagnostics, timeout behavior.
- Outbox publication: durable enqueue, retry, idempotent terminal state.
- WaitGroup fanout: producer loop, child goroutines, waiter, Add/Done ordering.

## Repository Layout

```text
.
├── docs/
│   ├── architecture.md
│   ├── model_mapping_format.md
│   ├── roadmap.md
│   ├── tooling.md
│   └── reference/
│       └── foundation_mapping.md
├── examples/
│   ├── worker_queue/
│   │   ├── WorkerQueue.tla
│   │   ├── MCWorkerQueue.tla
│   │   ├── MCWorkerQueue.cfg
│   │   ├── go/
│   │   │   └── worker_queue_conformance_test.go.tmpl
│   │   ├── tla-test.yaml
│   │   ├── test_mapping.md
│   │   └── README.md
│   ├── websocket_auth/
│   │   ├── WebSocketAuth.tla
│   │   ├── MCWebSocketAuth.tla
│   │   ├── MCWebSocketAuth.cfg
│   │   ├── tla-test.yaml
│   │   ├── test_mapping.md
│   │   └── README.md
│   ├── cache_singleflight/
│   │   ├── CacheSingleflight.tla
│   │   ├── MCCacheSingleflight.tla
│   │   ├── MCCacheSingleflight.cfg
│   │   ├── tla-test.yaml
│   │   ├── test_mapping.md
│   │   └── README.md
│   ├── go_channel_shutdown/
│   │   ├── GoChannelShutdown.tla
│   │   ├── MCGoChannelShutdown.tla
│   │   ├── MCGoChannelShutdown.cfg
│   │   ├── tla-test.yaml
│   │   ├── test_mapping.md
│   │   └── README.md
│   └── hermes_projection/            # implementation-mapped example
│       ├── HermesProjection.tla
│       ├── MCHermesProjection.tla
│       ├── MCHermesProjection.cfg
│       ├── MCHermesProjectionBroken.tla  # negative control
│       ├── MCHermesProjectionBroken.cfg
│       ├── tla-test.yaml
│       ├── test_mapping.md
│       └── README.md
├── scripts/
│   ├── check.sh
│   ├── check_tlc.sh
│   ├── download_tla2tools.sh
│   └── validate_manifest.sh
├── tla-test.yaml
└── .github/
    ├── workflows/ci.yml
    ├── ISSUE_TEMPLATE/
    └── pull_request_template.md
```

## Specification Template

Use this template when proposing new models or documenting existing ones:

```text
Visible state:
- What external state matters to users/operators?

Internal state:
- What queues, caches, locks, epochs, buffers, retries, or pool counters exist?

Init:
- What must be true before the component starts accepting work?

Actions:
- ActionName: enabled when ..., changes ..., leaves ... unchanged.

Invariants:
- Always true properties.

Liveness/fairness:
- If work remains enabled, what eventually happens?

Real-time bounds:
- Upper/lower bounds, deadlines, TTLs, p99 budgets, retry ceilings.

Refinement:
- Which higher-level contract does this implementation preserve?

Model-check or test mapping:
- Unit/integration/load tests, benchmark, or TLC model that checks each property.
```

## What This Is Not

`tla-test` is not a replacement for TLC, TLAPS, Apalache, or the TLA+ Toolbox.
It is a bridge between specifications and implementation evidence. The project
should reuse existing TLA+ tooling where appropriate and produce artifacts that
fit ordinary CI systems.

## Current Status

Status: five model families that model-check green under TLC.

The project has:

- five model families with TLC model-checking wrappers that all pass:
  worker queue, WebSocket auth, cache singleflight, Go channel shutdown, and an
  implementation-mapped Hermes projection model,
- **negative controls**: `MC*Broken` models that inject a deliberate bug so a
  named invariant *must* fail — proving each invariant has teeth. The runner
  asserts these fail (a negative control that passes is itself a failure),
- **implementation-mapped models**: specs mapped onto concrete production code
  (the Hermes model maps to `server-kit/go/hermes` and is triangulated with
  `go test -race` and a Rust Loom test),
- structured `tla-test.yaml` mapping files (format v0.2) with Foundation
  specification template sections,
- a hand-written Go conformance-test skeleton template,
- structural validation that checks all specs define Init, Next, TypeOK, Spec,
  and THEOREM,
- finite-model discipline: MC wrappers bind constants and variables so a plain
  `INSTANCE` resolves, and add `CONSTRAINT`/`SYMMETRY` where needed to keep the
  state space finite,
- manifest validation that checks all referenced files and invariants,
- CI wiring that installs Java, downloads `tla2tools.jar`, and runs TLC.

### Negative controls (proving invariants have teeth)

Every invariant is only as good as its ability to fail. Each `MC*Broken` model
reuses the real base spec via `INSTANCE` and adds exactly one bad transition —
for example a worker retry that duplicates a durable side effect, or a Hermes
publish that decouples the record's fields. TLC must report the corresponding
invariant violated; the runner treats a passing negative control as a failure.
This is the model-checking analogue of a mutation test.

> While wiring these up, TLC caught a real inconsistency in the WebSocket model:
> `TopicAuthorized` claimed every subscription belonged to a currently
> authenticated connection, but `AuthExpire` intentionally keeps subscriptions
> after auth lapses. The invariant was corrected to "authenticated or
> expired-pending-cleanup" — exactly the kind of gap this project exists to
> surface.

Local checks degrade cleanly when Java or TLC is absent:

```sh
make check
```

Strict TLC checks use the pinned TLA+ tools jar:

```sh
make check-strict
```

Validate the manifest:

```sh
make validate-manifest
```

## License

MIT. See [LICENSE](LICENSE).
