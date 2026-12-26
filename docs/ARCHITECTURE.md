# Architecture — Authority, Modules and Orchestration

## Status and purpose

This document is the canonical architecture source for Wilson Shipwrecked.

It owns:

- state-owning responsibility boundaries;
- derived/stateless service boundaries;
- language-neutral module/package responsibilities;
- dependency direction and forbidden dependencies;
- application/orchestration responsibilities;
- Godot/persistence/LLM/authored-content boundaries;
- high-level active/offline lifecycle flow.

It does **not** mandate GDScript vs C#, ECS, one-class-per-module, Godot node layout, database technology, serialization syntax or dependency-injection framework.

Concrete implementation/schema/test checkpoints belong in `DISCOVERY_STATUS.md`.

Governing shape:

```text
few explicit state owners
+ typed semantic contracts
+ derived/composable services
+ deterministic orchestration
+ outer presentation/infrastructure adapters
```

The authoritative simulation remains runnable/testable without rendering.

---

# 1. Architectural invariants

## One normal owner per durable state family

A service may read state and produce a proposal/projection/result, but it does not gain mutation authority over the store it influences.

```text
World                owns physical truth
WilsonCognition      owns Wilson-relative durable cognition
Projects             own project lifecycle state
ActionExecution      owns active/committed action lifecycle
Director             owns directed-opportunity lifecycle
PlayerRunState       owns current-run player-side state
RunLifecycleState    owns current-run lifecycle metadata
PlayerProfile        owns admitted cross-run state
```

Rendering, graph indexes, effective profiles, assembly validity, salience, expectation, affordance derivation, hazard projection, causal attribution, learning proposals and LLM interpretation are not additional state owners.

## Authority != interpretation

```text
World truth
!= Wilson observation
!= Wilson belief
!= player-private intent/knowledge
!= Director intent
!= cross-run profile state
!= presentation
```

## Composition over type branching

Prefer reusable typed properties, capabilities, relations, predicates, effects, claims and bounded policies over object-type switch trees or behavior inheritance hierarchies.

## Deterministic authority

Gameplay randomness uses named seeded streams. Presentation randomness is separate. Optional LLM output cannot determine authoritative physical truth.

## Projection/index != owner

Typed graph/index/cache structures accelerate queries/invalidation but never replace their authoritative cause stores.

---

# 2. State-owning responsibility map

```text
Run
├── World
│   ├── entities / places / relations
│   ├── environment / active physical processes
│   ├── WilsonBody
│   └── shallow non-Wilson actor runtime state
├── WilsonCognition
├── Projects
├── Director
├── PlayerRunState
├── RunLifecycleState
└── ActionExecution

PlayerProfile
├── LegacyKnowledge
├── DiaryArchive
├── LifetimeStatistics
└── GlobalUnlocks
```

## World

Owns entity identity/lifecycle, authoritative placement, mutable physical properties, qualified world relations/assembly bindings, contents/possession, environment/weather, Wilson body, shallow actors and grounded physical processes/effects.

World never depends on Wilson beliefs/preferences/intentions or player-private intent.

## Wilson Cognition

Owns:

```text
TraitProfile
DriveState
BeliefStore
AssociationStore
HabitStore
EpisodeStore
IntentionalState (agenda)
PresenceRelationship
EmotionStore and ExperienceLedger (headless, #148 and #145; not in the running scene); project ideas (headless, #154; not in the running scene)
```

Derived attention, expectations, reactions, causal hypotheses and candidate scores do not become durable stores by default.

## Projects

Owns project lifecycle, bindings and bounded project metadata. Physical structures/components remain World truth.

## Action Execution

Owns active/committed/interrupted/completed execution lifecycle. It determines commit semantics and produces `ActionOutcome`; it does not mutate cognition/projects or choose the next intention.

## Director

Owns directed-opportunity eligibility/active/cooldown/rarity lifecycle. It may add opportunities/bounded bias, never commit Wilson's final intention.

## Player Run State / Intervention

Owns God Power, non-intervention progress, mode permissions and suggestion-window state. Physical intervention reaches World only through explicit validated operations; suggestions are signals, not commands.

## Run Lifecycle State

Owns current-run lifecycle metadata such as `ACTIVE / DEAD / ENDED`, semantic death/end reasons and resurrection/death counts. It does not duplicate WilsonBody vitality/alive truth. Resurrection first restores physical truth through an explicit World/body port and only then transitions lifecycle state.

