# Semantic Vocabulary Model

**Status: OPEN — proposal, not a canonical catalog.**

## 1. Purpose

Define the conceptual catalog needed to describe objects, actors, environmental phenomena and their interactions without creating object-specific code.

This is a catalog of **semantic families**, not a mandate to admit every example immediately. Existing definitions in `DOMAIN_VOCABULARY.md`, `DOMAIN_CATALOGS.md` and `DOMAIN_PROCEDURAL_COMPOSITION.md` remain authoritative until reviewed and consolidated.

## 2. The key distinctions

| Concept | Meaning | Example |
|---|---|---|
| Definition | Immutable description of a kind | coconut definition |
| Instance | One occurrence in the world | coconut #42 |
| Property | A typed value describing an instance or definition | moisture = 0.6 |
| Trait | A relatively intrinsic physical characteristic | material hardness |
| Capability | A supported operation or role | absorbent |
| Constraint | A limit on an operation | maximum load |
| State | A changing value over time | integrity |
| Condition | A predicate over state/context | integrity below 0.3 |
| Relation | A typed connection between participants | inside, attached_to |
| Part | A structural component of a composite | shell part |
| Stimulus | A phenomenon that can affect or be sensed by something | impact, heat, odor |
| Quality | A semantic/perceptual characterization | rotten smell |
| Action | An initiated attempt with intent or agency | eat, strike, carry |
| Interaction rule | A reusable conditional mechanism | impact damages brittle material |
| Effect | A typed proposed consequence | reduce integrity |
| Outcome | The resolved result of an attempt or process | partial damage |
| Event | A fact that a change or occurrence committed | object_cracked |
| Evidence | An observer-accessible representation of an occurrence | heard a crack |
| Belief | An observer-relative claim | this object may be broken |

These concepts must not collapse into one generic property bag or one universal "behavior" record.

## 3. Identity and classification

Definitions should have stable namespaced IDs independent of display names and file paths.

Useful identity metadata includes:

- stable definition ID;
- semantic category or taxonomy;
- optional parent classification where inheritance is explicitly semantic;
- tags for bounded selection/grouping;
- localized display names and descriptions;
- provenance and owning content pack.

Categories express taxonomy. Tags support selection or presentation. Neither should silently grant physical capabilities.

## 4. Properties and traits

A property definition should specify:

- stable ID and namespace;
- value type (boolean, bounded scalar, integer, enum, string only where appropriate, typed reference, quantity, vector or structured value);
- unit and dimensional meaning where applicable;
- allowed range or enum members;
- mutability and owner;
- default/initialization policy;
- whether it is authored, instance-owned or derived;
- derivation dependencies, if derived;
- visibility/perceptibility policy where relevant;
- persistence policy.

Traits are properties with a particular semantic role: relatively intrinsic characteristics used by physical derivation or matching. The term "trait" should not become a second untyped property system.

### Intrinsic versus derived

Examples:

- Material density is intrinsic to the material definition.
- Part volume is geometric/compositional.
- Total mass may be derived from material density and volume.
- Effective impact resistance may be derived from material, thickness, shape and structure.
- Fragility may be a derived assessment, not a manually duplicated value.

Store authoritative inputs; derive values when the derivation is stable, deterministic and affordable. Cache only with explicit invalidation/rebuild rules.

### Instance-owned mutable properties

Only explicitly admitted properties may be changed at runtime. Mutation must pass through the owning aggregate and respect schema, bounds and units. A property definition does not grant every system permission to write it.

## 5. Capabilities and constraints

A capability says what operation or role an entity can support. It is not an action, and it is not necessarily a boolean.

Examples:

- graspable;
- container;
- edible;
- drinkable;
- absorbent;
- receives_impact;
- impact_surface;
- cutting_edge;
- supports_load;
- blocks_light;
- shelters_from_rain;
- combustible;
- grows_on;
- produces_resource.

A capability may include:

- quality or magnitude;
- limits;
- required conditions;
- applicable roles;
- supported interaction channels;
- derivation source (material, form, composition or authored override);
- temporary suppression by a state band.

Constraints describe limits such as capacity, load, temperature range, reach, speed, force threshold or maximum quantity.

Do not create separate capabilities for values that belong as properties. For example, a container with a capacity is still a container; capacity refines it.

Capabilities without consumers may be valid content metadata, but diagnostics should identify them as currently inert.

## 6. State axes and conditions

A state axis is a typed changing dimension with an initial value, bounds, units and optional semantic bands.

Illustrative families:

