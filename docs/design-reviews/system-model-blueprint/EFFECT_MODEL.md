# Effect Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Purpose

Define a small, typed language for consequences produced by actions, interaction rules and environmental processes. Effects express proposed changes; they do not own state, choose behavior, infer emotion or bypass the aggregate that owns the affected truth.

## 2. Effect, outcome, event and projection are different

| Concept | Meaning |
|---|---|
| Effect proposal | A typed request to change authoritative state |
| Effect result | Accepted/rejected application result with bounded diagnostics |
| Action outcome | Result of an action attempt, including classification and committed consequences |
| World event | A fact that an occurrence/change committed |
| Semantic change set | Facts used to invalidate/rebuild derived projections |
| Perceptual evidence | Observer-accessible information derived from events/context |
| Presentation event | A projection used to animate, sound or display a consequence |

These should not become one generic `Effect` object with arbitrary payloads.

## 3. Candidate effect families

The following is a conceptual catalog to reconcile with `DOMAIN_CATALOGS.md` and existing operations. It is not an instruction to implement every operation now.

### Entity lifecycle and structure

- create entity;
- destroy entity;
- transform entity;
- split entity;
- combine/assemble where semantics require it;
- add/remove structural part.

### Properties and state

- set admitted property;
- modify numeric/quantity property;
- clear an explicit override;
- change state axis;
- apply/remove a bounded condition.

### Relations and spatial state

- create/remove exact qualified relation;
- move entity;
- relocate entity;
- attach/detach;
- place/remove from a container or support relation.

Use the current exact relation identity and World authority rules. Do not add redundant operations when existing relation/quantity primitives already express the same semantic change.

### Quantity and stock

- produce;
- consume;
- transfer;
- split/merge quantity.

Quantity effects must define conservation, units, capacity, loss and destination semantics.

### Body and agent physical state

- modify vitality;
- apply/remove injury or condition;
- modify exertion, wetness, temperature or mobility;
- set alive/dead only as a grounded physical consequence under the existing lifecycle contract.

The body is not cognition. Pain as physical signal/condition is distinct from the emotion of fear or frustration.

### Processes and environment

- start process;
- advance/modify process;
- stop process;
- change a scoped environmental field where that field has an authoritative owner.

Process advancement must define time/rate semantics and must not be represented as a per-frame stream of unrelated effects.

## 4. Stimulus emission is not ordinary mutation

A rule may cause a stimulus to be emitted (sound, heat, odor, light, impact wave). Emission is a causal output with source, channel, magnitude, scope and lifetime. It may later cause other rules to match.

It should be represented as a typed emission/process result, not confused with an authoritative property mutation. The runtime must bound propagation and prevent cycles.

## 5. Typed effect contract

A conceptual effect should declare:

- effect family and operation;
- target owner/aggregate;
- typed participant references;
- typed parameters with units/ranges;
- preconditions or expected version/revision where required;
- causal source (action, rule, process, intervention);
- deterministic ordering/sequence;
- idempotency identity where replay/retry can occur;
- provenance (rule/definition/content pack);
- failure policy.

Do not use unbounded Variant bags or arbitrary string operation names as durable semantic identity. A content-facing identifier may resolve to a registered typed operation, but the runtime contract remains explicit.

## 6. Authority and atomicity

An effect proposal is not permission to mutate any store.

The owner of the affected truth validates and applies it. World effects are committed through World authority. Cognition effects are proposals to the cognition owner. Project lifecycle changes go through Projects. Presentation consumes committed results.

For a consequence that spans multiple owners, use explicit orchestration and a documented consistency policy. Do not let one generic effect executor directly mutate World, cognition, projects and presentation in one opaque cascade.

World batch application should preserve the existing prospective validation/atomicity contract. If an interaction requires multiple authoritative owners, decide whether the semantics are:

- one owner transaction followed by idempotent downstream consequences;
- an explicit coordinated transaction with a defined commit protocol;
- a durable event/outbox-style handoff.

Do not claim global atomicity unless the implementation can actually guarantee it.

## 7. Ordering and causality

Effects within one owner batch need deterministic ordering and conflict validation. Independent effects may be grouped only when their order does not change semantics.

A committed effect should produce enough causal metadata to answer:

- what changed;
- which participant(s) were involved;
- which action/rule/process caused it;
- which definition/version supplied the rule;
- which event(s) were emitted;
- which downstream projections should be invalidated.

Do not store every derived value as a new event. Publish semantic changes at the level required by consumers.

## 8. What effects must not do

Effects must not:

- choose the next action;
- decide whether an animal likes or fears something;
- directly create a belief from hidden World truth;
- decide what the player sees;
- invoke arbitrary scripts;
- bypass owner validation;
- treat a proposed change as a committed event;
- encode object-specific behavior such as `break_coconut`.

## 9. Example: broken bottle

A generic impact rule may propose:

1. modify bottle integrity;
2. transform bottle to a broken definition if its threshold is crossed;
3. create fragments or a fragment heap according to composition rules;
4. release contents according to containment policy;
5. emit a sound stimulus.

The World owner validates structural, quantity, relation and lifecycle consistency. Only after commit are corresponding events/change facts published. A nearby animal may hear the sound; Wilson may or may not. Their perceptions are separate.

## 10. Example: rain and a container

Rain is a scoped environmental process, not an action by Wilson. A rain stimulus reaches an open container; the interaction proposes a quantity increase bounded by capacity. A closed/sealed container may reject or attenuate the exposure according to its definition. The result is committed through World authority and can later be observed by an eligible actor.

## 11. Diagnostics

The runtime/content validator should report:

- unknown effect family or operation;
- incompatible target owner;
- invalid parameter type/unit/range;
- missing participant binding;
- impossible precondition;
- contradictory effects in one batch;
- unbounded or cyclic emission chain;
- unused effect definition;
- missing consumer for an emitted event/stimulus.

Diagnostics should include definition ID, content-pack provenance and the failed contract.