## Player Profile

Owns admitted cross-run Legacy Knowledge, Diary/archive, lifetime stats and unlocks. It does not leak autobiographical memory into a new Wilson run.

---

# 3. Derived/composable service families

```text
Perception / PerceptionAccess / PerceptualEvidence
Expectation / prediction error
Salience
EffectivePhysicalProfile
AssemblyValidity
ProtectionProjection / ExposureResult
Affordance / ActionAttemptability
InteractionRegion projection
HazardProjection / PerceivedThreat
Tactical / intentional candidate derivation
Causal investigation / attribution
Reaction
Learning proposal derivation
Luck
```

Reconstructible caches/indexes are allowed for performance if deterministic invalidation/rebuild is explicit.

---

# 4. Language-neutral module layout

```text
domain/
  core
  content
  world
  graphs
  physical
  actions
  cognition
  projects
  director
  player
  actors

application/
  simulation
  lifecycle
  queries

infrastructure/
  persistence
  random
  spatial
  content_loading
  diagnostics

presentation/
  godot
  ui
  asset_adapters
```

These are conceptual responsibility families, not a one-directory/one-class mandate.

## domain/core

Stable typed IDs/refs, bounded semantic scalar identity, result envelopes and lowest-dependency primitives.

## domain/content

Immutable authored definitions and validated registries. Bootstrap validates references, bounded predicates/selectors/policies, property schemas, graph cycles and content invariants before simulation.

Current/future examples include:

```text
PropertyDefinition
EntityDefinition
EventDefinition
ActionDefinition / ActionResolutionDefinition
AssemblyDefinition
PropertyDerivationDefinition
InteractionRuleDefinition
TransformationDefinition
ProjectDefinition
DirectedEventDefinition
ActorProfileDefinition
```

The asset catalog is an authoring/backlog source, not runtime state or the serialization specification.

## domain/world

World owner plus narrow authoritative query/command surfaces. Relation indexes are reconstructible from `WorldRelationStore` truth.

## domain/graphs

Typed graph/index/query concepts such as relation traversal, property dependencies, composition dependencies, epistemic projection and bounded pattern matching. Implementations may physically place owner-specific projections near their owner/domain package; the architectural concern remains non-authoritative.

## domain/physical

Pure/derived physical semantics: effective profile, assembly, protection/exposure, environmental response, hazards, interaction regions and authoritative attemptability.

## domain/actions

Action execution lifecycle, role binding, committed outcome generation and action-specific resolution definitions.

## domain/cognition

Cognition owners + bounded perception/evidence/expectation/decision/investigation/learning services. Epistemic indexes derive only from cognition-owned beliefs.

## projects/director/player/actors

Each preserves its owner and narrow services; none becomes a shortcut to mutate another owner's state.

---

# 5. Typed semantic graph/index placement

## World relation view

```text
WorldRelationStore (authoritative)
→ reconstructible outgoing/incoming/type indexes
→ bounded relation queries/traversal
```

Exact relation identity includes optional bounded qualifier. Broad endpoint queries may return multiple qualified edges.

## Property dependency graph

`PropertyDerivationDefinition[]` compile to a validated DAG supporting topological derivation, cycle rejection, localized invalidation and property provenance.

## Composition dependency projection

Derived from admitted structural/assembly relations and used to find hosts whose derived physical profiles depend on a changed component.

```text
component change
→ CompositionDependencyProjection
→ dependent hosts
→ derived-cache invalidation
```

## Epistemic graph projection

Indexed read view over `BeliefStore` typed claims. It never imports World truth.

## Semantic pattern matching

Bounded typed matcher for candidate discovery. Pattern match never becomes final authority.

---

# 6. Dependency direction

Canonical semantic direction:

```text
presentation / external adapters
            ↓
application / orchestration
            ↓
domain owners + derived domain services
            ↓
domain core semantic primitives

content registries supply immutable definitions inward
infrastructure implements outward-facing ports
```

### Allowed dependency intent

