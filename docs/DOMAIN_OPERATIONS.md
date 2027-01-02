# Functional Domain Operations

## Status and purpose

This document is the single canonical language-neutral **operation surface** for Wilson Shipwrecked.

It owns public query, derivation, owner-command and lifecycle-operation semantics. `DOMAIN_MODEL.md` owns state/concepts; `ARCHITECTURE.md` owns responsibility/dependency boundaries; specialized `DOMAIN_*` appendices own narrow semantics. Concrete implemented subset/version details live in `DISCOVERY_STATUS.md`.

This document does not mandate method syntax, class layout, Godot signals, persistence APIs or database/query technology.

---

# 1. Operation categories

## Query

```text
state + parameters → deterministic result
```

No mutation, authoritative event emission or gameplay RNG.

## Derivation / decision service

```text
state/projections + context + optional named RandomSource
→ derived proposal/result
```

May consume seeded gameplay RNG only where selection semantics explicitly permit it. Does not mutate durable owners.

## Command

```text
command
→ one owner validates
→ owner-local mutation
→ result / semantic facts
```

A failed command does not intentionally leave partial mutation.

## Lifecycle transaction

Coordinates multiple owners at a named boundary such as intervention, resurrection, End Run, offline catch-up or reconstruction. Ordering/atomicity is explicit and never delegated to broad subscriber order.

---

# 2. Shared query rules

## Authority context

Queries/predicates that can cross epistemic boundaries declare context such as:

```text
PhysicalRuleContext
CognitionContext
ContentEligibilityContext
InterventionContext
PerceptionContext
```

Physical truth never consults Wilson belief merely to decide legality/effectiveness. Cognition never consumes hidden World facts as observations.

## Bounds

Graph/pattern/spatial discovery is bounded by local place/region, relation set, max depth, result limit, typed pattern or explicit candidate set.

No ordinary gameplay operation performs an unbounded global Cartesian scan/walk.

## Stable ordering

Unordered semantic results are normalized to stable semantic ordering before deterministic tie-break or seeded randomness.

---

# 3. World queries

## Direct facts

```text
GetInstanceProperty(subject, property_id) → PropertyValue?
GetQuantity(subject) → NonNegativeFiniteNumber?
HasAvailableQuantity(subject, amount) → bool
HasAuthoredCapability(subject, capability_id) → bool
HasCategory(subject, category_id) → bool
GetPlace(subject) → PlaceId?
IsLiveSubject(subject) → bool
```

These answer direct authoritative facts. Derived physical semantics use the effective-profile operations below.

## Relations

```text
FindRelations(type?, subject?, object?) → WorldRelation[]
GetRelation(exact_relation_key) → WorldRelation?
HasRelation(type, subject, object, qualifier?) → bool
GetOutgoingRelations(subject, relation_filter?) → WorldRelation[]
GetIncomingRelations(object, relation_filter?) → WorldRelation[]
TraverseRelations(start, allowed_types, max_depth, result_limit, direction)
→ RelationTraversalResult
```

`FindRelations(type, subject, object)` is intentionally broad and may return several edges when qualifiers differ.

Exact relation identity is:

```text
type + subject + object + optional qualifier
```

The qualifier is a bounded semantic `PropertyValue` / typed semantic ID. Relation identity does not by itself decide whether a configuration is admissible; relation/assembly validation handles cardinality/exclusivity.

## Spatial/place queries

```text
AreCoLocated(a, b) → bool
QueryNearby(subject_or_place, constraints) → bounded RuntimeWorldRef[]
QueryRoute(origin, destination, constraints) → RouteOption[]
```

Current foundation proves coarse `PlaceId` co-location/nearby semantics. Fine distance, occlusion and navigation are infrastructure adapters behind this boundary.

Where content gives points (region plus point, operator decision of 2026-12-25; headless only):

- the region stays the truth of where a thing is; its point serves only distance and sight. Godot transforms are still not authoritative;
- a thing shows fully within 15 m (a starting guess); a `landmark` shows beyond that from its region and the neighbouring ones, and only what it is. Looking covers only the remembered points within reach, so a thing farther off is not found missing;
- Wilson remembers the point where he saw a thing, with the location claim, and effort counts the walk over remembered points (unknown point: a full walk);
- walking takes time; a mid-walk Wilson is in the region whose point is nearest;
- an act that is not `at_range` needs its participants in the actor's region.

## Containers/carry

```text
GetContainerContents(container)
GetCarriedBy(actor)
GetHeldItems(actor)
CanAccept(container, item)
```

These are projections over relations + physical semantics, not a universal inventory owner.

---

# 4. Effective physical semantics

```text
ResolveEffectivePhysicalProfile(subject, PhysicalRuleContext)
→ EffectivePhysicalProfile

GetEffectiveProperty(subject, property_id, PhysicalRuleContext)
→ EffectivePropertyResult

HasEffectiveCapability(subject, capability_id, PhysicalRuleContext)
→ bool + optional provenance
```

Resolution composes admitted authored/base/instance/component/content semantics through validated bounded policies. Missing input is absent/insufficient, never silently zero.

## Property dependency graph

At bootstrap:

```text
CompilePropertyDependencyGraph(PropertyDerivationDefinition[])
→ validated PropertyDependencyGraph
```

Validation includes known selectors/properties, compatible output families, registered policies, acyclicity and no arbitrary callbacks.

Current selector families proven by the foundation include:

```text
self.property
assembly_slot(slot_id).property
```

## Invalidation/provenance

```text
DeriveAffectedPhysicalSubjects(SemanticChangeSet, CompositionDependencyProjection)
→ bounded RuntimeWorldRef[]

InvalidateDerivedPhysicalCaches(...)
ExplainEffectiveProperty(subject, property_id) → derivation trace
```

Component mutation propagates through composition dependencies to dependent hosts. These projections/caches are reconstructible, not authority.

---

# 5. Predicate and semantic-pattern evaluation

```text
EvaluatePredicate(predicate, EvaluationContext)
→ PredicateEvaluationResult
```

Property comparisons validate value-family compatibility before ordering/equality operations. Quantity predicates read authoritative World quantity and admit only finite non-negative thresholds.

```text
MatchSemanticPattern(pattern, FactProjection, MatchScope)
→ bounded PatternBinding[]
```

Pattern matching is candidate discovery only:

```text
pattern match
!= action valid
!= belief true
!= assembly commit
!= project contribution accepted
```

Final validation remains owner/domain-specific.

---

# 6. Action opportunity and attemptability

```text
QueryAttemptableActions(initiator, authoritative_local_context, action_filter?)
→ bounded AttemptableActionBinding[]
```

Candidate discovery uses local indexes/patterns, not global action × entity products.

```text
QueryActionAttemptability(action_id, role_binding, PhysicalRuleContext)
→ AttemptabilityResult
```

Attemptability asks whether a grounded attempt can begin/progress enough to obtain a real result/evidence. It does not guarantee goal success; hidden resistance should normally be discovered by resolution rather than erase an enactable experiment.

Wilson-relative tactical plausibility is separate:

```text
DerivePerceivedTacticalOpportunities(current_intention, PerceptionResult, WilsonCognition, continuation_context)
→ TacticalOpportunity[]
```

Selected tactics still pass authoritative validation.

---

# 7. Assembly operations

```text
QueryAssemblyValidity(host) → AssemblyValidity
QueryCompatibleComponents(host, slot_id, local_candidates?) → EntityId[]
ValidateAssemblyBinding(host, slot_id, component) → AssemblyValidationResult
ExplainAssemblyValidity(host) → trace
```

Bindings are projected from ordinary authoritative World relations, commonly:

```text
attached_to(component, host, qualifier = AssemblySlotId)
```

Mutation uses normal World relation commands:

```text
CreateRelation(attached_to, component, host, slot_id)
RemoveRelation(attached_to, component, host, slot_id)
```

