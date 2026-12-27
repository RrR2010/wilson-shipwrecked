# Causality and Scheduling Model

**Status: OPEN — proposal.**

## Responsibility
Ensure concurrent processes, actions and consequences resolve in a deterministic, bounded and explainable order.

## Concepts
Simulation timestamp and logical phase; cause/effect reference and causal depth; due work and dependency ordering; atomic commit boundary; conflict/stacking policy; idempotency key and duplicate suppression; bounded propagation budget; deferred consequence and retry policy.

## Resolution contract
A domain computes a proposal from an explicit snapshot. The owner validates and commits it. The commit emits facts/events. Downstream work is scheduled according to declared causality and phase rules.

## Invariants
- No unbounded recursive reaction chains.
- No duplicate commit from replay or retry.
- No mutation based on stale assumptions without revalidation.
- Stable ordering for simultaneous work.
- Cycles are impossible by construction or bounded and diagnosed.
- Every consequential mutation has a causal trace.
- A failed downstream effect does not silently roll back unrelated committed facts.

Distinguish simulation time, logical ordering, wall-clock time and render time. Define simultaneous-event policy, catch-up limits, pause behavior and offline advancement.

## Computational scheduling constraints

Causal ordering and computational scheduling are related but distinct. The scheduler may choose when an eligible operation runs, but cannot reorder dependent commits or make a downstream effect observe an uncommitted cause.

Every due item needs stable identity, owner, eligibility, deadline/maximum safe deferral, idempotency and cancellation semantics. Large work must be bounded or resumable. Coalescing may collapse redundant derived refreshes, but must not erase a required causal transition.

Under load, mandatory commit work and hard temporal constraints take precedence over discretionary maintenance. Low-priority eligible work uses aging/fairness within safety limits; sustained inability to meet a declared bound is a visible capacity failure, not silent starvation.

A deferred process continues to experience authoritative simulation time unless the simulation is paused. Its owner chooses valid elapsed-time advancement or bounded catch-up. Revalidation against current state is required before any delayed mutation.

See [SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md](SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md) for priority, fidelity, budget, overload and validation contracts.
