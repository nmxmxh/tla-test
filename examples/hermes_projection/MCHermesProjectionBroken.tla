----------------------- MODULE MCHermesProjectionBroken ----------------------
EXTENDS Naturals

\* NEGATIVE CONTROL for HermesProjection.
\*
\* This model reuses the real base spec via INSTANCE and adds one deliberately
\* broken transition: a publish that sets the bucket WITHOUT coupling it to the
\* status (it always writes bucket 1). This is exactly the torn-write the real
\* Publish forbids by construction. Running TLC here MUST report that
\* TearFreeRead is violated.
\*
\* This mirrors the negative control used against the Foundation Hermes spec:
\* break the status/bucket coupling and confirm TLC produces a counterexample
\* trace (e.g. status = "archived" with bucket = 1).

MaxPublishes == 4

VARIABLES snapshot, epoch, watermark

INSTANCE HermesProjection

\* Same as Publish, but decouples bucket from status (the injected bug).
BadPublish(s) ==
  /\ s \in Status
  /\ snapshot' = [status |-> s, bucket |-> 1, version |-> watermark + 1]
  /\ watermark' = watermark + 1
  /\ epoch' = epoch + 1

BrokenNext == Next \/ (\E s \in Status : BadPublish(s))

BrokenSpec == Init /\ [][BrokenNext]_vars

==============================================================================