`AssemblyValidity` is distinct from performance. A weak but compatible assembly may remain `VALID` while effective properties degrade.

---

# 8. World commands and commit boundary

## Entity/property

```text
CreateEntity(...)
MoveEntity(...)
DestroyEntity(...)
TransformEntity(...)
SetInstanceProperty(entity_id, property_id, value)
ModifyInstanceProperty(entity_id, property_id, semantic_delta)
```

Property values are schema-validated and finite before authoritative mutation.

## Relations

```text
CreateRelation(type, subject, object, qualifier?)
RemoveRelation(type, subject, object, qualifier?)
```

Both address exact qualified identity. The owner may separately validate relation-definition cardinality/exclusivity.

## Effect batch semantics

A committed `ActionOutcome` may contain multiple effects. For the supported effect family, the World command boundary must validate the **ordered batch as a whole** against a shadow/prospective state before applying it, so an internally contradictory later effect cannot intentionally leave earlier mutation behind.

After successful owner commit:

```text
World state mutation
→ SemanticChangeSet for reconstructible invalidation
→ WorldEvent fact
```

`SemanticChangeSet` is not a gameplay event bus.

---

# 9. Action execution lifecycle

## Start

```text
StartAction(execution_id, ActionDefinition, ActionResolutionDefinition, RoleBinding)
→ ActionExecutionState | explicit failure/result
```

Attemptability is checked at start. Starting does not imply success.

## Progress / commit

```text
AdvanceAction(execution_id, elapsed)
→ ActionProgressResult
```

Execution tracks elapsed progress, commit state, outcome-emitted state and terminal state.

At the authored commit fraction:

```text
not committed
→ committed
→ emit exactly one ActionOutcome
```

The World still does not mutate until its owner accepts the outcome.

## Interruption

Current canonical coarse interruption classes are:

```text
PRE_COMMIT_ONLY
NEVER
ANYTIME
```

Semantics:

- `PRE_COMMIT_ONLY` — may terminate before commit, never after;
- `NEVER` — ordinary interruption is not admitted;
- `ANYTIME` — may terminate before or after commit, but post-commit interruption only ends the remaining execution tail and cannot rewind the committed outcome.

If later representative actions need named safe checkpoints beyond the commit point, extend this contract explicitly rather than simulating them with hidden timing hacks.

## Terminality / cleanup

```text
completed OR interrupted → terminal
PruneTerminalExecutions() → owner-local cleanup result
```

Cleanup is separate from becoming terminal. Persistence may reconstruct terminal execution state without replaying outcomes.

## Reconstruction invariant

Restoring an existing execution restores past causal state; it does **not** rerun current attemptability to reconsider whether history should have happened.

---

# 10. Event, perception and evidence

## EventDefinition

```text
EventDefinition
  id: EventDefinitionId
  perceptible_roles
  modalities
  bounded base_confidence
```

It defines the semantic/perceptual envelope of a `WorldEvent` kind, not Director lifecycle.

## Perception access

```text
ResolvePerceptionAccess(WorldEvent[], PerceptionContext)
→ access by event/execution
```

The current engine-agnostic adapter derives accessibility from `EventDefinition` + authoritative coarse spatial placement. Fine metric/occlusion adapters may replace it behind the same contract.

## Perceive

```text
Perceive(WorldEvent[], resolved_access)
→ PerceptionResult
```

Produces only Wilson-accessible roles/observations/evidence. Hidden bindings must not reappear downstream.

## PerceptualEvidence

```text
PerceptualEvidence
  claim: EpistemicClaim
  confidence
  source_execution_id
  modality
```

Current typed claim kinds:

```text
PROPERTY(subject, PropertyId, PropertyValue)
RELATION(subject, RelationTypeId, object)
EVENT(subject, EventDefinitionId, perceived_role)
QUANTITY(subject, NonNegativeFiniteNumber)
```

Static property/relation discovery need not fabricate a WorldEvent; richer evidence rules may produce the corresponding typed claim directly when those modalities are implemented.

---

# 11. Epistemic and learning operations

```text
ApplyBeliefEvidence(BeliefEvidence) → owner-local MutationResult
QueryBelief(EpistemicClaim / pattern) → BeliefEntry?
RebuildEpistemicGraphProjection(BeliefStore)
QueryEpistemicBySubject(...)
QueryEpistemicByKind(...)
QueryEpistemicBySemanticId(...)
```

The projection indexes cognition-owned beliefs only; it never imports hidden World truth.

Durable identity is based on typed claims, not generic predicate/Variant serialization.

Learning pipeline:

```text
PerceptionResult / grounded outcome
→ InterpretLearningEvidence
→ BeliefEvidence / AssociationImpact / HabitEvidence / EpisodeCandidate / PresenceEvidence
→ owner-local Apply* commands
```

Repeated identical evidence is subject to diminishing/saturation rules; contradictory evidence must remain able to revise belief.

For same-chain experimentation:

```text
outcome
→ perception/evidence
→ immediate relevant learning
→ perceived tactical opportunities
→ continuation candidates (TACTICAL scope)
```

---

# 12. Expectation / investigation

```text
DeriveExpectations(...)
CompareExpectation(...)
StartOrUpdateInvestigationContext(...)
DeriveAnomalyPattern(...)
DeriveCausalHypotheses(...)
DerivePerceivedCausalOpportunities(...)
EvaluateInvestigationTactic(...)
```

Actual cause, current World result, Wilson observation and Wilson attribution remain distinct. Negative evidence requires sufficient observation coverage.

Investigation working sets are bounded/transient unless a minimal resumable continuation is explicitly justified.

---

# 13. Decision operations (accepted 2026-12-24; most items are headless only and not in the running scene, see DISCOVERY_STATUS)

The worth terms, mental state, merging, routing, both questions and the trace exist headless (`DecisionCore`), not wired to any scene; see `DISCOVERY_STATUS.md`.

```text
RouteReconsideration(...)      -> IMMEDIATE_THREAT | WHAT_NOW | WORTH_STOPPING | NONE
GenerateCandidates(context)    -> DecisionCandidate[]
MergeCandidates(...)           same act from several sources = one candidate, all reasons kept
EvaluateCandidate(...)         -> named terms with source records
SelectByDraw(...)              WHAT_NOW
CompareWithCurrent(...)        WORTH_STOPPING
CommitSelectedIntention(...)
AddWant / DropWant(reason) / ClearWants(reason)
SuspendForThreat / ResumeSuspendedIntention
CompleteCurrentIntention / DiscardCurrentIntention(reason)
```

Candidate contributions are finite/bounded. Suggestions/Director influence are inputs to competition, never commands. Today `DecisionRouter` takes the highest score inside fixed scope precedence; that is replaced by this section.

## Candidate sources

All sources produce the same candidate kind and read **only** beliefs, perception and Wilson's own state: never `WorldQuery` truth about other things, `ActionAttemptability` or hidden contents.

| Source | Rung |
|---|---|
| projects (unlocked), habits, wants | routine |
| go look, search (below) | routine |
| ledger case: this action on this kind of thing had this result | familiar |
| ledger hunch that predicts an effect well: at least 0.50 (harm does not count; never for an `expressive` action) | familiar |
| ledger hunch: a perceived feature (or the act itself) suggests an effect, at least 0.10 | similar |
| attempt conditions perceived as met, no evidence | new |
| actions marked `expressive` | whim until tried, then familiar with that subject |
| player suggestion, Director | adds its reason to a matching candidate, or proposes one |

A thing he saw was not where he remembered it (`MISSING`) takes part in no act until he sees it again; looking for it is a search candidate, not an act on it.

**Go look** (headless) is a walk to a place, for one of four motives: a pressing need that an act on something answers and nothing at hand does; something seen from afar in a place he has not been to; a way never followed, while bored; a wanted thing that is missing (a search). Places are only those he has been to, their neighbours and where he remembers something. It costs the walk over the island, tiredness, and, in rain or night far from a shelter he knows, the ordinary danger term. It stays on offer while he walks, so "is this worth stopping for?" can pull him off it; what he left becomes a want that fades like any other, which is how he forgets where he was going.

