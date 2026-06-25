## Summary

-

## TLA+ / Conformance Impact

- [ ] Adds or changes a model
- [ ] Adds or changes an invariant
- [ ] Adds or changes a generated/scaffolded test mapping
- [ ] Adds or changes liveness/fairness properties
- [ ] Documentation only

## Six-Question Checklist (optional, for high-risk changes)

1. **Visible behavior**: What external state matters?
2. **Hidden state**: What queues, caches, buffers, retries exist internally?
3. **Invariant preserved**: Which safety property is maintained?
4. **Liveness/fairness**: What eventually happens if work remains enabled?
5. **Real-time bound**: Which deadline prevents indefinite waiting?
6. **Refinement/parity**: Which test proves the optimized path still implements
   the original contract?

## Verification

- [ ] `./scripts/check.sh`
- [ ] `./scripts/validate_manifest.sh`

## Notes

-
