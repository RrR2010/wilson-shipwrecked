# Pre-Engine Simulation Test Strategy

**Status: OPEN — proposal.**

## Thesis
Build a headless domain kernel and validate integrated semantics before scene/asset production. Keep engine-relevant contracts in scope from day one so headless success does not depend on unrealistic assumptions.

## Test stack
1. **Pure domain tests:** predicates, valuation, process evolution, interaction matching, effect validation, goal completion and state transitions.
2. **Contract tests:** owner authorization, atomicity, idempotency, determinism, failure behavior and event provenance.
3. **Model-based state-machine tests:** generate legal/adversarial transitions for processes, actions, opportunities, goals and intentions; verify invariants after every transition.
4. **Property-based tests:** nonnegative quantities where required; destroyed entities cannot act; effects commit at most once; observers cannot learn inaccessible facts; required process progress is monotonic; save/load preserves state; actors respect capability/knowledge boundaries.
5. **Metamorphic tests:** rename entities; reorder independent definitions; add unrelated distant objects; vary render-frame partition while preserving simulation time; compare equivalent coordinate transforms.
6. **Integrated scenarios:** curated stories and generated populations across short/medium/long horizons with Wilson, animals, player and Director independently enabled/disabled.
7. **Statistical calibration:** measure survival duration, idle time, goal completion, abandoned work, need pressure, activity diversity, animal resource use, opportunity frequency, decision churn and causal-chain depth.
8. **Differential adapter tests:** run the same scenario through abstract, metric and engine-backed spatial/time adapters; compare semantic decisions and committed outcomes, allowing declared fidelity differences.

## Engine leakage prevention
The domain kernel must not import Godot types, scene nodes, animation resources, audio players, frame delta or global scene state. Define ports for clock, spatial queries, movement requests, sensory observations, player input and presentation cues. Use deterministic fake adapters in headless tests.

## Anticipating engine realities
Start with abstract distance/reachability and action duration; add metric distance, travel cost, occlusion and movement constraints before full engine integration. Model action phases and interruption from the start. Animation/audio are projections of semantic lifecycle, never commit authorities.

## Exit gates before engine integration
Critical invariants pass generated tests; curated scenarios pass across many seeds; long runs show no systemic stalls, runaway loops or severe starvation; save/load and replay are stable; calibration distributions are explainable; adapter contracts exist for engine-relevant facts; remaining fidelity gaps are documented and bounded.

## Exit gates after engine integration
Adapter conformance passes; logical/rendered positions remain within tolerance; actions work under variable frame rates, pause and interruption; perception respects actual occlusion/range; animation/audio align with semantic phases; player interventions preserve authority and causal trace.