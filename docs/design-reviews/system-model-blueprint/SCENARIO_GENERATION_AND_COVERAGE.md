# Scenario Generation and Coverage

**Status: OPEN — proposal.**

## Purpose
Generate broad, reproducible scenario populations without hand-authoring an unmaintainable infinite list. Curated scenarios remain semantic anchors; generated scenarios explore combinations and edge cases.

## Scenario grammar
A scenario is a constrained composition of: world/content fixture; initial world and actor state; actors and sensory/cognitive capability profiles; goals, motives and knowledge; environment and active processes; spatial/topological layout; player profile/lens and interventions; time horizon and familiarity stage; execution budget/load profile; scheduling policy and fidelity profile; suspension/reactivation points; random seed; expected invariants, observations, experience hypotheses and coverage tags.

## Dimensions
Presence/absence of Wilson, animals, player, Director, resources, hazards, processes, goals, memory states, sensory modalities, weather, distance, obstruction, time pressure, save/load, interruptions, player agency, session length, first/repeated exposure and return after absence.

## Player and experience dimensions
Rotate representative, combinable player lenses: observer, explorer, caretaker, experimenter, creator, casual short-session player, long-term returning player, story-seeker and system-master. These are test lenses, not rigid personas.

Track experience coverage across curiosity, agency, consequence, surprise, expression, discovery, mastery, rhythm, attachment, variety, legibility and continuity. A scenario may support some dimensions and not others; the portfolio should reveal gaps.

## Horizons
- Short: seconds/minutes and immediate sensory/action consequences.
- Medium: hours/days, resource cycles, habits, projects and session arcs.
- Long: weeks/months or accelerated simulation, ambitions, ecology, wear, memory, familiarity, return and opportunity pacing.

## Coverage strategy
Pairwise coverage for broad dimensions; risk-weighted 3-way/4-way combinations for interacting mechanics; boundary-value and adversarial generation; state-machine transition coverage; causal-chain coverage; seeded Monte Carlo populations; regression fixtures for every defect.

Do not pursue full Cartesian coverage: it explodes combinatorially. Aim for exhaustive coverage of meaningful dimensions and high-risk intersections, not every possible state combination. Track uncovered high-risk combinations explicitly.

## Performance and scheduling dimensions

Generate sparse, dense, clustered and adversarial populations; vary actor/region counts, active versus dormant proportions, event bursts, simultaneous deadlines, long-running processes, player/Wilson relevance, render partition, time scale, pause/offline progression, budget pressure and supported fidelity modes. Include scenarios where a low-priority task waits while urgent work repeatedly arrives, and where a dormant process must account for elapsed time on reactivation.

Record queue age, due-time compliance, work cost, fidelity transitions, skipped/coalesced work, catch-up volume, deadline misses and overload recovery. Compare F0/F1/F2/F3 only for domains that explicitly support those modes.

## Oracles
Each scenario declares properties: invariants, eventual outcomes, bounded time, causal ordering, permitted ranges, no hidden knowledge, no duplicate effects, save equivalence, bounded resource use, no starvation under sustainable load, deadline compliance, fidelity invariants, expected distributions and experience evidence. Avoid asserting one exact story when multiple outcomes are valid.

## Experience evidence package
For selected scenarios, preserve player-facing observations, available affordances, Wilson's relevant sensory evidence and memory retrieval, player interventions, causal trace, state changes, immediate/delayed consequences, repetition context and intended experience hypothesis. This supports LLM review and human playtest selection.

## Shrinking and reproducibility
On failure, minimize the scenario while preserving the failure, retain seed/content version/adapter version/reviewer prompt version where applicable, and store it as regression. A failing run must be reproducible locally and in CI.

## Scenario families
Environmental-only; object-object; animal-object; animal-animal; actor survival; leisure; goal/work; Director; player intervention; multi-agent competition; long-term ecology; memory encoding/retrieval/forgetting; sensory mismatch; spatial obstruction; perception mismatch; audiovisual interruption; player-session arcs; repetition/familiarity; return after absence; save/load.


Additional scenario families: scheduler overload; priority inversion/starvation; fidelity promotion/demotion; dormant process catch-up; event burst/coalescing; variable frame partition; budget-sensitive replay; pause/fast-forward/offline progression.
