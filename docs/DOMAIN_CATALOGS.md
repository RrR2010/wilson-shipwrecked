# Canonical Domain Catalogs

## Purpose

This document turns `DOMAIN_VOCABULARY.md` into the minimal admitted catalogue of relation, predicate, effect, outcome and epistemic semantics required by current representative behavior.

It is language-neutral and content-oriented. It does not prescribe enums/classes/resources/persistence representation. New entries require either a current representative-scene need or a core invariant.

---

# 1. Relation catalogue

Relation types are authored semantic definitions with accepted ref kinds and eventual cardinality/inverse/exclusivity metadata.

A concrete `WorldRelation` has exact identity:

```text
relation_type
+ subject
+ object
+ optional qualifier
```

The qualifier is a bounded `PropertyValue` / typed semantic ID, not an arbitrary Dictionary. Broad queries may intentionally return multiple relations with the same endpoints when qualifiers differ; exact mutation includes the qualifier.

## 1.1 Containment and support

### `inside`

```text
subject: Entity
object: Entity with capability.container
cardinality: subject max 1 active containment parent in containment exclusive group
inverse: contains
```

Used by storage, containers, shelter contents and resource lookup.

### `contains`

Derived/inverse of `inside`; need not be persisted separately when relation queries can invert.

### `on_top_of`

```text
subject: Entity
object: Entity | Place
cardinality: many-to-many unless content constrains support occupancy
```

### `attached_to`

```text
subject: Entity
object: Entity | Place
qualifier: optional semantic attachment/assembly slot ID
```

Used by laundry, project pieces, assemblies and loose-object configurations.

A relation may encode an assembly binding as:

```text
attached_to(component, host, qualifier = AssemblySlotId)
```

The relation store admits exact qualified edges; `AssemblyValidity` decides whether the resulting configuration is semantically valid.

### `part_of`

```text
subject: Entity
object: Entity
cardinality: subject max 1 semantic whole by default
```

Used by lids/components and composite authored objects.

---

# 2. Possession/manipulation relations

### `carried_by`

```text
subject: Entity
object: Wilson | Entity(actor)
exclusive group: possession_location
```

### `held_by`

```text
subject: Entity
object: Wilson | Entity(actor)
qualifier: optional hand/slot semantic value
exclusive group: possession_location
```

`held_by` is more specific than `carried_by`; implementations may derive the latter from the former.

---

# 3. Spatial semantic relations

### `near`

Usually derived, not persisted. Persist only when a semantic arrangement itself is authoritative and cannot be reconstructed from spatial truth.

### `at_place`

Normally derived from entity/place state.

### `adjacent_to`

Derived spatial relation by default.

Rule:

> Do not persist derived spatial relations merely because predicates need them.

The current structural foundation uses `PlaceId` co-location/bounded nearby queries; fine metric/nav semantics remain behind spatial adapters.

---

# 4. Traversal relations

### `blocks_route`

Prefer derived route obstruction from geometry/world state. Persist only when obstruction itself is semantic authoritative state.

### `connects`

Used for authored semantic connectivity between stable places/regions when coarse topology requires it.

---

# 5. Relation non-catalogue

Do not add World relation types for Wilson-relative meaning such as:

```text
favorite
hated
trusted
feared
psychologically_owned_by
```

Those belong to cognition.

---

# 6. Predicate catalogue

## 6.1 World predicates

Canonical initial families:

```text
HasCapability(ref, CapabilityId)
HasCategory(ref, CategoryId)
PropertyExists(ref, PropertyId)
PropertyCompare(ref, PropertyId, ComparisonOperator, PropertyValue)
PropertyCompareRefs(left_ref, left_property, op, right_ref, right_property)
RelationExists(RelationTypeId, subject, object)
RelationAbsent(RelationTypeId, subject, object)
SpatialCondition(left_ref, SpatialRelation, right_ref, optional threshold)
BodyConditionPredicate(...)
EnvironmentCondition(...)
```

