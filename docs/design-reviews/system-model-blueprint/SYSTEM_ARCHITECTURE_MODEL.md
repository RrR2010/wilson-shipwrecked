# System Architecture Model

**Status: OPEN — proposal, not a canonical contract.**

## 1. Architectural thesis

Wilson Shipwrecked should be treated as a declarative systemic simulation: authored definitions describe the world and its reusable phenomena; bounded interpreters evaluate those definitions; explicit state owners commit consequences; observers derive their own partial representations.

The architecture is not Wilson-centric. It models a world containing entities, environmental contexts and ongoing processes. Wilson, Gerald and other animals are actors within that world. Their agency and cognition extend the common participant model rather than replacing it.

The architecture should optimize for **combinatorial reuse**: one generic mechanism can operate on many definitions, and one definition can participate in many mechanisms.

## 2. Four distinct architectural concerns

### 2.1 Semantic language

The vocabulary that content and runtime contracts can express:

- identity and classification;
- properties and physical traits;
- capabilities and constraints;
- state axes and conditions;
- parts and composition;
- relations and spatial facts;
- stimuli and perceptible qualities;
- actions, triggers and interaction rules;
- effects, outcomes and event definitions;
- actor agency and cognition metadata.

This language is deliberately smaller than the complete set of authored content.

### 2.2 Authored definitions

Immutable, validated definitions that use the semantic language:

- entity/object definitions;
- materials, forms and composition;
- actor profiles and species;
- environmental and process definitions;
- action and interaction definitions;
- state, capability and property definitions;
- effect and event definitions;
- scenario and world-generation content.

Definitions are not runtime instances. An object definition describes what an instance is and what rules may apply; it does not contain the instance's changing truth.

### 2.3 Interpreters and domain services

Code that interprets definitions and current state:

- property and capability derivation;
- physical and spatial evaluation;
- stimulus propagation and exposure;
- interaction matching and resolution;
- effect validation and application through owners;
- event publication;
- perception and evidence filtering;
- cognition, decision and learning;
- presentation projection.

These mechanisms are intentionally specialized. A coordinator may order them, but must not become a god object that owns their semantics or state.

### 2.4 Runtime state and projections

Authoritative state belongs to explicit owners. Derived views, caches, candidate sets and presentation data do not become new truth stores merely because they are useful.

The current ownership model remains the starting constraint:

- World owns physical truth, entity lifecycle, environment, relations and physical processes.
- Wilson Cognition owns Wilson-relative durable psychological state.
- ActionExecution owns action lifecycle and commit causality.
- Projects, Director and player/profile state retain their existing bounded owners.
- Presentation and persistence remain adapters, not competing domain owners.

This proposal does not silently expand World ownership to every possible animal mind. If other animals later receive durable cognition, that ownership must be designed explicitly rather than storing their beliefs in Wilson's store.

## 3. Conceptual domain map

```text
                         AUTHORED CONTENT
      definitions / vocabularies / rules / scenarios / packs
                              |
                              v
                      VALIDATION & REGISTRY
                              |
             +----------------+----------------+
             |                |                |
             v                v                v
       WORLD MODEL       ACTION / RULES     ACTOR PROFILES
             |                |                |
             +----------------+----------------+
                              |
                              v
                     SIMULATION COORDINATION
                              |
             +----------------+----------------+
             |                |                |
             v                v                v
       WORLD PROCESSES   INTERACTION       TIME / LIFECYCLE
             |           RESOLUTION
             |                |
             +--------+-------+
                      |
                      v
               TYPED CONSEQUENCES
                      |
                      v
              AUTHORITATIVE OWNERS
                      |
              COMMITTED WORLD EVENTS
                      |
          +-----------+------------+
          |                        |
          v                        v
     PERCEPTION              OTHER OBSERVERS
          |
          v
       COGNITION
          |
          v
   DECISION / LEARNING

All domains may publish read-only projections to PRESENTATION.
PERSISTENCE serializes/restores each owner's state through its contract.
```

This is a responsibility map, not a required call graph or a mandate for a single central engine.

## 4. Participants are not synonymous with agents

The model must distinguish:

- **Entity:** a persistent or transient thing represented in the world.
- **Actor:** an entity with agency, such as an animal or Wilson.
- **Agent capability:** the ability to perceive, decide, plan or learn.
- **Environmental context:** a spatially or temporally scoped condition such as weather, temperature, terrain or water level.
- **Process:** an ongoing phenomenon such as rainfall, combustion, growth, decay or flow.
- **Event:** a fact that something occurred.

An actor is still an entity for physical interactions. An animal can be struck, wet, obstructed, carried, fed or sheltered through the same physical semantics as other entities. Its agency adds behavior; it does not require bespoke physics.

An environmental context is not necessarily a giant entity called `World`. Weather, terrain, region fields and other environmental phenomena should be modeled at the smallest meaningful scope. They may act as sources, media, constraints or targets through typed participant references.

## 5. Dependency direction

Preferred dependency direction:

```text
semantic IDs and value types
        ^
        |
definitions and schemas
        ^
        |
pure derivation / matching / resolution
        ^
        |
application orchestration
        ^
        |
infrastructure adapters and presentation
```

Authoritative state owners expose narrow queries and commands. Interpreters may derive proposals/results but cannot reach into another owner's private store.

The runtime must not depend on concrete object IDs, display names, model paths or authored file names to implement general behavior.

## 6. Declarative extensibility boundary

A new content definition should not require code if it can be expressed using already admitted:

- value types and property schemas;
- capabilities and constraints;
- state axes and relations;
- participant roles and selectors;
- predicates and bounded expressions;
- resolution policies;
- typed effects and event definitions.

A genuinely new semantic primitive may require code. This is acceptable: the objective is to keep code proportional to new mechanisms, not to pretend every possible behavior can be represented by data.

## 7. Determinism and reproducibility

Every authoritative random decision must use the project's seeded/keyed random contract. Rule matching and ordering must be stable. If multiple rules can apply, the conflict/stacking policy must be explicit and testable.

A simulation replay should be explainable from its inputs, initial state, content-pack versions and deterministic random decisions. Presentation-only variation must not leak into physical truth.

## 8. Architectural anti-patterns

Avoid:

- a universal interaction engine that also owns cognition, memory, presentation and persistence;
- Wilson-specific assumptions inside physical rules;
- object-type switch statements for content-specific behavior;
- generic untyped dictionaries as durable domain identity;
- effects that directly write multiple state owners;
- a global `World` participant that hides the actual environmental source or scope;
- a content pack that silently changes core semantics;
- a new subsystem for every new object or scenario;
- adopting ECS or a scripting VM as a goal without a concrete requirement.

## 9. Representative architecture tests

The architecture should eventually be demonstrated with:

1. Rain wets a coconut without Wilson present.
2. Wind bends a palm and may cause a falling branch.
3. A falling coconut hits the ground and may roll.
4. An animal consumes food and changes its own physical state.
5. Two animals compete for the same resource.
6. A fire affects nearby wood and is affected by rain.
7. Wilson observes one of these events and forms an incomplete belief.
8. A new mod object participates in an existing interaction without new code.

These are design coverage cases, not a request to implement them immediately.
