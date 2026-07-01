--------------------------- MODULE MCWorkerQueue -----------------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

\* Finite model instance of WorkerQueue for TLC. Constant operators bind the
\* constants; the VARIABLES line binds the base state variables by name so a
\* plain INSTANCE resolves (INSTANCE ... WITH only substitutes constants).
\*
\* No CONSTRAINT is needed: queue is bounded by Capacity, retries by MaxRetries,
\* and sideEffects can only increment once per job (a job reaches Complete at
\* most once), so the reachable state space is already finite.

CONSTANTS j1, j2, w1, w2

Jobs == {j1, j2}
Workers == {w1, w2}
Capacity == 2
MaxRetries == 2

VARIABLES queue, state, retries, owner, sideEffects

INSTANCE WorkerQueue

\* Workers are interchangeable; collapse the symmetric state space.
Symmetry == Permutations({w1, w2})

=============================================================================
