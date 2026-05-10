----------------------------- MODULE WorkerQueue -----------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANTS Jobs, Workers, Capacity, MaxRetries

ASSUME Capacity \in Nat
ASSUME MaxRetries \in Nat

States == {"new", "queued", "running", "succeeded", "failed", "cancelled"}
TerminalStates == {"succeeded", "failed", "cancelled"}
None == "none"

VARIABLES queue, state, retries, owner

RECURSIVE RemoveJob(_, _)
RemoveJob(q, j) ==
  IF q = <<>> THEN <<>>
  ELSE IF Head(q) = j THEN RemoveJob(Tail(q), j)
  ELSE <<Head(q)>> \o RemoveJob(Tail(q), j)

TypeOK ==
  /\ queue \in Seq(Jobs)
  /\ Len(queue) <= Capacity
  /\ state \in [Jobs -> States]
  /\ retries \in [Jobs -> 0..MaxRetries]
  /\ owner \in [Jobs -> Workers \cup {None}]

Init ==
  /\ queue = <<>>
  /\ state = [j \in Jobs |-> "new"]
  /\ retries = [j \in Jobs |-> 0]
  /\ owner = [j \in Jobs |-> None]

IsTerminal(j) == state[j] \in TerminalStates

Enqueue(j) ==
  /\ state[j] = "new"
  /\ Len(queue) < Capacity
  /\ queue' = Append(queue, j)
  /\ state' = [state EXCEPT ![j] = "queued"]
  /\ UNCHANGED <<retries, owner>>

Dequeue(w) ==
  /\ queue # <<>>
  /\ Head(queue) \in Jobs
  /\ owner[Head(queue)] = None
  /\ state[Head(queue)] = "queued"
  /\ LET j == Head(queue) IN
      /\ queue' = Tail(queue)
      /\ state' = [state EXCEPT ![j] = "running"]
      /\ owner' = [owner EXCEPT ![j] = w]
  /\ UNCHANGED retries

Complete(j) ==
  /\ state[j] = "running"
  /\ state' = [state EXCEPT ![j] = "succeeded"]
  /\ owner' = [owner EXCEPT ![j] = None]
  /\ UNCHANGED <<queue, retries>>

Retry(j) ==
  /\ state[j] = "running"
  /\ retries[j] < MaxRetries
  /\ Len(queue) < Capacity
  /\ queue' = Append(queue, j)
  /\ state' = [state EXCEPT ![j] = "queued"]
  /\ retries' = [retries EXCEPT ![j] = @ + 1]
  /\ owner' = [owner EXCEPT ![j] = None]

FailExhausted(j) ==
  /\ state[j] = "running"
  /\ retries[j] = MaxRetries
  /\ state' = [state EXCEPT ![j] = "failed"]
  /\ owner' = [owner EXCEPT ![j] = None]
  /\ UNCHANGED <<queue, retries>>

Cancel(j) ==
  /\ ~IsTerminal(j)
  /\ state' = [state EXCEPT ![j] = "cancelled"]
  /\ queue' = RemoveJob(queue, j)
  /\ owner' = [owner EXCEPT ![j] = None]
  /\ UNCHANGED retries

Next ==
  \/ \E j \in Jobs : Enqueue(j)
  \/ \E w \in Workers : Dequeue(w)
  \/ \E j \in Jobs : Complete(j)
  \/ \E j \in Jobs : Retry(j)
  \/ \E j \in Jobs : FailExhausted(j)
  \/ \E j \in Jobs : Cancel(j)

QueueBounded == Len(queue) <= Capacity

RetryBudgetBounded == \A j \in Jobs : retries[j] <= MaxRetries

KnownJobStates == \A j \in Jobs : state[j] \in States

TerminalStable ==
  \A j \in Jobs :
    IsTerminal(j) => owner[j] = None

Spec == Init /\ [][Next]_<<queue, state, retries, owner>>

=============================================================================
