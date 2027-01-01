# Simulation Orchestration Model

**Status: OPEN — proposal.**

## Responsibility
Coordinate domain progression, logical phases and cadence without owning domain policy or state.

## Reference phases
1. Advance simulation clock.
2. Resolve due world/process work.
3. Progress active actions and movement.
4. Commit validated consequences.
5. Publish committed facts/events.
6. Produce observer evidence.
7. Update cognition, appraisal and learning.
8. Update needs and time-dependent drives.
9. Refresh due opportunities and candidate projections.
10. Reconsider decisions when triggered or due.
11. Start/continue actions and update presentation projections.
12. Run bounded maintenance and diagnostics.

This is a reference order, not a requirement that every phase run every tick. Dependencies and commit boundaries determine actual scheduling.

## Cadence
Separate render frames, simulation steps, actor decision intervals, process cadence and presentation clocks. Use event-driven invalidation and bounded catch-up. Define pause, time acceleration, offline progress and save barriers.

## Rules
Stable ordering and seeded randomness; no unbounded work in a frame; no hidden cross-domain writes; every scheduled item has owner, due time, cancellation and idempotency semantics. Reconsideration is triggered by meaningful changes and bounded timers, not indiscriminate polling.

## Adaptive scheduling and computational budget

The orchestrator does not execute every phase on every semantic boundary. It asks the scheduler for eligible bounded work, preserving the causal phase order and owner commit boundaries.

Scheduling policy is specified in [SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md](SIMULATION_PERFORMANCE_AND_SCHEDULING_MODEL.md). Keep separate:
- authoritative simulation time;
- operation due time / execution cadence;
- supported computational fidelity;
- render/presentation cadence.

The scheduler may defer, coalesce, split or select a lower owner-approved fidelity mode for work that is safe to treat that way. It may not defer a hard commit/deadline, invent domain semantics or bypass owner validation. Each owner declares safe deferral, catch-up and fidelity behavior.

Priority is contextual, not a permanent rank for a subsystem. Urgent consequences and immediate threats outrank discretionary maintenance; relevance to Wilson is independent of camera visibility. Budget pressure must be observable, bounded and starvation-aware.

A dormant owner still exists in authoritative simulation time. On reactivation, it accounts for elapsed time through an owner-approved analytical advance, bounded milestone processing or detailed catch-up. It must revalidate current facts before committing. Not every missed tick is replayed, and no consequential intermediate transition may be silently skipped.

The scheduler is infrastructure, not a universal domain controller. It coordinates when and at what fidelity work runs; domain owners retain policy and state authority.
