# Contributing

`tla-test` is early. Contributions should keep the project practical,
testable, and compatible with existing TLA+ tooling.

## Good First Contributions

- Improve a model comment or invariant name.
- Add a small finite model-checking example.
- Add a mapping from a TLA+ invariant to a Go test assertion.
- Improve grant proposal language or community-facing docs.

## Contribution Rules

- Keep examples small enough for new users to understand.
- Prefer finite models with clear constants and invariants.
- Separate correctness properties from benchmark/performance claims.
- Do not add generated output unless it is intentionally part of an example.
- Do not introduce dependencies into CI unless the dependency is necessary.

## Local Checks

Run:

```sh
./scripts/check.sh
```

The current check is intentionally dependency-light. TLC execution will be added
once the toolchain story is finalized.
