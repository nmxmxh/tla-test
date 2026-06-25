--------------------------- MODULE MCWorkerQueue -----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS j1, j2, w1, w2

INSTANCE WorkerQueue
  WITH Jobs <- {j1, j2},
       Workers <- {w1, w2},
       Capacity <- 2,
       MaxRetries <- 2

=============================================================================
