# Content Definition Model

**Status: OPEN — proposal.**

## Responsibility
Describe entities, materials, species, actions, interactions, processes, goals, opportunities, effects and scenarios using admitted semantic vocabulary.

## Rules
- Definitions are immutable, versioned data; instances hold runtime state.
- Definitions reference typed semantic IDs, never display names as identity.
- Requirements use bounded predicates over properties, capabilities, roles, context and observer knowledge where appropriate.
- Definitions state eligibility and meaning; interpreters determine runtime results.
- Unknown semantics fail validation rather than silently degrading.
- Content may compose existing mechanisms. A genuinely new primitive requires an explicit runtime extension and review.
- Content packs cannot override mutation authority, deterministic scheduling or core invariants.

## Definition families
Entity/material, actor/species, environment, action, interaction, process, effect, event, goal/work, opportunity, perception, presentation cue and scenario.

## Validation
Check references, type compatibility, predicate complexity, cycles, impossible requirements, conflicting effects, missing presentation fallbacks, unsupported extensions and compatibility versions. Diagnostics identify file and semantic path.

## Non-goals
No arbitrary executable scripts, implicit code generation, object-specific behavior branches or one class per definition.