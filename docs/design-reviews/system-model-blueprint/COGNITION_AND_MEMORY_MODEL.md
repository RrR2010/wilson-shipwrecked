# Cognition and Memory Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Define cognition as an observer-relative layer over a shared world simulation. Wilson and other cognitively capable actors may perceive, interpret, remember and learn from events, but they never receive hidden authoritative World truth merely because the simulation knows it.

This document is intended to complement—not replace—`BEHAVIORAL_MODEL.md`, `DOMAIN_EPISTEMIC_INVESTIGATION.md`, `ARCHITECTURE.md` and `MUTATION_AUTHORITY.md`.

## 2. Cognition is optional actor capability

All actors participate in physical interactions as entities. Cognitive capabilities may vary by actor/species/profile:

- sensory/perception channels;
- attention and salience;
- needs/drives;
- decision and action selection;
- working memory;
- episodic memory;
- semantic belief;
- associative/affective memory;
- procedural memory and habits;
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
    -> working context and experience appraisal
    -> selective encoding / consolidation
    -> episodic, semantic, associative or procedural memory
    -> bounded retrieval into current cognition
    -> decision consumes current context and retrieved memories
    -> new action and outcome may reinforce, weaken or revise memory
```

This is a conceptual dependency, not a mandatory monolithic pipeline. Each stage should have explicit input/output contracts and may be skipped by simpler actor profiles.

## 4. Perception and evidence

Perception is a filtered projection, not a copy of World state.

Evidence should preserve:
- observer identity;
- observed subject/participants and perceived roles;
- sensory channel and accessible qualities;
- event or context reference;
- time and location/context where available;
- confidence/ambiguity;
- occlusion, distance, attenuation, noise and attention limitations;
- whether the evidence is direct, inferred or communicated.

A hidden cause may be present in diagnostic traces while remaining absent from an actor's evidence. Seeing a coconut fall does not necessarily reveal why it fell. Hearing a crack does not prove what broke.

Different actors may receive different evidence from the same event.

## 5. Memory systems and timescales

Short-term and long-term memory are functional distinctions, not merely two databases with different expiration times. They should cooperate while retaining explicit semantics and ownership.

### 5.1 Working memory — what is active now

Working memory is the small, temporary context currently available to attention and decision:
- current task and immediate subgoal;
- recently perceived stimuli;
- active target and relevant location;
- unresolved question or expectation;
- a few recent events needed to interpret the current situation.

It is capacity-limited and highly context-dependent. Items can be displaced when attention changes, a task ends, the actor is interrupted or more salient information arrives.

Working memory is not a durable historical record. It may be reconstructed from current state, active intention and recent evidence after load, where safe. Do not persist every transient activation simply because it existed for a few simulation ticks.

### 5.2 Episodic memory — what happened to me / what I witnessed

An episode summarizes a bounded experience with participants, context, perceived actions/events, outcomes, intensity and temporal identity.

Examples:
- "I struck a hard round thing; it made a loud noise; no food appeared."
- "I found food beside the old palm after searching near the shore."
- "The small animal approached while I was resting, then ran away."

Episodes are observer-relative and preserve what the actor could access, not hidden engine facts. They may be vivid, partial, compressed or forgotten.

### 5.3 Semantic memory — what I believe or know

Beliefs are typed claims or patterns derived from evidence and learning. They may be incomplete, uncertain, contradictory or wrong.

Examples:
- "This fruit may be edible."
- "Hard objects can crack shells."
- "The loud noise probably came from the stone."
- "That animal is usually found near the water."

Confidence, provenance, recency, scope and evidence support should be explicit where the epistemic contract requires them. Semantic memory can outlive the episode that produced it.

### 5.4 Associative and affective memory — what became connected or emotionally marked

Associations connect perceived features, contexts, events, outcomes and affective valence. They can influence preference or avoidance without forming a correct causal explanation.

Example: Wilson may avoid a location after a frightening experience even when the location itself did not cause the danger.

Do not equate affective association with an objectively true property of the object or place.

### 5.5 Procedural memory and habits — what I tend to do

Repeated or reinforced action patterns may become easier to retrieve or more likely to be selected in familiar contexts.

Examples:
- checking a familiar location for food;
- approaching a known object in a learned way;
- following a habitual route;
- performing a familiar sequence with less deliberation.

A habit is not an uninterruptible script. It remains sensitive to current needs, evidence, danger, context and competing intentions. Procedural memory may initially be represented as learned preference/sequence parameters rather than a complex motor-learning system.

## 6. Encoding: what becomes a memory?

Not every event deserves a durable memory. Candidate encoding factors include:
- novelty or prediction error;
- emotional or physical intensity;
- relevance to current needs/goals;
- reward, failure or unexpected consequence;
- repetition and reinforcement;
- social significance or relationship relevance;
- deliberate attention or reflection;
- whether the experience changed a belief or future option.

Encoding should be selective and explainable. Repeated routine events may be compressed into a pattern or habit instead of creating an unbounded list of near-identical episodes.

The encoding policy must not treat novelty alone as importance. A familiar event can matter greatly; a novel event can be irrelevant.

## 7. Consolidation, forgetting and reconstruction

Memory changes over time:
- **Consolidation:** selected active experiences become more durable or generalized.
- **Reinforcement:** repeated or consequential evidence strengthens accessibility or confidence.
- **Decay/weakening:** accessibility, detail or confidence may decline.
- **Forgetting:** an episode may become inaccessible or be discarded under capacity constraints.
- **Generalization:** multiple episodes may support a broader belief or habit.
- **Correction:** contradictory evidence can weaken, qualify or replace a belief.
- **Reconstruction:** recall may be partial and influenced by current context and later knowledge.

Do not implement forgetting as a single global timer. Different memory types have different retention and update policies. A location detail may fade while an emotionally significant association persists. A general belief may remain after the exact episode is forgotten.

For the first implementation, prefer deterministic, bounded policies with explicit parameters and traces. Avoid simulating human neuroscience or arbitrary memory corruption.

## 8. Retrieval: what returns to mind?

Retrieval should be cue-driven and relevance-bounded, not a scan of the entire memory archive on every decision.

Potential cues include:
- current place or nearby landmark;
- perceived object, sound, smell or actor;
- active goal or need;
- current emotion or bodily state;
- similarity to a past context;
- a question raised by contemplation;
- a recent failure or unresolved intention.

Retrieval ranking may consider cue match, relevance, recency, salience, confidence and accessibility. The result is a bounded set of memories/evidence projections for attention and decision. Retrieval does not make an old belief true or current.

A remembered location is a hypothesis about where something may be, not authoritative current location. A remembered food source may have moved, depleted or spoiled.

## 9. Learning and causal error

Learning consumes accessible evidence and produces proposals for the relevant cognition owner. It must not query the hidden rule that caused an event and then grant that knowledge to the actor.

A first model may strengthen or weaken associations between perceived features/actions and experienced outcomes. This can support imperfect generalization and superstition.

However, independent feature weights cannot fully represent interactions such as "A is safe, B is safe, but A+B is dangerous." Keep that limitation explicit. Add conjunctive/relational learning only when representative scenarios justify a typed extension.

Learning must be bounded, reproducible and explainable: identify the evidence, update rule, affected claim/association and reason.

## 10. Emotion and experience

Emotion is an actor-relative appraisal of an experience, not a physical effect.

Physical events may provide inputs such as pain, injury, threat, loss, relief, novelty or effort. An appraisal process interprets these relative to drives, traits, expectations, relationships and prior experience. It then proposes emotion-state changes through the actor's cognition owner.

The physical rule that injures an animal must not directly decide that it feels fear, anger or shame. Another actor may appraise the same event differently.

Keep physical body state (vitality, injury, wetness, exertion) distinct from emotion and memory.

## 11. Contemplation and memory association

Contemplation may reactivate memories, compare episodes, notice patterns and generate questions or ideas. It should operate on retrieved, observer-accessible material and produce proposals (insight, curiosity, hypothesis or ambition) rather than directly writing world truth.

Example: remembering a hard object, a cracked shell and an earlier failed attempt may suggest trying a different tool. The idea can be wrong and must still pass ordinary planning and physical validation.

## 12. Persistence and lifecycle

Each memory representation needs explicit policies for:
- identity and deduplication;
- working capacity and active-context lifetime;
- encoding and consolidation;
- retention, decay and forgetting;
- reinforcement and weakening;
- confidence and contradiction;
- retrieval cues, ranking and salience;
- provenance/evidence links;
- persistence, versioning and reconstruction.

Persist durable memory and any transient state required to preserve an active intention or deterministic continuation. Do not persist every ephemeral working-memory item by default. Save/load tests must verify that important learned behavior and autobiographical continuity survive while transient context can be safely rebuilt or intentionally cleared.

Do not add a generic memory manager that owns beliefs, episodes, associations, habits and emotions together. Their semantic ownership and mutation contracts remain explicit even if a coordinator schedules encoding, consolidation and retrieval.

## 13. Decision feedback

Decision systems may consume bounded cognition projections to derive candidate actions, attention or preferences. They may not directly mutate memory while evaluating candidates.

The selected action goes through ActionExecution and the ordinary World/action contracts. Beliefs can guide an attempt but never bypass physical validation. Outcomes return as new evidence and may reinforce, weaken or revise memories.

## 14. Multiple observers and future animals

The architecture should support different observer models without requiring identical complexity:

| Observer profile | Possible cognition |
|---|---|
| Wilson | rich perception, working context, episodes, beliefs, associations, habits, emotions |
| Gerald | shallow authored behavior and limited persistent relationship/experience |
| Small wildlife | simple stimulus-response, needs and short retention |
| Future intelligent animal | optional richer belief and learning profile |
| Player | separate private knowledge/intent, not Wilson cognition |

These are illustrative profiles, not decisions about specific species.

## 15. Acceptance scenarios

1. Wilson and an animal witness the same event but form different beliefs.
2. Wilson temporarily holds a nearby sound in working memory, then loses it when attention shifts.
3. A consequential event becomes an episode while routine repetitions are compressed.
4. Wilson remembers a food location, but the food has since disappeared.
5. A repeated successful action becomes a habit but is interrupted by danger.
6. A misleading correlation creates a false association.
7. A later experience weakens or corrects that association.
8. Wilson remembers the emotional significance of a place but forgets incidental details.
9. Contemplation combines two remembered experiences into a hypothesis that may be wrong.
10. Save/load preserves durable learning and important continuity without requiring every transient activation to persist.
11. A decision uses a belief to choose an attempt, but World validation still determines the physical outcome.

## 16. Invariants

- No hidden World truth is copied into an observer's beliefs or episodes.
- Working memory is bounded and is not treated as a durable event archive.
- Long-term memory is selective, typed and observer-relative.
- Forgetting does not erase authoritative World history or change physical truth.
- Retrieval does not guarantee truth or current validity.
- No physical effect directly writes emotion or semantic knowledge.
- No cognition evaluator mutates its stores while merely scoring candidates.
- Each durable cognition family has one explicit owner.
- Simple actors are not forced to pay for rich cognition they do not need.
- Cognition can influence action selection but cannot override physical rules.
