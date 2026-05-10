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
- a DB transaction and outbox publish stop refining the same visible contract.

`tla-test` focuses on the missing middle: mapping formal or lightweight TLA+
properties to generated or scaffolded tests that run in normal engineering
workflows.

## Project Goals

- Provide reusable TLA+ models for common distributed application patterns.
- Generate or scaffold Go/protobuf integration tests from model actions and
  invariants.
- Check implementation conformance against selected TLA+ invariants.
- Document a practical workflow for using TLA+ in production scaffolds.
- Keep the first version small enough that new users can run it locally and in
  GitHub Actions.

## Initial Model Families

- Worker queues: bounded capacity, retry caps, terminal states, cascading jobs.
- Transport refinement: direct dispatch, protobuf frames, fallback lanes,
  metadata preservation.
- Runtime epochs: input/output epoch ordering, diagnostics, timeout behavior.
- Outbox publication: durable enqueue, retry, idempotent terminal state.
- WebSocket auth: authentication, topic authorization, disconnect cleanup.
- Cache singleflight: one producer per key, invalidation during in-flight work.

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
│   └── worker_queue/
│       ├── WorkerQueue.tla
│       ├── MCWorkerQueue.tla
│       ├── go/
│       │   └── worker_queue_conformance_test.go.tmpl
│       └── README.md
├── scripts/
│   ├── check.sh
│   ├── check_tlc.sh
│   └── download_tla2tools.sh
├── tla-test.yaml
└── .github/
    ├── workflows/ci.yml
    ├── ISSUE_TEMPLATE/
    └── pull_request_template.md
```

## What This Is Not

`tla-test` is not a replacement for TLC, TLAPS, Apalache, or the TLA+ Toolbox.
It is a bridge between specifications and implementation evidence. The project
should reuse existing TLA+ tooling where appropriate and produce artifacts that
fit ordinary CI systems.

## Current Status

Status: first executable model path.

The first worker queue model has:

- a TLC model-checking wrapper,
- a structured `tla-test.yaml` mapping file,
- a hand-written Go conformance-test skeleton template,
- CI wiring that installs Java, downloads `tla2tools.jar`, and runs TLC.

Local checks degrade cleanly when Java or TLC is absent:

```sh
make check
```

Strict TLC checks use the pinned TLA+ tools jar:

```sh
make check-strict
```

## License

MIT. See [LICENSE](LICENSE).