The project source (§14, headless) offers site work; wants as project offers are not implemented.

One generic source covers the ledger and attempt rows; it replaces `AuthoredChestOpportunitySource` and `AuthoredToolOpportunitySource`, and no source names an object.

1. **Perceivable tags.** Content declares which capabilities and properties perception can reveal, and how (look, handle, open). Only those become typed claims; a capability is carried as a boolean property claim unless a claim kind is justified. A closed container's contents stay unknown.
2. **Attempt matching.** Role requirements of an `ActionDefinition` are evaluated against the believed projection with the same predicate grammar. A requirement with no belief is unknown, not false; it can motivate looking.
3. **Gathering is the only chaining.** If the only thing missing is a participant, the activity is fetch, fetch, act: at most three fetches and one act. Any other unmet condition excludes the candidate. No planner and no authored methods.
4. **Learning.** The perceived outcome, including failure or mishap, updates beliefs and the ledger, which changes later candidates. What was already done comes from Wilson's memory, not from a World receipt.

Physical legality is still decided by attemptability when the action starts: a wrong belief produces a failed attempt and new evidence, not a silently missing candidate.

## Learning (implemented headless)

```text
CuesFor(action, participants)      -> cues from his own perception
Teach(action, kinds, cues, felt)   -> effects {expected, occurred, surprise}; moves cases and hunches
Predict(action, effect, cues)      = sum of the present weights, clamped to 0..1
Chance(action, kinds, effect, cues)= (prediction x 1 + own successes) / (1 + own fair tries)
```

- A hunch therefore counts as exactly one try: it guides him before something new and loses weight as he lives it.
- One try moves every present cue by an equal share of `rate x (what happened - prediction)` (`GUARDS_AND_CALIBRATION.md` §11.7). What goes with an effect gains; what also goes without it loses.
- A hunch line is born the first time its effect happens. From then on its absence teaches too.
- A **fair try** happened (a refused start teaches nothing) and, per effect: `feels:<need>` when the need pressed (above 0.45) or the drop was felt whole; `hurts` and `gives:` on every try that happened. A drop cut short at a calm need may start a hunch but neither confirms nor weakens one. A participant that already shows a capability does not test whether the act gives it.
- `gives:<capability>` happens when a participant is seen to become something else and then shows a capability it did not show.
- A thing seen to become something else loses, in his beliefs, every capability and every other perceived feature that this look does not show. A lost feature is unknown to him, not false.
- Believed worth: chance as above per need; size is the mean whole drop felt with these kinds, else the hunch's, never below the largest cut drop. Believed harm: chance of `hurts` x how much it hurt.
- `unknown` (curiosity) comes only from cases.

**Refused attempts.** A refusal (at the start or at the commit) teaches a belief: this act came to nothing on these things as he then believed them to be (kind, location and whether it is a part; `RefusalMemory`). While it stands, no plan takes that act, or that fetch, on them. It stops applying when he believes one of them to be elsewhere, held, bound or of another kind, and is forgotten after `REFUSAL_STALE_SECONDS` (`GUARDS_AND_CALIBRATION.md` §11.1), so it is never a ban. A plan that first takes something up is not stopped by a refusal of the bare act. Separately, sight shows that a known thing is a part of a whole (of a tool as of a site), and no plan takes up a believed part.

**Gradual states.** A numeric property may declare `bands` (lowest first, `{"id", "from"}`, starting at its `min`). The World keeps the number; sight gives Wilson the middle of its band, so believed comparisons stay numeric and a try is described by the band id. Any number he sees of a thing is the one value it has now: a new one replaces the belief instead of standing beside it, so belief count does not follow how often the number moves.

## One step of consequence (implemented headless)

What an act may make a thing show is a motive for the act:

```text
value(capability, need) = pressure x share of the deficit removed x believed chance the use works
motive                  = chance of gives:capability x value(capability, need) x 0.8
```

- The **use** is an authored act on one thing whose only required capability is that one (drinking needs `drinkable`); for a need, the most valuable one counts. A thing not yet there has no kind, so chance and size come from hunches on the base `act` cue.
- **One step only.** No plan, no recipe and no chain: a capability that is only useful together with a second thing is worth nothing here.
- **Bodily needs only.** Boredom gets no indirect motive.
- No motive while a participant of the act already shows the capability.
- It is a bodily-need reason of the act (source `consequence`, key the need), so a direct relief of the same need by the same act counts once, at the stronger value, and different needs add.
- It does not weigh harm the later use may do.

## Lesson impacts (implemented headless)

One try yields one lesson. Each reader takes a few numbers from it, knows no object, proposes a change and leaves the owner to bound and apply it. Only a try that happened proposes anything. Order in the step: expectation, ledger (lesson), emotion, beliefs, then liking, habit and episodes. Constants: `GUARDS_AND_CALIBRATION.md` §11.9.

- **Surprise** is the largest surprise among the effects, signed as news: unexpected harm is bad, expected harm that did not come is good.
- **Emotion:** `better_than_expected` when relief came with a surprise above 0.5, scaled by the surprise (`windfall` hunches of suspicion use the same test). Fear and blocked goals read harm and repeated outcomes as before. A thing is *valued* (losing it angers) from attachment 0.2.
- **Liking** (`AssociationStore`), per participant: valence `0.2 x (relief - harm) + 0.1 x surprise`; attachment `0.05 + 0.15 x |surprise|`.
- **Habit** (`HabitStore`): relief of the need that pressed him most strengthens `need:<need> -> this act with these things`. A try made under that need weakens its other habits whose things he could have used, and this one when it did not help.
- **Episode** (`EpisodeStore`): importance is the largest of |surprise|, relief, harm and, for a first outcome, 0.5.
- **As reasons** (term L of the worth): the strongest association valence among the participants x 0.15, and a habit of at least 0.2 for a pressing need x 0.20; such a habit makes the act `routine`.
- The authored `ExperienceLearningRule` is retired.

**Harm that no act of his brought** (a blow from a thing, another actor) is a lesson through the same readers, with origin `suffered`:

- It needs an event he perceived as happening to him and the harm he felt in his own body (the vitality that event took). An unperceived event teaches nothing; needs wearing him down are no event and teach nothing.
- The cause is every other participant he perceived in that event. No hidden truth is read, and no name: the hunch is on the causes' perceived features, under the ledger "act" `suffered:<event>` (one per perceived event kind), so a different thing with the same features is partly expected to hurt and surprises him less.
- Emotion: fear (`harm_expected`) of each cause's kind, or of the individual when he does not know its kind; with no perceived cause, fear about nothing (`unknown_cause`), which matches no act. Liking and episode as for a try; no habit.
- At most four such lessons per step, the hardest blows first.
- The hunch only sets how surprised he is. What keeps him away is the fear while it lasts and the dislike as a reason; no act reads the `suffered:` hunches.

## Starting knowledge (implemented headless)

What Wilson believes when a run begins is data: a list of "this action relieves this need", either by itself or with whatever shows a named capability or property value in one role (`action`, `need`, `confidence`, `expected_relief`, optionally `role` + `capability`, or `role` + `property` + `value`; a number is named by its band `low|mid|high`). The scenario declares what everyone brings; a Wilson profile may declare more (`knowledge` on the profile). It is a hunch with `confidence` as its weight, on the capability's cue, or on the act itself when the act already requires that capability. It is seeded through the common bootstrap, by scenario and production new runs alike (`StartingKnowledge`), and persisted with the ledger. A generated production run carries its profile's records; a world generation profile declares none yet. He discovers everything else.

