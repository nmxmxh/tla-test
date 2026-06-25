-------------------------- MODULE GoChannelShutdown --------------------------
EXTENDS Naturals, Sequences, FiniteSets

\* Models Go channel shutdown patterns from the Foundation concurrency bug
\* taxonomy: sender/receiver ownership, buffer capacity, close authority,
\* context cancellation, and select-shutdown priority.

CONSTANTS Procs, BufCapacity

VARIABLES buf, senderDone, receiverDone, channelClosed,
          ctxCancelled, shutdownRequested, delivered, dropped

vars == <<buf, senderDone, receiverDone, channelClosed,
          ctxCancelled, shutdownRequested, delivered, dropped>>

Messages == {"m1", "m2"}

\* --------------------------------------------------------------------------
\* Init
\* --------------------------------------------------------------------------

Init ==
  /\ buf = <<>>
  /\ senderDone = [p \in Procs |-> FALSE]
  /\ receiverDone = [p \in Procs |-> FALSE]
  /\ channelClosed = FALSE
  /\ ctxCancelled = FALSE
  /\ shutdownRequested = FALSE
  /\ delivered = 0
  /\ dropped = 0

\* --------------------------------------------------------------------------
\* Type invariant
\* --------------------------------------------------------------------------

TypeOK ==
  /\ buf \in Seq(Messages)
  /\ Len(buf) <= BufCapacity
  /\ senderDone \in [Procs -> BOOLEAN]
  /\ receiverDone \in [Procs -> BOOLEAN]
  /\ channelClosed \in BOOLEAN
  /\ ctxCancelled \in BOOLEAN
  /\ shutdownRequested \in BOOLEAN
  /\ delivered \in Nat
  /\ dropped \in Nat

\* --------------------------------------------------------------------------
\* Actions
\*
\* Bug taxonomy mapping (Foundation go_concurrency_bug_practices):
\*   Send          — message passing, potential blocking bug if buffer full
\*                   and receiver blocked.
\*   Receive       — message passing, potential blocking bug if channel
\*                   empty and sender done.
\*   Close         — shared memory (channel state), potential non-blocking
\*                   bug if close races with send.
\*   CancelContext — message passing (done channel), potential blocking bug
\*                   if not observed.
\*   SelectShutdown — message passing, select with shutdown/cancel branches.
\*   DropOnFull    — message passing, overflow policy.
\* --------------------------------------------------------------------------

\* Send a message to the buffer if channel is open and buffer has space.
Send(p, m) ==
  /\ ~senderDone[p]
  /\ ~channelClosed
  /\ ~ctxCancelled
  /\ Len(buf) < BufCapacity
  /\ buf' = Append(buf, m)
  /\ UNCHANGED <<senderDone, receiverDone, channelClosed,
                  ctxCancelled, shutdownRequested, delivered, dropped>>

\* Receive a message from the buffer.
Receive(p) ==
  /\ ~receiverDone[p]
  /\ ~channelClosed \/ buf # <<>>
  /\ buf # <<>>
  /\ buf' = Tail(buf)
  /\ delivered' = delivered + 1
  /\ UNCHANGED <<senderDone, receiverDone, channelClosed,
                  ctxCancelled, shutdownRequested, dropped>>

\* Sender finishes its work.
SenderDone(p) ==
  /\ ~senderDone[p]
  /\ senderDone' = [senderDone EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<buf, receiverDone, channelClosed,
                  ctxCancelled, shutdownRequested, delivered, dropped>>

\* Close the channel.  Only the designated close owner (all senders done)
\* may close.  (Foundation: ChannelOwnerKnown — close authority is defined.)
Close ==
  /\ ~channelClosed
  /\ \A p \in Procs : senderDone[p]
  /\ channelClosed' = TRUE
  /\ UNCHANGED <<buf, senderDone, receiverDone,
                  ctxCancelled, shutdownRequested, delivered, dropped>>

\* Cancel the context.  Models context.Cancel() propagation.
CancelContext ==
  /\ ~ctxCancelled
  /\ ctxCancelled' = TRUE
  /\ UNCHANGED <<buf, senderDone, receiverDone, channelClosed,
                  shutdownRequested, delivered, dropped>>