| From | May depend on |
|---|---|
| core | nothing higher |
| content | core + validation/compiler primitives |
| world | core + immutable content + relation-index primitives |
| physical | core + content + narrow World query + graph projections |
| actions | core + content + physical/attemptability queries + explicit outcome contracts |
| cognition | core + content + perceived contracts + cognition-owned projections + bounded project/director/player signals |
| projects | core + content + World queries + grounded outcomes + bounded Wilson-history projections |
| director | core + content + approved World/Cognition projections |
| player | core + content + intervention World port + cognition suggestion/evidence boundary |
| application | explicit owner/query/service ports |
| presentation/infrastructure | inward contracts only |

Implementation-level ports may reverse imports while preserving semantic direction.

### Forbidden dependencies

```text
WorldState → BeliefStore
EntityInstance → favorite/known flags
Physical resolver → AssociationStore
cognition decision → raw hidden WorldState
EpistemicGraph → World relation truth import
ProjectInstance → duplicate physical integrity
Director → CommitSelectedIntention
Godot UI → direct World mutation
asset socket → AssemblyRole identity
index/cache → mutation authority
persistence DTO → define domain meaning
scenario fixture → direct owner mutation bypass
```

---

# 7. Application/orchestration

Application coordinates owners but owns no gameplay truth.

Canonical active semantic order:

```text
advance due World/body/environment/process state
→ invalidate affected derived projections when World progression changed authority
→ advance active ActionExecution
→ if commit crossed: World owner validates/applies ActionOutcome effects
→ invalidate/rebuild affected derived projections
→ apply explicit grounded cross-owner consequences from accepted outcomes
→ progress already-committed current-intention execution when applicable
→ propagate committed lifecycle events
→ derive event-driven + passive spatial perception
→ apply immediate relevant Wilson learning
→ advance due gradual cognition such as drives
→ derive/coalesce reconsideration triggers
→ route and generate candidates only when admitted
→ commit selected intention
→ optionally start/redirect execution for the newly committed intention
→ maintenance
→ presentation/debug projection
```

Not every phase performs work on every semantic step. Rendering FPS is never the authoritative clock.

Grounded cross-owner consequence processing must remain explicit: a cognition/project mutation may follow a World-accepted outcome, but it does not become part of World mutation merely for convenience.

## SemanticChangeSet

A committed owner mutation may produce a bounded internal change set solely for reconstructible derived maintenance.

```text
property/relation changed
→ affected local property outputs / composite hosts
→ invalidate derived profile caches
```

It is **not** a generic event bus for gameplay reactions. Those flow through explicit outcomes/events/perception/learning.

## Multi-owner lifecycle orchestration

Application owns deterministic ordering, not durable state, for intervention, death/resurrection, End Run, offline catch-up and save/load reconstruction.

---

# 8. Contact contracts

Keep cross-boundary contracts small and semantic.

```text
World/action commit → cognition:
  WorldEvent → PerceptionAccess → ObservedEvent / PerceptualEvidence

Cognition → action execution:
  SelectedIntention / selected tactic + RoleBinding

Action execution → World/application:
  ActionOutcome

World mutation → derived maintenance:
  SemanticChangeSet

Grounded outcome → projects/director/cognition:
  explicit consequence/result projection only

Player → cognition:
  SuggestionSignal or perceivable intervention consequence

Director → cognition:
  temporary opportunity / bounded bias
```

No owner receives another owner's private store for unrestricted mutation.

---

# 9. Action lifecycle and causality

Action execution separates:

```text
attemptability at start
progress
commit point
post-commit tail
terminal completion/interruption
cleanup
```

Committed physical truth cannot be rewound by later reconsideration, suggestion or Luck.

The current coarse interruption contract uses `PRE_COMMIT_ONLY`, `NEVER`, `ANYTIME`; richer safe checkpoints may be introduced later only with representative evidence.

Reconstruction restores past execution causality without rerunning current attemptability against history.

---

# 10. Spatial/perception boundary

Domain physical identity does not depend on Godot transforms.

The structural foundation admits coarse semantic placement (`PlaceId`) as authoritative World truth and derives co-location/bounded nearby access from it.

Fine distance, navigation, occlusion, visibility/hearing geometry and transform interpolation belong behind infrastructure/presentation adapters.

`EventDefinition` describes an ordinary WorldEvent kind's potentially perceptible roles/modalities; runtime spatial access decides what Wilson actually observes.

Walking around things is such an adapter: a motion port advances whole simulation steps over a navigation map baked from data, outside any scene, and the World commits the place only when the reported point is the target's own. A scene draws the way of the last step; nothing reads a node's transform back.

