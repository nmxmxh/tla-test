-------------------------- MODULE MCHermesProjection -------------------------
EXTENDS Naturals

\* Finite model instance of HermesProjection for TLC. MaxPublishes bounds the
\* number of publishes (and therefore the watermark/epoch state space). No
\* symmetry set is needed — there are no interchangeable model values.

MaxPublishes == 4

VARIABLES snapshot, epoch, watermark

INSTANCE HermesProjection

==============================================================================