- **Natural intuition** (operator decision, 2026-12-24) is the same record with a low confidence (about 0.25 against 0.8 for knowledge), mostly about bodily needs, keyed by features and possibly wrong ("a red thing is tasty"). Below 0.50 it opens the act only as `similar`: it inclines him to try and does not make him count on it, and desperation is unchanged. Tried in vain, an act he never felt work and predicts below 0.50 is no familiar solution for desperation. Load refuses intuitions of one act and need that add up to 0.50 or more.
- It applies by what he perceives: a thing added later only as content that shows the capability is covered; one that does not show it is not offered the relief. It never reads World truth.
- A confidence of at least 0.50 opens the act as `familiar` (operator decision, 2026-12-24); a weaker one as `similar`. It is still not lived: for reach and desperation the need stays unsolved until he has felt it relieved.
- `expected_relief` gives the size until he has felt it; then felt amounts replace it.
- A record with `harm` in place of a need (`action`, `role`, `quality`, `confidence`, `harm`) says that the act hurts with whatever is of a quality (`DOMAIN_CATALOGS.md` §18): what he minds from birth, such as eating what smells rotten.
- It follows the same rule as what he learns and needs no special case: one miss takes 0.30 of it (0.8 to 0.56), so the general belief bends while the kind that failed him drops at once (0.28 in chance).

## Agenda wants (implemented headless)

A want is an act (intention and bindings), why it is kept, its worth then and its age. It holds no steps.

- **Enters:** each option that took part in a draw, lost and is worth at least the want floor (`runner_up`), and the activity left by a jump, whatever it was worth (`jumped_from`). Idling and whims never do.
- **Competes:** it proposes nothing by itself. Where a source offers the same act, it adds the want bonus under `liking` and makes it routine.
- **Returns:** only as the winner of a decision, never by a restore or because the current activity ended.
- **Just left:** an option left by a jump loses the penalty of `GUARDS_AND_CALIBRATION.md` §11.3, unless a reason for it has since appeared or gone (values drifting is not a change).
- **Leaves**, always with a reason: `chosen`, `expired`, `overwhelming_need` (the current offer of the act does not relieve that bodily need; boredom is never overwhelming) or `displaced` (a full agenda drops the weakest).

## The planner (in the running scene)

The reasons about bodily needs, works and `confronted` emotions come from one backward planner over conditions (`design-reviews/2026-12-28-interaction-and-mind-spec.md` §3.4 to §3.7), not from a source for each. A **motive** (`relieved:<need>`, `filled:<work>/<slot>`, `confronted:<thing>`) is derived at each decision and stored by nobody. The planner reads only what Wilson believes and perceives, and offers the first act of a plan as an ordinary candidate that keeps its own rung. A plan is at most four acts. One condition counts once across terms.

- **Pursuit:** `CurrentIntentionStore` holds what he is after across the acts of a plan, and at most one earlier one to return to. It adds to the `thread` term; it is not a stack.
- **Works:** interest in a work follows the time since its last progress, and it is given up at two days. At most one work is active; a dream waits; a work whose every way has failed is shelved as blocked.
- **Anger** ends for a reason: its cause changed before his eyes, was chased off, or three answers in vain.
- **Saved:** all of this (snapshot v33).

## Mental state (derived per decision)

```text
u(need)        = DriveState.urgency (0 below 0.45, 1 at 1.0)
pressure(need) = u^exponent   (the need's curve; a trait may bend it)
focus          = highest pressure among needs other than stimulation
restlessness   = max(u(stimulation), monotony)
monotony       = time since something was new to him / 10 min, capped at 1
reach          = max(curiosity x (0.3 + 0.7 x restlessness),
                     min(0.5, pressure of a need with no familiar solution))
                 + small shift from joy (<= 0.15), clamped to 0..1
```

## Worth

| Term | Formula | Range |
|---|---|---|
| N bodily need | sum of pressure x share of the deficit removed x believed chance it works | 0..1 |
| B boredom relief | the same for stimulation; shrinks with repetition | 0..1 |
| K curiosity | 0.35 x curiosity x unknown | 0..0.35 |
| L liking | habit <= 0.20, association +/-0.15 | -0.15..0.35 |
| G goal | pull of a work: interest, stage done, lack it answers, ambition (`GUARDS_AND_CALIBRATION.md` §11.10) | 0..0.75 |
| M emotion | 0.75 x intensity x fit | 0..0.75 |
| P suggestion | 0.25 x (1 - 0.6 x independence) x trust factor (0.5 to 1) | 0..0.25 |
| W window | how soon the chance disappears | 0..0.20 |
| E effort | believed distance, fetches, tiredness | 0..0.25 |
| D danger | believed harm x (1 - 0.7 x risk tolerance) x (1 + fear of this subject) | 0..0.75 |

```text
worth = N + min(0.75, B + K + L + G + M + P + W), each by the weight of its band - E - D
share of the deficit removed = min(1, expected drop / (need - calm))
calm  = 0.45, or the need's `satisfied_at` while he is seeing to it
```

**Need curves and bands** (operator decisions, 2026-12-25 and 2026-12-26). Each need declares its pressure exponent (default 1.5) and its band; a Wilson profile may set its own exponent for a need (above: resistant, it rises later; below: sensitive). Bands: 1 body (hunger, thirst, sleep), 2 safety and well-being (comfort, boredom), 3 others and expression, 4 dreams. One rule weighs every reason, smoothly and never to nothing:

```text
weight(band) = 1 - 0.75 x strongest pressure in the bands below it
```

- A reason about a need takes the need's band; the other optional reasons take that of their term (`term_bands`, all 2 today); a reason may name its own.
- A need presses on the bands above by its whole pressure, or by at most its `presses` (boredom 0.25).
- Distress (the strongest emotion that does not widen reach) presses from band 2.
- A term with reasons of several bands weighs their average, the larger reasons counting for more. The cap applies before the weights.

Danger is no band: what an outing may cost him (weather, dark) is muted by 0.9 x the strongest body pressure and the harm an act may do him by 0.4 x, so a starving Wilson goes out in the rain readily but still weighs what he puts in his mouth. Effort is a cost. Immediate threat is its own regime and nothing mutes it.

**A sitting.** Having taken up an act for a need that declares `satisfied_at`, he goes on with it: that need asks down to `satisfied_at` instead of 0.45, and familiar ways of relieving it within `nearby_metres` are chosen before anything else, up to `in_a_row` acts. Going on needs only some worth, not the idle floor. Any other choice, or none, ends it. `DriveState` owns it and it is saved.

**Day and sleep.** `EnvironmentState.day_elapsed` is the time lived; content's `day` gives its length, its phases (with how dark each is) and `body_rate`. The phase always follows from the time, so one long step equals many short ones. An act may be `asleep`: only a bodily need puts him to it or takes him from it (immediate threat aside), needs rise by their `asleep_share` meanwhile, and a relief declared `per_second` comes as it goes on, so a broken night still rested him. An act's `daylight` says how much more or less it answers a need in each phase.

**Desperation** (operator decision, 2026-12-24): when the need that sets focus has no familiar solution, K keeps its whole weight; the other optional reasons keep that of their band, under the same cap. It has none when he has never felt it relieved **and** no routine or familiar option on offer carries it under N. An option with any D is excepted, so desperation never raises something he thinks dangerous.

Boredom is a need but sits with the optional reasons, so a bored, starving Wilson does not prefer a game to food. Attachment raises how readily he notices a thing, not its worth. Director bias uses P's budget.

## What now?

1. Keep candidates on open rungs (`BEHAVIORAL_MODEL.md` §11.3). If the last step taught him something and the goal is unresolved, compete only among ways to continue it (TACTICAL scope), at most three times in a row.
2. Drop candidates below the idle floor or below half of the best.
3. Pick a rung with weight `rung weight x best^3`, then a candidate inside it with weight `worth^3`.

**Merged values** (operator decision, 2026-12-24): within one term, reports of the same fact count once, at the strongest value; different facts add; the sum is bounded by the term's range. Two sources of one term therefore share its budget.

