------------------------ MODULE MCGoChannelShutdown --------------------------
EXTENDS Naturals, Sequences, FiniteSets, TLC

\* Finite model instance of GoChannelShutdown for TLC. Constant operators bind
\* the constants; the VARIABLES line binds the base state variables by name so a
\* plain INSTANCE resolves (INSTANCE ... WITH only substitutes constants).

CONSTANTS p1, p2

Procs == {p1, p2}
BufCapacity == 1

VARIABLES buf, senderDone, receiverDone, channelClosed,
          ctxCancelled, shutdownRequested, delivered, dropped

INSTANCE GoChannelShutdown

\* Processes are interchangeable; collapse the symmetric state space.
Symmetry == Permutations({p1, p2})

\* delivered and dropped are counters incremented by an unbounded send/receive/
\* drop loop, so bound them for finite checking. The window still covers buffer
\* fill, drain, overflow-drop, and the close/cancel races.
StateConstraint ==
  /\ delivered <= 3
  /\ dropped <= 3

================================================================================
