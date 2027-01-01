# Interaction Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Define a common model for interactions among objects, actors, environmental phenomena and ongoing processes. The interaction model must not assume that Wilson is present, initiating the interaction or even capable of observing it.

## 2. Interaction is broader than action

These concepts are distinct:

- **Action:** an intentional or externally commanded attempt, normally initiated by an actor.
- **Stimulus:** a phenomenon that reaches or is presented to a participant.
- **Mechanism:** a reusable physical or semantic process, such as impact, friction, heating, absorption, cutting or transfer.
- **Interaction rule:** a declarative definition that matches participants and conditions and selects a bounded resolution.
- **Effect:** a typed proposed consequence.
- **Outcome:** the resolved classification and details.
- **Event:** a committed fact that an occurrence happened.
- **Observation:** evidence accessible to a particular observer.

A coconut falling onto rock may cause an impact without an action. Rain may wet a leaf without an actor. An animal eating fruit may be an action with intent and a physical interaction. All can use shared consequence semantics without being forced through one trigger path.

## 3. Participant model

A rule binds named roles to typed references. Candidate participant kinds:

| Kind | Meaning | Example |
|---|---|---|
| Entity | A concrete world instance | coconut, rock, animal |
| Actor | An entity with agency | Wilson, Gerald, crab |
| Environmental context | A scoped field or region condition | rain over a region |
| Process | An ongoing phenomenon | combustion, growth, river flow |
| Location/region | A spatial context or boundary | beach, shallow water |

Actor is a semantic specialization of Entity, not an alternative physical universe. Environmental context and process references must identify actual scope and provenance; do not use one opaque `World` participant to hide which phenomenon caused a change.

A participant role should declare accepted kinds, required capabilities/categories where appropriate, cardinality, optionality and binding constraints.

Illustrative roles:

- source;
- receiver/target;
- initiator;
- instrument/tool;
- medium;
- container;
- affected region;
- observer;
- beneficiary;
- competitor.

Not every rule needs all roles. Role names are semantic, not hard-coded object slots.

## 4. Trigger families

Candidate trigger families:

1. **Action checkpoint:** an actor reaches a semantic phase of an action (e.g. contact during strike).
2. **Stimulus arrival:** a stimulus reaches an eligible receiver (impact, heat, water, sound).
3. **State transition:** a state enters or leaves a semantic band.
4. **Process tick/transition:** an ongoing process advances or changes phase.
5. **Spatial/topological change:** participants enter, leave, collide or become connected.
6. **Lifecycle event:** an entity is created, destroyed, transformed or split.
7. **Scheduled/environmental transition:** a bounded time or weather condition changes.

Trigger definitions must specify whether they are instantaneous, continuous, edge-triggered or rate-based. Avoid polling every rule every frame by default; use indexes, subscriptions or bounded candidate derivation where needed.

## 5. Rule structure

A conceptual rule contains:

| Field | Purpose |
|---|---|
| id | Stable namespaced identity |
| trigger | What causes evaluation |
| roles | Typed participant bindings |
| match conditions | Required properties, capabilities, states, relations and context |
| exclusions | Explicit conditions that prevent matching |
| resolution | Bounded deterministic or seeded outcome calculation |
| effects | Typed consequences to propose |
| event | Event definition emitted after successful commit |
| emissions | New stimuli/processes, if supported |
| priority/stacking | How competing rules are resolved |
| cooldown/rate | Limits against runaway repeated application |
| provenance | Definition and pack that supplied the rule |

A rule is not arbitrary code. Its predicates and resolution policy must be admitted, typed and bounded.

## 6. Matching and resolution

Conceptual pipeline:

```text
trigger / candidate participants
    -> bind roles
    -> validate participant kinds and references
    -> evaluate predicates against the authorized context
    -> apply exclusions and conflict policy
    -> calculate bounded outcome
    -> produce typed effect proposal
    -> owner validates and commits
    -> publish committed event/change facts
```

Matching is not mutation. A matched rule does not prove its effects were committed.