Fine spatial adapters may refine answers such as range, route or line-of-sight, but they do not replace semantic placement identity or mutate World merely because a transform moved visually.

---

# 11. Epistemic boundary

Durable belief identity is typed:

```text
EpistemicClaim
  PROPERTY
  RELATION
  EVENT
```

`PerceptualEvidence` carries a typed claim + confidence/provenance. `BeliefStore` owns confidence mutation. `EpistemicGraphProjection` indexes only those beliefs.

Future epistemic families extend typed claim semantics explicitly; do not reintroduce generic arbitrary predicate/argument identity.

---

# 12. Project and intervention flows

## Project

```text
Project definition/state
→ eligible semantic contribution opportunity
→ ordinary Wilson candidate competition
→ action validation/execution
→ World mutation/outcome
→ Project owner validates grounded contribution
→ project lifecycle mutation
```

Resources are not globally reserved because a project could use them.

## Player intervention

```text
player request
→ permission/capability/cost validation
→ explicit transaction
→ World mutation
→ WorldEvent
→ perception
→ cognition changes only from observable/inferable evidence
```

Suggestion remains a bounded decision signal.

---

# 13. Offline simulation

Offline catch-up reuses the same domain semantics under conservative policy. It may coarse-step ordinary processes/drives/projects while suppressing forbidden classes such as death, rare spectacle consumption and opaque major relation swings.

Offline is policy around the same simulation, not a second architecture.

---

# 14. Presentation / Godot boundary

Godot realizes navigation geometry, animation, sound/particles, UI/camera, interpolation, visual state bands, semantic anchors/regions and assembly/body/perch adapters.

A scene hosts a run (`AutonomousRun`) and draws plain records read from it after each step (`RunView`), between two of them. Speed, pause and frame rate change only how fast steps are taken, so a run goes the same with a scene, without one, and after a load.

Godot nodes, scene paths, meshes and sockets are not domain identity. UI queries authoritative attemptability/affordances instead of duplicating legality.

---

# 15. Persistence and common restore/bootstrap boundary

Persist durable causes/minimal active lifecycle state; reconstruct derived projections.

Persist conceptually:

```text
World authoritative state / required active processes
Wilson durable cognition
meaningful current/suspended intention state
ActionExecution lifecycle required for causality
Projects
Director continuity state
PlayerRunState / RunLifecycleState / PlayerProfile
required gameplay RNG state
```

Reconstruct normally:

```text
relation indexes
compiled property graph/cache
CompositionDependencyProjection
EffectivePhysicalProfile
AssemblyValidity
Protection/Exposure projections
HazardProjection
EpistemicGraph indexes
salience/expectations/candidate evaluations
routes unless a durable route cause is explicitly justified
most transient reactions
```

Persistence schema versions are implementation contracts and may evolve during development; incompatible development schemas fail explicitly rather than silently reinterpret meaning.

## Exact restore: a loaded run goes on as the saved one

A run saved at any step and loaded must continue with the same state, to the bit, and the same choices. Two things make that true, both owned by the persistence boundary:

- **The text.** `SaveTextCodec` is the one encode/decode pair for saved state; a save writer never calls `JSON.stringify` on a snapshot. Godot's JSON parser (4.7.2) is not correctly rounded (even 17 digits do not return the same double) and gives ints back as floats, so the codec writes non-whole floats as their bits and tags ints and StringNames, and keeps dictionary key order.
- **The session.** Some causes live in the running composition and not in an owner: the step counter (periodic review, step ids), what location perception saw at its last look (it gives evidence only on a change) and the walk under way in the motion port. `AutonomyComposition.session_state()` holds them and `RunSaveService` saves them beside the owners. Anything a step leaves behind for a later step belongs to an owner or to this record. A motion port that a saved run goes through implements `saved_state()`/`restore_state()`.

An owner's restore also keeps the order the live store holds, where sums run over it. The thought on show is not saved; it is worked out again. Proof: `tests/headless/exact_restore_test.gd`.

## One authoritative bootstrap path

Fresh runs, restore, development scenarios, tests and debugging must not gain competing mutation architectures. The intended shape is:

```text
production new run --------┐
real save -----------------┼→ shared owner/bootstrap + runtime-composition boundaries
valid deterministic fixture┘
                                  ↓
                         authoritative owner state
                                  ↓
                         reconstructible runtime
```

