# Cognition and Memory Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Define cognition as an observer-relative layer over a shared world simulation. Wilson and other cognitively capable actors may perceive, interpret, remember and learn from events, but they never receive hidden authoritative World truth merely because the simulation knows it.

This document is intended to complement—not replace—`BEHAVIORAL_MODEL.md`, `DOMAIN_EPISTEMIC_INVESTIGATION.md`, `ARCHITECTURE.md` and `MUTATION_AUTHORITY.md`.

## 2. Cognition is optional actor capability

All actors participate in physical interactions as entities. Cognitive capabilities may vary by actor/species/profile:

- sensing/perception channels;
- attention and salience;
- needs/drives;
- decision and action selection;
- episodic memory;
- semantic belief;
- associative learning;
- habits;
- emotion and preference.

A shallow animal may react through a small authored policy without maintaining human-like beliefs or autobiographical memory. A richer actor may have a more developed cognitive model. Do not require every physical actor to instantiate the complete Wilson cognition architecture.

Wilson's cognition remains Wilson-relative and must not become a universal store for every animal's mental state.

## 3. Authority pipeline

Conceptual flow:

```text
authoritative World state / committed World events
    -> observer-specific access and perception
    -> perceptual evidence
    -> attention / interpretation
    -> experience evaluation
    -> episodic record
    -> belief / association / habit / emotion proposals
    -> each owning store validates and commits its own mutation
    -> later decision consumes bounded cognition projections
```

This is a conceptual dependency, not a mandatory monolithic pipeline. Each stage should have explicit input/output contracts and may be skipped by simpler actor profiles.

## 4. Perception and evidence

Perception is a filtered projection, not a copy of World state.

Evidence should preserve:

- observer identity;
- observed subject/participants and perceived roles;
- channel and accessible qualities;
- event or context reference;
- time and location/context where available;
- confidence/ambiguity;
- occlusion, distance, attenuation and attention limitations;
- whether the evidence is direct, inferred or communicated.

A hidden cause may be present in diagnostic traces while remaining absent from an actor's evidence. Seeing a coconut fall does not necessarily reveal why it fell. Hearing a crack does not prove what broke.

Different actors may receive different evidence from the same event.

## 5. Three complementary memory concerns

These are conceptual distinctions, not a requirement for three independent databases.

### Episodic memory — what happened to me / what I witnessed

An episode summarizes a bounded experience with participants, context, perceived actions/events, outcomes, intensity and temporal identity.

Example: "I struck a hard round thing; it made a loud noise; no food appeared."

Episodes should store observer-accessible experience, not hidden engine facts.

### Semantic memory — what I believe or know

Beliefs are typed claims or patterns derived from evidence and learning. They may be incomplete, uncertain, contradictory or wrong.

Examples:
- "This fruit may be edible."
- "Hard objects can crack shells."
- "The loud noise came from the stone."

Confidence, provenance, recency and evidence support should be explicit where the existing epistemic contract requires them.

### Associative / affective memory — what I associate or how it feels

Associations connect perceived features, contexts, events, outcomes and affective valence. They can influence preference or avoidance without forming a correct causal explanation.

Example: an animal may avoid a color or location after a frightening experience even when that feature did not cause the danger.

Do not equate affective association with an objectively true property of the object.

## 6. Learning and causal error

Learning consumes accessible evidence and produces proposals for the relevant cognition owner. It must not query the hidden rule that caused an event and then grant that knowledge to the actor.

A first model may strengthen or weaken associations between perceived features/actions and experienced outcomes. This can support imperfect generalization and superstition.

However, independent feature weights cannot fully represent interactions such as "A is safe, B is safe, but A+B is dangerous." Keep that limitation explicit. Add conjunctive/relational learning only when representative scenarios justify a typed extension.

Learning must be bounded, reproducible and explainable: identify the evidence, update rule, affected claim/association and reason.

## 7. Emotion and experience

Emotion is an actor-relative appraisal of an experience, not a physical effect.

Physical events may provide inputs such as pain, injury, threat, loss, relief, novelty or effort. An appraisal process interprets these relative to drives, traits, expectations, relationships and prior experience. It then proposes emotion-state changes through the actor's cognition owner.

The physical rule that injures an animal must not directly decide that it feels fear, anger or shame. Another actor may appraise the same event differently.

Keep physical body state (vitality, injury, wetness, exertion) distinct from emotion and memory.

## 8. Memory lifecycle

Each memory representation needs explicit policies for:

- identity and deduplication;
- retention and decay;
- reinforcement and weakening;
- confidence and contradiction;
- capacity/forgetting;
- retrieval cues and salience;
- persistence and versioning;
- provenance/evidence links.

Do not add a generic memory manager that owns beliefs, episodes, associations, habits and emotions together. Their semantic ownership and mutation contracts remain explicit even if a coordinator schedules learning.

## 9. Decision feedback

Decision systems may consume bounded cognition projections to derive candidate actions, attention or preferences. They may not directly mutate memory while evaluating candidates.

The selected action goes through ActionExecution and the ordinary World/action contracts. Beliefs can guide an attempt but never bypass physical validation.

## 10. Multiple observers and future animals

The architecture should support different observer models without requiring identical complexity:

| Observer profile | Possible cognition |
|---|---|
| Wilson | rich perception, beliefs, episodes, associations, habits, emotions |
| Gerald | shallow authored behavior and limited persistent relationship/experience |
| Small wildlife | simple stimulus-response, needs and short retention |
| Future intelligent animal | optional richer belief and learning profile |
| Player | separate private knowledge/intent, not Wilson cognition |

These are illustrative profiles, not decisions about specific species.

## 11. Acceptance scenarios

1. Wilson and an animal witness the same event but form different beliefs.
2. An animal is physically injured without Wilson being present.
3. Wilson hears an impact but cannot identify its hidden source.
4. A misleading correlation creates a false association.
5. A later experience weakens or corrects that association.
6. An animal avoids a place due to affective association without knowing the physical cause.
7. A decision uses a belief to choose an attempt, but World validation still determines the physical outcome.

## 12. Invariants

- No hidden World truth is copied into an observer's beliefs.
- No physical effect directly writes emotion or semantic knowledge.
- No cognition evaluator mutates its stores while merely scoring candidates.
- Each durable cognition family has one explicit owner.
- Simple actors are not forced to pay for rich cognition they do not need.
- Cognition can influence action selection but cannot override physical rules.
