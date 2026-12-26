# Functional Domain Model

## Status and purpose

This document is the canonical **language-neutral functional domain model** for Wilson Shipwrecked.

It defines aggregates/ownership, semantic identities, authoritative versus Wilson-relative state, action/composition/cognition/project/director/player concepts and persistence-relevant boundaries. It intentionally does not mandate implementation language, Godot node/resource layout, database technology, exact formulas or serialization syntax.

`DOMAIN_VOCABULARY.md` owns normalized terminology; `DOMAIN_OPERATIONS.md` owns public operation semantics; `DISCOVERY_STATUS.md` records the currently implemented/proven subset.

---

# 1. Domain boundaries

```text
Run
├── World
│   ├── entities / places / relations
│   ├── environment / weather / time / physical processes
│   ├── WilsonBody
│   └── shallow non-Wilson actor runtime state
├── WilsonCognition
├── Projects
├── Director
├── PlayerRunState
└── ActionExecution

PlayerProfile
├── LegacyKnowledge
├── DiaryArchive
├── LifetimeStatistics
└── GlobalUnlocks
```

Derived services do not own durable truth:

```text
Perception / PerceptionAccess
Salience / Expectation
EffectivePhysicalProfile / AssemblyValidity
Affordance / ActionAttemptability
Candidate generation/evaluation
Hazard / protection projections
Causal attribution / investigation
Reaction
Learning proposal derivation
Luck
```

Every durable family has one normal mutation owner. Services return semantic results/proposals rather than acquiring store authority.

---

# 2. Identity and references

Domain identity never depends on Godot nodes, scene paths, display strings or asset filenames.

Representative typed IDs:

```text
EntityId / EntityTypeId
PlaceId / RegionId
PropertyId / CapabilityId / CategoryId
RelationTypeId
ActionId
InteractionRuleId / TransformationId
AssemblyDefinitionId / AssemblySlotId / AssemblyRoleId
KnowledgeId / SemanticIntentionId
ProjectDefinitionId / ProjectInstanceId
EventDefinitionId
DirectedEventDefinitionId / DirectedEventInstanceId
ActorProfileId
RunId / EpisodeId / ActionExecutionId
DecisionId / OutcomeId / ObservationId / LearningBatchId
```

## DomainSubjectRef

Broad Wilson-relative semantic subject family:

```text
Wilson
Presence
Entity(EntityId)
EntityType(EntityTypeId)
Category(CategoryId)
Place(PlaceId)
Region(RegionId)
Project(ProjectInstanceId)
SemanticConcept(SemanticConceptId)
```

## RuntimeWorldRef

Narrow physical runtime family:

```text
Wilson
Entity(EntityId)
Place(PlaceId)
Region(RegionId)
```

Physical operations reject non-world subject kinds rather than coercing them.

---

# 3. Core values and property schema

## Bounded numeric values

Conceptual families include:

```text
UnitInterval   [0,1]
SignedUnit     [-1,+1]
Probability    [0,1]
FiniteScalar   finite numeric
NonNegative    finite >= 0
Duration       finite >= 0
```

NaN, infinity and giant sentinel priorities are invalid.

## PropertyValue

Authoritative semantic properties/qualifiers use bounded scalar/symbol/typed-ID values, not arbitrary executable/container values.

Conceptually:

```text
BoolValue
Int/ScalarValue
OrderedGradeValue
SemanticIdValue
```

`PropertyDefinition` declares a property's admitted value family and optional bounds. Numeric semantic identity must not change merely because persistence reconstructs `3` as `3.0`.

Current structural implementation proves NUMBER / BOOLEAN / SYMBOL schema families; the model may admit stronger typed value wrappers later without changing ownership semantics.

---

# 4. Definition versus runtime occurrence

```text
EntityDefinition            != EntityInstance
ActionDefinition            != ActionExecutionState
ProjectDefinition           != ProjectInstance
EventDefinition             != WorldEvent
DirectedEventDefinition     != DirectedEventInstance
InteractionRuleDefinition   != resolved interaction
AssemblyDefinition          != AssemblyBinding projection
```

Definitions describe semantic possibility. Instances/events/executions describe current/run occurrences.

---

# 5. World aggregate

World owns authoritative physical facts.

Conceptually:

```text
WorldState
  simulation_time
  entities
  places / coarse placement
  relations
  environment / active physical processes
  actors
  WilsonBody
```

Wilson cognition may contain incomplete/wrong beliefs about any perceivable subset.

## EntityDefinition

```text
EntityDefinition
  id: EntityTypeId
  categories: Set<CategoryId>
  base_properties: Map<PropertyId, PropertyValue>
  capabilities: Set<CapabilityId>
  intervention_capabilities: Set<InterventionCapabilityId>
  anchors: Set<AnchorId>
  actor_profile_id?: ActorProfileId
```