A fresh-run definition or declarative fixture/debug scenario may describe durable owner causes and explicit gameplay seed/input metadata, but those inputs are not runtime authority. They must enter through the same owner validation/construction and runtime-composition rules used by normal bootstrap/restore where applicable.

Required invariants:

- fresh-run/scenario input objects are bootstrap metadata, not new authority stores;
- fixtures do not write private stores after bootstrap merely to manufacture a desired result;
- invalid fixture/generated state fails admission rather than bypassing owner validation;
- reconstructible projections/caches are rebuilt, not serialized as fixture truth;
- active causal state such as committed actions/processes is restored through its real lifecycle representation;
- a debug console or scenario launcher is an adapter over the same commands/bootstrap services, never an authority-bypassing mutation API;
- Godot nodes/transforms do not become authoritative bootstrap/world-generation state;
- scenario names are development identifiers, not gameplay/domain identity;
- deterministic seeds and any intentionally varied seed population are explicit and reproducible.

This boundary exists so production fresh runs and representative tests share the same authority semantics rather than diverging into separate construction paths.

---

# 16. Authored-content boundary

Authoring format is infrastructure, not domain authority.

A loader may parse JSON/resources/etc. into typed definitions, but simulation starts only after registry/bootstrap validation succeeds.

Authoring must remain bounded/declarative:

```text
no arbitrary callbacks
no arbitrary Dictionary semantic qualifiers
no unbounded graph selectors
no unknown property families/policies
no dangling semantic references
```

---

# 17. External AI boundary

Optional LLM use is outer-layer bounded interpretation/expression only: reweight already plausible hypotheses/candidates, generate grounded wording, or select among admitted variants.

Every path has a deterministic fallback. LLM output never directly mutates World or invents authoritative memories/knowledge/physical validity.

---

# 18. Testing architecture

## Pure service tests

Examples: property derivation/invalidation, assembly validity, predicate/attemptability, belief revision, candidate evaluation, causal weighting.

## Contract tests

Examples:

```text
ActionExecution never mutates World
World never reads cognition
suggestion never bypasses selection
Project never executes Wilson action
EpistemicGraph never imports hidden World truth
player-private intent never updates trust
LLM failure never changes authoritative physical result
fixture/bootstrap never bypasses owner validation
```

## Reconstruction tests

Save/load and fixture/bootstrap must rebuild equivalent semantic queries and must not replay committed outcomes.

## Scenario/scale tests

Representative validation must include more than hand-authored happy paths. Use:

```text
representative causal scenarios
edge and boundary values
empty/minimal populations
dense/high-cardinality relation, belief, entity and process sets
conflicting simultaneous stimuli/candidates
long-running bounded accumulation
multiple deterministic seeds / seed populations
reconstruction at awkward lifecycle points
invalid/adversarial fixture admission
```

Assert semantic bounds, stable ordering, deterministic replay and bounded query/traversal results. Avoid wall-clock assertions as gameplay semantics; performance profiling is separate.

The strict headless runner is the implementation gate; `DISCOVERY_STATUS.md` records the current count.

---

# 19. Architectural anti-patterns

Reject by default:

```text
Giant WilsonBrain
one mutable System per noun
cross-store mutation
EverythingGraph / universal triple store
pair-specific recipes
universal GOAP hierarchy
presentation authority
one global utility god-function
unbounded global event bus
persisted derived caches becoming truth
object-type branching where composition suffices
arbitrary Variant/Dictionary semantic identity
fixture/debug direct-store mutation
```

---

# 20. Phase boundary

The structural runtime foundation, planned system-breadth owners, full current-run restore/rebootstrap, deterministic scenario harness, Godot spatial/navigation/perception bridge, grounded autonomous target-action slice and production-facing fresh-run bootstrap are implemented and locally validated.

Current runtime work has moved beyond foundation/bootstrap construction. Leading next verticals are:

```text
product-level new-run/world-generation input above the validated NewRun boundary
→ richer representative gameplay semantics driven by scene needs
→ persistence evolution only when product requirements create pressure
```

A generalized production scene-binding/host composer is intentionally deferred until a second real use proves stable repeated responsibilities.

Cross-cutting correctness items should be pulled forward when representative scenarios require them rather than hidden behind bespoke scenario logic.

A new owner/framework/core primitive requires concrete representative evidence that the existing architecture cannot express the behavior cleanly.