| Axis | Example bands |
|---|---|
| Integrity | sound, damaged, critical, destroyed |
| Moisture | dry, damp, wet, saturated |
| Temperature | cold, warm, hot, burning |
| Decomposition | fresh, stale, rotten |
| Combustion | unlit, smoldering, burning, extinguished |
| Growth | dormant, growing, mature, depleted |
| Mobility | free, constrained, immobilized |
| Openness | open, closed, sealed |
| Preparation | raw, cooked, burned |

Not every entity has every axis. Applicability comes from definitions/composition and explicit rules.

A condition is a bounded predicate over properties, states, relations, participant context or time. Conditions should be typed and validated; arbitrary executable expressions are out of scope.

A numeric state change is not automatically a semantic event. Threshold/band transitions may drive perception, rules and invalidation when the domain requires it.

## 7. Composition and structure

Objects may be described by parts, roles, forms, materials, sizes, quantities and relations. Composition can derive physical properties and capabilities.

The model must distinguish:

- an object with embedded parts;
- separately addressable entities;
- assembly/attachment relations;
- contents held by a container;
- quantities or stocks;
- transformations that split, remove, combine or replace structure.

Composition and containment are not interchangeable. A coconut's shell is a structural part; water in a bottle is contents.

Splitting and transformation need explicit policies for conservation, state propagation, identity, contents and relation changes. Approximation is acceptable only when documented as a simulation rule.

## 8. Relations and spatial semantics

Relations are typed, directional where applicable, and have explicit cardinality/qualification semantics.

Candidate relation families:

- containment: inside, contains;
- support: on, supports;
- attachment: attached_to, fastened_to;
- composition: part_of, has_part;
- possession/holding: held_by, carries;
- proximity: near;
- topology: connects, blocks_route;
- actor relationship: follows, approaches, avoids.

Do not represent a continuously changing geometric fact as a durable semantic relation unless the relation itself is authoritative. Prefer spatial queries/projections for derived proximity or obstruction.

Psychological relations such as favorite, feared or trusted belong to the relevant cognition owner, not World truth.

## 9. Environment and process vocabulary

Environmental conditions should be scoped to regions/volumes/time intervals and exposed through typed queries or participant references.

Examples include:

- weather fields: rain, wind, sunlight;
- ambient fields: temperature, humidity;
- terrain and surface conditions;
- water level, current and flooding;
- local hazards and resource availability.

Processes are ongoing stateful phenomena with defined inputs, scope, cadence/continuous semantics, termination and emitted changes. Examples include combustion, growth, decay, evaporation, flow and weather exposure.

A process is not simply an event repeated every frame. It has lifecycle and rate semantics, and its owner must be explicit.

## 10. Stimuli and perceptual qualities

Stimuli describe phenomena that may reach participants through channels such as contact, area exposure or propagation.

A stimulus definition may describe:

- channel and units;
- source and target eligibility;
- propagation/range/attenuation;
- occlusion/protection;
- duration or instantaneous occurrence;
- whether it can trigger physical rules;
- which observer channels can detect it.

Qualities describe how a stimulus or entity may be characterized through a sense: odor, sound, visual appearance, texture, taste or other supported channel.

Perceptibility is not knowledge. A property may be true but hidden, inaccessible or not recognized.

## 11. Actions, mechanisms and rules

An action represents an attempt initiated by an actor or external controller. It has roles, parameters, preconditions, effort/time semantics and a resolution contract.

A mechanism represents a reusable phenomenon such as impact, friction, heating, cutting, transfer, absorption or flow.

An interaction rule binds participants and conditions to a mechanism/resolution and typed consequences. Rules may also be triggered by environmental processes without an actor action.

Do not create a bespoke action for every target: `break_coconut` should normally be expressible as an actor's generic strike action plus an impact mechanism and target material/structure.

## 12. Events and epistemic types

Events are committed occurrence facts, not commands and not speculative rule matches. Evidence is what an observer can access from events and current context. Beliefs are observer-relative claims derived from evidence.

The current typed claim families (property, relation and event claims) are a useful starting point. New epistemic claim kinds should be explicit and typed when representative cognition requires them.

## 13. Catalog admission checklist

Before adding a vocabulary item:

1. Is this a genuinely new semantic distinction?
2. Could an existing property, capability, constraint, state, relation or tag express it?
3. Is it authoritative, derived, perceptual or believed?
4. Which interpreter consumes it?
5. What representative behavior becomes impossible without it?
6. Can it be bounded, typed, validated and tested?
7. Is it a reusable mechanism or merely a content-specific name?

A catalog entry with no consumer should be marked reserved/inert, not treated as implemented behavior.