Choosing the rung first keeps many experiments from drowning a few routines. Each rung and candidate gets its own number from a keyed hash of `(run seed, decision number, key)`, so an unrelated candidate changes no other draw.

## Is this worth stopping for?

```text
switch if worth(best new) > worth(current, recomputed) + margin + progress cost x progress of current step
```

No draw, and whims do not take part. Options on closed rungs, and options worth less than the idle floor, never interrupt (operator decision, 2026-12-24). The switch waits for a safe point when `InterruptionClass` forbids stopping.

## Experience and emotion operations

```text
RecordExperience(perceived own outcome, felt relief/harm)   Wilson cognition
QueryExperience(action, participant kinds)
CuesFor / Teach / Predict / Chance                          see Learning
AppraiseEvidence(evidence, wants, beliefs, associations) -> EmotionImpact
ApplyEmotion / ExpireEmotions
```

Appraisals are a closed list: `harm_expected`, `goal_blocked_by_actor`, `goal_failed`, `lost_something_valued`, `better_than_expected`, `goal_reached_after_effort`, `suspected_of_taking`. `goal_blocked_by_actor` is raised only by another actor's act; his own try that came to nothing raises `goal_failed`, which content gives to another emotion than the one it feels about an actor (the study island: frustration, never anger). Responses are candidates from a closed list: `avoid`, `confront`, `repeat`, `celebrate`, `examine`, `dwell`. Each is scoped to the emotion's subject. When the subject has no body, an act content declares for that cause (`bodiless_causes`: `unseen_presence`, `nature`) answers instead. Such an act takes only the actor, is `expressive` and `at_range`, has no World effects and no `outcomes`, and is offered only while an emotion about its cause calls for it.

