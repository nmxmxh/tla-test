--------------------------- MODULE MCWorkerQueue -----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS j1, j2, w1

INSTANCE WorkerQueue
  WITH Jobs <- {j1, j2},
       Workers <- {w1},
       Capacity <- 2,
       MaxRetries <- 2

=============================================================================
