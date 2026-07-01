------------------------- MODULE MCWebSocketAuthBroken -----------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

\* NEGATIVE CONTROL for WebSocketAuth.
\*
\* This model reuses the real base spec via INSTANCE and adds one deliberately
\* broken transition: a subscribe that skips the authentication guard, letting a
\* merely-open (never authenticated) connection subscribe to a topic. The real
\* Subscribe requires `c \in authenticated`. Running TLC here MUST report that
\* TopicAuthorized is violated — proving that invariant actually forbids
\* unauthorized subscriptions.

CONSTANTS c1, c2, t1

Connections == {c1, c2}
Topics == {t1}
MaxWriteQueue == 2

VARIABLES open, authenticated, subscriptions, writeQueue, closed, authExpired

INSTANCE WebSocketAuth

\* Same as Subscribe, but requires only that the connection is open — the
\* authentication check is removed (the injected bug).
BadSubscribe(c, t) ==
  /\ c \in open
  /\ t \in Topics
  /\ subscriptions' = [subscriptions EXCEPT ![c] = @ \cup {t}]
  /\ UNCHANGED <<open, authenticated, writeQueue, closed, authExpired>>

BrokenNext == Next \/ (\E c \in Connections, t \in Topics : BadSubscribe(c, t))

BrokenSpec == Init /\ [][BrokenNext]_vars

Symmetry == Permutations({c1, c2})

================================================================================