Content declares each emotion (`emotions`: fade, appraisals with base intensity and, where perceived events raise them, event ids and repetitions, responses with the intensity each needs, joy's reach shift), the responses an action can answer (`responses`) and how his body weakens (`weakenings`, each with an optional `recovery_per_second`, default half the body in one 600 s game day; the body recovers at the slowest rate declared, while no weakening need wears it and none is pressing). Nothing another actor holds or carries (`held_by`, `carried_by`) can be used: attempting and committing are refused for any participant in such hands, and Wilson is offered no act on a thing he believes is in them. The World effect `release_held` (`subject_role`: the holder) makes the holder drop what it has, where it is; an actor made to drop something acts again only after its longest act interval. Content also declares other actors' acts (`actors`, `DOMAIN_MODEL.md` §7), what an event tells whoever wonders about a cause (`means`: `taken`, `windfall`) and actions done without walking (`at_range`). A response is offered through the act: a called-for act gets the M term and needs no reach; acting it out spends it. While Wilson is afraid of a subject, acts involving it (except avoiding it) get the danger term with his fear. A strong emotion (>= 0.85) clears wants that answer no emotion. Weakening lowers vitality to a floor and never kills.

### Memory by likeness and the thought

```text
TakeMoments(step)                     emotions of 0.5 or more, with what they were about
Witness / Settle                      EpisodicMemoryService: keep, relive, fade, recall
Remember / Relive / Recall / Fade     EpisodeStore, Wilson cognition
UpdateThought                         ThoughtService, derived and never saved
```

- **What is kept.** Every strong emotion about something, good or bad, becomes an episode with a `memory`: the emotion, how strong it was, the harm, and the signature of the thing as Wilson believed it to be. The signature (`ThingLikeness`) is its individual, kind, form, material and their families, size, looks, qualities, features, state bands and general category. Looks are content (`looks` of the composition vocabulary, `DOMAIN_CATALOGS.md` §18).
- **Fading.** Strength halves with time. Detail goes in levels: all; without the individual and its state; only the families of its form and material, its looks, features and category; the one rarest characteristic. A thing with nothing else to tell it by keeps its kind, and being "any thing" never counts as likeness. Rarity is counted over what he knows. A memory below the forgetting line goes; a few very strong ones are `lasting` and stay, vague.
- **Recall.** Only what catches his eye is compared, a few things a step, and at most one memory answers: first what hurt him, then the strongest. A recall raises the same emotion about the look-alike (appraisal `reminded`, never declared by content) at the strength left times the likeness. It adds nothing else to a decision: the emotion's ordinary responses do the rest. Recalling restores some strength and never detail. Living the emotion again with the same thing, or with something like what it was (not merely like what is left of it), restores both.
- **Look-alikes.** An own act content marks with the response `examine` (and as `expressive`, so that it follows a feeling and is no experiment), from which no strong moment and no harm came, halves what that thing wakes from then on. The memory is untouched.
- **Responses.** `examine` (a closer look) and `dwell` (stay with it) join the closed list. A response may have an upper limit (`until`).
- **Born with.** A profile may declare `memories`: `{"like": {"look": "round"}, "emotion": "longing", "strength": 1.0}`. They start at the last level, are lasting, and never gain detail.
- **Traits.** `EpisodeMemory.pace()` is where a trait may later change how long good and bad memories last. It is 1 for everyone now.
- **Refusals teach.** After his own refused attempt he perceives the states of those things that handling or opening shows, so he learns that it is locked. Before that, a capability a hidden state takes away still looks present. While he believes a state that blocks a capability, no plan needs that capability of the thing (`BelievedRequirementEvaluator`). Any act he carries out with his hands on the thing tells him whether a state he believes still holds. When a state he believes of a thing changes, refusals about that thing lapse. A state no look can show is forgotten like a refusal, after `REFUSAL_STALE_SECONDS`, so it is never a ban.
- **The thought.** `Thought` is a record of ids he believes: what it is about, what he holds, intent, obstacle, what happened, emotion or need. It has a mode: `thinking`, `remembering` or `feeling`. While he is at the same act the id stays and the record only gains parts. An obstacle appears only when he believes that state; otherwise there is only `confusion`. It names no picture: `src/infrastructure/presentation` maps ids to pictures.

## Content by data

A new object, need, trait, emotion or action is content using a closed vocabulary; code changes only when the vocabulary needs a new word (worth terms, reach shifts, appraisals, responses, rungs, predicate grammar, World effects). Load validation rejects unknown tags, a need nothing can relieve, an action without a fallback outcome, an emotion without a fade and an `expressive` action without a pose.

## Immediate threat

```text
DetectImmediateThreat(PerceptionResult, WilsonBodyState)
GenerateDefensiveCandidates(...)
SelectFeasibleDefense(...)
```

Immediate threat is a separate regime with no worth scoring or draw, not an infinity-score contribution.

---

## Attention, line of thought and leisure

- **Order.** Act, visible end, reaction, decision, next act. `AttentionService` runs after perception, learning and appraisal and before the reconsideration gate, so a reaction already knows what was learned. While a moment (`AttentionStore`: watch, look, look around, or an emotion) lasts, no ordinary decision is taken and no act starts. A perceived threat drops all moments at once; whatever else would make him think again waits for the end of the moment, which always brings a new decision. Moments are counted in simulation time and never by a clip.
- **Length** follows the strength of the emotion raised, the profile's expressiveness and how hard the body presses. What means nothing gets only the short look.
- **Appraisals from what he sees happen.** An event marked `sudden` is appraised even when no act is named on it: `unexpected_change`, weaker each time he has seen it happen to that kind. A try of his that brought it about for the first time is `discovered`. `savoured` answers events content lists. A try that comes to nothing (the outcomes of the failure appraisals) counts in a row; success ends the row.
- **Vain tries** lower the bodily, boredom and curiosity reasons for the same act on the same thing, and that thing's promise as an answer to the need, so a look elsewhere can win.
- **Line of thought** is a worth reason (`Term.THREAD`, band 2, so it gives way to pressing needs). It is offered to candidates other sources already made, never makes one, and names what it holds on to (`same_thing`, `same_purpose`, `same_kind`, `nearby`). Mere interest and boredom also thin out with distance; needs do not.
- **Leisure.** Acts marked `leisure` and a stroll to somewhere he remembers are candidates of ordinary rank. Their worth grows with the time since the last and falls to nothing as any need presses.
- **Purpose** (`Purpose.of`) is derived from the strongest reason other than the line of thought. It is for the balloon and the trail, and decides nothing.

- **The look at how it ended** is earned: in full by a first try or a result he never saw, half when he had guessed it, by surprise otherwise. What went as it always does earns none and he goes straight on.
- **What does not occur to him** (`OfferLimits`, applied before the draw): a long walk without a reason (a body need of some strength, a work, something to get away from, a place he never saw), and the same act on the same things again right after a time that showed nothing new. A body need and a work are exempt from the second.
- **Acts** declare a `group` (senses, hit, handle, posture, voice, making), may be `quiet` (no answer from the thing is expected), and may say what they fit by `looks_fit`. On a thing that does not look fit an act is **odd**: it needs curiosity or boredom, ranks as a similar try, never interrupts, and at least nine other activities come between two.
- **In hand first** (`held_if` in an act's requirements): what has the named capability and is no part of something is taken up before `shake`, `sniff`, `lick` or `look_into`; anything else is handled where it is.
- **First encounter** (`FirstEncounter`). Near something of a kind he has not faced, the weighted share of its characteristics he never met decides: a little new, nothing; half new, he stops and looks (`notice`); nearly all new, it also stays on his mind for a while, and acts on it gain a bounded `Term.THREAD` reason, those of his senses first, then any one try. A pressing need or a threat ends it. What he sees from afar waits until he is near.

# 14. Projects

```text
QueryProjectOpportunities(...)
ValidateProjectContribution(...)
ApplyGroundedProjectProgress(...)
Complete/Pause/AbandonProject(...)
```

```text
QueryUnlockedProjects(Wilson knowledge, project definitions)        derived
NoticeExploration(perception, recorded lessons), then Consider()      -> ProjectIdea?  rare
ApplyProjectIdeaEvidence(own install, perceived outcome)            PROVEN | UNWORKABLE | SET_ASIDE | new guess
```

Unlock and idea rules are in `BEHAVIORAL_MODEL.md` §13; `ProjectIdea` is Wilson cognition state.

**The idea (implemented headless, `ProjectIdeaService`, #154; numbers in `GUARDS_AND_CALIBRATION.md` §11.13).**

- *Moments.* A thing he perceives for the first time, or a participant of a lesson with a new outcome. It is collected before he learns from the step and drawn after.
- *Draw.* Keyed by seed, decision, definition and thing. The thing must serve one of the definition's slots. No idea while one is in `HYPOTHESIS`, during the wait, about a definition already thought of (unless set aside) or instanced, or about a site assembly another definition already speaks for (instance or unlocked by need).
- *Guess.* For each slot, one feature drawn from those he perceives in the loose things he knows of and could take, leaving out what taking them requires. Slots installed by the same act share the guess, because what stays up is learned per act. With no such feature there is no idea.
- *Use.* The idea opens the project without `requires_known`. The work offer and the revival by a seen part take the guess in place of the slot's requirement. Whether the part stays up is still decided by the real requirement.
- *Evidence.* His install that visibly did not stay up changes that act's guess to one not tried, preferring what the part did not show, and counts. A part that stays up resets the count. Three in a row in `HYPOTHESIS` make it `UNWORKABLE`: the project is `ABANDONED`, is not revived, and the parts stay in the world. A whole stage standing makes it `PROVEN`, which is not given up.
- *Set aside.* With no try of it for a while a hypothesis becomes `SET_ASIDE`: it opens nothing and keeps no other idea away. A later moment with a thing that serves it brings it back with the same guesses.
- *Return.* An unworkable idea whose `requires_known` he later knows (and, with `serves`, whose need he has felt) becomes `LEARNED`: the project is offered by the real requirements and an abandoned work is taken up again.

**Unlock by need (implemented headless, `ProjectUnlock`, #154).** A project is unlocked when it `serves` a need, that need has been above 0.45 at least once (kept with his needs and saved), and every `requires_known` item `{action, event}` is known: the ledger holds that action raising that event, or a hunch of that action (not harm) weighs 0.50 or more, which is what strong starting knowledge is. A project that serves no need never unlocks this way; only an idea opens it. Nothing about the unlock is stored.

**Exposure (content, implemented headless).** `exposures: {need, condition, per_second, unless_capability}` makes a need rise at `per_second` times the current weather's condition value (0..1) unless a thing at his place has the capability and cannot be picked up, so a loose leaf does not shield him and a finished site does. It is World truth about his body, not belief. An optional positive `recover_per_second` makes the need fall while nothing exposes him to it (dry, or covered); it never falls while any exposure of that need is active, and the fastest declared recovery applies. Without it the need only falls through need reliefs.

**Work offer (implemented headless, `SiteProjectCandidateSource`, #154).** For each project in the store that is not abandoned, take the first stage with a slot Wilson believes empty. For each such slot and each thing he knows of that seems to satisfy it (not a site, not a part he believes is in place), offer the install act as an ordinary routine candidate with the shared gathering (`ActivityPlanner`: at most three fetches and one act), one part per act, at most four parts per slot and one offer per act and part. A shelved project is offered at half value; a completed one is offered again for any slot he sees empty, without taking the active post. While no project is active, each unlocked project offers its founding act (first stage), one definition per site assembly: the first of a kind always, another only while the need it answers still presses and none of its kind stands near him or is under way. No plan is stored: the next act is offered again at the next decision, so hunger, thirst or a threat interrupt it by ordinary rules. Value is in `GUARDS_AND_CALIBRATION.md` §11.10.

**Identity and record.** A work is its definition plus an ordinal; lookups go by site. Its record names the requirements he last knew to be met by word and name (`part:<slot>`; `part` is the only word yet).

**What a finished site does (`SiteFunctions`).** Content gives an assembly `functions`, a closed list, in force while every essential part is there and derived from the parts each time. `rests`: sleep within its `metres` relieves `factor` times as much, and he walks up to `draws` metres to sleep at one he believes finished. `dries`: for what hangs from it or lies on it, how much each named composition effect tells (faster drying, slower rot).

**Progress (implemented headless, `SiteProjectProgressService`).** Wilson's own committed install at a site with no instance starts the first unlocked project of that assembly; this also adopts a site whose first parts he set before the project unlocked. An active project whose essential slots are all filled is completed. Another actor's act does neither.

**Interest and lifecycle (implemented headless, #154).** Site projects only; numbers in `GUARDS_AND_CALIBRATION.md` §11.11.

- The project he works on is the active one: founding or adopting it, choosing its offer while shelved (at selection), or his own install at its site. Whatever was active is shelved.
- Each part he sets adds interest and restarts the grace; a completed project takes the gain but stays completed. His install that visibly does not stay, and each part he now believes gone from a slot, take some away. A loss he has not seen changes nothing.
- Without a part, interest fades after a grace, active and shelved alike. An active project that falls below the shelving line is shelved; any unfinished project at zero is abandoned; a completed one stays completed. The picture and the statistics tell an active one as "set aside" once the grace is over. More than two shelved abandons the least interesting.
- Coming back revives: he has been away from the site, and now has it and a thing that serves an empty slot of the current stage in view. Interest rises to the revival value, at most once per wait. With no active project it becomes the active one, otherwise an abandoned one becomes shelved; a completed one stays completed. Staying beside the site never revives.

**What disturbs a work (implemented headless, #154).** The same World rules as everywhere; numbers in `GUARDS_AND_CALIBRATION.md` §11.12.

- Weather wears a part and a relation failure removes its `attached_to`; the part is a loose thing again where the site is. The generated install act takes those failure thresholds into its first outcome, so a part already worn past one visibly does not stay up.
- Another actor whose act declares `takes_attached` takes loose things first, then installed parts, rarely (`DOMAIN_MODEL.md` §7). Tools are unchanged.
- Wilson knows of a loss only when he sees the slot empty. Then the interest and setback of the previous paragraphs apply.
- A site of a project he has not abandoned counts as pursued, so a taking he sees raises the content's `lost_something_valued` and `goal_blocked_by_actor` about the taker, with the usual responses.
- A loss whose taking he did not see raises a guess about the site (`DOMAIN_EPISTEMIC_INVESTIGATION.md` §12).
- When a site project is whole, or whole again, `goal_reached_after_effort` is raised about the site, by the parts it took and what set it back; both counts then start over. Redoing the work and giving up need no rule: the empty slot is offered again and blows lower interest.

Project metadata/lifecycle is owner state; physical structure truth remains World-owned.

Canonical flow:

```text
project opportunity
→ normal candidate competition
→ action
→ World commit/outcome
→ project validates grounded consequence
→ project owner mutation
```

---

# 15. Environment, protection and hazards

## Protection/exposure

```text
DeriveProtectionProjections(...)
ResolveExposure(...)
ExplainProtectionProjection(...)
ExplainExposureResult(...)
```

## Environmental response

```text
QueryApplicableEnvironmentalResponses(...)
ResolveEnvironmentalResponse(candidate, elapsed, RandomSource?)
→ WorldMutationPlan | EnvironmentalProcessPlan
```

## World rule evaluation (#131; partly implemented)

One World advance runs these stages once, in this order. It extends the order already used by `EnvironmentWorldAdvanceService`.

```text
1. weather progression (yields segments of constant conditions)
2. gradual rules, per segment: environmental responses, dynamic processes, renewal
3. threshold rules: transformation, by-product/creation, destruction, relation failure
4. assembly consequences of stage 3 (slot lost, break-apart)
5. derived invalidation, then semantic events
```

- **Stable order:** inside a stage, rules run by rule id, then subjects by entity id. Insertion order never matters.
- **One pass:** stage 3 runs once. An entity transforms at most once per pass; an entity created in a pass is evaluated from the next advance. A chain therefore takes several advances and cannot loop inside one.
- **Partition invariance:** a long advance must equal many short ones. A rule that can cross a threshold mid-segment splits the segment at the crossing (renewal already does this per gained unit).
- **Actor interactions** commit through the action path, not in this pass; their threshold consequences are seen by the next pass.

Determinism and restore:

- chance is keyed hashing of `(run seed, rule id, subject id, window index)`, never a shared random stream; this requires a persisted run seed, which does not exist;
- durable state is entity definition id, property overrides, quantity, lifecycle and relations. Rule progress and window index are property overrides, not service fields;
- ids of created entities derive from `(source id, rule id, per-source counter)`, so replay creates the same ids;
- saves carry content ids; renaming or removing a definition needs a migration record.

Anti-cycle and accumulation checks, run at content load or by the derived graph report:

| Check | Rejects or flags |
|---|---|
| transformation cycle that increases quantity, nutrition or mass | reject |
| transformation path that resets freshness, wear or progress back to a better value without consuming something | reject |
| `SCALE` factor above 1 | reject |
| creation rule without a population cap per source and per place | reject |
| two rules writing the same property in opposite directions | flag |
| capability with no consumer and not marked reserved; unsatisfiable requirement; isolated object | flag |

Of these, content load enforces the `SCALE` factor (#150). The two transformation-cycle checks are not evaluated: content cannot yet say which properties are nutrition, mass, freshness, wear or progress, which direction is better, or what a change consumes (#155).

Bounded effects do not bound chains, so each new rule also needs a long-run accumulation scenario test.

## Dynamic processes/hazards

```text
AdvanceDynamicProcess(...)
DeriveHazardProjection(...)
DerivePerceivedThreat(...)
QueryInterventionWindow(...)
```

Invariant:

```text
committed process != committed future collision victim/result
```

Wilson emergency decisions consume perceived threat only.

## Quantity replenishment / renewal (World)

```text
AdvanceQuantityReplenishment(elapsed, conditions) -> whole-unit quantity changes + progress/counter overrides
```

One rule family serves every renewable (#128). Each `QuantityReplenishmentDefinition` authors:

| Field | Meaning |
|---|---|
| capacity, progress properties | members are the ACTIVE entities that have the capacity property (instance or definition value) |
| `required_capability` | optional selector that narrows the members |
| `seconds_empty_to_full` | base rate |
| `scarcity_threshold`, `max_multiplier` | bounded boost from this definition's own total stock / total capacity |
| `conditions` | `RenewalCondition(condition_id, factor_without, factor_with)` over environment magnitudes: `(0, 1)` requires, `(1, 2)` speeds up, `(1, 0)` harms |
| `requirement` | predicate on the member (role `subject`); unmet means no progress |
| partner relation type + requirement | some live object of an outgoing relation must meet the predicate (role `partner`) |
| `chance`, counter property | each completed unit of progress is one keyed attempt `(run seed, attempt number, rule id, entity id)` |

Content packs declare rules under `renewals` (field names as above; `conditions` entries are `condition`, `without`, `with`; `partner` is `relation` and `requirement`). The loader rejects unknown fields and out-of-range values; sealing rejects non-numeric state properties, unprovided conditions, and requirements about any role other than the rule's single subject.

Contract:

- Stock stays in `EntityInstance.quantity`; capacity, partial progress in `[0, 1)` and the attempt counter are World properties and persist through the snapshot path.
- Each definition is its own scarcity pool. An entity has one stock, so the first definition by id that selects it owns it; later ones are reported as diagnostics.
- A condition or gate can stop renewal, never remove stock. Progress is kept while stopped and reset when the stock is full.
- Renewal never reads Wilson state, perception or beliefs. A quantity change is emitted only when a whole unit is gained; stock never exceeds capacity.
- Runs once per weather segment with that segment's conditions, after that segment's environmental responses; for the last segment, after dynamic processes. Sealing content rejects a condition that no weather regime provides.
- Advance is partition-invariant for elapsed time, weather and chance. Hidden renewal changes World truth only; Wilson's beliefs change solely through perceptual evidence on re-access.

Current limits:

- a `requirement` on a property that another gradual rule changes is read once per segment; the segment is not split where the property crosses the threshold;
- conditions ignore shelter/exposure;
- renewal adds quantity to an existing entity; new physical objects come from by-products (`DOMAIN_MODEL.md` §12) or growth.

## Seeded growth (World)

Content declares rules under `growth` (#151). While a host qualifies, progress accumulates; each completed attempt may create one `product` entity in the host's place, with `product --relation--> host`.

| Field | Meaning |
|---|---|
| `product` | entity definition to create |
| `required_capability` | selects the hosts |
| `progress_property`, `seconds_per_attempt` | progress in `[0, 1)` kept on the host |
| `requirement`, `conditions` | as in renewal: predicate on role `subject`; factors over environment magnitudes |
| `chance`, `cycle_property` | keyed attempt `(run seed, attempt number, rule id, host id)` |
| `relation` | relation type from the product to its host |
| `max_per_host`, `max_per_place` | both required, whole, within `[1, 64]` |

- Hosts run in entity id order, rules in rule id order. Ids derive from `(host id, rule id, index)` and are never reused, so a replay creates the same ids.
- `max_per_host` counts live products related to the host; `max_per_place` counts live products of that definition in the place, wherever they came from, including picked ones that stayed there.
- With `falls: {event, within, hangs}` the product hangs first, up to `hangs` for each host, by the rule's `relation` (`hangs_from`). When that many hang, a completed attempt sends the oldest down as the new one takes its place. Hanging things count toward no cap; what lies on the ground does. Nothing more is saved: the relation is the state.
- An unmet requirement keeps progress. At a cap the host does not progress, and progress is reset.
- Runs once per weather segment, after renewal. A created thing is evaluated from the next advance. Advance is partition-invariant for elapsed time, weather and chance; a requirement on a property that another gradual rule changes has the same limit as renewal.
- Creation and destruction are `SemanticChange` invalidations, not events: Wilson finds new things by sight.

## Composition rules (World; headless)

`InteractionReactor` carries out the rules of `DOMAIN_CATALOGS.md` §18. It decides; `DefaultWorldCommandPort` changes the World (`change_state`, `transfer_state`, `split_subject`, `become_subject`, `strip_subject`, `remove_subject`), within bounds and atomically.

- **Two points in a step.** After the weather has advanced: the stimuli that waited, then the slow changes. After an act's outcome is committed (Wilson's or another actor's): what its events set off, in the same step and before perception.
- **Chains.** What an effect or a newly entered band sets off waits for the next step, so a chain goes one link a step and can be watched. At most 32 stimuli are delivered in a step (`STIMULI_PER_STEP`); the rest wait in order and none is lost.
- **Slow changes** (rain, drying, water passing) reach a tenth of the things each step (`StimulusStore.SLOW_GROUPS`), with the whole time and weather since that thing's last turn. The group comes from the entity id, so creation order changes nothing.
- **Exposure** goes through `ExposureResolver` when the stimulus names a protection: protection rules, what lies over the thing and the roof of the place all count. What lies in an open thing is exposed like any other. In a closed one, or in anything inside a closed one, only the share the stimulus declares (`into_closed`) arrives: no rain, and a quarter of the drying. It still exchanges with what holds it. A holder not described by parts counts as closed.
- **Contact** is a relation with the `touches` trait. Two things in contact move toward the level both would share, weighted by what each can hold; what one loses the other gains. Below a difference of 0.0001 (`SETTLED_DIFFERENCE`) they rest.
- **Leaving settled things out** must give exactly the result of doing all of them (`RecomputeShortcuts`).
- **Owner.** `StimulusStore` holds what is still to happen (waiting stimuli, owed time and weather, the turn that keys the draws) and is saved. Contacts and groups are rebuilt; within a run only what the change logs of the entity and relation stores name is worked out again (`ChangeLog`), and everything when a log no longer reaches back far enough.

- **Coming down, flying off, hitting back.** `ComingDown` serves growth and the rules alike. `let_fall` lets each thing that is `loose` on the receiver go by a keyed chance (`share` × strength × 0.5 to 1 by weight); `move` sends the receiver away from whoever did it, further the rounder and lighter it is; `strike_back` gives the doer the blow. Whoever stands under what comes down is hit by a keyed chance. There is no physics: end points are drawn, once, at the commit.
- **A number read from the parts.** `unsteadiness` (0 to 1, `ObjectComposition.number`) is a property the parts give when nobody authored it: rolling and long forms sway, flat ones lie well, limp ones stay. Outcome odds may name it. Balancing uses it, with wetness and contents: the thing slips off (`slipped_off`), leaves his hand, and rules on the stimulus `dropped` say whether it rolls away or finds his toes; `fall` may break it.
- **Mishaps.** An event declared `mishap` ends an own act badly. What else changed in that step is not something he was after, so it raises neither pride nor discovery and the row of tries goes on.
- **A blow** is an ordinary event (`knocks` in content) with the one hit as `target` and the thing as `source`. Its force is weight (at most 1) × hardness. `BodyWeakeningService.apply_blows` takes the vitality. A blow brought on by his own act is part of that act's harm, so the act teaches it; one out of nowhere is suffered.
- **`WorldEvent.details`** (material, form, size, `onto`, and `force` for a blow) describe such an event for sound and picture. The mind never reads them.

---

- **What a rule does to him.** Next to its effects on the thing a rule may list `wilson`: body effects (`hurt`, `sicken`, `taste`, `wet`, `throw_down`, `startle`, `soothe`, `need`) that reach whoever did the act. `throw_down` cuts the act short. The World says what his body took; `FeltEquation` alone turns it into feelings, with how much it surprised him, his state and who did it, from the `feelings` table of the content.
- **Stimuli an act sends.** Besides blows: `taste`, `sniff`, `touch`, `slap`, `load` (his weight on it), `worn` (it on him) and `recoil` (the tool in his hand). An act with several stimuli gets several answers; which act it was no rule asks.
- **Rare results.** A rule or an outcome may be `rare` instead of having a `chance`: a base, a raised one while its cause holds (a blow far beyond what the thing bears, the weaker tool, something hanging, something behind, a state), at most 0.25. `RareLuck` lets each kind come once a day and one costly one a day, and none that costs a thing he has no other of nearby, or while his body is in need. The event carries `rare_id`; the mind does not read it.
- **The page.** `InteractionMatrix` works out from loaded content, with these same rules, what each act does to each thing, and flags what is missing; `tools/content/interaction_matrix.gd` writes it as a page. The count of each flag may only shrink (`tests/architecture/interaction_flags.json`).

---

## Happenings and hands (World)

- **Happenings.** An event whose definition says it `unfolds` for some seconds is committed like any other; `HappeningStore` then holds the thing until that time is over. No act with that thing starts meanwhile. A thing that comes loose may fall: its landing point is a keyed draw around its source, fixed at the commit. The picture shows the way there inside the window and decides nothing. Saved exactly, halfway included.
- **Hands.** Content gives the room (`hands`) and what takes two (the `bulky` affordance, derived from size, form and weight). The command port refuses to give him more than fits. The step executor puts something down first (`put_down`, an ordinary act marked `aside`): never what the plan still needs. Things of no use to the last few activities are put down too. A thing put down lies beside him, and he remembers it there. Without `hands` in content nothing changes. Something worn or carried in a container would be another relation with its own room.

# 16. Player / Director / run lifecycle

## Player intervention

```text
ValidateIntervention(...)
ApplyInterventionTransaction(...)
```

Physical intervention mutates World through explicit validated operations. Wilson psychology changes only through perception/evidence.

Suggestion:

```text
SuggestionSignal → bounded candidate contribution → ordinary selection/validation
```

## Director

```text
EvaluateDirectedEventEligibility(...)
Open/advance/expire DirectorOpportunity(...)
```

Use `DirectedEventDefinition/Instance` for Director-owned lifecycle; use `EventDefinition/WorldEvent` for ordinary occurrence/perception semantics.

## Run lifecycle

```text
StartRun
Resurrect
EndRun
OfflineCatchUp
Save / Load / Rebuild
```

Lifecycle orchestration coordinates owner-local operations in deterministic order; it does not create a second authority store.

---

# 17. Persistence/reconstruction operations

Persist causes and minimal active lifecycle state; reconstruct derived indexes/projections/caches.

Current structural baseline proves reconstruction of:

```text
entities / property overrides
qualified World relations
Wilson coarse PlaceId
BeliefStore typed claims
CurrentIntention
ActionExecution pre/post commit and terminal state
```

and rebuilds relation/epistemic/physical projections as required.

Exact schema versions are implementation status, not domain semantics; see `DISCOVERY_STATUS.md`.

---

# 18. Diagnostics/explainability

Important operations should expose bounded diagnostics/provenance where decisions/derivations are nontrivial:

```text
ExplainEffectiveProperty
ExplainAssemblyValidity
ExplainAttemptability
ExplainPredicateFailure
ExplainPerceptionAccess
ExplainBeliefRevision
ExplainExpectationMismatch
ExplainCausalHypothesis
ExplainCandidateEvaluation
ExplainSelectedIntention
ExplainWorldCommit
```

Diagnostics never gain mutation authority.

---

# 19. Operation admission rule

Before adding a public operation, ask:

1. Is it owner-local mutation or a pure derivation/query?
2. Can an existing operation accept a new property/capability/relation/typed claim/content definition instead?
3. Does it preserve World/observation/belief separation?
4. Is discovery bounded and stably ordered?
5. Does it preserve committed causality and persistence reconstruction?
6. Does a representative system/scenario actually require it?

Avoid scene-specific APIs, global scanners, generic mutation buses and duplicate authority surfaces.