Comparison operators:

```text
EQ
NEQ
LT
LTE
GT
GTE
```

Ordered comparison is valid only for compatible ordered property families.

## 6.2 Cognition predicates

Canonical conceptual families:

```text
BeliefMatches(EpistemicClaimPattern, optional ConfidenceCondition)
Knows(KnowledgeId)
AssociationCondition(...)
HabitCondition(...)
DriveCondition(...)
IntentionCondition(...)
PresenceCondition(...)
```

`Knows` is sugar over `KnowledgeDefinition` satisfaction by `BeliefStore`; it is not a second truth store.

## 6.3 Lifecycle predicates

```text
ProjectCondition(...)
DirectedEventCondition(...)
RunCondition(...)
```

## 6.4 Composition

```text
AllOf
AnyOf
Not
```

## 6.5 Registered extension

`RegisteredDomainPredicate` is permitted only as a bounded, authority-declared semantic extension. It cannot execute arbitrary authored code.

---

# 7. Predicate context matrix

Legend:

```text
✓ allowed
— forbidden by authority boundary
B bounded/explicitly approved only
```

| Predicate family | PhysicalRuleContext | CognitionContext | ContentEligibilityContext | InterventionContext |
|---|:---:|:---:|:---:|:---:|
| capability/category/property | ✓ | perceived/believed projection only | ✓ | ✓ target-side |
| authoritative relation | ✓ | perceived projection only | ✓ | ✓ target-side |
| spatial/world environment | ✓ | perceived projection only | ✓ | ✓ when required |
| body condition | ✓ when physical | perceived bodily projection | B | — |
| belief/knowledge | — | ✓ | B | B only for player-visible discovery rules |
| association/habit/drives | — | ✓ | B | — |
| current intention | — | ✓ | B | — |
| presence relationship | — | ✓ | B | — |
| project lifecycle | — | ✓ via bounded projection | ✓ | B |
| directed-event lifecycle | — | ✓ via DirectorContext | ✓ | B |
| run lifecycle | B | B | B | B |
| RegisteredDomainPredicate | declared context only | declared context only | declared context only | declared context only |

---

# 8. Effect catalogue

Effects describe authoritative mutation requests/results only.

## 8.1 Entity lifecycle

```text
CREATE_ENTITY
DESTROY_ENTITY
TRANSFORM_ENTITY
```

## 8.2 Property mutation

```text
SET_PROPERTY
MODIFY_PROPERTY
CLEAR_OVERRIDE
```

Only admitted mutable instance properties may change; values are schema-validated and finite.

## 8.3 Relation mutation

```text
CREATE_RELATION(type, subject, object, qualifier?)
REMOVE_RELATION(type, subject, object, qualifier?)
```

The owner targets exact qualified identity. Relation-definition cardinality/exclusivity remains a separate semantic validation concern.

## 8.4 Spatial mutation

```text
MOVE_ENTITY
RELOCATE_ENTITY
```

Collapse these if implementation finds no semantic distinction.

## 8.5 Quantity mutation

```text
TRANSFER_QUANTITY
CONSUME_QUANTITY
PRODUCE_QUANTITY
```

## 8.6 Body mutation

```text
APPLY_CONDITION
MODIFY_CONDITION
REMOVE_CONDITION
MODIFY_VITALITY
MODIFY_EXERTION
MODIFY_WETNESS
MODIFY_MOBILITY
SET_DEAD
```

`SET_DEAD` is only a grounded body/world consequence.

## 8.7 Environmental process mutation

```text
START_PROCESS
MODIFY_PROCESS
STOP_PROCESS
```

---

# 9. Things that are not effects

Explicitly not effect families:

```text
WorldEvent
ObservedEvent
PerceptualEvidence
BeliefEvidence
AssociationImpact
HabitEvidence
EpisodeCandidate
PresenceEvidence
ReactionState
PresentationEvent
DirectorOpportunity
EvaluationContribution
```

