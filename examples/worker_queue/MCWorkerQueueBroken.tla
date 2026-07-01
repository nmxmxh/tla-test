------------------------ MODULE MCWorkerQueueBroken --------------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

\* NEGATIVE CONTROL for WorkerQueue.
\*
\* This model reuses the real base spec via INSTANCE and adds one deliberately
\* broken transition: a retry that ALSO increments the durable side-effect
\* counter. The real spec forbids this (Retry leaves sideEffects UNCHANGED so
\* that IdempotentRetry holds). Running TLC here MUST report that IdempotentRetry
\* is violated. If it did not, the invariant would have no teeth.
\*
\* This is the TLA analogue of a mutation test: break exactly the property the
\* invariant is meant to protect, and confirm the checker catches it.

CONSTANTS j1, j2, w1, w2

Jobs == {j1, j2}
Workers == {w1, w2}
Capacity == 2
MaxRetries == 2

VARIABLES queue, state, retries, owner, sideEffects

INSTANCE WorkerQueue

\* Same as Retry, but duplicates the durable side effect (the injected bug).
BadRetry(j) ==
  /\ state[j] = "running"
  /\ retries[j] < MaxRetries
  /\ Len(queue) < Capacity
  /\ queue' = Append(queue, j)
  /\ state' = [state EXCEPT ![j] = "queued"]
  /\ retries' = [retries EXCEPT ![j] = @ + 1]
  /\ owner' = [owner EXCEPT ![j] = None]
  /\ sideEffects' = [sideEffects EXCEPT ![j] = @ + 1]

BrokenNext == Next \/ (\E j \in Jobs : BadRetry(j))

BrokenSpec == Init /\ [][BrokenNext]_vars

Symmetry == Permutations({w1, w2})

=============================================================================
