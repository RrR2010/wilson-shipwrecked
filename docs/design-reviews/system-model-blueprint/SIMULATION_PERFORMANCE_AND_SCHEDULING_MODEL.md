# Simulation Performance and Adaptive Scheduling Model

**Status: OPEN — proposal; not a canonical runtime contract.**

## 1. Responsibility

Allocate bounded computational work across simulation domains while preserving authoritative causality, temporal continuity, observer knowledge boundaries and player-facing coherence.

This is a transversal infrastructure concern. It coordinates *when*, *how often* and at *what fidelity* eligible domain work runs. It does not own domain state, physical truth, cognition, motivation, behavior policy or presentation.

The objective is not maximum activity or maximum frame rate in isolation. It is the greatest useful simulation fidelity that fits a predictable resource budget without violating semantic guarantees.

## 2. Four independent dimensions

Keep these dimensions explicit:

- **Simulation time:** authoritative elapsed world time.
- **Execution cadence:** when a domain operation is scheduled and how often it runs.
- **Computational fidelity:** how much detail a valid operation computes.
- **Presentation cadence:** when visual/audio projections are updated or rendered.

They may influence one another but are not interchangeable. A 60 FPS renderer does not imply 60 cognitive updates per second. A plant may progress over simulated hours without per-frame work. A suspended actor can retain a valid state while its domain work is dormant.

Use one authoritative simulation-time source and deterministic semantic boundaries. Avoid a separate independent clock per subsystem unless a concrete contract requires one.

## 3. Scheduling contract

Every schedulable operation declares or exposes:

- stable operation/domain identity and authoritative owner;
- eligibility conditions and activation triggers;
- due time or event-driven invalidation conditions;
- minimum required cadence and preferred cadence, where applicable;
- maximum safe deferral / deadline;
- urgency class and contextual priority inputs;
- estimated and observed cost, including worst-case or tail cost;
- supported fidelity modes and safe degradation rules;
- bounded work unit / resumable continuation semantics;
- cancellation, coalescing, idempotency and stale-input revalidation rules;
- required inputs/version stamps and emitted diagnostics.

The scheduler chooses among eligible work. The owning domain still validates its inputs, computes domain meaning and commits mutations through its authority boundary.

A task is not made safe to defer merely because it is expensive. Its owner must define what can be delayed, approximated, coalesced or analytically advanced.

## 4. Priority is contextual, not a permanent system rank

Use priority bands as scheduling policy, not as hard-coded labels permanently attached to systems:

| Band | Meaning | Typical work |
|---|---|---|
| P0 — Critical | Must resolve at the next valid commit boundary to preserve invariants | pending authoritative commits, collision/interaction validity, critical process consequences |
| P1 — Immediate | Time-sensitive response; deferral can materially change outcome | immediate threat, action invalidation, urgent perception, interruption |
| P2 — Active | Work supporting an active actor/process/player interaction | current action progression, relevant movement, active project, due local simulation |
| P3 — Opportunistic | Useful but safely deferrable work | contemplation, memory consolidation, broad opportunity refresh, non-urgent exploration |
| P4 — Dormant | No periodic work; reactivate on trigger or due transition | inactive distant actors, quiescent regions, dormant processes |

Priority is recomputed from context. Relevant inputs may include:
- danger and time-to-consequence;
- active action/intention dependencies;
- pending authoritative consequences;
- proximity and visibility to the player;
- relevance to Wilson or another observer, independent of camera visibility;
- newly available sensory stimuli or changed access;
- player intervention or active interaction;
- process deadlines and accumulated elapsed time;
- time already waiting, to prevent starvation;
- uncertainty or invalidated assumptions that require revalidation.

Player proximity and Wilson relevance are separate signals. A visible but irrelevant region need not receive full cognition. A region outside the camera may still matter to Wilson or to an authoritative environmental process.

Do not let a narrative-interest score override physical deadlines or domain invariants. Experience relevance may influence discretionary work only within declared safety bounds.

## 5. Adaptive fidelity modes

Scheduling frequency and computational fidelity are separate decisions. An eligible operation may run at a reduced fidelity while remaining semantically valid.

### F0 — Full / interactive

Detailed spatial queries, active movement and action progression, relevant sensory access, actor behavior and required interaction resolution. Use where immediate interaction, precision or player-visible causality requires it.

### F1 — Reduced / local

Lower-frequency or selective evaluation; bounded nearby queries; simplified movement or behavior projections; fewer candidate sources. Preserve active commitments, deadlines and meaningful consequences.

### F2 — Abstract / process-level

