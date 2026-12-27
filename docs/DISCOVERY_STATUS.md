# Discovery Status

## Purpose

This file records the **currently implemented and locally validated runtime baseline** for Wilson Shipwrecked. Canonical product/domain/architecture semantics remain in their owning documents.

---

# Current validated baseline

Strict external runner: **Godot 4.7.2** (used for the latest recorded runs below; earlier entries used 4.7.1).

Current integrated `main` checkpoint at this refresh (squash merge of PR #172, EPIC #131 step 14, 2026-12-24; `main` may have moved since):

```text
acde5c9 (origin/main at the 2026-12-24 spec sync)
```

The 201/201 validation below was recorded on `runtime/151-create-destroy` synced with `f469e38`. It was **not** re-run for `acde5c9` in the spec-sync refresh; no new test result is claimed here.

Previous integrated checkpoint (squash merge of PR #130, 2026-12-24):

```text
9e9a93126a4d0f06adf673669026c96ca9439ddf
```

Previous integrated checkpoint (squash merge of PR #108):

```text
b0554126d330d786718792c999923df3188ebad4
```

Previous checkpoint after PR #74:

```text
e9cf01aab57a18520a4a2d0a52fa7f3a91a839dd
```

Latest recorded local validation: **237 PASS / 237 TOTAL** (full tier) and **27 PASS / 27 TOTAL** (frozen tier, one commit earlier) on branch `runtime/world-answers` (2026-12-26, `-Jobs 2`). Before it: **235 PASS / 235 TOTAL** (full tier) and **27 PASS / 27 TOTAL** (frozen tier) on branch `runtime/thread-and-hands` (2026-12-26, `-Jobs 3`). Before it: full tier **232 PASS / 233 TOTAL** and frozen tier **27 PASS / 27 TOTAL** on branch `runtime/island-scene` (2026-12-26, `-Jobs 3`). The one failure, `long_way_around_scenario_test`, did not come back in 25 runs of that test alone or six at a time; its cause is not known and the full tier was not run again. Before it: **231 PASS / 231 TOTAL** (full tier) and **27 PASS / 27 TOTAL** (frozen tier) on branch `runtime/exact-restore` from main d7f0f5f (run locally on 2026-12-26, `pwsh tests/run_headless_tests.ps1 -Jobs 3`). Snapshot schema: `SimulationSnapshotService` v29.

Earlier, PR #108's final comment on branch head `7b3aed2` before squash merge reported:

```text
RESULT: 162 PASS / 162 TOTAL (Godot 4.7.2)
```

`git diff 7b3aed2 b0554126` is empty, so the tested tree is identical to the squash commit `b0554126`. The same 162/162 result is also recorded in #106 comments (operator, Godot 4.7.2, 2026-12-04, commit `7b3aed2`). A second 162/162 run on `7b3aed2` was reported as executed locally by an agent in the orchestration session on 2026-12-24 (reported, not re-checked here). Final-head operator visual smoke (V4) and player-visible acceptance (V5) for PR #108 were NOT RUN at merge time; the operator authorized the merge without them. An earlier operator V4 smoke on the post-#109 integration is recorded in #106 comments (2026-12-04); final visual smoke on the current HEAD is still pending. An agent-run screenshot/log smoke is recorded only as non-substitute evidence.

Earlier: PR #109 reported 160 PASS on its head `1d62854`, and PR #108's operator run on `40d25ab` reported 159 PASS / 162 TOTAL (2 FAIL, 1 ERROR) before the remediation that the 162-test run above reflects.

## Integrated since the PR #74 checkpoint

Brief summary from merged PR descriptions and titles (implementation claims are as stated there):

- Docs and governance: PR #76–#77 (stages), #80–#81 (project control, asset factory), #84 (task interviews and escalation).
- PR #78: authoritative entity quantities, quantity claims and reconciliation, passive perception filtered by semantic containment.
- PR #82 / #85: exposed depleted food expectations reconciled; closed opaque storage stays concealed.
- PR #89 / #90: hunger relief bound to each food resource's World-readable benefit.
- PR #91 / #92: shelter material placement recorded as receipts in the same World batch; Projects reconcile from durable receipts.
- PR #93 / #94: spyglass pickup and use through a World `held_by` relation after perception-grounded discovery (#94 body records the scene integration as incomplete at its time; see #93 closure).
- PR #97 / #98: inspection overlay with 0x pause and stacked World/belief sidebar.
- PR #100 / #101: opaque chest integrated with the inventory sidebar. PR #96 (original #95 contract) was closed unmerged.
- PR #104: targeted resource selection requires a Wilson-owned identity belief; the playground's far food starts epistemically unknown.
- PR #108 (#106): critical hunger with no believed food yields a Wilson-owned investigation candidate; ambient rain persists as semantic evidence after eating; a completed shelter counts as protection. Operator validation not run.
- PR #109: island art, camera modes, optional Wilson animation rig path (rig local-only; clean checkout uses a placeholder), chest/spyglass/food/construction/rest presentation, debug HUD reorganization. Presentation only; V4/V5 not run.
- PR #122: read-only headless living-simulation probe (#121).
- PR #126: parallel headless runner, per-test timing and a fast tier (`tests/fast_tier.txt`); the fast tier is iteration only, not the gate.
- PR #127: regrowing food bushes (#115). Each bush keeps a capacity and partial progress as World properties; stock restores in whole units after dynamic processes, with a bounded scarcity multiplier. Hunger rate halved (0.012 to 0.006).
- PR #130: remembered empty food is rechecked after `BeliefStore.EMPTY_STALE_SECONDS` (slice of #111; see `DOMAIN_EPISTEMIC_INVESTIGATION.md`). Not implemented: the lazy peek at a nearer remembered-empty source and repeated wreck inspection.
- PR #134: architecture guard against content-specific names in `src/` and `tools/` (`tests/headless/architecture_guard_test.gd`, baseline in `tests/architecture/`).
- EPIC #131 build steps, headless (PRs #157–#172; see [PROJECT_CONTROL.md](PROJECT_CONTROL.md) for the step map): content-declared entities and perceivable tags (#157), persisted run seed and keyed draws (#158), decision core (#159), materials layer (#160), generic step executor (#161), derived capability report (#162), needs and profiles (#163), experience ledger (#164), last-seen search (#165), renewal with weather (#166), rungs and suggestion (#167), starting knowledge as data (#168), transformation (#169), agenda wants (#170), emotions (#171), runtime create/destroy (#172). Steps 10, 16 and 17 reached main later (PR #175 for step 16, PRs #177–#180 for step 10, PRs #181–#190 for step 17), still headless only. Step 19 is pending.

The `tests` GitHub Actions workflow runs the `full` tier on each push to `main` (Linux, Godot 4.7.2, without the private audio repository); it does not run the `frozen` tier.

The structural/runtime-foundation phase is closed. The first observable continuous living-simulation phase is also closed: the repository now contains a real Godot living-island playground that runs the production-style runtime continuously, exposes 1x/4x/16x observation controls, and composes several autonomous pressures in one watchable scene.

The leading phase is now **entertaining systemic-diorama calibration**: use the validated playground to create richer self-generated situations, reduce dead time, make shallow actors/environment/history matter more to visible behavior, and judge readability/surprise/comedy rather than adding foundation abstractions.

---

# Validated living-island slice

Current playable/calibration scene (FROZEN old path: no new features; deleted right after build step 19, see [PROJECT_CONTROL.md](PROJECT_CONTROL.md)):

```text
tools/living_simulation/living_simulation.tscn
```

Validated continuous behavior includes:

```text
Hunger
→ seek food
→ physical movement
→ grounded consume action
→ bounded hunger relief

Energy
→ seek rest
→ physical movement
→ grounded rest action
→ bounded energy relief

Stimulation
→ seek curiosity
→ physical movement
→ grounded inspection
→ bounded stimulation relief

persistent shelter project
→ repeated grounded contributions
→ interruption by stronger pressures
→ later return to same project
→ eventual completion

clear ↔ rain weather
→ ambient context transition
→ perceived tactical rain response
→ seek shelter cover
→ response remains selectable after project completion / from idle

Gerald shallow actor
→ authored mode cycle
→ deferred physical transit through GodotMotionAdapter
→ semantic place commit only after arrival
→ persisted actor→Wilson relationship baseline
```

Presentation remains non-authoritative:

```text
primitive island geometry
staged shelter visuals
weather lighting/rain projection
Wilson intention bubbles/emojis
compact calibration panel
```

The operator manually validated the final scene as coherent and increasingly interesting. Remaining flatness is now product/calibration pressure rather than proof that the runtime cannot sustain a living loop.

---

# Important implementation refinements proven during the living-simulation phase

The integrated scene exposed and closed several real orchestration gaps:

## Active execution uniqueness

A new intention must not create a second active `ActionExecution` for Wilson when an earlier interruptible execution still exists, including post-commit tails whose `CurrentIntention` has already been cleared.

## Same-intention continuation

```text
same intention + same bindings + active execution
→ continue current execution
```

but:

```text
same intention + previous execution terminal
→ a fresh decision step may create the next sequential action
```

This allows persistent work such as repeated shelter contributions without duplicating active executions or freezing on an old terminal execution id.

## Tactical routing from idle

Routing precedence is now effectively:

```text
IMMEDIATE_THREAT
→ TACTICAL
→ INTENTIONAL
→ NONE
```

A tactical response is not conditional on there already being a `CurrentIntention`. A context-local response such as `rain → seek_safer_cover` may begin from idle as well as interrupt/refine ongoing ordinary activity.

## Weather context

Weather transitions are produced through the production runtime composition and exposed through ordinary ambient perception/context trigger paths. The living scene does not own a weather-specific gameplay controller.

## Time acceleration

The living scene uses `Engine.time_scale` for operator 1x/4x/16x controls because the current Godot motion adapter relies on engine physics cadence. Semantic time remains explicit and the long-running headless gate verifies cadence stability under accelerated observation.

---

# Major closed capability families

The following are implemented and regression-backed at the current baseline:

```text
Structural World/runtime foundation                         PASS
Explicit owner/query/service/command boundaries             PASS
Shared SimulationBootstrapDefinition owner construction     PASS
Production fresh-run bootstrap                              PASS
Deterministic product-level world/run generation            PASS
Full current-run restore/rebootstrap                        PASS
Content-dependent ActionExecution reconstruction            PASS
Godot spatial/query/navigation/motion bridge                PASS
Passive spatial perception                                  PASS
Grounded autonomous action causality                        PASS
Drives: hunger / energy / comfort / stimulation foundation  PASS
Projects with persistent grounded progress                  PASS
Habits / episodes / belief learning                         PASS
Environment / gradual dynamic processes                     PASS
Procedural weather                                           PASS
Protection / exposure                                       PASS
Assembly-composed protection/degradation foundations        PASS
Authored structural relation failure                        PASS
Hazard / perceived threat separation                        PASS
Immediate-threat interruption/resumption                    PASS
Tactical response from idle                                 PASS
WilsonBody impact / injury / death causality                PASS
Real RigidBody3D contact observation                        PASS
Player intervention causal-window validation                PASS
Presence relationship learning                              PASS
Shallow non-Wilson actor behavior / physical locomotion     PASS
ActorRelationshipStore authority                            PASS
Director opportunity lifecycle                              PASS
Player suggestions / bounded insistence                     PASS
Run lifecycle / resurrection                                PASS
PlayerProfile cross-run separation                          PASS
Deterministic EngineScenarioHarness                         PASS
Continuous observable living-island playground              PASS
10-minute accelerated living-simulation stress gate         PASS
Finite quantity inventory / perceptual containment (#78)    PASS
Resource-authored hunger relief (#89)                       PASS
Shelter material receipts / recoverable Projects (#91)      PASS
Opaque chest inspection and World transfer (#101)           PASS (core of #95; #95 still open)
Epistemically gated targeted resource selection (#104)      PASS
Critical-hunger investigation / rain-cover continuity (#108) PASS (headless; final-head V4/V5 not granted)
Regrowing food / remembered-empty recheck / content guard (#127, #130, #134) PASS (covered by the 169/169 report above)
Strict integrated feature suite                             PASS — 169 tests on main 9e9a931 (reported; see checkpoint)
```

---

# Authority model

```text
World
  physical truth
  environment / weather / dynamic processes
  entity properties
  relations / assembly bindings
  Wilson body truth
  shallow non-Wilson actor runtime state
  non-Wilson actor relationship state

Wilson Cognition
  drives / beliefs / associations / habits / episodes
  Presence relationship
  current intention
  bounded suspended prior intention where authored

Projects
  project lifecycle / progress

ActionExecution
  execution lifecycle / committed outcomes

Director
  directed-opportunity lifecycle

PlayerRunState
  run-local player powers / suggestions / progress

RunLifecycleState
  ACTIVE / DEAD / ENDED metadata

PlayerProfile
  cross-run Legacy / diary / statistics / unlocks
```

Core invariant:

```text
World truth
!= Wilson observation
!= Wilson belief
!= Wilson desirability
!= non-Wilson relationship state
!= player-private intent
!= Director intent
!= derived physical projection
!= presentation
```

---

# Runtime composition / bootstrap baseline

Validated common construction remains:

```text
product parameters + generation profile + gameplay seed
  → ProductNewRunGenerator
  → NewRunDefinition ─────┐
deterministic scenario ───┼→ SimulationBootstrapDefinition
simulation snapshot ──────┘
                                 ↓
                      SimulationOwnerBootstrapper
                                 ↓
                      authoritative owner set
                                 ↓
                      RunRuntimeComposer
                                 ↓
                      reconstructible runtime
```

The living-island scene uses the same authoritative owners/runtime composition and explicit semantic-to-Godot bindings; it is not a parallel dev-only simulation architecture. It does not compose the newer decision core, lesson/experience learning, emotions, agenda wants, step executor, materials or the newer project system (site work, interest, ideas); its decision (`DecisionRouter`) and project sources are the frozen old path. Those systems are exercised by headless tests and `tools/experience_trace/`.

---

# Persistence baseline

Current development schemas remain:

```text
SimulationSnapshotService schema:      v29
DirectorPlayerSnapshotService schema:  v1
RunProfileSnapshotService schema:      v1
ActionExecutionSnapshotService schema: v2
ContentPackLoader schema:              v1
RunSaveService (run save document):    v1
```

Exact restore (`ARCHITECTURE.md` §15): a run saved as text and loaded goes on to the bit, for the headless autonomous composition. Before this, a loaded run went another way through lost float bits and ints in the JSON text, the step counter, location perception's last look, the walk under way and the order of hunch weights. Not covered: the living scene's host state and a Godot motion adapter's walk.

Historical development-snapshot migration remains requirement-driven.

---

# Known limitations / deferred pressures

Still open, but not leading by default:

```text
snapshot compatibility/migration policy for earlier development schemas
SimulationSnapshotService.capture positional API cleanup
SimulationBootstrapDefinition positional constructor cleanup
drive hysteresis-band memory persistence
Legacy-to-new-Wilson seeding policy
generalized production scene-binding/host composition
orientation/view-cone passive refresh
negative/absence evidence beyond remembered locations
habit disuse/decay/context-generalization producers
route-memory acquisition/decay/generalization
broader collision/grounding/fall consequence policies
relationship decay/generalization/social-graph breadth
broader production interaction producers for actor relationships
snapshot guarantees for mid-interruption suspended intention
last-seen location in a running scene, and remembered motion of unseen targets (#99 remainder)
derived component properties feeding assembly-slot derivations
explicit mid-step invalidation for rules consuming freshly mutated derived state
automatic detached-component dynamic-process creation
lazy peek in a running scene (built headless, not enabled) and repeated wreck inspection (#111 remainder)
```

Do not implement these merely to clear a backlog.

## Accepted; not in the running scene (#131, #133; 2026-12-24)

Canon was updated ahead of code. Much of the design is now in `src/` and tested headless (see the sections below, marked "headless only"). The items listed here are **not in the running scene** and some are not built at all; build order in [PROJECT_CONTROL.md](PROJECT_CONTROL.md) (verified 2026-12-24 against `origin/main` acde5c9):

```text
decision core wired into a running scene (the router still takes the maximum by fixed scope precedence)
the choice of profile in a running scene, and any consumer of traits outside headless tests
thirst in a running scene (no candidate source, drink action content or consequence of extreme thirst)
emotions
agenda wants in a running scene (built headless, below)
look as an action for requirements that are unknown rather than believed
last-seen locations, searching and the remembered-source peek in a running scene (built headless, below)
suspecting a taker of a missing thing (the search accepts suspects; nothing chooses them)
assembly and break-apart in a running scene (built headless, #153; transformation, runtime create/destroy and weather renewal are headless too, see below)
the project system (unlock by need, inspired ideas, site work) in a running scene (built headless, #154, below)
systemic test island and its success criteria
```

---

## Step executor and ordered outcomes (#143; headless only)

`ActivityStepExecutor` advances the current intention's activity steps (`MOVE`, `FETCH`, `ACT`; at most four) from authored data. A rejected move or start, a blocked or invalid route, a refused World commit, an interrupted execution and a step time limit each end the activity with `ACTION_INVALIDATION` and a reason. Steps and step time are in the simulation snapshot, so an activity restores mid-way.

`ActionResolutionDefinition` holds an ordered outcome list chosen at commit: first entry whose World-truth condition holds and whose keyed draw falls inside `clamp(bias + Σ weight × participant property, 0, 1)`; the last entry always applies. Proof: `tests/headless/fixtures/step_executor_island.json`.

Nothing in the current scene uses either: its per-intention executors are unchanged. A refused start or World commit yields the trigger, the reason and an `attempt_rejected` event that goes to perception only (no reason reaches Wilson). A suspended intention is still not persisted.

---

## Learning, phase 1 (#131; headless only)

The experience ledger now holds cases and per-feature hunches (contracts: `DOMAIN_MODEL.md` §15, `DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11.7). Each try yields a lesson (expected against perceived, per effect). Starting knowledge is seeded as hunches; the `RELIEF` claim and `ReliefKnowledgeRevision` are gone. Hunches replace the same-capability borrowing, which lost a kind's capabilities once its only thing had transformed. Perceivable hardness and colour are content (`experience_island.json`). Snapshot schema v20; older snapshots are not migrated. Proofs: `tests/headless/hunch_table_test.gd`, `hunch_activity_test.gd`, `starting_knowledge_test.gd`.

Not done in this phase: the one-step consequence (phase 2, below); nothing reads the lesson for emotion, liking or habits; no observation of others; no presentation. Numbers are uncalibrated.

---

## Learning, phase 2: one step of consequence (#131; headless only)

A `gives:<capability>` hunch is now a motive (`OneStepConsequence`, read by `ExperienceCandidateSource`): chance the act gives the capability x what having it would be worth for a bodily need now x 0.8 (contract: `DOMAIN_OPERATIONS.md` §13). A thirsty Wilson who has seen a coconut open into a drink strikes one for water (worth 0.22 at thirst 0.95 for the explorer, against the idle floor 0.12); with a spring at hand the spring is worth more (0.54 against 0.23 at thirst 0.8) and wins. A transformed thing now also loses, in his beliefs, the perceived features it no longer shows (stored as the empty symbol; unknown to him). Snapshot schema stays v20. Proof: `tests/headless/consequence_activity_test.gd`.

Measured then: a thirsty Wilson (0.95) who had never seen a coconut open valued trying it at 0.07 (explorer) and 0.03 (cautious) and idled in 40 of 40 seeds; a cautious one who had drunk from a coconut ignored a spring he had never used (spring on the `similar` rung, reach 0.18) in most seeds. Both changed below.

Not done: no second step (a capability useful only with another thing is worth nothing), no indirect motive for boredom, later harm is not weighed. The living scene is unchanged.

---

## Known acts and desperation (#131; headless only)

Operator decisions of 2026-12-24 (contract: `DOMAIN_OPERATIONS.md` §13): an act a hunch or starting knowledge predicts at 0.50 or more is `familiar`; while the pressing need has no familiar solution, focus does not shrink the curiosity of an option without perceived danger. Over 40 seeds in `experience_island.json`: the cautious Wilson above takes the spring 40 times (before: 0 in this set-up); at thirst 0.95 with no knowledge the explorer idles 0 times and the cautious one 9 (before: 40 and 40). Idling stays in the draw. Snapshot schema and living scene unchanged. Proof: `tests/headless/known_and_desperate_test.gd`.

The ledger source also offers no act on a thing believed `MISSING` (`suspicion_test.gd`): before, a cautious Wilson could pick eating a thing he had just found gone and walk to where it really was.

Not calibrated (step 19). A need he has felt relieved once counts as solved for good, so with that source out of sight he can still idle beside untried things.

---

## Learning, phase 3 and natural intuition (#131; headless only)

One lesson now drives emotion, liking, habit and episodes (`LessonConsequences`, applied by `LessonConsequenceCoordinator`; contracts: `DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11.9). `ExperienceLearningRule`/`Service` and `WilsonLearningCoordinator` are removed. Associations are capped at 128 and habits at 64; both are now reasons under L, and a habit of a pressing need is `routine`. A thing is valued from attachment 0.2, so one ordinary use does not make its loss an anger. Starting knowledge may name a property value, and a Wilson profile may declare its own; low-confidence records are intuitions (fixture `intuition_island.json`; `content/` declares none). Snapshot schema unchanged (nothing new is durable). Proofs: `tests/headless/lesson_consequence_test.gd`, `intuition_test.gd`.

Not done: calibration is step 19. The living scene is unchanged.

Follow-ups (operator decisions of 2026-12-25; contract: `DOMAIN_OPERATIONS.md` §13): perceived harm that no act of his brought is now a lesson (fright, dislike, episode, a hunch on the cause's features), fed by the vitality the physical consequence took (`felt_harm`); and `NewRunBootstrapService` seeds scenario and profile starting knowledge, the generator passing the profile's. No content declares impacts or profile knowledge, so the living scene is unchanged. Snapshot schema unchanged. Proofs: `tests/headless/harm_lesson_test.gd`, `new_run_knowledge_test.gd`. The post-accident aversion test still states its own, stronger impact: one lesson of a 0.25 blow dislikes its cause by only -0.15.

---

## Last-seen location and search (#133; headless only)

Location claims (`at_place`, `inside`, `on_top_of`, `held_by`, `carried_by`, `attached_to`) are one per subject, age while out of view, are bounded to 64 and persist with `BeliefStore`. `ObservationCoverage` turns them `MISSING`, which raises `ACTION_INVALIDATION`. `LocationMemory` derives search places from memory only; `SearchCandidateSource` offers one place per step (at most four) as a `WorthCandidate`; `RememberedSourcePeek` is an optional input of the drive-backed source. Believed distance feeds `DecisionRules.effort_value` (maximum at 30 units, a calibration start).

The living scene wires neither `LocationPerceptionSource` nor the peek, so it behaves as before. Nothing executes a search candidate yet, and nothing chooses suspects. Snapshot schema stays v16: belief records gained optional `missing` and `searched`.

---

## Renewal generalised with weather (#128)

`QuantityReplenishmentDefinition` is now the one content-driven renewal rule (contract: `DOMAIN_OPERATIONS.md`, renewal): several definitions, each its own scarcity pool; capability selector; weather conditions (required, speeds up, harms); subject and partner requirements; keyed chance per completed unit. `tests/headless/renewal_rules_test.gd` covers a rain-refilled source beside bushes that its scarcity does not affect. The living scene keeps one bush rule with the same numbers; its far bush's look now comes from a `visual_variant` property instead of its capacity. Content packs declare rules under `renewals`, with load-time rejection (`tests/headless/renewal_content_pack_test.gd`, fixture `renewal_island.json`). No living-scene object uses weather, partner or chance rules yet. Snapshot schema unchanged (the attempt counter is an ordinary property override).

## Decision core (#142; headless only)

`src/domain/cognition/decision_core.gd` implements `DOMAIN_OPERATIONS.md` §13 worth terms, mental state (focus, reach), merging, routing, "what now?" (keyed draw over `RunRandomState`) and "is this worth stopping for?", with a replayable trace (`DecisionRecord`). The §2.13 worked cases of the consumed proposal are regression tests.

The ledger slice below feeds it headless; `DecisionRouter`, `DecisionCandidate` and the current scene are unchanged. Believed chance, unknown, monotony, emotion, suggestion trust and rung are plain inputs. Rung and the suggestion rung shift are supplied since step 7 (below). Wants, the want bonus and agenda clearing are step 8 (below).

---

## Materials layer (#152; headless only)

`MaterialDefinition` (`src/domain/content/material_definition.gd`) holds shared capabilities, categories, perceivable tags and numeric properties, loaded from a content pack's `materials` array. An entity names at most one material (`"material"`). `MaterialComposition` (`src/domain/content/material_composition.gd`) resolves the object's own declaration against it once at content load, so the result is an ordinary `EntityDefinition` (which now records `material_id`) and no runtime read path changes.

Object declarations compose with the material as follows:

- tags (categories, capabilities, perceivable tags): `capabilities` adds, `remove_capabilities` removes inherited tags, and `replace_capabilities: true` makes `capabilities` the whole set (likewise `*_categories`, `*_perceivable`). Removing a tag the material does not hold, adding and removing the same tag, or removing from a replaced set is rejected;
- numbers: `base_properties` replaces the value, `add_properties` / `subtract_properties` adjust the inherited numeric value and clamp to the property bounds. Adjusting a non-numeric property, a property the material does not give, an undefined property, a negative amount, or a property both set and adjusted is rejected;
- an object without `material` is unchanged, and inheritance keys without a material are rejected.

Materials cannot themselves inherit. Proven by `tests/headless/material_composition_test.gd`: two material-only objects inherit the same behaviour, reach perception through the common bootstrap, and leave the material and each other unchanged.

Not implemented: material-driven transformation or quantity, assembly parts that keep their own material (assembly is a later step), and any scene object that uses a material (the living scene still registers none).

---

## Derived capability/interaction report (#155; headless only)

`CapabilityInteractionReport` (`src/domain/content/capability_interaction_report.gd`) derives a graph from one sealed content registry: entities provide capabilities, categories and base properties; actions (requirements), outcome conditions and odds, resolution effects, assembly slots, environmental responses, derivations, dynamic processes, protection rules and relation failures consume them. It is read-only and never authored or read by simulation. Run it with `tools/content/capability_graph_report.gd` (`-- --pack=<res path to content JSON> [--strict]`).

Flags: `unused_tag` (an admitted capability declared but read by no site; reserved capabilities are exempt and counted as awaiting a consumer), `unsatisfiable_requirement` (no combination of entities can meet a predicate, including self-contradictory ones; a non-optional or optional slot may be named), `unprovided_term` (a capability or category term no entity provides, even inside a satisfiable branch), `isolated_entity` (no capability, category or property is read or written by any site). A predicate with more than 16 free terms is counted as unanalysed, not passed.

Transformations are counted and link their source and result. Not evaluated: `gaining_cycle`. No transfer policy can raise a value (`scale` above 1 is rejected at load), but the other rules in `DOMAIN_OPERATIONS.md` §15 need content to declare which properties are nutrition, mass, freshness, wear or progress, which way is better and what a change consumes. Nothing is inferred for it; it is named in every report.

Not modelled: role distinctness (two roles requiring the same capability may bind one entity), relation and quantity requirements (not provable from content alone, since placements and effects can satisfy them), and property requirements (treated as satisfiable). Proven by `tests/headless/capability_interaction_report_test.gd`, which triggers each flag once with inline fixtures, includes a clean pack, and reports the island fixture: all ten admitted tags are unused and all seven entities are isolated because the island declares no actions yet.

## Transformation with transfer policies (#150; headless only)

A `transformations` content array declares source, trigger, result and the transfer of quantity, state and relations (`DOMAIN_MODEL.md` §12). An outcome effect `transform` asks for a trigger; `TransformationService` changes the entity's definition in place through the World command port, and `ActionOutcomeSelector` skips an outcome whose subject has no form. A missing policy for anything content writes is rejected at load. The snapshot already stores each entity's `type_id`, so the schema is unchanged.

`CoarseSightPerceptionSource` contradicts capabilities a thing no longer shows once it looks like another kind. The orchestrator now records experience before the step's learning, so an act is filed under the kind Wilson acted on. In `experience_island` the coconut turns into one half (drinkable, edible) and can no longer be split twice. The living scene is unchanged.

Not implemented: WORLD threshold transformations (burning from heat rather than from an action). By-products and finite pulp arrived with #151 (below).

## Experience ledger and generic candidate source (#145; headless only)

`ExperienceLedger` is Wilson's record per action and perceived kind of each participant: counts per perceived outcome, felt relief or harm, ages and freshness; monotony derives from it. At most 256 entries. It is persisted (key `experience`, added in `SimulationSnapshotService` v17; older development snapshots are refused).

`ExperienceCandidateSource` is one generic source over authored actions, Wilson's beliefs, hands, needs and ledger. `BelievedRequirementEvaluator` applies the requirement grammar to beliefs with unknown distinct from false; only believed-true acts are offered. The only chaining is gathering (at most three fetches and one act). Relief is believed from his own tries with a kind and from hunches on perceived features, starting knowledge included (below). No source names an object.

Around it: `CoarseSightPerceptionSource` (kind and look tags of co-located things not inside something; handle tags of held things), `ExperienceRecorder` (writes only acts whose participants he all perceived), `DecisionCoreRouter`, and execution ids taken from the persisted decision counter so they stay unique after a load.

`src/application/simulation/autonomy_composition.gd` composes the real services (`decision_parts.gd` for the deciding side, `orchestrator_parts.gd` for the named orchestrator dependencies). Its host is `AutonomousRun` (`src/infrastructure/runtime/`), which the first island scene runs and `tools/experience_trace/experience_rig.gd` extends; the decision map uses the deciding side. Trace:

```text
godot --headless --path . --script tools/experience_trace/experience_trace.gd -- --pack=res://tests/headless/fixtures/experience_island.json --seed=1 --profile=explorer
```

Not included: quantity consumption by eating or drinking in the fixture, sleep, liking, emotion and suggestion terms, and a choice of which resolution of an action to plan (the first by id is used). Proven by `tests/headless/experience_ledger_test.gd` and `experience_activity_test.gd`.

---

## Space: region plus point (headless only)

Content may declare `places` (point, neighbours), `landmark` entities, and scenario points for Wilson and every placement; contract: `DOMAIN_OPERATIONS.md`, spatial queries. The headless motion walks 3 m/s. Snapshot schema v26 stores the points (World and remembered); older snapshots are not migrated. Content without points behaves as before: its reference traces differ only in the saved-state hash. Proofs: `tests/headless/space_test.gd`, the `distance_island` reference trace. Exploring, the island's content, routes around obstacles and a scene came later (below and next section).

---

## The first island on screen

`scenes/first_island.tscn` shows Wilson living alone on the first island: no player intervention, no Director, no death. Camera and time controls, his thought and the reasons of his last decision are on screen.

- **Content.** `content/catalogue.json` holds the kinds, actions and rules; packs build on it with `"base"` (`ContentPackLoader.read`). `content/first_island.json` adds five places with neighbours, four landmarks, a tide pool and 64 placed things, two of them crabs. `content/first_island_ground.json` holds edge, patches, trails, scenery and how solid each kind is; `tools/scenery/scatter.py` writes it. Scenery is for the eye and the way around it; the simulation knows none of it.
- **Walking.** `GodotRouteMotion` walks whole simulation steps over a navigation map that `GodotWalkGround` bakes from data, so a run is the same with or without a picture and at any speed. Its route is part of an exact save. Other actors still walk in straight lines, through solid things.
- **Drawing.** `Diorama` (`src/infrastructure/presentation/diorama/`) works out each step on a worker thread, reads it as plain data (`RunView`) and draws between two of them. Looks and words are data: `content/diorama_look.json`, `content/words_pt.json`. All heights come from `GroundPlan.height_at()`.
- **Models.** `assets/models/drafts/` holds copies of the drafts of `assets/_inbox/` that the scene uses; kinds without one are simple shapes.
- **Wilson.** The skinned model with its 26 clips (`assets/models/characters/wilson/`) is drawn by `presentation/wilson/`; which clip shows for which act, feeling and pose is data in `content/wilson_look.json`. Clip time follows the action's duration, contact on the commit. He still crosses the ground at 3.0 m/s, so calm walk clips play at twice their authored rate and the run clip shows only in a fright, a strong need or a chase. `-- --figure=solids` brings back the simple figure. Proof: `tests/headless/wilson_figure_test.gd`.
- **Rule change.** A known answer to a need counts only for as much as it promises beside what a look elsewhere may give (`GUARDS_AND_CALIBRATION.md` §11.14): a shrinking puddle kept him from ever looking for the spring.

Proofs: `tests/headless/first_island_test.gd` (every thing can be reached; he finds food and water in runs of three characters; a run saved in the middle of a walk goes on the same) and `diorama_scene_test.gd` (the scene goes as a run without one). Pictures: `docs/design-reviews/island-scene/`.

**Pacing, hands and intentions.** He finishes, takes in and reacts before he decides; watches what unfolds until it ends; keeps to a line of thought; holds what two hands can; contemplates and strolls; and the balloon starts with what he is after. Snapshot schema v29 adds attention and happenings. Contracts: `DOMAIN_OPERATIONS.md` §13 and §15; values: `GUARDS_AND_CALIBRATION.md` §11.19; measurements: `docs/design-reviews/2026-12-26-thread-beat-and-hands.md`. Not built: physical simulation or pre-simulated paths (falls and rolls are simple curves), things that set off others while they move, baskets and pockets, sound. Proofs: `tests/headless/attention_test.gd`, `island_pacing_test.gd`.

---

## Rungs, expressive actions and suggestion rung (#146; headless only)

Actions may declare `"expressive": true` with a `"pose"` (load rejects a missing pose; nothing presents poses yet). `ExperienceCandidateSource` puts an expressive act on the whim rung until Wilson's ledger holds that act with that perceived kind, then on familiar; same-tag experience does not lift it. Reach (`DecisionMind`) and closed rungs already existed: whims need curiosity and restlessness, and desperation stops short of them.

`SuggestedWorthSource` wraps the other sources and adds the suggestion term to an option they already offer. The core lets a `player_suggestion` reason open one rung beyond reach for that option alone, when it carries no danger; whims still never interrupt. It never invents an option nobody offers. No scene wires it, the trust factor is an input (the mapping from `PresenceRelationship.trust` is not decided), and insistence is not applied.

Effort has one formula, `DecisionRules.effort_value(distance, fetches, tiredness)`: walk plus 0.05 per fetch plus 0.10 x tiredness, at most 0.25. The canon names these inputs but not how they combine; the sum is a calibration start. Both candidate sources pass the walk over the points he remembers; content without points passes 0.

Observed in `experience_island.json` (seed 1, explorer): no whim occurs in the default trace. Energy has nothing to relieve it, so from about 165 s tiredness holds focus at 1, which leaves a whim worth less than idling just as stimulation opens the rung. Before that, stimulation is too low for reach 0.60. This predates starting knowledge and the rest action (below). Proven by `tests/headless/reach_whims_test.gd`.

---

## Starting knowledge (#131; headless only)

A scenario's optional `knowledge` list seeds `RELIEF` beliefs through `ScenarioLayoutLoader` and the deterministic bootstrap (unknown action, role or need is refused). Contract: `DOMAIN_OPERATIONS.md` §13. `experience_island.json` gives rest → energy, drink + `drinkable` → thirst, eat + `edible` → hunger (confidence 0.8, expected relief 0.3) and now has a `rest` action (relief 0.62, 4.8 s). No scene declares any, so the living scene is unchanged. Proven by `tests/headless/starting_knowledge_test.gd`.

Seed 1, one simulated hour, all three profiles: he rests 36 times and ends between 0.04 and 0.54 energy (before: stuck at 1.0); about 255 choices instead of 120; 6 whims each (the canon expects 2-4). Not tuned.

A relief cut short because the need ran out now counts as felt but stays out of the average size, setting only its lower bound (#147; `tests/headless/clamped_relief_test.gd`). The figures above predate that.

---

## Agenda wants (#147; headless only)

`CurrentIntentionStore` owns up to three wants beside the current and suspended intentions; `AgendaPolicy` holds the pure rules and `DecisionCoreRouter` proposes changes that `DecisionCommitCoordinator` applies. Contract: `DOMAIN_OPERATIONS.md` §13. Losing runners-up of a draw and jumped-from activities are kept, compete with a bonus, fade after 300 s, are cleared by an overwhelming bodily need and return only by winning. Exits of the current, suspended and wanted entries carry a reason (diagnostics, not saved). Wants are persisted (`SimulationSnapshotService` v18, key `wants`; older development snapshots are refused). The trace prints them and its rig now interrupts the running act on a jump. No running scene uses the router, so the living scene is unchanged. Emotion clearing is step 9 (below). Proven by `agenda_wants_test.gd` and `agenda_persistence_test.gd`.

## Emotions, outbursts and bounded weakening (#148, part of #83; headless only)

`EmotionStore` (Wilson cognition) holds at most four emotions about an individual or a kind, each fading linearly; `EmotionAppraisalService` raises them from his own perceived acts and from other actors' perceived events. Fear, anger and joy, their appraisals and responses, and weakenings are content (contract: `DOMAIN_OPERATIONS.md`, experience and emotion operations). No scene declares or wires them, so the living scene is unchanged. Snapshot v19 adds `emotions`; older development snapshots are refused.

Calibration starts and interpretations, not operator decisions:

- `goal_failed` covers the thing that keeps refusing him (his own repeated miss), separately from `goal_blocked_by_actor`, which only another actor raises; the stake is bodily need pressure or the repetition count. This is how needs lead to outbursts.
- `harm_expected` is raised from felt harm only; perceiving a threat or a feared thing again does not re-raise it.
- Weakness also adds to the effort term (`tiredness = max(tiredness, 1 - vitality)`). A bad outcome takes its authored amount; hunger at its maximum takes half the body in one game day and stops at vitality 0.2; it returns at the same rate while the need is not pressing.
- Not implemented from #83: death from neglect, the death panel, resurrection (moderate hunger, food valued more, clearing emotions). No emotion or weakness is presented.

Other actors' acts now produce these events (below). Trace (fixture `emotion_island.json`):

```text
godot --headless --path . --script tools/experience_trace/experience_trace.gd -- --pack=res://tests/headless/fixtures/emotion_island.json --seed=2 --profile=explorer
```

Proven by `emotion_content_test.gd`, `emotion_store_test.gd`, `emotion_scope_test.gd`, `emotion_appraisal_test.gd`, `bounded_weakening_test.gd` and `emotion_activity_test.gd`.

## Other actors' acts and suspicion (#149; headless only)

Actor profiles are now also content (`actors`: acts with a resolution, wanted capabilities, an interval and an optional place to carry to); a scenario placement may name one. `ActorActService`, wrapped around the World advance by `ActorActWorldAdvance`, runs them through ordinary action execution and World commit, so they are World events. A thing an actor holds goes where it goes; it lingers for one interval, then carries it off. An action with `at_range` is done without walking. Contracts: `DOMAIN_MODEL.md` §7; suspicion in `DOMAIN_EPISTEMIC_INVESTIGATION.md` §12.

No scene declares content actors or wires these services, so the living scene and its code-built actor rules are unchanged. Snapshot v21 adds `suspicions`, the actors' `act_cooldown` and `act_count`, and the profile's `presence_belief` and `presence_growth`; older development snapshots are refused.

Limits: the headless rig moves Wilson's semantic place only when he walks to a thing elsewhere; nothing executes a search. Proven by `actor_theft_test.gd`, `theft_reaction_test.gd` and `suspicion_test.gd` (fixture `theft_island.json`).

Follow-up (decided 2026-12-24): nothing another actor holds can be used; an act with the content effect `release_held` (chase, in the fixture; not shouting) makes the thief drop it where it is and puts the thief off for one interval; a strong hunch against a known actor or the presence raises the weak `suspected_of_taking` anger. Proven by `chase_recover_test.gd` and `suspicion_anger_test.gd`. No snapshot change.

Follow-up (decided 2026-12-24): anger whose cause has no body can call a content-declared act with no target (`bodiless_causes`; the fixture's `shout_at_sky`). It competes in the normal decision, and only Wilson's shout is perceived. No content raises an emotion about nature yet. No snapshot change. Proven by `shout_at_sky_test.gd`.

## Runtime create, destroy, by-products and growth (#151; headless only)

Transformations declare `by_products` (the changed thing keeps its identity; `remainder` splits a stock), outcomes spend finite stock with `change_quantity` or `change_property`, end things with `destroy` and pick them with `detach`, and `growth` rules create entities with derived ids under required per-host and per-place caps. Contract: `DOMAIN_MODEL.md` §12, `DOMAIN_OPERATIONS.md` (seeded growth). Destroyed entities keep their record; sight withdraws what Wilson believed about them when he looks where they were. Actions with a destroyed participant are refused. #151 itself adds no snapshot change: entities, lifecycle, relations and property overrides were already stored. Proven by `runtime_creation_test.gd`. The living scene declares none of this and is unchanged.

---

# Current calibration pressures

The validated playground exposed product-facing opportunities rather than foundation blockers.

Most important next pressures:

```text
1. idle / boredom
   stimulation should plausibly rise faster during genuine inactivity,
   with bounded acceleration rather than random action injection

2. post-project life
   after shelter completion Wilson still needs optional routines/interests so the
   scene does not collapse into eat / rest / occasional explore / idle

3. Gerald meaning
   Gerald currently proves independent shallow movement and relationship state,
   but is mostly ambient; the next useful vertical should make his presence alter
   a Wilson-visible situation without turning him into a second full Wilson

4. history changing later choice
   learning/habits/associations are implemented, but the playground should make at
   least one acquired experience visibly change a later decision in the same run

5. environmental consequence
   weather changes behavior and presentation; protection/degradation foundations
   are stronger than what the playground currently exposes visually/behaviorally

6. player influence later
   Presence/intervention foundations are available, but should be added only after
   the autonomous scene is interesting enough to perturb rather than rescue
```

Observed in the agent-run smoke recorded on PR #108 (not operator-validated, before regrowth #127): once food is exhausted the run becomes repetitive, with rapid intention changes (see #111 and #83). Rain streaks were visible in some frames whose HUD read clear weather; the cause is not confirmed.

`BEHAVIORAL_MODEL.md` already treats stimulation/boredom as anti-stagnation pressure; do not add a separate generic `boredom` owner merely to implement idle acceleration.

---

# Current phase: entertaining systemic diorama

Target question:

> Can several minutes of autonomous play produce understandable situations that feel like small stories rather than a rotation through maintenance meters?

Work is assigned by GitHub Issues (queue in [PROJECT_CONTROL.md](PROJECT_CONTROL.md)). The Stage-3 handoff `docs/handoffs/observable-living-simulation-to-entertaining-systemic-diorama.md` is historical design context, not active task authority.

---

# Admission rule

A runtime capability is marked PASS here only after the corresponding strict local Godot gate has been reported successful.

Do not record inferred test counts, unexecuted smoke results or architectural intent as validated runtime behavior.

---

## Architecture cleanup: roots and data traits (operator decision 2026-12-25)

No intended behaviour change; snapshot schema unchanged.

- Abstract roots `ContentDefinition`, `StateOwner`, `DecisionCandidateSource` (`DOMAIN_MODEL.md` §26).
- Relation traits in `content/core_relations.json` replace the literal relation lists. Events declare `takes_target` / `unexplained_gain` (replacing `means`). The ambient rain cue reads the wetting condition of the current weather, not the weather id. Body recovery rate is declared per weakening, same default.
- Old-scene-only shortcuts are marked `PROTOTYPE(#156)` for removal at step 19: the chest and tool opportunity sources, the need-driven investigation source and the already-protected filter.
- Guards: roots, engine-API boundary in `src/domain/`, and relation/weather/need id literals in `src/` under the content ratchet. Remaining literals are in the baseline (default weather in bootstrap, `DriveState` core need constants, a project outcome kind).
- Not done: content packs cannot add relation types; assembly install still names its relation through the `binds_part` trait, one type only.

## Needs and traits as data (#144; headless only)

Needs are content. The core five (hunger, thirst, energy, comfort, stimulation) are in `content/core_needs.json`; a pack's `needs` add to them and `need_reliefs` declare which action outcome relieves one (an amount, or a property of a participant). A pack need that nothing relieves is rejected at load. `DriveState`, bootstrap, snapshots and `DecisionMind` read the run's `NeedSet`; a sixth need is proved by data alone (`tests/headless/fixtures/need_island.json`). Core needs are not held to the reliever rule: comfort has no reliever yet.

The three profiles are in `content/wilson_profiles.json`. `ProductNewRunParameters.wilson_profile_id` selects one; the run owns an immutable `TraitProfile`, persisted with its values. No profile is chosen by default, and the living scene chooses none. Nothing outside tests reads the traits yet. The living scene keeps its own drive rates, so thirst stays at zero there.

## Assembly: assembling and break-apart (#153; headless only)

An assembly with a `host` type can be put together by an action effect and comes apart when an essential part is destroyed or breaks; parts stay the same entities, so material and wear are kept. The host borrows capabilities and properties from its parts and Wilson learns them by looking. Contract: `DOMAIN_PROCEDURAL_COMPOSITION.md` §5. No `AssemblyStore`; the host is an ordinary entity and bindings are ordinary relations, so the snapshot schema is unchanged by this work (v20).

`tests/headless/assembly_test.gd` with `fixtures/assembly_island.json` covers a hatchet (three essential parts, one optional) and, with no further code, a food skewer. No living-scene content declares a hosted assembly, so the scene is unchanged.

**Sites that keep their host (#154, project system PR 1 of 6; headless only).** A `keeps_host` assembly is born with its first part and survives losing essential parts, while tools still break apart. The loader generates an install act per slot with two ordered outcomes (it attaches, or visibly does not stay up), and Wilson holds a belief per slot from looking and from his own install. No durable state was added (snapshot stays v21). The living scene declares no site, and its perception does not emit slot claims. Proof: `tests/headless/project_site_test.gd` with `fixtures/project_site_island.json`. Project definition, candidate source, interest, theft and ideas are not implemented.

**Project definition and unlock by need (#154, project system PR 2 of 6; headless only).** Content declares `projects` and `exposures` (`DOMAIN_OPERATIONS.md` §14). A project unlocks when its required interactions are known and the need it serves has been felt; rain on an uncovered Wilson can raise `comfort`. Also fixed here: install acts are learned per slot kind, and tool assembly and repair read where a held part's holder is, not the part's stored place. Snapshot v22 adds `felt_needs` and each project's `interest`, `idle_seconds` and `revive_wait`; older snapshots are refused. The living scene declares no project and no exposure, so it is unchanged and nothing there raises `comfort`. Proof: `tests/headless/project_unlock_test.gd` with `fixtures/project_unlock_island.json`. The candidate source, interest, theft and ideas are not implemented.

**Project work offer (#154, project system PR 3 of 6; headless only).** `SiteProjectCandidateSource` offers "fetch a part, then install it at the site" from Wilson's beliefs, one part per act; `SiteProjectProgressService` starts an instance when he founds a site and completes it when the essential slots are full. The gathering logic is shared (`ActivityPlanner`). A part he believes is in place is neither offered nor taken (belief `slot:#bound`, no schema change). Exposures may declare `recover_per_second`, so `comfort` falls while he is dry or covered. In `project_offer_test` Wilson builds the frame by his own decisions, leaves it to drink and returns. The living scene declares no project and no exposure, so it is unchanged. Interest changes, shelving, abandonment, theft and ideas are not implemented.

**Project interest (#154, project system PR 4 of 6; headless only).** Interest grows with each part and falls with a failed install, a loss Wilson sees and time without a part; low interest shelves a site project, none abandons it, and coming back to the site beside a part that serves revives it (`GUARDS_AND_CALIBRATION.md` §11.11). Choosing shelved work or setting a part makes that project the active one; a site started before its project unlocked is adopted by his next install there. Snapshot v23 adds each project's `slots_held` and `away_from_site`; older snapshots are refused. The living scene declares no project, so it is unchanged. Proof: `tests/headless/project_interest_test.gd`. Storm, theft, project emotions and ideas are not implemented.

**What disturbs a work (#154, project system PR 5 of 6; headless only).** Weather wear and relation failures loosen installed parts; an actor act with `takes_attached` takes loose things first and an installed part of a site at most once per ten minutes; a loss Wilson sees lowers interest and can anger him at the taker he saw, or raise a guess about the site (known actor, the presence, nature, unknown) that content responses such as shouting at the sky answer; finishing after setbacks raises `goal_reached_after_effort` (`DOMAIN_OPERATIONS.md` §14, `GUARDS_AND_CALIBRATION.md` §11.12). Snapshot v24 adds the actors' `attached_wait` and each project's `setbacks`; older snapshots are refused. The living scene declares no project and no content actor, so it is unchanged, and tools are unchanged. Proof: `tests/headless/project_disaster_test.gd` with `fixtures/project_disaster_island.json`. Ideas were added by the next PR.

**The idea of a project (#154, project system PR 6 of 6; headless only).** A thing seen for the first time or lived in a new way can, rarely, give Wilson the idea of a work whose interactions he does not know; he guesses per slot which perceivable feature a part must show, three failed installs in a row make it unworkable, a whole stage proves it, and learning the interactions later brings it back (`DOMAIN_OPERATIONS.md` §14, `GUARDS_AND_CALIBRATION.md` §11.13). The wait for installed parts is now per work, not per actor, and a relation failure with a typed qualifier now matches by value. Snapshot v25 adds `project_ideas` and `site_waits` and drops the actors' `attached_wait`; older snapshots are refused. The living scene declares no project, so it is unchanged. Proof: `tests/headless/project_idea_test.gd`.

Not included: modelled assets or socket nodes; a WORLD rule that wears or breaks a part on its own; Wilson forgetting that a part he once saw loose is now bound (as with things put inside containers, he may still try it and fail).

**Tools and intermediates in the relevance choice (headless only).** The 12 places now keep 3 for things only of use together (`GUARDS_AND_CALIBRATION.md` §11.1). The study island has a three-part hatchet and young palms, content only. Wilson makes it out of curiosity or boredom: nothing values making a tool for what the tool will then do. Distance, points, proximity sight and landmarks (row 6 of the island proposal) are not built. Proof: `tests/headless/tool_chain_test.gd`.

## Going to look, fading memory, wanting a tool (headless only)

**Go look.** A fourth candidate source offers a walk for an unanswered need, for a landmark seen afar or for a way never followed while bored, and takes over searches for wanted things that are gone (`DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11.14). The full walk of the effort term is now the island's span (never under 30 m). Places visited are kept as beliefs. Proof: `tests/headless/exploration_test.gd`.

**Fading memory.** The reward of acting on a remembered thing weighs by how sure he is it is still there; landmarks and things in view do not fade and nothing expires (`GUARDS_AND_CALIBRATION.md` §11.15). Proof: `tests/headless/memory_fading_test.gd`.

**Wanting a tool.** After a try of his own has shown what a made tool gives, a pressing need makes him want the tool and make it (`GUARDS_AND_CALIBRATION.md` §11.16). Proof: `tests/headless/tool_wanting_test.gd`.

**Not done: the far world at a slower cadence.** Renewal and growth do not give the same result when batched: something eaten half way through a 5 s interval gives 0.0125 of refill progress stepped and 0.025 batched, and even with nothing changing the float sums differ in the last digits. Exact catch-up needs a next-due scheduler invalidated by every input (quantity, pool scarcity, weather, conditions, requirements).

**Need curves and levels.** Each need has its own pressure curve, bendable by a profile, and a pressing body mutes safety needs and the danger of going out strongly, and the harm of an act less, so a very thirsty Wilson goes to look for water in rain or at night while a mildly thirsty one stays under cover (`DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11.17). Proof: `tests/headless/need_curve_test.gd`.

The living scene declares no place points, so it is unchanged.

## Composition vocabulary, states and water (headless only; blocks 1 to 4 of `design-reviews/2026-12-25-composition-and-effects-design.md`)

**Vocabulary.** Forms, materials, states, affordances, stimuli, effects and rules are data (`content/core_composition.json`; contract: `DOMAIN_CATALOGS.md` §18). The study island's 35 loose objects are described by parts. Where what is derived differs from what was written by hand, each difference is listed with its reason in `tests/headless/fixtures/island_conversion.json`; those marked `kept` are exceptions in the record until the operator chooses. Proof: `composition_derivation_test`, `island_conversion_test`.

**States and water.** Moisture is a state with the bands dry, damp and soaked. Rain wets what it reaches, air dries, water passes between absorbent things in contact without loss, shaking sheds some, and soaked paper falls apart. Soaked things stop being good bedding, seats and absorbers until they dry. Wilson sees the band, remembers it and learns from it like any other feature. Contract: `DOMAIN_OPERATIONS.md` §15. Snapshot v27 adds the stimuli still to be delivered; older snapshots are not migrated. Proof: `world_states_test`, `world_states_perceived_test`.

**Breaking, time and smell.** Blows shatter, crack, crumble or bring apart what is weaker than they are, food rots (sooner when damp) and a green coconut dries into a `dry_coconut`, with more pulp and no water. What rots smells of it. Wilson learns the smell of things he already knows of, and expects harm of eating what smells rotten from birth; experience can undo that. Proof: `breaking_test`, `decay_test`, `smell_test`.

An act on any thing that can be struck reaches these rules (`struck_things_test`); a joined thing with no part that can be struck cannot yet be hit apart.

**Known limit: crowds in the rain.** The reactor is over its design budget (1.5 ms mean, 6 ms worst) in a synthetic scene where everything lies in the rain, half of it in or on something else: about 1.9 to 2.6 ms mean at 200 things and 6.5 to 7.7 ms at 600, on a noisy development machine. The first step after a start or a load builds the whole contact index and takes the longest, 6 to 18 ms at 200 and 18 to 58 ms at 600. The work grows with the number of things still getting wet; most of it is working out what covers each. The study island was measured in review at 0.21 ms mean and 0.33 ms worst.

**Animals and cover.** The study island has a crab that eats what smells of food (`DOMAIN_MODEL.md` §7). Covers and roofed places keep rain off. The study island declares no points, so its crab neither walks nor flees there; only the test content shows that. Proof: `animal_life_test`, `cover_test`.

**Memory by likeness and thoughts.** Strong moments are remembered, lose strength and detail, and are recalled by what is alike; a recall only wakes the emotion again. Profiles may be born with a memory; the three current ones have one of something round. What is on his mind is a record of believed ids, and a separate presentation layer turns it into a row of pictures (`tools/thought_preview`, examples in `design-reviews/thought-preview/`). Contract: `DOMAIN_OPERATIONS.md` §13, constants and measured cost `GUARDS_AND_CALIBRATION.md` §11.18. Snapshot v28 adds memories and what recall needs to go on; older snapshots are not migrated. Proof: `look_alike_memory_test`, `thought_test`, `thought_picture_test`.

Limits: no scene shows the balloon yet; only the study island (and test content) has acts that answer `examine` and `dwell`; in two seeded runs of 700 steps there he recalled something round twice each, and in one of them gazed at the ball and at a coconut; only two kinds of thing have a model, the rest show a plain shape worked out from their parts.

**Not done.** Sound, a World event for loose falls, smells whose source he has not seen, water as an amount that spills (a bowl or puddle holds stock, but water has no unit shared with moisture), wear as a state, contents of an object as something derived, and conversion of places, plants and assembled things. A project's roof does not yet cover what lies under it: no relation says so.

**Boredom, cover and pace (the island).** Staying on a spot or on one kind of thing makes boredom rise faster; a new place, kind of thing, result or first try relieves it, and repeating gives less by one rule (`Novelty`). A bored Wilson weighs distance less, keeps to his line of thought less, and prefers places never seen and acts never tried. Rained on he walks to cover he knows (things with `canopy`, constructions, places that keep rain off) and a covering thing in his hand helps; leaving cover in rain weighs as a danger. He walks at 1.5 m/s, runs only when hurried, and gets up after sitting or lying before going on. Values: `GUARDS_AND_CALIBRATION.md` §11.21. Proof: `tests/headless/boredom_test.gd` and `tools/experience_trace/measure_behaviour.gd`. Not done: picking up a leaf in order to cover himself, and the visible leaf on the head outside the drape act.
