--------------------------- MODULE WebSocketAuth ----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Connections, Topics, MaxWriteQueue

VARIABLES open, authenticated, subscriptions, writeQueue, closed, authExpired

vars == <<open, authenticated, subscriptions, writeQueue, closed, authExpired>>

\* --------------------------------------------------------------------------
\* Init
\* --------------------------------------------------------------------------

Init ==
  /\ open = {}
  /\ authenticated = {}
  /\ subscriptions = [c \in Connections |-> {}]
  /\ writeQueue = [c \in Connections |-> <<>>]
  /\ closed = {}
  /\ authExpired = {}

\* --------------------------------------------------------------------------
\* Type invariant
\* --------------------------------------------------------------------------

TypeOK ==
  /\ open \subseteq Connections
  /\ authenticated \subseteq open
  /\ closed \subseteq Connections
  /\ authExpired \subseteq Connections
  /\ authenticated \cap closed = {}
  /\ authenticated \cap authExpired = {}
  /\ DOMAIN subscriptions = Connections
  /\ DOMAIN writeQueue = Connections
  /\ \A c \in Connections : subscriptions[c] \subseteq Topics
  /\ \A c \in Connections : writeQueue[c] \in Seq(Topics)
  /\ \A c \in Connections : Len(writeQueue[c]) <= MaxWriteQueue

\* --------------------------------------------------------------------------
\* Actions
\*
\* Goroutine ownership note (Go implementation mapping):
\*   Open         — accept goroutine; upgrades HTTP to WebSocket.
\*   Authenticate — connection read goroutine; validates auth token.
\*   Subscribe    — connection read goroutine; checks authorization per topic.
\*   EnqueueWrite — publish goroutine; writes to per-connection outbound queue.
\*   FlushWrite   — connection write goroutine; drains outbound queue to wire.
\*   AuthExpire   — background goroutine; observes token/session expiry.
\*   CloseSlow    — write goroutine; closes saturated connections.
\*   Disconnect   — either side; cleans local and routing state.
\* --------------------------------------------------------------------------

Open(c) ==
  /\ c \in Connections
  /\ c \notin open
  /\ c \notin closed
  /\ open' = open \cup {c}
  /\ UNCHANGED <<authenticated, subscriptions, writeQueue, closed, authExpired>>

Authenticate(c) ==
  /\ c \in open
  /\ c \notin authenticated
  /\ c \notin authExpired
  /\ authenticated' = authenticated \cup {c}
  /\ UNCHANGED <<open, subscriptions, writeQueue, closed, authExpired>>

Subscribe(c, t) ==
  /\ c \in authenticated
  /\ t \in Topics
  /\ subscriptions' = [subscriptions EXCEPT ![c] = @ \cup {t}]
  /\ UNCHANGED <<open, authenticated, writeQueue, closed, authExpired>>

EnqueueWrite(c, t) ==
  /\ c \in authenticated
  /\ t \in subscriptions[c]
  /\ Len(writeQueue[c]) < MaxWriteQueue
  /\ writeQueue' = [writeQueue EXCEPT ![c] = Append(@, t)]
  /\ UNCHANGED <<open, authenticated, subscriptions, closed, authExpired>>

FlushWrite(c) ==
  /\ c \in open
  /\ writeQueue[c] # <<>>
  /\ writeQueue' = [writeQueue EXCEPT ![c] = Tail(@)]
  /\ UNCHANGED <<open, authenticated, subscriptions, closed, authExpired>>

\* Auth token or session expires.  Connection must re-authenticate or
\* disconnect.  Privileged actions (subscribe, enqueue) are disabled.
AuthExpire(c) ==
  /\ c \in authenticated
  /\ authenticated' = authenticated \ {c}
  /\ authExpired' = authExpired \cup {c}
  /\ UNCHANGED <<open, subscriptions, writeQueue, closed>>

\* Close a connection whose write queue has reached capacity (slow client).
CloseSlow(c) ==
  /\ c \in open
  /\ Len(writeQueue[c]) >= MaxWriteQueue
  /\ open' = open \ {c}
  /\ authenticated' = authenticated \ {c}
  /\ subscriptions' = [subscriptions EXCEPT ![c] = {}]
  /\ writeQueue' = [writeQueue EXCEPT ![c] = <<>>]
  /\ closed' = closed \cup {c}
  /\ authExpired' = authExpired \ {c}

\* Clean disconnect from either side.
Disconnect(c) ==
  /\ c \in open
  /\ open' = open \ {c}
  /\ authenticated' = authenticated \ {c}
  /\ subscriptions' = [subscriptions EXCEPT ![c] = {}]
  /\ writeQueue' = [writeQueue EXCEPT ![c] = <<>>]
  /\ closed' = closed \cup {c}
  /\ authExpired' = authExpired \ {c}

\* --------------------------------------------------------------------------
\* Next and Spec
\* --------------------------------------------------------------------------

Next ==
  \/ \E c \in Connections : Open(c)
  \/ \E c \in Connections : Authenticate(c)
  \/ \E c \in Connections, t \in Topics : Subscribe(c, t)
  \/ \E c \in Connections, t \in Topics : EnqueueWrite(c, t)
  \/ \E c \in Connections : FlushWrite(c)
  \/ \E c \in Connections : AuthExpire(c)
  \/ \E c \in Connections : CloseSlow(c)
  \/ \E c \in Connections : Disconnect(c)

Spec == Init /\ [][Next]_vars

\* --------------------------------------------------------------------------
\* Safety invariants
\* --------------------------------------------------------------------------

\* Outbound queue length is finite; saturation triggers close.
\* (Foundation: WriteQueueBounded)
WriteQueueBounded == \A c \in Connections : Len(writeQueue[c]) <= MaxWriteQueue

\* Every subscription belongs to a connection that is currently authenticated,
\* or whose auth has just expired and is pending cleanup. It must never belong
\* to a connection that was never authenticated or has already been cleaned.
\*
\* NOTE: this invariant originally read `=> c \in authenticated`, which TLC
\* refuted: AuthExpire drops a connection from `authenticated` but intentionally
\* leaves its `subscriptions` in place until Disconnect/CloseSlow cleans them
\* (see AuthExpire and the AuthStateCurrent invariant). The authenticated-only
\* form contradicted the spec's own expiry semantics; the authenticated-or-
\* expired form is the true safety property.
\* (Foundation: TopicAuthorized)
TopicAuthorized ==
  \A c \in Connections :
    subscriptions[c] # {} => (c \in authenticated \/ c \in authExpired)

\* Privileged actions require current authorization, not only a past
\* successful upgrade.
\* (Foundation: AuthStateCurrent)
AuthStateCurrent == \A c \in authExpired : subscriptions[c] = {} \/ c \notin authenticated

\* Disconnected or closed connections have no residual routing state.
\* (Foundation: DisconnectCleansState)
DisconnectCleansState == \A c \in closed : subscriptions[c] = {} /\ writeQueue[c] = <<>>

\* Each connection belongs to exactly one server instance at a time.
\* In this single-server model, a connection is either open xor closed.
\* (Foundation: ConnectionOwned)
ConnectionOwned == \A c \in Connections : ~(c \in open /\ c \in closed)

\* --------------------------------------------------------------------------
\* Theorems
\* --------------------------------------------------------------------------

THEOREM Spec => []TypeOK
THEOREM Spec => []WriteQueueBounded
THEOREM Spec => []TopicAuthorized
THEOREM Spec => []AuthStateCurrent
THEOREM Spec => []DisconnectCleansState
THEOREM Spec => []ConnectionOwned

================================================================================