These are facts, projections, proposals or derived values.

---

# 10. Action outcome catalogue

Conceptual `ActionOutcome.classification` values:

```text
SUCCESS
PARTIAL
NO_EFFECT
BLOCKED
FAILURE
```

Classification is physical/action-level result semantics, not Wilson satisfaction and not project completion.

The concrete structural vertical currently focuses on committed effects/event identity rather than requiring every classification field to exist in the minimal GDScript representation. `DISCOVERY_STATUS.md` records the concrete subset.

---

# 11. Semantic outcome-tag policy

Outcome tags are open validated content vocabulary, not prose.

Examples:

```text
sufficient_breaking_impact
insufficient_breaking_impact
container_dented
container_opened
food_cooked
food_consumed
material_placed
object_moved
body_injured
```

Use tags for transformation/project/learning matching; generalize repeated content-specific tags when semantics are truly reusable.

---

# 12. Diagnostic feedback policy

Grounded feedback examples:

```text
material_too_soft
material_broke_first
target_shifted
lid_shifted
partial_progress
insufficient_force
blocked_by_obstacle
```

Wilson learning consumes only the subset available through observation.

---

# 13. Epistemic claim catalogue

Durable belief identity is based on typed `EpistemicClaim`, not arbitrary proposition predicate IDs plus Variant argument bags.

Current admitted foundation claim kinds:

### `PropertyClaim`

```text
PropertyClaim(subject, PropertyId, PropertyValue)
```

Examples:

```text
stone_category hardness HIGH
this_firepit structural_integrity LOW
```

### `RelationClaim`

```text
RelationClaim(subject, RelationTypeId, object)
```

Examples:

```text
spoon beside cooking_area
materials inside storage
Gerald near food_area
```

The claim is Wilson-relative; its relation need not currently be true in authoritative World state.

### `EventClaim`

```text
EventClaim(subject, EventDefinitionId, perceived_role)
```

Examples:

```text
crate impact_committed target
palm crack_heard source
```

Future epistemic semantics such as causal attribution, danger abstraction or expectation patterns must be added as explicit typed claim/pattern families when required. Do not restore a generic durable `predicate + arbitrary arguments` identity as a shortcut.

---

# 14. Knowledge-definition policy

`KnowledgeDefinition` identifies an operational concept whose satisfaction is derived from typed belief claims/patterns and confidence thresholds.

Example concept:

```text
knowledge.open_breakable_with_impact_tool
```

It may expose a learned semantic interaction such as:

```text
intention.open_breakable_with_impact_tool
```

but never bypass authoritative physical validation.

Legacy eligibility belongs to knowledge metadata, not to a second knowledge state store.

---

# 15. Catalogue admission rule

Before introducing a new entry, ask:

1. Can an existing property/capability/category express it?
2. Can an existing relation type/qualifier express it?
3. Can an existing typed epistemic claim express it?
4. Can an existing predicate with different bindings express it?
5. Can an existing effect family + semantic payload express it?
6. Is the distinction Wilson-relative rather than World truth?
7. Is it only presentation wording?
8. Which representative behavior or invariant becomes impossible without it?

If no concrete requirement exists, do not add it yet.

---

# 16. Catalogue gate

The initial catalogues have passed the structural-domain and runtime-foundation gates. The next work is to expand authored/system breadth through these semantics and add a new primitive only when a representative scenario cannot be expressed cleanly without it.

---

# 17. Capability catalogue (#131; headless `CapabilityCatalog` in `src/domain/content/`, with the derived report of #155)

Capabilities are few and broad; magnitude and variation live in properties. Before adding one, apply §15 and check that a property on an existing capability will not do.

**admitted** = a consumer is specified for the current sequence. **reserved** = listed so content can tag it, with no consumer yet; requirements must not depend on it. Today no living-scene object carries any capability, and capability requirements are exercised by headless tests only.

