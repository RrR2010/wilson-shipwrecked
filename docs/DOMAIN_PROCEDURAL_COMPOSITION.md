# Procedural Composition and Exploration Domain

## Status and purpose

This document is the canonical language-neutral companion for runtime physical composition, gradual exploration, generic environmental response and semantic assembly.

It complements:

- `DOMAIN_MODEL.md` — owners/concepts;
- `DOMAIN_VOCABULARY.md` — normalized terminology;
- `DOMAIN_CATALOGS.md` — admitted semantic families;
- `DOMAIN_OPERATIONS.md` — single canonical operation surface;
- `DOMAIN_MICRO_LOOP.md` — semantic execution cadence and experimentation behavior.

The interaction contract (#131), its example, status and open questions are in §10/§12 of `DOMAIN_MODEL.md` and §14-15 here.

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

Decided (#131, 2026-12-24); implemented headless (#152): materials are a **behaviour layer**. A material defines tags and numeric characteristics. An object defines its own and may add to/subtract from the material's values or replace them.

- Each object or part has exactly one material.
- An inseparable mixture is its own new material (fibre woven with clay is not fibre).
- An object made of different materials is an **assembly**: its parts keep their identity, material, condition and behaviour. If a part is destroyed, the assembly falls back into its surviving source objects, so crafting works in both directions (see §5).

Contract (#131; implemented headless in #152):

```text
MaterialDefinition      id, capabilities, categories, numeric properties
EntityDefinition        one material id, plus per tag and per property:
                        inherit (default) | add / subtract | replace

effective authored value = material → object compose or replace
effective instance value = instance override, if any, else authored value
```

Adding and subtracting a property is numeric only, clamped to the property bounds; booleans and symbols can only be replaced. For tags, the object may add tags or remove inherited ones, or replace the whole set. Resolution happens at content load for authored values, so predicates and derivations need no new read path.

**From traits (2026-12-25; headless).** A material may also have traits (density, hardness, toughness, flexibility, absorbency, watertightness, how it breaks, shine), and an object may be described by parts, each a form in a material at a size. Its capabilities are then derived from them instead of listed (`DOMAIN_CATALOGS.md` §18). Objects not described by parts work as before. The parts of such an object are embedded in it; an assembly (§5) is still for parts that are things of their own. Some traits belong to the part as made, not to form or material alone, and rules ask for them under `derived`: weight, volume, `bend`, `rigid`, `joins` and `sharp` (an edge or point is only as sharp as what it is made of is hard).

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

Decided (#131, 2026-12-24). Headless status: the derived report (#155) and reserved-tag handling exist; the broad-capability list is still illustrative and under review:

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

## Break-apart and recombination (#131; implemented headless, #153)

Parts keep their identity, material, behaviour and wear.

- A slot is **essential** when it is not `optional`. Destroying a part that leaves an essential slot below `min_count` breaks the assembly.
- Losing an optional part keeps the assembly whole and removes that part's effect (its derived properties recompute without it).
- **Break-apart:** remove every binding of the host and retire the host identity. Surviving parts are the same entities, so wear is kept by construction; the destroyed part does not return.
- **Assembling** is the reverse direction: validate the slots, then bind the parts to a host.
- A binding that only **detaches** (the part still exists) is not destruction: the assembly stays `INCOMPLETE`, awaiting repair (operator decision, 2026-12-24).
- A part that transforms into something its slot does not take has **broken**: it loses the binding and counts as lost, like a destroyed one.
- The host is a **new entity** of an authored type, created on assembling and destroyed on break-apart. Assembling again makes a new identity; history keyed by the old host's id stays with it.
- Destroying the host takes it apart: its parts survive.

### Hosted assemblies (content)

```text
assembly: id, host?: entity type, slots[], keeps_host?, install?, functions?
install:  found, add: action ids; fitted, failed: event ids; duration?, commit_fraction?
          (a slot may name its own found and add: install {found, add})
slot:     id, role, accepted_component, optional?, min_count?, max_count?,
          provides?: {capabilities[], properties[]}, socket?: "SOCKET_*"
effects:  {kind: assemble, assembly, parts: {slot: action role | [roles]}}
          set_property | change_property | transform | destroy  with  "part": slot
derivation input: "optional": true   (left out when its part is absent)
```

Only an assembly with a `host` has the rules above, except as "Sites that keep their host" says. A host type declares no material and no capabilities, needs one essential slot, and takes no part in transformations.

- **Lending.** While every essential slot is filled, the host has each capability a slot `provides` and its part has, and shows each provided property it has no value of its own for. These are reads of the part, never copies. Perception follows the same rule with the part's own `perceivable` tags; bound parts are not seen on their own.
- **Wear.** A write on the host to a lent property lands on the part that lends it. Process, weather response and renewal state is never copied onto the host.
- **Guards.** A bound part cannot be held, stored or attached twice; parts must be in one place (a held part is where its holder is, and a part that joins a whole lies where the whole is); a slot qualifier that only hosted assemblies declare binds only to such a host. `assemble` cannot be in a fallback outcome.
- **For presentation.** Assembling, and a commit that takes a whole apart, report `[{slot_id, role, socket, part, type_id, material_id}]`; `WorldQuery.assembly_parts(host)` gives the same while it exists. The socket is an adapter name, not identity.
- **Operator decisions (2026-12-24), not implemented where said.** The handle model is the assembly root and carries the sockets for the other parts. The first tool is the hatchet; an axe would be new content. Before the step 19 scene, attachment to a rebuilt tool must follow its handle (not implemented: a rebuilt tool is a new entity). Destroying the whole tool takes it apart and the parts survive.

### Sites that keep their host (#154, `docs/design-reviews/2026-12-24-project-system.md`; headless only)

An assembly with `keeps_host: true` is a place to build on, not a tool. It needs a host and single-part slots, and differs from the rules above only here:

- **Born with one part.** `assemble` fills exactly one slot, essential or not. Nothing exists in the World before it.
- **Stays.** Losing a part, essential or not, leaves the host, down to no parts at all. It lends only while every essential slot is filled. Destroying the host itself still frees its parts.
- **Slot beliefs.** Looking at a site yields one claim per slot, filled or empty, under the property `slot:<slot id>` (`BelievedWorld.slot_filled`). A committed install by Wilson tells him the site and the filled slot without a look. A part removed out of sight stays in his mind until he looks. Slot claims are not features of the thing: they make no cues or hunches.

**Install act.** With `install`, the loader generates two resolutions per slot, `install/<assembly>/<slot>/found` (roles `actor`, `component`) and `.../add` (roles `actor`, `component`, `target`); the two actions and the two events are authored. Each has two ordered outcomes: `fitted`, when the slot accepts the component and the World allows it, attaches the part (founding the site for `found`); otherwise `failed` changes nothing and raises its own event, so a wrong part is a perceived failure and the experience ledger learns it. An install action's requirements must not repeat the slot filter. What stands or falls is remembered per action, so slots of different roles must not share an install action (the loader rejects it); a slot names its own with `install`. `ExperienceCandidateSource` does not offer generated resolutions; A project offers them (`DOMAIN_OPERATIONS.md` §14). Where a relation failure on `attached_to` watches a property of the part, `fitted` also requires the part not to be past its threshold, so a part too worn to stay visibly does not stay up (implemented headless, #154).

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

Shape: `DOMAIN_MODEL.md` §10 and §12. Order and checks: `DOMAIN_OPERATIONS.md` §15. Capabilities: `DOMAIN_CATALOGS.md` §17. **Nothing in this contract is implemented unless the table below says so.**

## 14.1 End-to-end example (NOT IMPLEMENTED as a whole)

Objects: a rock pool (`container`, `drinkable`, unsealed), a fallen log (`absorbent`, `growth_substrate`), a closed coconut (`impact_surface`, `receives_impact`, `container`, sealed, medium hardness, holds water), a stone (`impact_surface`, hard).

| Step | Interaction | Requirements | Effect | Today |
|---|---|---|---|---|
| 1. Rain starts | weather progression | — | condition `rain = 1` | exists |
| 2. Pool fills | WORLD, GRADUAL | `container`, `drinkable`, not sealed, exposed | stock rises up to `liquid_capacity` | renewal with a weather condition exists (#128); `sealed` and exposure conditions are not used by it |
| 3. Log gets wet | WORLD, GRADUAL | `absorbent`, exposed | `moisture` rises | exists (environmental response) |
| 4. Fungus appears | WORLD, INSTANT + seeded chance | `growth_substrate`, moisture high for a while | create fungus, its own entity, attached to the log (bridge until creation exists: a flag on the log) | missing: creation, chance, duration |
| 5. Coconut struck | ACTOR (`strike`) | attempt: tool `impact_surface`; target `receives_impact` | outcomes: hard enough tool requests a transformation, else nothing; odds from tool, force and target; any sufficient impact counts | action part exists; outcome lists do not |
| 6. Coconut opens | transformation | closed coconut definition | same id → coconut half: `container`, `drinkable`, `edible`, unsealed; stock COPY | exists (headless, #150); `sealed` is not used by renewal |
| 7. Rain again | rule of step 2 | unchanged | the opened coconut fills too | follows from 2 and 6 |

Step 7 is the EPIC exit gate: a second object uses the rule with no new behaviour code. Wilson does not know any of this until he perceives it.

## 14.2 What exists (as of `4996373`; paths under `src/`)

| Piece | State | Where / what is missing |
|---|---|---|
| Entity definition: categories, base properties, capabilities | partial | `domain/content/entity_definition.gd:11`; one material id (`material_id`, #152); living scene registers none |
| Capability predicate and query | exists | `domain/actions/requirement_predicate.gd:59`; `domain/world/default_world_query.gd:77` (authored only) |
| Property and quantity predicates | exists | `domain/actions/requirement_predicate_evaluator.gd:77`, `:121`; no environment-condition predicate |
| Instance override over definition value | exists | `domain/world/default_world_query.gd:29` |
| Actor interaction (roles, requirements, duration, commit, effects, event) | exists | `domain/actions/action_definition.gd:18`, `action_resolution_definition.gd:11` |
| Effects | partial | `domain/actions/action_effect.gd:10`: set property, change property, relations, detach, quantity, receipt, transform, destroy, release what is held; creation only through by-products and growth |
| Validated ordered effect batch | exists | `domain/world/default_world_command_port.gd:29` |
| Gradual weather response | exists | `domain/world/environmental_response_advance_service.gd:59`; properties only, not quantity |
| Renewal of quantity | exists (headless) | `domain/world/quantity_replenishment_advance_service.gd`; many definitions with own scarcity pools, weather/subject/partner conditions, keyed chance (#128) |
| Threshold consequence | partial | `domain/world/relation_failure_advance_service.gd:33` (detach); `gradual_semantic_boundary_rule.gd` (event only) |
| World advance order | partial | `application/simulation/environment_world_advance_service.gd:60` |
| Transformation | exists (headless, #150) | `domain/content/transformation_definition.gd`, `domain/world/transformation_service.gd`; asked for by action outcomes only (no WORLD threshold rule yet); by-products (#151) |
| Runtime create / destroy | exists (headless, #151) | by-products, `domain/world/growth_advance_service.gd`, `destroy` effect; no WORLD destruction rule |
| Materials | partial (headless, #152) | `domain/content/material_definition.gd`, `material_composition.gd`, `material_adjustment.gd`; no living-scene object uses one |
| Assembly slots, validity, bindings | exists | `domain/physical/assembly_slot_definition.gd`, `assembly_validity_service.gd`, `assembly_binding_projection.gd:19` |
| Decision routing and intention state | partial | `domain/cognition/decision_router.gd` takes the highest score by fixed scope precedence; `current_intention_store.gd` has current and one suspended slot; `drive_state.gd` has a fixed drive list |
| Candidate sources | partial | generic: `domain/cognition/believed_opportunity_candidate_source.gd:25`, `need_driven_investigation_candidate_source.gd:33` (property-based). Object-specific: `authored_chest_opportunity_source.gd:41`, `authored_tool_opportunity_source.gd:39`, which also read World relations and properties |
| Interaction candidate source (capabilities + beliefs, experimentation) | missing | no learned interactions; perceivable-tag declarations and their read-only claim source exist (`domain/content/perceivable_tag.gd`, `application/simulation/perceivable_tag_claim_source.gd`, #141) but no candidate source consumes them yet |
| Assembly break-apart and crafting | exists (headless, #153) | `domain/world/assembly_service.gd`, `domain/content/assembly_content_rules.gd`; no living-scene content uses it |
| Content pack loading | partial | `infrastructure/content_loading/content_pack_loader.gd:37`; used by tests only |
| Run seed for World chance | missing | `domain/world/weather_progression_service.gd:7-9` |
| Content id migration | missing | — |
| Derived capability/interaction graph | partial (headless report, #155) | `domain/content/capability_interaction_report.gd`; unused tags, unsatisfiable requirements, unprovided terms, isolated entities; transformations counted; gaining cycles not evaluated (content cannot yet say what nutrition, mass or a better value is) |

## 14.3 Implementation sequence

The single build order for these rules and the decision system is in `PROJECT_CONTROL.md`. Rules are proven headless per system; the test island (`SCENE_VALIDATION.md` §13) is assembled at the end.

# 15. Product questions (#131)

Decided by the operator (2026-12-24):

- actions may fail or go wrong, with odds derived from properties;
- what grows, such as fungus, is its own object, created by a growth rule;
- an essential part that comes loose but survives leaves the assembly incomplete, awaiting repair; destruction of an essential part breaks it apart;
- thirst gets a need now, so water is drunk; fire comes later;
- a resource source always recovers (#128), and weather weight is authored per object.

Outcomes come from systems and data, not from per-scene defaults:

- **What opening costs.** A strike has ordered outcomes whose odds derive from force, tool hardness and shape and target properties: it may open cleanly, open and lose some or all of the water, or do nothing. Each outcome states what is kept. Keyed draws (build step 1) and ordered outcomes (step 4) come before transformation (step 13), so no always-succeed coconut is planned; "always succeed" is allowed only for an action built before steps 1 and 4.
- **By-products** are whatever the transformation data declares (possibly none). They appear once runtime creation exists (step 14).
- **Who can trigger it.** There is no actor list. Any cause that delivers enough impact (Wilson's strike, a fall onto rock, another actor) satisfies the same rule, limited only by which causes are implemented.
- **Refill.** Any interaction that supplies water refills a source; rain is one. Slow seepage is an optional property a source declares in content.
- **Afterwards.** The entity keeps its identity, so fondness stays with it; being upset that someone else opened it can only come from appraisal of what Wilson saw.

Open:

1. **Food and water in one object**: closed (2026-12-24) as two halves, each with its own water (quantity) and finite pulp (a number property spent by each meal) (`DOMAIN_MODEL.md` §12, #151).
