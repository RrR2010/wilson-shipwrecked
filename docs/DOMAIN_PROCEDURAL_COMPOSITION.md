# Procedural Composition and Exploration Domain

## Status and purpose

This document is the canonical language-neutral companion for runtime physical composition, gradual exploration, generic environmental response and semantic assembly.

It complements:

- `DOMAIN_MODEL.md` — owners/concepts;
- `DOMAIN_VOCABULARY.md` — normalized terminology;
- `DOMAIN_CATALOGS.md` — admitted semantic families;
- `DOMAIN_OPERATIONS.md` — single canonical operation surface;
- `DOMAIN_MICRO_LOOP.md` — semantic execution cadence and experimentation behavior.

The proposed interaction contract (#131), its example, status and open questions are in §10/§12 of `DOMAIN_MODEL.md` and §14-15 here.

`DOMAIN_FIXTURE_IMPROVISED_HAMMER.md` remains regression evidence for composite-object semantics; it is not a competing specification.

There is no longer a separate operation-refinement document. Accepted operation signatures belong directly in `DOMAIN_OPERATIONS.md`.

---

# 1. Core procedural principle

Authoritative interaction semantics should emerge from composition:

```text
authored definition
+ material profile
+ instance condition
+ runtime components/relations
+ contents
--------------------------------
→ AssemblyValidity where applicable
→ EffectivePhysicalProfile
→ authoritative attemptability/resolution
```

Wilson cognition answers a separate question:

```text
World truth
→ perceptual accessibility
→ ObservedEvent / PerceptualEvidence
→ typed EpistemicClaim evidence
→ BeliefEntry confidence
→ perceived tactical opportunity
→ tactical/intention candidates
```

Therefore:

```text
physical possibility != Wilson knowledge != Wilson desirability
```

Environment normally changes ordinary authoritative state/processes; effective profile reads those consequences instead of consulting an invisible global weather modifier.

---

# 2. Material profiles

Materials justify a light authored concept when many content families share physical defaults.

```text
MaterialDefinition
  id: MaterialId
  default_properties: Map<PropertyId, PropertyValue>
  categories: Set<CategoryId>
```

Typical coarse families:

```text
wood
stone
metal
glass
cloth
fiber
shell
bone
plant_matter
```

Useful defaults may include hardness, rigidity, flexibility, flammability, absorbency, water resistance, heat resistance and mass-density class.

A material profile is not a realism simulator. Entity form may override material defaults when representative gameplay needs it.

Decided, not implemented (#131, 2026-12-24): materials are a **behaviour layer**. A material defines tags and numeric characteristics. An object defines its own and may add to/subtract from the material's values or replace them.

- Each object or part has exactly one material.
- An inseparable mixture is its own new material (fibre woven with clay is not fibre).
- An object made of different materials is an **assembly**: its parts keep their identity, material, condition and behaviour. If a part is destroyed, the assembly falls back into its surviving source objects, so crafting works in both directions (see §5).

Proposed contract (#131, NOT IMPLEMENTED):

```text
MaterialDefinition      id, capabilities, categories, numeric properties
EntityDefinition        one material id, plus per tag and per property:
                        inherit (default) | add / subtract | replace

effective authored value = material → object compose or replace
effective instance value = instance override, if any, else authored value
```

Adding and subtracting a property is numeric only, clamped to the property bounds; booleans and symbols can only be replaced. For tags, the object may add tags or remove inherited ones, or replace the whole set. Resolution happens at content load for authored values, so predicates and derivations need no new read path.

---

# 3. EffectivePhysicalProfile

Composite tools, loaded containers, damaged structures and repurposed salvage require a derived physical view.

```text
EffectivePhysicalProfile
  subject: RuntimeWorldRef
  properties: Map<PropertyId, PropertyValue>
  capabilities: Set<CapabilityId>
  provenance: bounded derivation trace
```

It is reconstructible derived state and should not become an independent persistence owner.

## Resolution inputs

The resolver may read only authoritative physical semantics:

```text
entity definition
material/default properties
instance overrides/condition
part_of / attached_to / inside relations
component properties/capabilities
assembly-slot bindings
contents
```

It must never read Wilson beliefs, habits, associations or intentions.

## PropertyDerivationDefinition

Derived properties use validated definitions rather than arbitrary callbacks.

Conceptually:

```text
PropertyDerivationDefinition
  id
  input selectors
  output PropertyId
  registered bounded combination policy
```

Current foundation proves bounded selectors:

```text
self.property
assembly_slot(slot_id).property
```

Inputs from assembly slots are external component leaves for the host's local property DAG; they do not create false local output edges.

Content bootstrap rejects unsupported selectors/policies, unknown typed property references and cyclic local property dependencies.

## Examples

```text
loaded container base mass + contents
→ effective mass class

head mass/hardness + handle integrity + binding integrity
→ impact capacity

float components + bindings + cargo + waterlogging
→ raft buoyancy/stability

cloth + attachment/tension/condition
→ covering/rain-protection semantics
```

---

# 4. Properties, capabilities and affordances

## Properties

Use when magnitude/value matters:

```text
mass_class
bulk_class
hardness
sharpness
rigidity
flexibility
absorbency
water_resistance
buoyancy
flammability
heat_resistance
structural_integrity
binding_integrity
stability
moisture
temperature
freshness
cooking_progress
burn_level
fill_ratio
```

Values obey `PropertyDefinition` family/bounds and finite-number guards.

## Capabilities

Use for reusable role participation:

```text
graspable
container
liquid_container
receives_impact
impact_surface
cutting_edge
binding_component
structural_member
covering
fuel
tinder
cookable
sittable
sleepable
work_surface
climbable
perchable
harvestable
habitat
```

## Derived affordances

Prefer deriving context-sensitive opportunities rather than persisting flags such as:

```text
carry_one_hand
carry_two_hands
drag
push
throw
roll
stack
hang
sit_here
use_as_impact_tool
use_as_cutting_tool
```

An affordance/attemptability result does not guarantee goal success.

Decided, not implemented (#131, 2026-12-24):

- few broad capabilities, refined by properties (for example a liquid container is a container whose capacity is a property), rather than one capability per object kind. The capability list above is illustrative and will be reviewed in the #131 catalogue;
- a tag with no consumer yet is marked **reserved**;
- interactions declare requirements and bounded effects (see `DOMAIN_MODEL.md` §10); the capability/interaction graph is **derived** from content, never authored. It should report unused tags, unsatisfiable requirements and isolated objects.

---

# 5. Assembly semantics

Runtime assembly remains semantic and bounded.

```text
AssemblyDefinition
  id: AssemblyDefinitionId
  slots: AssemblySlotDefinition[]

AssemblySlotDefinition
  id: AssemblySlotId
  semantic_role: AssemblyRoleId
  accepted_component_predicate: RequirementPredicate
  min_count
  max_count
  optional
```

`optional` is authoring clarity; cardinality remains the substantive constraint.

## Runtime binding projection

Physical truth remains ordinary World relation state; no `AssemblyStore` is required.

Canonical current representation:

```text
attached_to(component, host, qualifier = AssemblySlotId)
```

`WorldRelation.qualifier` is a bounded semantic value and participates in exact relation identity. Therefore distinct slot-qualified edges can coexist at the relation-store level; `AssemblyValidity`/future `RelationDefinition` constraints decide whether a particular configuration is admitted.

`AssemblyBindingProjection` derives:

```text
AssemblyBinding
  host
  slot_id
  component
```

from the authoritative relation set.

## AssemblyValidity

```text
VALID
INCOMPLETE
INCOMPATIBLE_COMPONENT
BROKEN_BINDING
INVALID_CONFIGURATION
```

It answers whether required roles are occupied by compatible live components under the admitted slot/cardinality configuration.

It does **not** answer tool/structure quality.

A weak but compatible configuration may remain `VALID` while effective stability, impact capacity, coverage or buoyancy degrade.

Do not introduce universal `assembly_quality`, `tool_quality` or `structure_quality` when effective properties already express consequences.

## Improvised hammer example

```text
slot.handle → structural_member
slot.head → impact_surface + sufficient hardness for compatibility
slot.binding → binding_component
```

A tiny hard pebble may be a compatible head while producing low impact capacity. Compatibility must not silently become a performance threshold.

## Degradation / failure

```text
binding_integrity HIGH → LOW
AssemblyValidity remains VALID
impact_capacity/stability decrease
```

Later grounded failure may remove the exact slot-qualified relation:

```text
RemoveRelation(attached_to, binding, host, AssemblySlotId(binding))
→ required slot absent
→ AssemblyValidity = INCOMPLETE
→ dependent effective properties disappear/recompute
```

Repair replaces/mutates ordinary components/relations; unrepaired component damage remains part of effective semantics.

## Structural cycles

Structural dependency used for recursive composition/aggregation must be acyclic. A component/host graph cannot recursively depend on itself.

Where mutually exclusive role occupancy is required, express it through explicit relation/assembly constraints rather than assuming relation-key uniqueness enforces it.

## Break-apart and recombination (#131; decided, NOT IMPLEMENTED)

Parts keep their identity, material, behaviour and wear.

- A slot is **essential** when it is not `optional`. Destroying a part that leaves an essential slot below `min_count` breaks the assembly.
- Losing an optional part keeps the assembly whole and removes that part's effect (its derived properties recompute without it).
- **Break-apart:** remove every binding of the host and retire the host identity. Surviving parts are the same entities, so wear is kept by construction; the destroyed part does not return.
- **Assembling** is the reverse direction: validate the slots, then bind the parts to a host.
- A binding that only **detaches** (the part still exists) is not destruction: the assembly stays `INCOMPLETE`, awaiting repair (operator decision, 2026-12-24).
- What the host is when it is created and retired (a new entity, or one of the parts) is an open engineering choice; it needs runtime entity creation in the first case.

## Presentation sockets

Asset identifiers such as `SOCKET_TOOL_HEAD` are adapters. They may map to `AssemblySlotId` but are never domain identity.

---

# 6. Composition-dependent invalidation

A component mutation can invalidate a cached host profile even when the host itself did not mutate.

Canonical maintenance path:

```text
component World mutation
→ SemanticChangeSet
→ CompositionDependencyProjection
→ dependent host(s)
→ invalidate EffectivePhysicalProfile caches
```

Relation changes invalidate direct endpoints and relevant transitive composite dependents.

`CompositionDependencyProjection` is reconstructible from World truth and never an authority owner.

This maintenance contract must remain separate from gameplay `WorldEvent`/learning flows.

---

# 7. Gradual exploration and typed evidence

Do not persist a universal:

```text
exploration_level(object)
```

Exploration emerges from independent supported beliefs/evidence.

## PerceptionResult

Conceptually:

```text
PerceptionResult
  perceived subjects
  observed events
  perceptual evidence
  accessible environmental context
```

## PerceptualEvidence

The structural foundation uses a compact typed contract:

```text
PerceptualEvidence
  claim: EpistemicClaim
  confidence: UnitInterval
  source_execution_id
  modality
```

Current claim kinds:

```text
PROPERTY(subject, PropertyId, PropertyValue)
RELATION(subject, RelationTypeId, object)
EVENT(subject, EventDefinitionId, perceived_role)
```

This replaces durable identity based on arbitrary proposition predicate/argument bags.

Richer future evidence metadata such as observation coverage, ranges or causal refs may be added as bounded provenance without changing the claim identity model.

## Evidence accessibility

`EventDefinition` declares which event roles/modalities are potentially perceptible. Runtime spatial access decides whether Wilson actually has access.

Current coarse adapter uses semantic place/co-location. Future visual/hearing/occlusion adapters can refine access behind the same boundary without exposing hidden World truth to cognition.

Static property/relation exploration need not fabricate a WorldEvent; future `EvidenceRuleDefinition`s may derive typed property/relation claims from inspect/touch/smell/etc.

---

# 8. Negative evidence and observation coverage

Not observed is not automatically absent.

Strong negative evidence requires sufficient bounded `ObservationCoverage` for the relevant query/scope.

Examples:

```text
quick glance into cluttered storage
→ weak/insufficient negative evidence

careful exhaustive inspection for a rope-sized item
→ strong evidence of absence for that bounded query
```

Coverage is derived and normally not persisted independently.

---

# 9. Environmental response rules

Environmental behavior should be reusable property/capability/configuration logic.

Conceptually:

```text
EnvironmentalResponseRule
  trigger/context
  target predicate
  exposure/protection condition
  bounded effect/process policy
```

Example:

```text
rain active
+ absorbency > LOW
+ resolved rain exposure >= LOW
→ moisture increases
```

Avoid object-type weather switch trees when ordinary semantics suffice.

---

# 10. Protection/exposure relation

`covering` capability alone does not mean a target is protected.

```text
covering/configuration
→ ProtectionProjection
→ ResolveExposure(target, exposure_kind)
→ EnvironmentalResponse
```

The cloth/shelter/weather fixture owns regression evidence; `DOMAIN_ENVIRONMENTAL_PROTECTION.md` owns detailed semantics.

---

# 11. Authoring/content loading boundary

The domain remains serialization-neutral, but the current implementation proves that these semantics can be loaded from bounded versioned content and sealed into typed definitions.

Authored content must not contain arbitrary executable callbacks, untyped relation-qualifier dictionaries or unbounded selectors.

Exact current content-pack schema/version belongs to `DISCOVERY_STATUS.md` + implementation/tests, not to this language-neutral semantic document.

---

# 12. Anti-patterns

Do not introduce:

```text
object-pair crafting recipes as the generic interaction model
AssemblyStore as duplicate physical truth
universal quality scalars
runtime type explosion for every material/configuration combination
arbitrary Dictionary qualifiers
arbitrary authored callbacks
persisted exploration percentages
profile derivation reading Wilson belief
manual host-cache invalidation scattered across gameplay code
presentation socket names as AssemblySlot identity
```

---

# 13. Regression expectations

The procedural-composition contract remains acceptable when the same primitives can express:

```text
improvised hammer with substitution/degradation/repair
loaded containers
rafts with component/cargo effects
cloth shelter protection under weather
repurposed salvage
experimentation with incomplete Wilson knowledge
```

without target-specific recipes, hidden knowledge leaks or duplicate physical authority.

---

# 14. Interaction contract: example, status and sequence (#131)

Shape: `DOMAIN_MODEL.md` §10 and §12. Order and checks: `DOMAIN_OPERATIONS.md` §15. Capabilities: `DOMAIN_CATALOGS.md` §17. **Nothing in the proposed contract is implemented unless the table below says so.**

## 14.1 End-to-end example (NOT IMPLEMENTED as a whole)

Objects: a rock pool (`container`, `drinkable`, unsealed), a fallen log (`absorbent`, `growth_substrate`), a closed coconut (`impact_surface`, `receives_impact`, `container`, sealed, medium hardness, holds water), a stone (`impact_surface`, hard).

| Step | Interaction | Requirements | Effect | Today |
|---|---|---|---|---|
| 1. Rain starts | weather progression | — | condition `rain = 1` | exists |
| 2. Pool fills | WORLD, GRADUAL | `container`, `drinkable`, not sealed, exposed | stock rises up to `liquid_capacity` | missing: renewal is time-only |
| 3. Log gets wet | WORLD, GRADUAL | `absorbent`, exposed | `moisture` rises | exists (environmental response) |
| 4. Fungus appears | WORLD, INSTANT + seeded chance | `growth_substrate`, moisture high for a while | create fungus, its own entity, attached to the log (bridge until creation exists: a flag on the log) | missing: creation, chance, duration |
| 5. Coconut struck | ACTOR (`strike`) | tool `impact_surface`, hard enough; target `receives_impact` | commit requests a transformation; may fail or go wrong once seeded (first version always succeeds) | action part exists |
| 6. Coconut opens | transformation | closed coconut definition | same id → opened coconut: `container`, `drinkable`, unsealed; stock COPY | missing |
| 7. Rain again | rule of step 2 | unchanged | the opened coconut fills too | follows from 2 and 6 |

Step 7 is the EPIC exit gate: a second object uses the rule with no new behaviour code. Wilson does not know any of this until he perceives it.

## 14.2 What exists (as of `4996373`; paths under `src/`)

| Piece | State | Where / what is missing |
|---|---|---|
| Entity definition: categories, base properties, capabilities | partial | `domain/content/entity_definition.gd:11`; no material; living scene registers none |
| Capability predicate and query | exists | `domain/actions/requirement_predicate.gd:59`; `domain/world/default_world_query.gd:77` (authored only) |
| Property and quantity predicates | exists | `domain/actions/requirement_predicate_evaluator.gd:77`, `:121`; no environment-condition predicate |
| Instance override over definition value | exists | `domain/world/default_world_query.gd:29` |
| Actor interaction (roles, requirements, duration, commit, effects, event) | exists | `domain/actions/action_definition.gd:18`, `action_resolution_definition.gd:11` |
| Effects | partial | `domain/actions/action_effect.gd:10`: set property, relations, quantity, receipt; no create, destroy, transform |
| Validated ordered effect batch | exists | `domain/world/default_world_command_port.gd:29` |
| Gradual weather response | exists | `domain/world/environmental_response_advance_service.gd:59`; properties only, not quantity |
| Renewal of quantity | partial | `domain/world/quantity_replenishment_advance_service.gd:30`; one definition, time only (#128) |
| Threshold consequence | partial | `domain/world/relation_failure_advance_service.gd:33` (detach); `gradual_semantic_boundary_rule.gd` (event only) |
| World advance order | partial | `application/simulation/environment_world_advance_service.gd:60` |
| Transformation | missing | `entity_instance.gd:11` has an unused `TRANSFORMED` lifecycle; no command |
| Runtime create / destroy | missing | entities are added only at bootstrap; no lifecycle command |
| Materials | missing | — |
| Assembly slots, validity, bindings | exists | `domain/physical/assembly_slot_definition.gd`, `assembly_validity_service.gd`, `assembly_binding_projection.gd:19` |
| Candidate sources | partial | generic: `domain/cognition/believed_opportunity_candidate_source.gd:25`, `need_driven_investigation_candidate_source.gd:33` (property-based). Object-specific: `authored_chest_opportunity_source.gd:41`, `authored_tool_opportunity_source.gd:39`, which also read World relations and properties |
| Interaction candidate source (capabilities + beliefs, experimentation) | missing | no learned interactions and no perceivable-tag declaration in `src/` |
| Assembly break-apart and crafting | missing | optional flag exists (`assembly_slot_definition.gd:11`) |
| Content pack loading | partial | `infrastructure/content_loading/content_pack_loader.gd:37`; used by tests only; no quantity effect or predicate, no renewal, no materials, no transformations |
| Run seed for World chance | missing | `domain/world/weather_progression_service.gd:7-9` |
| Content id migration | missing | — |
| Derived capability/interaction graph | missing | property derivation cycle check only (`property_dependency_graph.gd:69`) |

## 14.3 Implementation sequence, smallest first (NOT IMPLEMENTED)

The operator wants the test scene rebuilt around these systems with all requirements implemented together (2026-12-24). The list is therefore a build order with focused headless tests per step, not a series of changes to the current scene. The new scene is assembled once the pieces it needs exist.

1. Entity definitions and capabilities as the only way the new scene declares objects, including perceivable tags.
2. Generalise renewal (#128): several definitions and groups, a weather condition. Proof: rain fills the pool.
3. Generic interaction candidate source and learned interactions (`DOMAIN_OPERATIONS.md` §13); it replaces the authored chest and tool sources.
4. Transformation: definition, transfer policies, one World command, restore test. Proof: coconut opens and the step-2 rule fills it.
5. Runtime create and destroy with deterministic ids; by-products.
6. Persisted run seed: seeded growth (fungus as its own object) and action failure or mishap.
7. Materials layer.
8. Assembly break-apart, then assembling.
9. Derived graph report over loaded content.
10. New test scene composed from content only; the architecture guard baseline shrinks as authored code is removed.

Wilson's memory of where things are (#133) reads perception only and is a separate contract; destruction and by-products will give it "not there any more" cases.

# 15. Product questions (#131)

Decided by the operator (2026-12-24):

- actions may fail or go wrong, with odds derived from properties; the first version may always succeed until a persisted seed exists;
- what grows, such as fungus, is its own object; a state flag on the host is only a bridge until runtime creation exists;
- an essential part that comes loose but survives leaves the assembly incomplete, awaiting repair; destruction of an essential part breaks it apart.

Open:

1. **Opening by force: is anything lost?** (a) nothing: the opened coconut keeps all its water; (b) some spills: Wilson smashes it and gets half; (c) depends on the tool: a sharp shell opens it cleanly, a big rock wastes water.
2. **By-products of the first coconut:** (a) none; (b) husk or shell pieces appear, later usable as fibre or a cup.
3. **Food and water in one object** (one entity tracks one stock today): (a) the coconut is only water; (b) after the water, a further transformation into halves with pulp; (c) two stocks on one object (needs a new mechanism).
4. **Who else can trigger it?** (a) only Wilson; (b) also the World: a coconut falling on rock splits, and Wilson finds it open.
5. **Attachment after a change:** Wilson is fond of a coconut and it is opened: (a) the fondness carries over (same entity); (b) it fades, or turns into upset if someone else opened it.
6. **Does water get a need now?** (a) add thirst with this slice so Wilson drinks from the pool; (b) water stays unused and `drinkable` reserved until later.
7. **Empty source in dry weather:** (a) the pool only fills with rain and can stay dry for long; (b) it also seeps slowly, and rain speeds it up.