Advance a domain through a validated coarse transition or elapsed-time model without simulating every intermediate detail. Appropriate for distant ecology, slow environmental change and inactive populations when their contracts permit it.

### F3 — Dormant / event-reactivated

No periodic computation. Preserve authoritative state and schedule reactivation on relevant events, deadlines, proximity/access changes or explicit requests.

These are conceptual fidelity classes, not a requirement to implement four global modes or to use identical modes for every domain. Each owner defines the safe modes it supports. Some work, especially an already-pending authoritative commit, may have no reduced-fidelity substitute.

### Fidelity transitions

Promote fidelity before an interaction requires detail, not after an irreversible outcome has been approximated away. Demotion may occur after a safe boundary. Use hysteresis or minimum residence windows where rapid switching would cause churn.

When reactivating, rebuild derived projections and revalidate current world conditions. Never assume a remembered target, resource, route or opportunity is still valid.

## 6. Event-driven scheduling and invalidation

Prefer explicit triggers over indiscriminate polling.

Examples:
- sound emission schedules sensory-access evaluation only for potentially exposed observers;
- movement/orientation changes request a bounded passive spatial perception refresh;
- object movement invalidates affected spatial/perception projections;
- a need crossing a semantic band schedules appraisal/reconsideration;
- a resource loss invalidates a project requirement projection;
- an action commit schedules only its declared downstream consequences;
- a player entering a region promotes relevant presentation and local simulation;
- a process deadline schedules its owning process even if no observer is nearby.

Triggers should be typed, coalesced and ordered. Multiple equivalent invalidations can collapse into one refresh using the newest authoritative snapshot. Do not turn the event bus into an unbounded recursive reaction engine.

Periodic fallback work is allowed where event coverage cannot guarantee correctness, but it must be bounded, justified and observable.

## 7. Budget management and overload

A simulation budget is a resource envelope, not permission to violate correctness.

Budget dimensions may include:
- wall-clock milliseconds per host frame or scheduling window;
- maximum operations / entities examined per work slice;
- maximum pending queue size and causal propagation depth;
- memory/cache limits;
- latency/deadline limits for urgent work.

The scheduler should:
1. reserve capacity for mandatory commit and invariant-preserving work;
2. select eligible work by urgency, deadline, dependency, contextual relevance and aging;
3. split large operations into bounded resumable slices where semantics permit;
4. defer or coalesce discretionary work under load;
5. choose a lower supported fidelity when safe;
6. expose overload, missed deadlines, queue age and degradation decisions.

Avoid an unbounded loop trying to catch up inside one frame. Use explicit catch-up limits and carry remaining safe work forward.

### Starvation and fairness

Aging may raise the priority of eligible low-priority work over time, but cannot outrank a hard safety deadline. Define maximum deferral for work that must eventually run. If that bound cannot be met under sustained overload, report a capacity failure rather than silently starving the task.

### Cost accounting

Track estimates and observed distributions by domain, operation type, entity/region and fidelity mode. Average cost alone is insufficient; use tail latency and worst-case workload fixtures. Cost estimates guide scheduling, not domain correctness.

## 8. Time-dependent processes and suspended work

Suspending computation does not stop authoritative time unless the simulation itself is paused.

On reactivation, an owner may:
- analytically advance elapsed time using a validated transition function;
- process a bounded number of due milestones;
- split catch-up across multiple windows;
- declare that exact intermediate simulation is required and schedule it at the necessary fidelity.

The choice is domain-owned. It must preserve resource bounds, monotonicity where required, deadlines, causal ordering and meaningful intermediate events.

Do not blindly replay every missed tick. Do not blindly jump to a final state either. If an intermediate transition could change another actor's knowledge, resource access, survival or an irreversible consequence, the coarse model must account for it or the work cannot be safely collapsed.

Offline progression is a policy over the same domain contracts, not a second simulation architecture.

## 9. Presentation and player-facing coherence

Presentation may run at render cadence and interpolate between semantic snapshots. It is not the simulation clock and cannot commit outcomes.

Promote relevant world/actor state before a player can interact with it or before a visible event would require detail that was discarded. A visible entity can use simplified background simulation until an interaction/observation threshold is crossed, then enter a detailed mode at a safe boundary.

Do not use camera visibility as the sole relevance criterion. Do not make the world freeze outside the viewport. Do not create artificial player advantage or disadvantage through unexplained changes in elapsed time.

Semantic action/reaction duration remains gameplay-owned when it affects occupancy, interruption or causal readability. Animation completion remains presentation-owned.

## 10. Determinism, replay and save/load

