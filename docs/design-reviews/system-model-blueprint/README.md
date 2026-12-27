# Autonomous World & Behavior Architecture

**Status: OPEN — integrated architectural proposal; not a canonical contract.**  
**Date:** 2026-12-27  
**Scope:** systemic world simulation, autonomous behavior, motivation, narrative opportunities and pre-engine validation.

## Purpose

This blueprint consolidates the semantic interaction architecture with world simulation, cognition, needs, projects, ambitions, leisure, Director, decision, agenda, animal behavior and orchestration.

The objective is a world that behaves coherently with or without Wilson, while Wilson and other actors remain autonomous participants. The architecture should support emergent short-, medium- and long-term behavior without a universal engine, monolithic controller or scenario-specific code.

Everything here is a proposal. Existing canonical contracts and runtime remain authoritative until decisions are reviewed and explicitly adopted. This work does not authorize implementation or a rewrite.

## Architectural thesis

**One coherent simulation lifecycle; multiple bounded domains with explicit authority.**

Domains cooperate through typed facts, proposals, evidence, intentions and committed consequences. They do not share ownership merely because they participate in the same behavior.

- World owns physical truth.
- Processes explain ongoing change.
- Perception limits what an observer can access.
- Cognition owns that observer's beliefs and memories.
- Needs, emotion, curiosity and goals contribute motivations.
- Director creates opportunities, not commands.
- Decision selects intentions; agenda preserves continuity.
- Actions execute through validated interactions.
- Effects are committed by authoritative owners.
- Orchestration coordinates time and order without owning domain policy.

## Architecture map

| Area | Models | Core question |
|---|---|---|
| Foundation | System architecture, semantic vocabulary, content definition | What concepts and definitions can the simulation express? |
| World | World state, physical/spatial, processes, causality/scheduling | What is true and how does it change? |
| Experience | Perception/evidence, cognition/memory, appraisal/emotion, learning/personality | What can each observer know, feel and learn? |
| Behavior | Needs/drives, motivation/valuation, goals/ambitions/works, curiosity/leisure, attention/salience | What matters to an actor and why? |
| Opportunity and choice | Director/opportunities, decision/intentions, agenda/continuity | What can be considered, chosen and continued? |
| Execution | Interactions, effects/resolution, animal behavior | How do attempts become consequences? |
| Infrastructure | Orchestration, persistence, presentation, modding, validation | How is the simulation run, saved, expressed and verified? |

## Model documents

### Foundation and world
- [SYSTEM_ARCHITECTURE_MODEL.md](SYSTEM_ARCHITECTURE_MODEL.md)
- [SEMANTIC_VOCABULARY_MODEL.md](SEMANTIC_VOCABULARY_MODEL.md)
- [CONTENT_DEFINITION_MODEL.md](CONTENT_DEFINITION_MODEL.md)
- [WORLD_STATE_MODEL.md](WORLD_STATE_MODEL.md)
- [PHYSICAL_AND_SPATIAL_MODEL.md](PHYSICAL_AND_SPATIAL_MODEL.md)
- [PROCESS_MODEL.md](PROCESS_MODEL.md)
- [CAUSALITY_AND_SCHEDULING_MODEL.md](CAUSALITY_AND_SCHEDULING_MODEL.md)

### Experience and behavior
- [PERCEPTION_AND_EVIDENCE_MODEL.md](PERCEPTION_AND_EVIDENCE_MODEL.md)
- [COGNITION_AND_MEMORY_MODEL.md](COGNITION_AND_MEMORY_MODEL.md)
- [APPRAISAL_AND_EMOTION_MODEL.md](APPRAISAL_AND_EMOTION_MODEL.md)
- [LEARNING_AND_PERSONALITY_MODEL.md](LEARNING_AND_PERSONALITY_MODEL.md)
- [NEEDS_AND_DRIVES_MODEL.md](NEEDS_AND_DRIVES_MODEL.md)
- [MOTIVATION_AND_VALUATION_MODEL.md](MOTIVATION_AND_VALUATION_MODEL.md)
- [GOAL_AND_AMBITION_MODEL.md](GOAL_AND_AMBITION_MODEL.md)
- [CURIOSITY_AND_LEISURE_MODEL.md](CURIOSITY_AND_LEISURE_MODEL.md)
- [ATTENTION_AND_SALIENCE_MODEL.md](ATTENTION_AND_SALIENCE_MODEL.md)

