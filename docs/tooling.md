# Tooling

This project intentionally keeps the first toolchain small.

## Local Checks

Run repository hygiene and optional TLC checks:

```sh
make check
```

If Java or `tla2tools.jar` is unavailable, TLC is skipped locally. This keeps the
repo easy to clone and inspect.

## Strict TLC Checks

Run the same path as CI:

```sh
make check-strict
```

This downloads the pinned TLA+ tools jar into `.tools/tla2tools.jar`, verifies
its checksum, runs SANY over the worker queue modules, and runs TLC with the
bounded model configuration.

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