Not every implementation slice must materialize every optional field before representative content requires it.

## EntityInstance

```text
EntityInstance
  id: EntityId
  type_id: EntityTypeId
  place_id: PlaceId
  transform?: SpatialTransform
  state_overrides: Map<PropertyId, PropertyValue>
  quantity?: NonNegative
  lifecycle
```

Effective direct lookup:

```text
instance override
?? authored base value
?? absent
```

The current structural foundation treats `place_id` as authoritative coarse placement. Fine `SpatialTransform`/navigation remains an outer spatial adapter concern until required.

## Place / region

A `PlaceDefinition` gives a place a point and neighbouring places; an entity and Wilson may hold a point inside their place, and a location belief the point where the thing was seen (`DOMAIN_OPERATIONS.md`, spatial queries).

Stable semantic places support spatial history and coarse access without persisting arbitrary coordinate snapshots in cognition. The one exception is the point of a remembered location (below).

## WorldRelation

```text
WorldRelation
  type: RelationTypeId
  subject: RuntimeWorldRef
  object: RuntimeWorldRef
  qualifier?: PropertyValue
```

Exact identity includes the qualifier:

```text
type + subject + object + qualifier
```

Therefore two admitted edges may share endpoints while differing by qualifier. Broad query identity and semantic admissibility/cardinality are separate concerns.

Examples:

```text
inside(item, container)
on_top_of(spoon, rock)
attached_to(component, host, AssemblySlotId)
part_of(lid, container)
held_by(item, Wilson, hand_slot)
```

Relations are World truth. Wilson may believe differently.

### Relation types

`content/core_relations.json` declares each core relation type with a `priority` and traits. Systems read the trait, never the id; a relation type that is not declared has no traits. Content packs cannot yet add relation types with traits.

| Trait | Meaning | Core types |
|---|---|---|
| `location` | says where its subject is; one current belief among them | all seven below |
| `stored` | kept as a World relation; a thing's location is read through these, first by priority | `held_by`, `carried_by`, `attached_to`, `hangs_from`, `inside`, `on_top_of` |
| `place` | the thing's own place, read from the entity | `at_place` |
| `possession` | the object has the subject | `held_by`, `carried_by` |
| `in_hand` | can be handled and goes with the hand | `held_by` |
| `exclusive_inventory` | at most one such parent | `held_by`, `carried_by`, `inside` |
| `bound` | not loose to be taken | `held_by`, `carried_by`, `attached_to`, `inside` |
| `seen_with_other_end` | the subject is seen whenever the object is | `held_by`, `carried_by`, `attached_to`, `hangs_from`, `on_top_of` |
| `conceals` | the subject is out of view | `inside` |
| `binds_part` | fills an assembly slot | `attached_to` |
| `touches` | the two are in contact: water and blows pass between them | all but `at_place` |
| `shelters` | the subject lies over the object and may keep rain off it | `on_top_of` |
| `loose` | comes down when the object is shaken or kicked | `on_top_of`, `hangs_from` |
| `out_of_reach` | too high to touch: no act but one at range, Wilson's or another actor's, can use it | `hangs_from` |

## Containers / carried state

Use capabilities/properties + relations rather than a universal inventory owner.

---

# 6. Wilson body

Wilson cognition is not authoritative about his physical body.

```text
WilsonBodyState
  alive
  vitality
  exertion
  wetness
  mobility
  conditions[]
```

Grounded World/action effects mutate body truth. Cognition perceives/interprets accessible consequences.

`hunger`, `energy`, `comfort`, `stimulation` remain motivational drives rather than replacements for physical condition.

Death derives from grounded body/world consequences. Resurrection applies product rules while preserving only admitted cognitive/run state.

---

# 7. Non-Wilson actors

Animals need only shallow autonomous continuity unless future scenes prove otherwise.

```text
ActorProfileDefinition
  behavior capabilities/rules
  persistence class

ActorRuntimeState
  entity_id
  profile_id
  current_activity?
  target?
  bounded transient state
```

Gerald's emotional/psychological meaning lives in **Wilson's** cognition, not Gerald's actor state.

## Authored acts (implemented headless)

