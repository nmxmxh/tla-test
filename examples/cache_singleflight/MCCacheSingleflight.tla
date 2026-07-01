------------------------- MODULE MCCacheSingleflight -------------------------
EXTENDS Naturals, FiniteSets, TLC

\* Finite model instance of CacheSingleflight for TLC.
\*
\* The base module declares CONSTANTS and VARIABLES. A plain INSTANCE resolves
\* each of them by a same-named definition/declaration in this module: the
\* constant operators below bind the constants to small model values, and the
\* VARIABLES line binds the state variables by name. (INSTANCE ... WITH only
\* substitutes constants, which is why the earlier version failed with
\* "Substitution missing for symbol ...".)

CONSTANTS k1, v1, v2, caller1, caller2

Keys == {k1}
Values == {v1, v2}
Callers == {caller1, caller2}
MaxStaleness == 2

VARIABLES truth, cache, watermarks, inflight, inflightCaller, now

INSTANCE CacheSingleflight

\* Callers are interchangeable, so collapse the symmetric state space. Defined
\* via Permutations (from the TLC module) because a TLC config SYMMETRY must
\* name a symmetry set, not a raw set literal.
Symmetry == Permutations({caller1, caller2})

\* The clock and per-key watermarks grow without bound in the base spec, so the
\* state space is infinite. Bound them to a small window for finite checking —
\* enough to exercise a few writes past MaxStaleness. (CONSTRAINT in the cfg.)
StateConstraint ==
  /\ now <= 2
  /\ \A k \in Keys : watermarks[k] <= 3

================================================================================