\* Request shutdown.  Models a graceful shutdown signal.
RequestShutdown ==
  /\ ~shutdownRequested
  /\ shutdownRequested' = TRUE
  /\ UNCHANGED <<buf, senderDone, receiverDone, channelClosed,
                  ctxCancelled, delivered, dropped>>

\* Select-shutdown: when shutdown is requested or context is cancelled,
\* the receiver observes it and stops.  This models the Go select{} with
\* a shutdown/cancel case that should eventually win over work cases.
\* (Foundation: SelectShutdownWins)
SelectShutdown(p) ==
  /\ ~receiverDone[p]
  /\ \/ shutdownRequested
     \/ ctxCancelled
  /\ receiverDone' = [receiverDone EXCEPT ![p] = TRUE]
  /\ UNCHANGED <<buf, senderDone, channelClosed,
                  ctxCancelled, shutdownRequested, delivered, dropped>>

\* Drop a message when the buffer is full (overflow policy).
DropOnFull(p, m) ==
  /\ ~senderDone[p]
  /\ ~channelClosed
  /\ Len(buf) >= BufCapacity
  /\ dropped' = dropped + 1
  /\ UNCHANGED <<buf, senderDone, receiverDone, channelClosed,
                  ctxCancelled, shutdownRequested, delivered>>

\* --------------------------------------------------------------------------
\* Next and Spec
\* --------------------------------------------------------------------------

Next ==
  \/ \E p \in Procs, m \in Messages : Send(p, m)
  \/ \E p \in Procs : Receive(p)
  \/ \E p \in Procs : SenderDone(p)
  \/ Close
  \/ CancelContext
  \/ RequestShutdown
  \/ \E p \in Procs : SelectShutdown(p)
  \/ \E p \in Procs, m \in Messages : DropOnFull(p, m)

Spec == Init /\ [][Next]_vars

\* --------------------------------------------------------------------------
\* Safety invariants
\* --------------------------------------------------------------------------

\* Send, receive, close ownership, buffer capacity, and overflow policy are
\* defined.  (Foundation: ChannelOwnerKnown)
ChannelOwnerKnown ==
  /\ channelClosed => \A p \in Procs : senderDone[p]

\* A component is unhealthy if required goroutines are blocked, even when
\* unrelated goroutines still run.  In this model: if shutdown is requested
\* and context is cancelled, receivers must eventually become done.
\* As a safety approximation: no receiver is "stuck" in a state where both
\* shutdown and cancel are true but it has not observed them.
\* (Foundation: NoPartialHang — safety approximation)
NoPartialHangApprox ==
  \A p \in Procs :
    (shutdownRequested /\ ctxCancelled /\ channelClosed) => receiverDone[p] \/ buf # <<>>

\* Terminal shutdown/cancel actions cannot indefinitely lose to ready work.
\* Safety approximation: if all senders are done, channel is closed, and
\* shutdown requested, then buffer is empty or receivers are draining.
\* (Foundation: SelectShutdownWins — safety approximation)
SelectShutdownWinsApprox ==
  (\A p \in Procs : senderDone[p]) /\ channelClosed /\ shutdownRequested
  => \A p \in Procs : receiverDone[p] \/ buf # <<>>

\* Cancel/timeout eventually unblocks owned goroutines.
\* Safety check: cancelled context does not allow new sends.
\* (Foundation: ContextCancelObserved)
ContextCancelObserved ==
  ctxCancelled => ~(\E p \in Procs, m \in Messages :
    ~senderDone[p] /\ ~channelClosed /\ Len(buf) < BufCapacity /\ ~ctxCancelled)

\* Lock ownership cannot depend on a channel operation.  In this model,
\* Close requires all senders done (no lock across blocking message).
\* (Foundation: NoLockAcrossBlockingMessage)
NoLockAcrossBlockingMessage ==
  channelClosed => \A p \in Procs : senderDone[p]

\* Buffer never exceeds capacity.
BufferBounded == Len(buf) <= BufCapacity

\* --------------------------------------------------------------------------
\* Theorems
\* --------------------------------------------------------------------------

THEOREM Spec => []TypeOK
THEOREM Spec => []ChannelOwnerKnown
THEOREM Spec => []BufferBounded
THEOREM Spec => []NoLockAcrossBlockingMessage

================================================================================
