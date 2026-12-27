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