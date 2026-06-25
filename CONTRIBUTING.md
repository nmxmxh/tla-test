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

## Model Requirements

Every new model must:

- Define `Init`, `Next`, `TypeOK`, `Spec`, and at least one `THEOREM`.
- Include a separate `MC*` module with finite constants for model checking.
- Include a `.cfg` file with `SPECIFICATION` and at least one `INVARIANT`.
- Include a `tla-test.yaml` manifest with actions and invariants.
- Include a `test_mapping.md` documenting the model-to-test bridge.
- Include a `README.md` with the Foundation specification template filled in.

## Six-Question Checklist

Every model or high-risk change should answer:

1. What is the visible behavior?
2. What internal state is hidden?
3. Which invariant is being preserved?
4. Which liveness/fairness rule guarantees progress?
5. Which real-time bound prevents indefinite waiting?
6. Which refinement/parity test proves the optimized path still implements the
   original path?

## Local Checks

Run:

```sh
./scripts/check.sh
```

The current check includes structural validation (Init/Next/TypeOK/Spec/THEOREM),
formatting checks (no tabs, no trailing whitespace), manifest validation,
and optional TLC model checking.