Rules should query only the authority context they are permitted to inspect. A physical rule cannot use Wilson's private beliefs as a shortcut to physical truth. A cognition rule cannot inspect hidden World state unless an explicit diagnostic/system authority is intended.

### Determinism

- Candidate ordering must be stable.
- Random outcomes use named/keyed seeded draws.
- Probability and thresholds are bounded and unit-aware.
- The draw key should include stable causal identity where replay semantics require it.
- A rule must not be evaluated twice for the same committed trigger unless repeat semantics explicitly allow it.

## 7. Rule composition and conflict

Multiple rules may legitimately respond to one occurrence. For example, an impact can damage a receiver, jolt its contents and emit sound.

The model should support explicit policies:

- independent stacking;
- exclusive group (one winner);
- priority;
- ordered phases;
- bounded aggregation;
- cancellation/suppression by a stronger rule.

Do not make "most specific wins" the universal default without checking whether simultaneous physical phenomena should coexist. Exclusivity is a property of a rule group, not a global engine behavior.

Rules that create unbounded cycles (A emits B, B emits A) must be rejected or bounded by explicit causal depth, rate or process semantics.

## 8. Action resolution and environmental interaction

An action may use the interaction system but is not itself the interaction rule.

Example: `strike`

1. Actor chooses a target and instrument.
2. Action definition declares role bindings and effort/semantic checkpoints.
3. At contact, an impact stimulus is produced with bounded force/energy and source identity.
4. Rules match the receiver's material, geometry, integrity and relevant context.
5. Effects are proposed for all affected owners.
6. The World owner validates and commits physical changes.
7. Committed events become available to perception.

Example: rain

1. Weather/process definition produces a scoped precipitation stimulus.
2. Exposure logic determines which surfaces/regions/entities receive it.
3. Rules match material, covering, container and state.
4. Moisture/quantity effects are proposed and committed.
5. Resulting state transitions or events may trigger drying, growth or other processes.

The second case has no actor action and must remain fully supported.

## 9. Interactions involving animals

Animals use the same physical participant model as objects:

- rain wets animal fur/body;
- an animal collides with an object;
- food affects an animal's body;
- two animals compete for a resource;
- an animal carries or moves an object;
- a falling object injures an animal.

Agency is layered on top:

- perception and accessible evidence;
- needs/drives and motivation;
- candidate action selection;
- action execution;
- learning and memory, if the species/profile supports them.

Not every animal needs the same cognitive complexity. A shallow actor may have a small behavior policy; a richer actor may have persistent beliefs and episodes. Neither requires a separate physical interaction engine.

## 10. Outcomes and events

Outcome classification should distinguish at least success, partial, no effect, blocked and failure where the action contract needs them. A natural process may not need an action-style success classification.

Events represent committed occurrences and preserve causal participants/roles. Events should not be emitted merely because a rule matched or an effect was proposed.

Observation is a separate access-controlled projection. A hidden cause may be available to diagnostics while remaining unavailable to Wilson or another animal.

## 11. Representative coverage matrix

| Situation | Trigger | Participants | Must not require Wilson |
|---|---|---|---|
| Rain wets soil | stimulus arrival/process | weather, region, soil | Yes |
| Wind bends palm | stimulus arrival | wind, palm | Yes |
| Coconut falls and hits rock | spatial/contact event | coconut, rock | Yes |
| Crab eats fruit | actor action | crab, fruit | Yes |
| Two animals contest food | actor actions / proximity | animal A, animal B, food | Yes |
| Fire heats a pot | process/stimulus | fire, pot, region | Yes |
| Wilson learns from a fall | observation/evidence | Wilson, event evidence | Wilson participates only as observer |

## 12. Design constraints

- No Wilson-specific participant role in generic physical rules.
- No object-specific action/rule names when a generic mechanism and content data suffice.
- No direct mutation from a rule evaluator.
- No implicit access to hidden cognition or World truth.
- No unbounded feedback loops.
- No dependence on rendering/animation callbacks for semantic commits.
- Do not introduce a universal rule DSL until representative cases prove the need; start with a small typed predicate and resolution vocabulary.
