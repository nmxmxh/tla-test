---
name: Model request
about: Request a new TLA+ model or model improvement
title: "Model: "
labels: ["model", "proposal"]
assignees: ""
---

## System Pattern

Describe the system pattern to model.

## Visible State

What external state matters to users or operators?

## Hidden State

What queues, caches, buffers, retries, epochs, locks, or pool counters exist
only to implement behavior?

## Init

What must be true before the component starts accepting work?

## Actions

List each action: enabled when ..., changes ..., leaves ... unchanged.

## Invariants

Which properties must always hold?

## Liveness / Fairness

If work remains enabled, what eventually happens?

## Real-Time Bounds

Upper/lower bounds, deadlines, TTLs, p99 budgets, retry ceilings.

## Refinement

Which higher-level contract does this implementation preserve?

## Model-Check or Test Mapping

Proposed finite model parameters and test mapping strategy.

## Implementation Target

Which language/framework/system should generated tests target first?
