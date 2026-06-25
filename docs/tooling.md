# Tooling

This project intentionally keeps the first toolchain small.

## Local Checks

Run repository hygiene, structural validation, and optional TLC checks:

```sh
make check
```

If Java or `tla2tools.jar` is unavailable, TLC is skipped locally. This keeps the
repo easy to clone and inspect.

### Structural Validation

The `check.sh` script now performs Foundation-style structural checks for all
example models:

- Every `.tla` spec file must define `Init ==`, `Next ==`, `TypeOK ==`,
  `Spec ==`, and at least one `THEOREM`.
- Every MC module must use `INSTANCE`.
- Every MC config must declare `SPECIFICATION` and at least one `INVARIANT`.
- Every example directory must have `README.md`, `test_mapping.md`, and
  `tla-test.yaml`.

## Manifest Validation

Validate the root `tla-test.yaml` manifest:

```sh
make validate-manifest
```

This checks:

- The manifest has a `version` field.
- Every referenced `.tla` and `.cfg` file exists.
- Every listed invariant name appears in its spec file.
- Every model has an `invariants` section.

## Strict TLC Checks

Run the same path as CI:

```sh
make check-strict
```

This downloads the pinned TLA+ tools jar into `.tools/tla2tools.jar`, verifies
its checksum, runs SANY over all example modules, and runs TLC with the
bounded model configuration for each example.

## TLC Coverage

Run TLC with coverage output to find actions that are never enabled:

```sh
make tlc-coverage
```

Coverage is a Foundation TLC discipline: "Use coverage to find actions that are
never enabled; use liveness to find actions that are sometimes incorrectly
disabled."

## TLC Performance Discipline

When creating or extending models, follow these techniques:

1. Keep production specs separate from TLC helper modules. Put finite bounds
   and checker-only constants in `MC*` modules or model configs.
2. Bound queues, actors, payload sets, and time values aggressively. A queue
   depth of `2` or `3` is often enough to expose ordering bugs.
3. Check type/safety invariants first. Liveness checking is slower and should
   come after obvious safety mistakes are removed.
4. Use `SYMMETRY` for interchangeable workers, tenants, processors, sockets, or
   queue consumers.
5. Use `CONSTRAINT` to limit reachable states. Do not confuse model constraints
   with production correctness rules.
6. Be suspicious when a model passes. A safety property can pass because the
   model does nothing; add progress or coverage checks that prove meaningful
   actions occur.

## Tool Version

The current CI path pins `tla2tools.jar` from the official TLA+ GitHub release
[`v1.8.0`](https://github.com/tlaplus/tlaplus/releases/tag/v1.8.0) and
verifies the published SHA-1 checksum before execution.

## CI Contract

GitHub Actions must:

- install a Java runtime,
- download and verify `tla2tools.jar`,
- run `REQUIRE_TLC=1 ./scripts/check.sh`,
- fail on parser errors, model-checking violations, missing docs, missing
  examples, tabs, or trailing whitespace.

This means local contributors can work dependency-light, while pull requests
still prove the executable TLA+ path.