| Capability | Meaning | Refining properties | First consumer | Status |
|---|---|---|---|---|
| `graspable` | can be picked up and held | mass_class, bulk_class | pick-up action | admitted |
| `container` | holds entities or a liquid stock | liquid_capacity, sealed, opaque | rain filling, storage | admitted |
| `drinkable` | its stock can be drunk | hydration_relief | thirst need (exists); drink action (no authored content outside test fixtures) | admitted |
| `edible` | its stock can be eaten | hunger_relief | eat action | admitted |
| `impact_surface` | can be used to strike | hardness, mass_class | strike action | admitted |
| `receives_impact` | striking it can have a result | impact_resistance | strike action, transformation | admitted |
| `absorbent` | takes up water | absorbency, moisture | environmental response | admitted |
| `growth_substrate` | something can grow on it | moisture | growth rule | admitted |
| `covering` | can shield what is under it | coverage, water_resistance | protection rules | admitted |
| `structural_member` | can fill a load-bearing slot | structural_integrity | assembly slot | admitted |
| `binding_component` | can fill a binding slot | binding_integrity | assembly slot | admitted |
| `cutting_edge` | can cut | sharpness | — | reserved |
| `fuel` / `tinder` | burns / starts a fire | flammability | — | reserved |
| `cookable` | changes under heat | cooking_progress | — | reserved |
| `sittable` / `sleepable` / `work_surface` | supports a body or work | stability | — | reserved |
| `climbable` / `perchable` / `habitat` / `harvestable` | actor and resource use | — | — | reserved |

Notes:

- A liquid container is `container` with `liquid_capacity > 0`, not a separate capability. A water source is an unsealed container that holds stock; `drinkable` says the stock can be drunk.
- The code already has a `visually_occluding_container` seam (`semantic_perceptual_exposure_resolver.gd`). It should become `container` + `opaque` when the living scene registers definitions; until then it stays.
- Capabilities come from the material plus the object definition (`DOMAIN_PROCEDURAL_COMPOSITION.md` §2). A change of capabilities during a run is a transformation, with one exception: a state may take one away while its band lasts (§18).
- An object described by its parts gets its capabilities from §18 instead of listing them; it may still add or remove some, and each such exception is written in its record.

---

# 18. Composition vocabulary (headless; `src/domain/composition/`, data in `content/core_composition.json`)

What a thing can do follows from what it is made of and how it is shaped. No code names a form, material, object, state, stimulus, effect or rule: each is one record. A content pack takes the shared vocabulary with `"composition": {"uses_core": true}` and may add records of its own under the same keys. An object lists its `parts` (role, form, material, size `S`/`M`/`L`; volumes 1, 4 and 16).

| Record | Says | Must have |
|---|---|---|
| `forms` | the shape: numbers and marks of `TraitSchema.FORM`, and the materials it can be made of | every form trait |
| `materials` | the substance: numbers and marks of `TraitSchema.MATERIAL`, and its family | every material trait |
| `axes` | a state as a number with named bands, which things have it, what a band sets off, whether pieces `share`, `copy` or `reset` it | bounds, first value, at least two bands |
| `affordances` | a capability by the traits that give it, how good at it a thing is, how it is perceived, and which bands take it away | a condition |
| `stimuli` | what can reach a thing: by contact or exposure, once or for as long as it lasts, in which weather, what protects from it, and the share that reaches what is in a closed thing; an area has a `reach` in metres | channel and unit |
| `qualities` | what a lasting stimulus is like, by one sense (`rotten` and `food`, by smell); believed of a thing as `smell_rotten` | sense |
| `effects` | one operation with bounded parameters, the event it shows as, and the stimuli it sends on | operation |
| `looks` | a word for how a thing looks as a whole, by its form and material (`round`, `shiny`); used to find things alike | a condition |
| `rules` | stimulus + receiver (and its state) → effects | all three |

