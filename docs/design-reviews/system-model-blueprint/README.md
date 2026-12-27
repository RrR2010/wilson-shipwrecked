# System Model Blueprint

**Status: OPEN — architectural proposal, not an accepted contract.**  
**Date:** 2026-12-27  
**Scope:** system design for a data-oriented, extensible systemic simulation.

## Purpose

This blueprint explores a higher-level model for describing objects, environmental phenomena, actors, interactions, effects and cognition as composable data interpreted by a small set of explicit runtime mechanisms.

It was prompted by a design review of the interaction/effect/memory direction. Its goal is not to authorize an implementation or replace the current architecture. It provides a coherent proposal that can be challenged against the existing contracts and representative situations before any rewrite is approved.

## Central thesis

**The simulation must not be centered on Wilson. It must be centered on a world of participants and processes.**

Wilson is one actor in that world. Other animals, objects, structures, weather phenomena, terrain and ongoing processes may participate in interactions without Wilson being present. Cognition is an optional capability of selected actors, not a prerequisite for physical simulation.

The desired content workflow is declarative: a content author should be able to add objects, materials, states, capabilities and rules using admitted vocabulary without writing object-specific code. New semantics that require a genuinely new mechanism remain a bounded runtime extension.

## Documents

1. [SYSTEM_ARCHITECTURE_MODEL.md](SYSTEM_ARCHITECTURE_MODEL.md) — conceptual domains, ownership and dependency boundaries.
2. [SEMANTIC_VOCABULARY_MODEL.md](SEMANTIC_VOCABULARY_MODEL.md) — the catalog of concepts used to describe participants and the world.
3. [INTERACTION_MODEL.md](INTERACTION_MODEL.md) — participant roles, triggers, conditions, resolution and rule matching.
4. [EFFECT_MODEL.md](EFFECT_MODEL.md) — typed consequences, mutation authority, atomicity and event production.
5. [COGNITION_AND_MEMORY_MODEL.md](COGNITION_AND_MEMORY_MODEL.md) — perception, experience, belief, memory, learning and emotion.
6. [CONTENT_PACK_AND_MODDING_MODEL.md](CONTENT_PACK_AND_MODDING_MODEL.md) — data-driven content loading, compatibility, validation and future extension.

## Relationship to current canonical documents

This proposal is subordinate to the current canonical contracts until explicitly accepted and incorporated:

- `docs/ARCHITECTURE.md`
- `docs/SIMULATION_CONTRACTS.md`
- `docs/SIMULATION_ORCHESTRATION.md`
- `docs/MUTATION_AUTHORITY.md`
- `docs/DOMAIN_MODEL.md`
- `docs/DOMAIN_VOCABULARY.md`
- `docs/DOMAIN_CATALOGS.md`
- `docs/DOMAIN_OPERATIONS.md`
- `docs/DOMAIN_PROCEDURAL_COMPOSITION.md`
- `docs/BEHAVIORAL_MODEL.md`
- `docs/STATE_REQUIREMENTS.md`

If this proposal conflicts with those documents or current implementation, the conflict is an open design question—not permission to silently replace an established contract. The existing architecture's state owners, typed boundaries, deterministic authority and prohibition on universal frameworks remain constraints.

## Design principles under review

- World truth is independent of any observer.
- Any eligible participant can interact with any other eligible participant; Wilson is not a privileged interaction endpoint.
- Environment and natural processes can be sources, media, constraints and targets of interactions.
- Actors are entities with additional agency/decision capabilities; they are not a separate physics universe.
- Actions, physical mechanisms, rules, effects, events and observations are distinct concepts.
- Definitions are data; interpreters are code; runtime state is neither.
- Derived properties and capabilities should not be persisted as independent truth unless a concrete ownership requirement demands it.
- Cognition learns only from accessible evidence, never from hidden authoritative causes.
- A content pack can use the existing semantic vocabulary without adding code.
- Runtime extension points must be explicit, bounded, typed and diagnosable; no arbitrary script execution is implied.
- Generalize from multiple representative cases, not hypothetical universality.

## Non-goals

This blueprint does not prescribe ECS, Adaptive Object Model, a database, a scripting language, a particular JSON schema, a one-class-per-concept layout or a universal rule engine. These are candidate implementation techniques, not architectural goals.

It does not authorize a wholesale rewrite. It does not claim that all current systems should be merged into one interaction engine. It does not turn presentation, cognition, projects or persistence into effects of the physical world.

## Review and acceptance path

Before implementation is authorized:

1. Review each proposed concept against the current canonical contracts.
2. Exercise the model against representative object-object, environment-object, animal-object, animal-animal and actor-environment situations.
3. Identify where existing primitives are sufficient and where a new primitive is truly required.
4. Separate accepted semantic decisions from implementation alternatives.
5. Update the existing canonical owner documents rather than maintaining a permanent parallel specification.
6. Only then define a bounded implementation task and validation plan.

The proposal should be marked **COMPLETED** only after its applicable decisions have been consumed by canonical documents or explicitly rejected/deferred with reasons.