A profile may declare acts: `id`, `resolution` (an ordinary two-role actor/target resolution), `wants` (capabilities a thing must all have), `every` (seconds) and optional `carry_to` (place). When due, the actor picks by keyed draw among loose things at its place that have them (never a site that keeps its host) and runs the resolution like any execution; the commit and its event are ordinary. It lingers one interval with what it took, then takes it to `carry_to`; held things move with it. An act may declare `takes_attached`: when no loose thing serves, it may take a part installed at a site that keeps its host (never a tool's part), at most once per wait (`GUARDS_AND_CALIBRATION.md` §11.12); the commit detaches it first, in the same World event, which also binds the site under the role `source` (implemented headless, #154). An actor reads World truth and has no cognition. An action requirement on the actor (for example a category) keeps the act out of Wilson's options, since he does not perceive categories.

**Hiding (content).** An act may leave alone what has a capability of `but_not`, and anything within `unseen_within` metres of Wilson. With `hides` (a resolution) the actor at once takes what it got to another place, beside a thing of size `L` picked by keyed draw, and leaves it there by that resolution. A profile that `roams` goes to another place after that many seconds with nothing to take. Wilson learns of any of it only by seeing it, so his belief stays where the thing was.

**Animals.** An act may be `drawn_by` qualities of smell instead of, or as well as, `wants`: the actor goes to what smells strongest of them where it stands, if at least `least_smell`. A profile may have a `size` (`S`/`M`/`L`; Wilson counts as `L`), a distance `wary_within` at which it runs from any bigger being, and a `home` place it runs to; without one it runs straight away. Running interrupts an act that has not committed. All of it needs points: content without them has no distances, so nothing flees. A new animal is one entity, one profile and one placement (implemented headless).

---

# 8. Environment and dynamic processes

```text
EnvironmentState
  weather
  daylight_phase
  active_environmental_processes[]
```

Reusable process examples:

```text
fruit_ripening
food_spoilage
wet_item_drying
fire_fuel_consumption
storm_weakening_palm
wave_washing_object
wind_moving_loose_object
```

These are world evolution rules, not authored scene scripts.

Committed process progression must remain distinct from unresolved future consequences such as which target a falling/moving object may later hit.

---

# 9. Action grammar

## ActionDefinition

```text
ActionDefinition
  id: ActionId
  roles
  requirements: RequirementPredicate
  interruption_class
```

Actions are reusable verbs, not target-specific recipes.

Current coarse interruption classes are:

```text
PRE_COMMIT_ONLY
NEVER
ANYTIME
```

- `PRE_COMMIT_ONLY`: interruptible before commit only;
- `NEVER`: no ordinary interruption;
- `ANYTIME`: execution tail may terminate even after commit, but committed truth is never rewound.

If later behavior requires named safe checkpoints, extend interruption semantics explicitly rather than encoding hidden timing hacks.

## RoleBinding

```text
role_id → RuntimeWorldRef / admitted domain ref
```

Candidate binding may be partial during discovery; action start requires the roles needed by the definition/resolution.

---

# 10. Predicate and interaction grammar

Eligibility/applicability uses validated typed predicates, not authored executable callbacks.

Representative families:

```text
HasCapability
HasCategory
PropertyExists / PropertyCompare
RelationExists / RelationAbsent
SpatialCondition
Body / Environment conditions
Belief / Knowledge conditions
Association / Habit / Drive / Presence conditions
Project / DirectedEvent lifecycle conditions
RegisteredDomainPredicate (bounded extension)
AllOf / AnyOf / Not
```

Physical legality must not depend on hidden cognition.

## InteractionRuleDefinition

```text
Action + semantic role requirements
+ capabilities/properties/relations/context
→ grounded semantic outcome
```

Not:

```text
specific object pair → bespoke recipe
```

## Interaction contract (#131; NOT IMPLEMENTED)

One shape covers everything that can happen between things. It is a shared authoring vocabulary, not a general rule engine, event bus or planner.

```text
Interaction
  id
  initiator          WORLD | ACTOR
  trigger            WORLD: an environment condition, elapsed time or a property crossing a threshold
                     ACTOR: an ActionId reaching its commit point (Wilson or another actor)
  roles              named participants (target, tool, source, host), each with a RequirementPredicate
  requirements       predicate over roles: capability, category, effective property,
                     quantity, relation, environment condition. ACTOR: attempt conditions only
  outcomes           ACTOR: ordered list chosen at commit from World truth (predicate, odds,
                     effects, event); the last is "nothing useful happens"
  timing             INSTANT | GRADUAL(rate per second, bounds)
  effects            bounded, ordered list of typed effects
  chance             WORLD: optional seeded probability per bounded window
                     ACTOR: per outcome, derived from role properties
  event              EventDefinitionId for what becomes perceptible
```

Rules:

- ACTOR interactions are `ActionDefinition` + `ActionResolutionDefinition`. Do not add a parallel definition for them. Duration and commit point already express a gradual actor process.
- WORLD interactions are typed rule families (environmental response, renewal, relation failure, threshold transformation) that share this vocabulary. They never read Wilson state, perception or beliefs, and need no initiator being aware of them.
- `INSTANT` applies once, at the commit point or threshold crossing. `GRADUAL` applies `rate × elapsed`, clamped to bounds, and must give the same result for one long step and many short steps.
- Effects come only from the effect catalogue (`DOMAIN_CATALOGS.md` §8). Every numeric effect has finite bounds; every effect names a role, never an entity type or instance.
- A rule names capabilities and properties, never a specific object. A second object with the same tags must work without new behaviour code.

**Attempt is not success.** `requirements` say what it takes to try; `outcomes` say what happens. Success conditions placed in `requirements` would let Wilson attempt only what works.

**Actions may fail or go wrong** (operator decision, 2026-12-24). The odds derive from properties of the participants (for example tool hardness against target resistance), never from a per-object constant, and the draw is seeded. A failed or mishandled attempt is a committed outcome with its own bounded effects and event, so Wilson can perceive and learn from it. An action may always succeed only until the persisted run seed and ordered outcomes exist (build steps 1 and 4).

**Grown things are objects** (operator decision, 2026-12-24). What grows on something, such as fungus, is its own entity, created by a growth rule (`DOMAIN_OPERATIONS.md`, seeded growth).

**Wanting to try** is not part of the interaction definition: Wilson's candidates come from the generic source in `DOMAIN_OPERATIONS.md` §13.

Evaluation order, determinism and restore rules are in `DOMAIN_OPERATIONS.md` §15. Existing pieces and the build sequence are in `DOMAIN_PROCEDURAL_COMPOSITION.md` §14.

## ActionResolutionDefinition

Binds an action to duration/commit point and its outcomes, each with effects and one typed `EventDefinitionId` describing the committed occurrence kind. The ordered list chosen at commit is implemented (#143): per outcome an optional condition and optional odds (a bias plus weighted participant properties), the last with neither.

---

# 11. Effects, commit and WorldEvent

Authoritative effect families may include:

```text
entity lifecycle
property mutation
relation mutation
spatial mutation
quantity mutation
body mutation
environmental-process mutation
```

There is no generic `execute_script` effect.

A `WorldEvent` is **not** an effect. It is emitted only after authoritative owner commit succeeds.

Canonical causal boundary:

```text
ActionExecution crosses commit point
→ ActionOutcome (effects + EventDefinitionId)
→ World owner validates/apply effects
→ SemanticChangeSet for derived maintenance
→ WorldEvent authoritative fact
```

Supported effect batches must be validated as a prospective ordered batch before mutation so a contradictory later effect does not intentionally leave earlier mutation behind.

`SemanticChangeSet` exists for reconstructible invalidation, not as a generic gameplay event bus.

---

# 12. Transformations

The generic interaction decides what happened physically; the transformation describes how a particular content form changes. Implemented (#150, headless; `tests/headless/transformation_test.gd`).

- a state may take a capability away for as long as its band lasts, and never add one (operator decision 2026-12-25, `DOMAIN_CATALOGS.md` §18): soaked cloth does not absorb until it dries. That is read from the state and is no transformation;
- any other change of what a thing can do is a transformation into another definition. The transformed object **stays the same entity** (same entity id; its definition changes). By-products are new entities;
- each stateful property has an explicit transfer policy, validated at load;
- a transformation may yield a primary result plus by-products (e.g. burning → burnt form + ash). By-products are new entities (#151; see below).

Operator decisions (2026-12-24): opening a coconut yields two halves. The coconut becomes one half and keeps its identity and what Wilson remembers of it; the second half is born as a by-product. The water is split half and half: each half has its own water and pulp. Pulp is finite: each meal consumes a portion until only the shell remains, which still serves as a container. There is no infinite food.

## By-products

A transformation record may declare `by_products`, each with `result`, `quantity` and `properties`.

- A by-product takes its transfer policies from the source's state as it was before the change; the same load check demands a policy for everything content writes.
- `quantity` may be `"remainder"`: what the changed thing did not keep. At most one by-product takes it. A `scale` of a whole-unit stock is rounded down, so with `scale 0.5` and `remainder` an odd stock gives the extra unit to the new thing and nothing is lost or made.
- A by-product is born in the source's place with no relations. Its id derives from `(source id, transformation id, index)`.
- Load rejects a by-product that can lead back to the source through other transformations.

## Finite stock

A consumable stock is either the entity quantity or a number property with a minimum, both declared by content. An outcome spends it with `change_quantity` or `change_property`; the action requires `quantity_at_least` or `property_compare`. The World refuses a result outside the bounds. A property Wilson can see is declared perceivable, so he learns it is running out by looking. The thing and its capabilities remain when a stock is empty.

## Destruction

The `destroy` outcome effect ends an entity: its lifecycle becomes destroyed and its relations are removed. The record stays, because beliefs, history and derived ids refer to it. No action can then be attempted with it and no effect may touch it. Wilson learns it is gone only by looking where it was (the place recorded on the entity); until then he believes what he last saw. The `detach` effect removes a thing's outgoing relations of one type, for example when a grown thing is picked. The `release_held` effect removes what its subject holds or carries and leaves it where the holder is.

## Declaration

A transformation is its own content record. An interaction outcome asks for a **trigger** and names neither source nor result:

```text
outcome effect:  {"kind": "transform", "subject_role": "target", "trigger": "split"}

transformations:
  id
  source        definition
  trigger       name an outcome effect asks for, from any cause (no actor list)
  result        definition
  requirement?  predicate about the role "subject"
  quantity      "copy" | {"scale": f} | "reset" | "drop"
  properties    {property: "copy" | {"scale": f} | "reset" | "drop"}
  relations     {relation type: "keep" | "remove"}
```

Declaring it on the outcome would make one action name its result, so a second breakable thing would need a second action. Declaring it on the child cannot say what happens to the parent's state. With triggers, one strike serves every object that declares a `split` form, and a `burn` form is content only.

- Among definitions with the same source and trigger, the first by id whose requirement holds applies.
- An outcome asking for a transformation its subject has no form for is not selectable; the ordered list falls through.
- Entity id and place are unchanged. Only `type_id`, quantity, property overrides and relations change, in one validated World command. `Lifecycle.TRANSFORMED` is not used for this in-place change.
- No effect of the same outcome may touch the subject after its transformation.

## Transfer policy

- Policies act on instance state (property overrides). `reset` and `drop` both remove a property override, so the result definition (and its material) supplies the value. State with no declared policy is not carried over.
- `copy` and `scale` keep the override; `scale` is numeric only, its factor is within `[0, 1]`, and the value is clamped to the property's bounds.
- Quantity: `copy` keeps it, `scale` multiplies (whole stocks round down), `reset` leaves a tracked stock empty, `drop` stops tracking it. The policy is always required.
- **Stateful property:** any property an action effect, renewal, environmental response, dynamic process or derivation can write on an instance of the source. A writer is excluded only when it requires a capability or category the source lacks. Content load rejects a transformation that leaves one without a policy. The same holds for relation types an action effect can create with the source (other than as actor).
- Relations with no declared policy stay. A kept relation that fills an assembly slot is removed when the result fits no slot of that id.

## Perception

Beliefs are not rewritten by the World: Wilson learns the new form only through perception. Associations and history keyed by entity id stay with the entity. When a look shows another kind than he believed, the capabilities he believed the thing had and the look does not show are contradicted by that look; property beliefs without a perceived replacement are left as they are. What he did is recorded against the kind he believed when he did it.

---

# 13. Effective physical semantics and assembly

## EffectivePhysicalProfile

Derived physical view over authored/base state, instance condition, composition and contents.

It is reconstructible and never reads Wilson cognition.

## PropertyDerivationDefinition

Validated DAG rule using bounded selectors + registered policy to produce a typed property.

Current proven selector families:

```text
self.property
assembly_slot(slot_id).property
```

## AssemblyDefinition

```text
AssemblyDefinition
  id
  slots[]

AssemblySlotDefinition
  id
  semantic_role
  accepted_component_predicate
  cardinality
  optional
  provides (capabilities and properties lent to the whole)
  socket (presentation adapter)
```

An assembly may name a `host` entity type. Such a hosted assembly is assembled, comes apart and lends its parts' capabilities (`DOMAIN_PROCEDURAL_COMPOSITION.md` §5).

Runtime assembly truth remains ordinary World relations, commonly:

```text
attached_to(component, host, qualifier = AssemblySlotId)
```

`AssemblyBindingProjection` derives bindings; `AssemblyValidity` derives configuration validity.

```text
VALID
INCOMPLETE
INCOMPATIBLE_COMPONENT
BROKEN_BINDING
INVALID_CONFIGURATION
```

Validity is not quality. Component degradation can reduce `impact_capacity`, `stability`, `coverage`, etc. while configuration remains `VALID`.

## Composition dependency

Component changes may invalidate dependent host profiles through a reconstructible `CompositionDependencyProjection`.

---

# 14. Affordance / attemptability

An affordance/attemptable action means physically enactable enough to consider/attempt, not that Wilson wants it and not that it will achieve his goal.

Candidate discovery is locally bounded; never enumerate global entity × action × entity products.

Authoritative `ActionAttemptability` is separate from Wilson-relative `PerceivedTacticalOpportunity`.

---

# 15. Wilson cognition aggregate

```text
WilsonCognitionState
  traits
  drives
  emotions
  beliefs
  experience        (cases and hunches; headless)
  associations
  habits
  episodes
  agenda
  project ideas
  presence
```

## Traits

```text
curiosity
risk_tolerance
independence
```

Stable dispositions, not ordinary learned state. `TraitProfile` is set once at run creation from a player-chosen `WilsonProfileDefinition` (content: id, three trait values, pros and cons text); absent when no profile was chosen.

## Drives

```text
hunger urgency
thirst urgency
energy need
discomfort
stimulation need
```

Higher values mean stronger motivational pressure. The set of drives and each one's relievers are content.

## Emotions

```text
EmotionState   (owned by EmotionStore, key: emotion + subject + act)
  emotion      content id (fear, anger, joy)
  appraisal    the cause, from the closed list
  subject      one individual, or every thing of a kind
  intensity    peak, fading linearly to nothing over the authored fade
  harm         felt harm behind it, if any
  answered     a response was already acted out
```

At most four; a repeat refreshes and never accumulates. Persisted.

## Experience ledger (implemented headless)

One owner, `ExperienceLedger`, on two levels.

```text
Case    key    (action, perceived kind of each participant)
        value  counts per perceived outcome, felt relief or harm, fair tries and
               successes per effect, first and last time
Hunch   key    (action, effect)
        value  a weight per perceived feature, expected size, uses, age
effect  feels:<need> | hurts | gives:<capability>          (closed list)
cue     act | <role>.<capability> | <role>.<property>=<band or symbol>
```

A case is what he lived with those kinds. A hunch is what each perceived feature has suggested; it holds no thing and no kind, so it reaches what he never tried and survives the things it came from. Cues come only from what he believes he perceives, captured at the moment of the try; a capability the act already requires is no cue. A numeric feature is `low`, `mid` or `high` within its declared range.

Believed chance it works, how big it is, how unknown it still is, how stale it is and monotony are derived from them, as are learned semantic interactions (no second store). *Unknown* falls with evidence and does not regrow; *freshness* recovers. It records outcomes, not a failure counter. Nothing is forgotten with time; only the bounds drop entries. Persisted.

A **lesson** is the derived, unsaved result of one try: origin (`own`, or `suffered` for harm that came to him), credibility, action, participants, cues, outcome, whether new, and per effect what he expected, whether it came and the surprise (their difference), plus relief and harm. Whatever reacts to learning reads the lesson and knows no object: emotion, liking, habit and episodes (`DOMAIN_OPERATIONS.md` §13, "Lesson impacts").

## Typed epistemic model

`BeliefStore` contains `BeliefEntry`s keyed by typed Wilson-relative claims.

```text
BeliefProposition
  claim: EpistemicClaim

BeliefEntry
  proposition
  confidence
  evidence/provenance summary
```

Current closed structural claim algebra:

```text
PROPERTY(subject, PropertyId, PropertyValue)
RELATION(subject, RelationTypeId, object)
EVENT(subject, EventDefinitionId, perceived_role)
QUANTITY(subject, NonNegativeFiniteNumber)
```

Beliefs are about things. What Wilson knows about acts in general is a hunch in the experience ledger, not a claim.

Durable identity must be deterministic/persistence-stable and cannot fall back to arbitrary `predicate + Variant arguments` serialization.

Future epistemic concepts such as explicit causal claims may be added as new typed claim kinds only when representative reasoning requires them.

### Expectations

Expected arrangements/locations are Wilson-relative relation/property claims with confidence, not duplicate World relations or an ownership/routine primitive. Last-seen location (#133) is such a relation claim with an age; see `DOMAIN_EPISTEMIC_INVESTIGATION.md`.

### Knowledge

`KnowledgeDefinition` is authored metadata satisfied by typed belief patterns/confidence. `KnowledgeId` never creates a second epistemic truth store.

## Associations

```text
subject
valence: SignedUnit
attachment: UnitInterval
```

## Episodes

Persist selected meaningful Wilson-accessible history only, with subject/event/context/importance and provenance sufficient for resurrection rules.

An episode of a strong emotion also has a memory: `emotion`, `happening`, `felt`, `harm`, strength, level of detail, what is still recalled of the thing, and when it was lived and last recalled. The store also keeps its own clock, what caught his eye and is not compared yet, and which look-alikes reminded him or proved harmless; without these a loaded run would not go on the same. Contract: `DOMAIN_OPERATIONS.md` §13.

## Habits

Bounded cue → semantic-intention bias. Habits are not commands. Lessons derive the cue `need:<need>` from the need that pressed him; authored context cues (the living scene) stay as they are.

## PresenceRelationship

```text
presence_belief: UnitInterval
trust: SignedUnit
dependency: UnitInterval
```

Player-private intent never mutates these directly.

---

# 16. Perception and evidence boundary

```text
WorldEvent / current World truth
→ PerceptionAccess
→ ObservedEvent / PerceptualEvidence
→ Wilson learning/decision
```

`EventDefinition` describes an ordinary WorldEvent kind's potentially perceptible roles/modalities and bounded baseline confidence.

Actual access is runtime/spatial/observer-relative.

Current evidence contract:

```text
PerceptualEvidence
  EpistemicClaim
  confidence
  source execution
  modality
```

Only accessible roles/semantics enter claims. Hidden bindings/provenance do not leak into cognition.

Static property/relation/quantity discovery may create typed claims directly when current perceptual access justifies the observation, without fabricating WorldEvents.

---

# 17. Intentions and decision state

```text
Agenda (IntentionalState)
  current?     goal, bindings, reason, scope, steps left (<= 4: up to 3 fetches + act), progress
  suspended?   one slot, only for immediate-threat interruption
  wants[<= 3]  goal, bindings, reason, strength, expiry
```

Implemented today: `current`, the one suspended slot, activity steps and wants (headless decision core only; `DOMAIN_OPERATIONS.md` §13).

An intention is a purposeful semantic objective; an action is concrete execution toward it. Wants are bounded interests, not a stack or an execution queue: they never restore themselves.

Candidate sources and the worth terms are in `DOMAIN_OPERATIONS.md` §13. Derived candidates, focus, reach and evaluations are not canonical save state.

Candidate scopes remain:

```text
IMMEDIATE_THREAT
TACTICAL       continue the current goal after it taught him something
INTENTIONAL    everything else
```

Immediate threat is separate rather than represented by extreme utility values. TACTICAL is a scope, not a precedence over INTENTIONAL.

---

# 18. Projects

```text
ProjectDefinition
  eligibility
  contribution patterns
  completion condition
  abandonment policy

ProjectInstance
  id / definition_id
  lifecycle
  subject bindings
  bounded metadata
```

A project definition lists the interactions it requires. It is available to Wilson when all of them are known to him (derived), or when he holds a `ProjectIdea` for it (cognition state in `ProjectIdeaStore`, not project state; implemented headless, #154):

```text
ProjectIdea
  project definition id
  inspiring subject
  per slot: the perceivable feature he guesses a part must show, and those tried
  failures since a part last stayed up
  status: HYPOTHESIS | PROVEN | UNWORKABLE | LEARNED
```

There is at most one idea per definition, ever, and at most one in `HYPOTHESIS`. `LEARNED` is an unworkable idea whose required interactions he later came to know.

Physical structure truth remains World-owned. Projects update only from grounded outcomes/contributions.

A project's place is a hosted assembly that keeps its host (`DOMAIN_PROCEDURAL_COMPOSITION.md` §5, implemented headless, #154). What Wilson holds about each of its slots is an ordinary property belief, `slot:<slot id>`, not project state. The project definition is authored content (`SiteProjectDefinition`: outcome `utility | comfort | belief`, optional `serves`, `requires_known` of `{action, event}`, a site assembly, and `stages` that name each of its slots once). A `ProjectInstance` also holds `interest` (0..1), seconds since a part (counted to the grace), a revival wait, the slots he last knew filled and whether he has been away from the site; there is at most one instance per definition, at most one active site project and at most two shelved. The offer and the start and completion of an instance are implemented headless (`DOMAIN_OPERATIONS.md` §14); an instance binds its site under the role `site`. Wilson also believes whether a thing is a part of a site (from his own install or from seeing it there), so he does not offer or tug at what is in place. An instance also counts setbacks (failed installs and seen losses, up to 3) since it was last whole. Interest, shelving, abandonment, revival and what a loss or a finish makes him feel are implemented headless (`DOMAIN_OPERATIONS.md` §14); project ideas follow `DOMAIN_OPERATIONS.md` §14.

---

# 19. Event / Director domain

Do not overload `EventDefinition`.

- `EventDefinition` = ordinary WorldEvent semantic/perceptual kind.
- `WorldEvent` = authoritative occurrence fact.
- `ObservedEvent` = Wilson-accessible projection.
- `DirectedEventDefinition` / `DirectedEventInstance` = Director-owned opportunity lifecycle.

Director-owned opportunities may introduce world content or bounded candidate bias through normal contracts but never force Wilson's final intention or directly rewrite psychology.

---

# 20. Player suggestions and interventions

## Suggestion

```text
SuggestionSignal
→ bounded contribution to normal decision competition
→ ordinary physical validation
```

It is never a command.

## Intervention

```text
PlayerInterventionRequest
→ permission/capability/cost validation
→ explicit transaction
→ World mutation
→ WorldEvent
→ Wilson cognition only if perceivable/inferable
```

God Power amount does not itself create new intervention capabilities.

---

# 21. Player profile, Legacy and Diary

`PlayerProfile` is outside active Run state.

```text
legacy KnowledgeIds
diary/archive
lifetime statistics
global unlocks
```

Legacy may seed operational knowledge into a new Wilson through authored typed belief criteria but does not transfer episodes, personal relationships, Presence state, habits, death facts or autobiographical source history.

Diary player-level archive and Wilson-flavored narrative remain distinct where omniscient metadata would violate Wilson accessibility.

---

# 22. Luck

Luck is a derived bounded chance-favorability query, not a Wilson trait/drive.

It may bias only declared unresolved random alternatives. It cannot create eligibility, alter Wilson decision scores, reverse committed physics or become directly visible as a numeric cognition fact.

---

# 23. ActionExecution state and causality

Conceptually:

```text
ActionExecutionState
  execution_id
  action definition
  resolution definition
  RoleBinding snapshot
  elapsed/progress
  committed
  outcome_emitted
  completed
  interrupted
```

Committed outcome emits exactly once. `completed` and `interrupted` are terminal; cleanup is explicit/separate.

Persistence reconstruction restores causal state and does not rerun current attemptability to rewrite history.

---

# 24. Persistence model

Persist durable causes/minimal active lifecycle state. Rebuild reconstructible indexes/projections/caches.

Conceptually persist:

```text
World authoritative state
Wilson durable cognition
Agenda (current, suspended, wants) where justified
Experience ledger, emotions, project ideas, trait profile
Run seed and decision counter
ActionExecution causality needed for continuity
Projects
Director continuity
PlayerRunState / PlayerProfile
required deterministic RNG state
```

Normally reconstruct:

```text
relation indexes
PropertyDependencyGraph runtime caches
CompositionDependencyProjection
EffectivePhysicalProfile
AssemblyValidity
protection/hazard projections
EpistemicGraphProjection
salience/expectations/candidate evaluations
```

Development schema/version details live in `DISCOVERY_STATUS.md`.

---

# 25. Seeded randomness

Gameplay randomness uses injected deterministic semantic streams, e.g. world generation, Director events, actor behavior, luck-sensitive resolution and Legacy selection. Decision draws instead use keyed hashing of the persisted run seed (headless, #140; World/action chance is not implemented yet), so adding an object or reordering sources does not change other draws.

Presentation randomness is separate and must not perturb gameplay RNG order.

---

# 26. Content registries / bootstrap

Validated immutable content includes the semantic definitions required by implemented/next systems.

Bootstrap rejects duplicate/missing references, property type/bound violations, unsupported policies/selectors, malformed predicates, dangling action/event references, graph cycles, non-finite values and illegal extension callbacks.

The current content-loading implementation proves properties, entities, ordinary event definitions, actions/resolutions, assemblies and property derivations can load from a bounded versioned authored pack before registry sealing.

Serialization syntax is infrastructure and does not define domain meaning.

## Abstract roots

One level of inheritance, only for what every member must provide; behaviour is composition.

| Root | Members | Required |
|---|---|---|
| `ContentDefinition` | authored definitions (`src/domain/**/*_definition.gd`) | a stable identity, `stable_key()` |
| `StateOwner` | stores (`*_store.gd`) | `snapshot_entries()`, what a snapshot writes; restore stays typed per owner through `SimulationOwnerBootstrapper` |
| `DecisionCandidateSource` | decision candidate sources and `SuggestedWorthSource` | `generate(perception_result = null)`; reads Wilson-relative state only |

`SearchCandidateSource` works from wants and has no root. The domain uses no engine node or scene API.

---

# 27. Scene-driven invariants

Representative scenes require at least:

1. body truth separate from cognition;
2. places/relations as first-class semantic world subjects;
3. persistent animal identity without deep animal psychology;
4. reusable environmental processes rather than scene scripts;
5. partial/failure action feedback usable as evidence;
6. directed events as opportunities, not Wilson commands;
7. containers/assemblies as World relation/composition truth;
8. explicit action commitment;
9. composition-dependent invalidation;
10. typed observation/belief identity without hidden truth leakage.

---

# 28. Explicit anti-models

Do not implement:

```text
Dictionary<String, Variant> as universal semantic identity
object-pair recipe tables as generic crafting
large entity-type switch chains for reusable physics
full autobiographical memory
Wilson-level psychology for every animal
full rigid-body realism as prerequisite for semantic interaction
Director scripts commanding Wilson
presentation callbacks committing domain outcomes
persistence repair inventing domain truth
Luck as permanent Wilson stat
candidate utility/salience as canonical save state
AssemblyStore duplicating World bindings
EverythingGraph as authority
```

---

# 29. Domain gate

The structural functional model and concrete structural runtime foundation have passed their current regression gates.

Further work should add system breadth through these owners/contracts. A new primitive or owner is justified only when representative behavior cannot be expressed cleanly by existing composition and the conflict is promoted into the appropriate canonical document.