### Opportunity, execution and infrastructure
- [DIRECTOR_AND_OPPORTUNITY_MODEL.md](DIRECTOR_AND_OPPORTUNITY_MODEL.md)
- [DECISION_AND_INTENTION_MODEL.md](DECISION_AND_INTENTION_MODEL.md)
- [AGENDA_AND_INTENTION_CONTINUITY_MODEL.md](AGENDA_AND_INTENTION_CONTINUITY_MODEL.md)
- [INTERACTION_MODEL.md](INTERACTION_MODEL.md)
- [EFFECT_MODEL.md](EFFECT_MODEL.md)
- [ANIMAL_BEHAVIOR_MODEL.md](ANIMAL_BEHAVIOR_MODEL.md)
- [SIMULATION_ORCHESTRATION_MODEL.md](SIMULATION_ORCHESTRATION_MODEL.md)
- [PERSISTENCE_AND_RECONSTRUCTION_MODEL.md](PERSISTENCE_AND_RECONSTRUCTION_MODEL.md)
- [PRESENTATION_AND_ENGINE_INTEGRATION_MODEL.md](PRESENTATION_AND_ENGINE_INTEGRATION_MODEL.md)
- [CONTENT_PACK_AND_MODDING_MODEL.md](CONTENT_PACK_AND_MODDING_MODEL.md)

### Validation and collaborative design
- [VALIDATION_AND_DIAGNOSTICS_MODEL.md](VALIDATION_AND_DIAGNOSTICS_MODEL.md)
- [SCENARIO_GENERATION_AND_COVERAGE.md](SCENARIO_GENERATION_AND_COVERAGE.md)
- [PRE_ENGINE_SIMULATION_TEST_STRATEGY.md](PRE_ENGINE_SIMULATION_TEST_STRATEGY.md)
- [AGENT_WORKFLOW_AND_REVIEW_PROTOCOL.md](AGENT_WORKFLOW_AND_REVIEW_PROTOCOL.md)

## Integrated lifecycle

```text
World truth + ongoing processes
        ↓
Observable stimuli and evidence
        ↓
Observer cognition, appraisal and learning
        ↓
Needs + emotions + curiosity + goals + opportunities
        ↓
Attention and candidate generation
        ↓
Decision and intention continuity
        ↓
Action attempt and interaction resolution
        ↓
Typed effects committed by authoritative owners
        ↓
World changes, events and new evidence
        ↺
```

This is a conceptual lifecycle, not a mandatory single call stack. The orchestrator schedules bounded domain work and preserves causality. Not every cycle must run every model.

## Non-negotiable distinctions

- Event ≠ process ≠ state ≠ condition ≠ rule.
- Goal ≠ plan ≠ action ≠ project work stage.
- Opportunity ≠ intention ≠ command.
- Perception ≠ belief ≠ world truth.
- Candidate generation ≠ decision ≠ execution.
- Effect proposal ≠ authoritative mutation.
- Simulation time ≠ render frame ≠ animation time.
- Wilson's cognition ≠ animal behavior in general.
- Data-driven content ≠ arbitrary executable mod code.

## Validation philosophy

Do not attempt to hand-author an infinite list of situations. Build a finite, versioned scenario grammar and generate large, reproducible scenario populations from it. Combine curated causal scenarios, property-based and metamorphic tests, pairwise and risk-weighted combinatorial coverage, long-running seeded simulations, adversarial actor/player interventions, save/load and determinism checks, and differential tests between headless domain simulation and engine adapters.

Scenario volume is not proof. Every generated run must be tied to invariants, coverage goals, reproducible seeds and interpretable traces.

## Pre-engine and engine boundary

The domain simulation should be executable headlessly, with no scene tree, animation player, audio device or renderer dependency. But engine-relevant facts must be represented from the beginning through explicit adapters and contracts: position, movement, reachability, visibility, occlusion, travel time, action duration, interruption, animation/audio cues and player commands.

Do not postpone space and time until the final integration. Begin with abstract spatial/time interfaces, then refine fidelity in stages. The headless kernel remains authoritative; engine adapters supply observations and embody presentation without silently changing domain semantics.

## Relationship to canonical documents

This proposal remains subordinate to current canonical contracts, including `docs/ARCHITECTURE.md`, `docs/SIMULATION_CONTRACTS.md`, `docs/SIMULATION_ORCHESTRATION.md`, `docs/MUTATION_AUTHORITY.md`, `docs/DOMAIN_MODEL.md`, `docs/DOMAIN_VOCABULARY.md`, `docs/DOMAIN_CATALOGS.md`, `docs/DOMAIN_OPERATIONS.md`, `docs/BEHAVIORAL_MODEL.md` and `docs/STATE_REQUIREMENTS.md`, plus current project, learning, Director and design-review documents.

Conflicts are decisions to resolve, not silently overwrite. When accepted, update canonical owner documents and avoid a permanent parallel specification.

## Review and adoption sequence

1. Inventory current contracts, runtime owners and implemented behavior.
2. Reconcile vocabulary and state ownership.
3. Review cross-domain contracts and representative scenarios.
4. Specify executable headless domain algorithms and tests.
5. Validate integrated behavior at scale.
6. Add spatial, temporal and engine adapter fidelity incrementally.
7. Integrate presentation and assets after behavioral contracts remain stable.
8. Adopt accepted decisions into canonical documents in small, traceable changes.