Scheduling decisions that can affect authoritative outcomes must be deterministic under a declared policy or explicitly recorded as replay inputs. Stable ordering, keyed randomness, due-time semantics, coalescing and tie-breaking must be reproducible.

A different render-frame partition or safe budget allocation should not create arbitrary domain divergence. Where fidelity modes intentionally permit approximation, define comparison tolerances and semantic equivalence properties.

Persist durable owner state and the minimal causal lifecycle required to resume pending work. Rebuild reconstructible queues, indexes and caches from authoritative causes where possible. If a pending task cannot be reconstructed safely, persist its minimal stable identity, due metadata and idempotency state — never a renderer callback or transient pointer.

## 11. Domain ownership boundaries

- World/process owners define safe time advancement and consequence semantics.
- Perception defines access/detection work and bounded spatial refresh requirements.
- Cognition/learning define event-driven and maintenance work, including safe consolidation/decay cadence.
- Behavior domains define reconsideration triggers and candidate-source costs; scheduler does not choose goals.
- Action execution defines commit checkpoints, interruption and active progression.
- Presentation defines render cadence and projection interpolation.
- Orchestrator/scheduler coordinates order, eligibility, budget and bounded execution.
- Diagnostics records why work ran, was skipped, deferred, coalesced, degraded or reactivated.

No universal manager owns domain policy. No low-priority work may mutate another owner's state directly.

## 12. Required diagnostics

For every scheduled work item, record enough to explain:
- owner/domain and operation;
- due time, eligibility and trigger source;
- priority inputs and selected band;
- selected fidelity mode and why;
- estimated/observed cost;
- queue age, deferral count and deadline status;
- input snapshot/version and stale-result rejection;
- coalescing/cancellation/retry/idempotency decision;
- resulting mutations/events or explicit no-op;
- budget pressure and degradation/overload reason.

Diagnostics must be sampled/bounded in production and richer in deterministic test runs.

## 13. Validation requirements

### Correctness and temporal properties
- same elapsed simulation time under different render-frame partitions preserves authoritative outcomes within declared tolerances;
- pause/resume and time-scale changes preserve semantic ordering;
- due work runs no earlier than permitted and no later than its declared safe bound;
- deferred work revalidates current state before committing;
- suspended processes account for elapsed time without duplicate or missing effects;
- coalescing preserves the newest relevant facts and does not erase required causal transitions;
- save/load reconstructs pending work and idempotency;
- player visibility does not leak knowledge to Wilson;
- low-fidelity background simulation does not teleport resources or bypass physical constraints.

### Scheduling properties
- critical work is not starved by discretionary work;
- eligible bounded work eventually runs under a sustainable load;
- overload is observable and bounded;
- no unbounded catch-up or queue growth;
- priority aging does not violate hard deadlines;
- fidelity promotion/demotion does not oscillate indefinitely;
- changing budget allocation does not reorder causally dependent commits.

### Fidelity differential tests
Run equivalent scenarios at F0/F1/F2/F3 where supported. Compare invariants, resource conservation, survival, causal ordering, ownership and declared outcome distributions. Exact trajectories need not match when the abstraction explicitly permits variation; differences must be declared, bounded and explainable.

### Performance tests
Measure frame-time contribution, operation throughput, queue latency, p50/p95/p99 cost, memory, entity/region scaling and overload recovery. Test sparse, dense, clustered, adversarial and long-duration worlds. FPS is one metric, not the objective by itself.

## 14. Adoption sequence

1. Inventory actual runtime cadences, due metadata, event triggers, caches and expensive scans.
2. Add per-domain cost/latency diagnostics before changing scheduling policy.
3. Define owner-level scheduling descriptors and safe deferral/fidelity contracts.
4. Introduce bounded queues and deterministic priority/deadline selection.
5. Add event-driven invalidation and coalescing where contracts support it.
6. Add validated abstract advancement for selected slow processes.
7. Add adaptive fidelity promotion/demotion at safe boundaries.
8. Validate under generated loads and engine-backed profiling.
9. Tune budgets and policies from measured target-platform data.

Do not begin by adding a global scheduler that replaces all existing clocks. Adopt incrementally around explicit owner contracts.

## 15. Open decisions

- Which operations require hard deadlines versus best-effort cadence?
- Which owners can analytically advance elapsed time, and with what error bounds?
- What is the target hardware/frame budget and reserved simulation share?
- Which spatial queries can be indexed or incrementally invalidated?
- What deterministic policy governs budget-induced deferral?
- Which fidelity differences are acceptable for each domain?
- What is the required behavior during pause, fast-forward, offline progression and severe overload?
