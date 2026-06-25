------------------------- MODULE MCCacheSingleflight -------------------------
EXTENDS Naturals, FiniteSets

CONSTANTS k1, v1, v2, caller1, caller2

INSTANCE CacheSingleflight
  WITH Keys <- {k1},
       Values <- {v1, v2},
       Callers <- {caller1, caller2},
       MaxStaleness <- 2

================================================================================
