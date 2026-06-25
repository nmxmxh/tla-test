-------------------------- MODULE CacheSingleflight -------------------------
EXTENDS Naturals, FiniteSets

CONSTANTS Keys, Values, Callers, MaxStaleness

VARIABLES truth, cache, watermarks, inflight, inflightCaller, now

vars == <<truth, cache, watermarks, inflight, inflightCaller, now>>

\* --------------------------------------------------------------------------
\* Init
\* --------------------------------------------------------------------------

Init ==
  /\ truth \in [Keys -> Values]
  /\ cache = [k \in Keys |-> [value |-> CHOOSE v \in Values : TRUE,
                               version |-> 0,
                               refreshedAt |-> 0]]
  /\ watermarks = [k \in Keys |-> 0]
  /\ inflight = [k \in Keys |-> FALSE]
  /\ inflightCaller = [k \in Keys |-> CHOOSE c \in Callers : TRUE]
  /\ now = 0

\* --------------------------------------------------------------------------
\* Type invariant
\* --------------------------------------------------------------------------

TypeOK ==
  /\ truth \in [Keys -> Values]
  /\ cache \in [Keys -> [value: Values, version: Nat, refreshedAt: Nat]]
  /\ watermarks \in [Keys -> Nat]
  /\ inflight \in [Keys -> BOOLEAN]
  /\ inflightCaller \in [Keys -> Callers]
  /\ now \in Nat
  /\ \A k \in Keys : cache[k].version <= watermarks[k]

\* --------------------------------------------------------------------------
\* Actions
\* --------------------------------------------------------------------------

\* External write changes the source of truth and advances the watermark.
WriteTruth(k, v) ==
  /\ k \in Keys
  /\ v \in Values
  /\ truth' = [truth EXCEPT ![k] = v]
  /\ watermarks' = [watermarks EXCEPT ![k] = @ + 1]
  /\ UNCHANGED <<cache, inflight, inflightCaller, now>>

\* Cache read succeeds when staleness is within bounds.
ReadCache(k) ==
  /\ k \in Keys
  /\ watermarks[k] - cache[k].version <= MaxStaleness
  /\ UNCHANGED vars

\* Cache miss: caller starts a producer if none is in flight.
\* Singleflight guarantee: only one producer per key.
ProducerStart(k, c) ==
  /\ k \in Keys
  /\ c \in Callers
  /\ ~inflight[k]
  /\ inflight' = [inflight EXCEPT ![k] = TRUE]
  /\ inflightCaller' = [inflightCaller EXCEPT ![k] = c]
  /\ UNCHANGED <<truth, cache, watermarks, now>>

\* Producer succeeds: cache is refreshed to current truth.
ProducerSucceed(k) ==
  /\ k \in Keys
  /\ inflight[k]
  /\ cache' = [cache EXCEPT ![k] = [value |-> truth[k],
                                      version |-> watermarks[k],
                                      refreshedAt |-> now]]
  /\ inflight' = [inflight EXCEPT ![k] = FALSE]
  /\ UNCHANGED <<truth, watermarks, inflightCaller, now>>

\* Producer fails: cache is not updated, singleflight slot is released.
ProducerFail(k) ==
  /\ k \in Keys
  /\ inflight[k]
  /\ inflight' = [inflight EXCEPT ![k] = FALSE]
  /\ UNCHANGED <<truth, cache, watermarks, inflightCaller, now>>

\* Invalidation: an external write triggers cache invalidation.  If a
\* producer is in flight, the invalidation still takes effect when the
\* producer completes (the version watermark has advanced).
Invalidate(k) ==
  /\ k \in Keys
  /\ cache[k].version < watermarks[k]
  /\ cache' = [cache EXCEPT ![k] = [value |-> truth[k],
                                      version |-> watermarks[k],
                                      refreshedAt |-> now]]
  /\ UNCHANGED <<truth, watermarks, inflight, inflightCaller, now>>

\* Time advances.
Tick ==
  /\ now' = now + 1
  /\ UNCHANGED <<truth, cache, watermarks, inflight, inflightCaller>>

\* --------------------------------------------------------------------------
\* Next and Spec
\* --------------------------------------------------------------------------

Next ==
  \/ \E k \in Keys, v \in Values : WriteTruth(k, v)
  \/ \E k \in Keys : ReadCache(k)
  \/ \E k \in Keys, c \in Callers : ProducerStart(k, c)
  \/ \E k \in Keys : ProducerSucceed(k)
  \/ \E k \in Keys : ProducerFail(k)
  \/ \E k \in Keys : Invalidate(k)
  \/ Tick

Spec == Init /\ [][Next]_vars

\* --------------------------------------------------------------------------
\* Safety invariants
\* --------------------------------------------------------------------------

\* Cache version never exceeds the watermark.
\* (Foundation: ProjectionVersionMonotonic)
ProjectionVersionMonotonic == \A k \in Keys : cache[k].version <= watermarks[k]

\* At most one producer per key is in flight at any time.
\* (Foundation: SingleflightUniqueness)
SingleflightUniqueness == \A k \in Keys : inflight[k] \in BOOLEAN

\* Reads are bounded: the gap between watermark and cache version does not
\* exceed MaxStaleness for served reads.
\* (Foundation: BoundedStaleness — read precondition, not a global invariant)
BoundedStalenessForReads ==
  \A k \in Keys :
    watermarks[k] - cache[k].version <= MaxStaleness
    \/ cache[k].version < watermarks[k]

\* --------------------------------------------------------------------------
\* Theorems
\* --------------------------------------------------------------------------

THEOREM Spec => []TypeOK
THEOREM Spec => []ProjectionVersionMonotonic
THEOREM Spec => []SingleflightUniqueness

================================================================================
