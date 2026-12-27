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