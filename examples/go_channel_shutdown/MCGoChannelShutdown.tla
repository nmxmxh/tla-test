------------------------ MODULE MCGoChannelShutdown --------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS p1, p2

INSTANCE GoChannelShutdown
  WITH Procs <- {p1, p2},
       BufCapacity <- 1

================================================================================