- **Rooted things** (`trunk`, `crown`) have the axis `standing`: nothing about them can be picked up, laid, built with or cracked.
- **Derived once.** Weight, capabilities and their quality, states and which rules apply are worked out per definition at load and never saved. Each object has one value per state; parts are embedded until something takes the object apart.
- **Which rules apply.** Every rule that fits applies, except that of rules sharing a `group` only the one with most conditions does. A tie in a group does not load.
- **Strength against toughness.** A blow tells for certain when it is 0.1 or more above what the receiver bears (`InteractionReactor.CHANCE_MARGIN`), never when it is 0.1 or more below, and is a keyed draw in between.
- **Bands.** A band is entered at its lower edge and left 0.03 below it (`StateAxisDefinition.BAND_SLACK`), so a value on the edge does not flicker. Only a new band is a change of the thing: it is perceived, remembered and invalidates what depends on it; the number alone is not.
- **Seen, not known.** Wilson believes the band he perceives, as the middle of it. A state at rest is not claimed; a claim is withdrawn when he sees the thing at rest again.
- **Amounts.** What a thing holds of a state with a `capacity` is how full it is times that capacity (its trait times its volume). With `on_split: share`, pieces of a transformed thing are equally full and together hold what the whole held; what they are too small for is lost.
- **Open and closed.** A hollow part is open unless the object says `"closed": true`, which reads as having no mouth: it holds no liquid to pour and shuts in what is in it. Closing as a state is not built.
- **Breaking.** `split` divides each part of the kind it turns into 2 to 4 pieces one size smaller, of the form it names, down to loose bits; `unrelate` takes a thing apart into its parts; `become` turns a thing into the kind its definition names as `canonical`. All results are worked out at load. States go to the pieces by `on_split`. Whatever was inside comes out. At most 12 pieces of a kind lie separately in a place (`ComingApart.MOST_PIECES`); more join one heap with a quantity, one for each thing they lie in or on. An authored transformation of the object with the trigger `split` takes precedence. Sizes are coarse, so weight is not conserved exactly.
- **Taking away.** `remove` takes only the parts its rule is about: a rotten coconut half loses its pulp and leaves the shell, with what is in it. A thing with no other part is gone.
- **Passing a blow on.** A struck or fallen hollow thing jolts what it touches (`jolt`, weaker than the blow). The breaking rules answer to a jolt as to a blow, and a jolt sets off no other.
- **Giving off.** A band may name what the thing `gives_off`: an area stimulus, a strength and its qualities. What arrives falls in a straight line to nothing at `reach`, is whole in the same place when the content has no points, and is multiplied by `into_closed` for each closed thing it has to get out of; under 0.05 it is not noticed (`AreaSense.FAINTEST`).
- **Cover.** A thing lying over another by a relation with the trait `shelters` keeps rain off it if it `keeps_off`: by its breadth against the other's, and by how watertight it is. It also covers what is inside that other thing. A place may declare `shelters`, for example `{"rain": 1.0}`. Both go through the ordinary `ExposureResolver`; the air has no protection, so covered things still dry.
- **Weather conditions and protections** a stimulus names must be listed in `weather_conditions` or `protections`, or come from the pack's own weather or protection rules.
- **Refused at load, with the record and the reason:** unknown sections, fields and names (also of a form or material in a condition), a rule whose receiver nothing can be, missing traits, values out of bounds, a form in a material it cannot have, chains of effects that feed themselves, a second writer of a state (weather response, process, growth), and operations nothing carries out yet.

Operations carried out: `change_state`, `transfer`, `emit`, `remove`, `split`, `become`, `unrelate` (of the relation `parts`), `let_fall`, `move` and `strike_back` (`DOMAIN_OPERATIONS.md` §15). Declared and refused in rules until they are built: `relate`, `create`, `change_body` (`EffectDefinition.OPERATIONS`). An area stimulus is perceived, by Wilson and by animals; no rule may react to one, and sound is not built.

`tools/content/capability_graph_report.gd` prints what the vocabulary of a pack connects, what each item reaches, and what nothing uses.
