# Validation and Diagnostics Model

**Status: OPEN — proposal.**

## Responsibility
Make correctness, coherence, performance and emergent failures observable and reproducible, and evaluate whether valid simulation behavior can support worthwhile player experiences.

## Validation layers
1. Schema and content validation.
2. Unit and contract tests for each domain.
3. Property-based and metamorphic tests.
4. Curated causal/narrative scenarios.
5. Combinatorial interaction and sensory coverage.
6. Long-running seeded population simulations.
7. Save/load and replay tests, including durable memory continuity.
8. Engine adapter conformance and differential tests.
9. LLM-assisted qualitative experience review.
10. Human review and playtests of representative, borderline and disputed cases.

Correctness, experience potential and demonstrated player experience are separate claims. Passing one layer does not imply passing the next.

## Performance and scheduling diagnostics

Record due/trigger reason, queue age, priority inputs, selected fidelity, estimated and observed cost, deferral/coalescing/cancellation, deadline misses, stale-input rejection, catch-up work, budget pressure and overload/degradation decisions. Aggregate p50/p95/p99 cost, throughput, memory and queue latency by domain, operation, entity/region and fidelity. Keep production telemetry bounded and deterministic test traces detailed.

## Performance validation

Test variable render-frame partitions, different safe budgets, sparse/dense/clustered populations, long runs, overload recovery, starvation prevention, bounded catch-up, suspend/reactivate, save/load of pending work, fidelity promotion/demotion and differential F0/F1/F2/F3 runs where supported. Assert causal ordering, resource conservation, ownership, no hidden knowledge and declared tolerances. Measure frame-time contribution and tail latency; FPS alone is insufficient.

## Required diagnostics
Causal trace, state diff, owner mutation log, process lifecycle, candidate provenance, decision explanation, sensory detection/evidence, memory encoding/retrieval/update explanation, intention transitions, opportunity lifecycle, player command/outcome, random seed and content/prompt/model versions.

## Quality dimensions
Correctness, determinism, liveness, fairness, bounded resource use, scheduling fairness, deadline compliance, fidelity consistency, overload recovery, plausibility, variety, goal continuity, recovery, accessibility, sensory legibility, memory continuity, agency, experience breadth and presentation synchronization.

## Experience review signals
Repeated event/action sequences, long periods without meaningful player-facing change, excessive decision churn or inactivity, goal/project stagnation, opportunity scarcity or overload, player interventions with no observable consequence, and high event volume with low variety. These are diagnostic signals, not direct measures of enjoyment.

## Failure taxonomy
Hard invariant violation, contract mismatch, deadlock/stall, livelock/oscillation, starvation, runaway chain, impossible plan, hidden knowledge leak, sensory omniscience, memory corruption or implausible forgetting, save divergence, balance drift, scheduling starvation, deadline miss, runaway catch-up, fidelity divergence, engine adapter mismatch, inaccessible/opaque interaction and undesirable but technically valid emergent behavior.
