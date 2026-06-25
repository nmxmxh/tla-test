-------------------------- MODULE MCWebSocketAuth ----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS c1, c2, t1

INSTANCE WebSocketAuth
  WITH Connections <- {c1, c2},
       Topics <- {t1},
       MaxWriteQueue <- 2

================================================================================
