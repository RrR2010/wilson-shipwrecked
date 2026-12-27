# Scenario Generation and Coverage

**Status: OPEN — proposal.**

## Purpose
Generate broad, reproducible scenario populations without hand-authoring an unmaintainable infinite list. Curated scenarios remain semantic anchors; generated scenarios explore combinations and edge cases.

## Scenario grammar
A scenario is a constrained composition of: world/content fixture; initial world and actor state; actors and capability profiles; goals, motives and knowledge; environment and active processes; spatial/topological layout; player interventions; time horizon and time scale; random seed; expected invariants, observations and coverage tags.

## Dimensions
Presence/absence of Wilson, animals, player, Director, resources, hazards, processes, goals, knowledge, weather, distance, obstruction, time pressure, save/load and interruptions.

## Horizons
- Short: seconds/minutes and immediate action consequences.
- Medium: hours/days, resource cycles, habits and project progress.
- Long: weeks/months or accelerated simulation, ambitions, ecology, wear, memory and opportunity pacing.

## Coverage strategy
Pairwise coverage for broad dimensions; risk-weighted 3-way/4-way combinations for interacting mechanics; boundary-value and adversarial generation; state-machine transition coverage; causal-chain coverage; seeded Monte Carlo populations; regression fixtures for every defect.

Do not pursue full Cartesian coverage: it explodes combinatorially. Track uncovered high-risk combinations explicitly.

## Oracles
Each scenario declares properties: invariants, eventual outcomes, bounded time, causal ordering, permitted ranges, no hidden knowledge, no duplicate effects, save equivalence or expected distributions. Avoid asserting one exact story when multiple outcomes are valid.

## Shrinking and reproducibility
On failure, minimize the scenario while preserving the failure, retain seed/content version/adapter version, and store it as regression. A failing run must be reproducible locally and in CI.

## Scenario families
Environmental-only; object-object; animal-object; animal-animal; actor survival; leisure; goal/work; Director; player intervention; multi-agent competition; long-term ecology; save/load; spatial obstruction; perception mismatch; audiovisual interruption.