# Epistemic Investigation Domain

## Status and purpose

This document is the canonical language-neutral appendix for bounded Wilson-relative anomaly/investigation reasoning.

It formalizes:

1. negative evidence requires sufficient observation coverage;
2. related observations may form a bounded temporary investigation context;
3. causal hypotheses remain Wilson-relative and explainable;
4. causal opportunity reasoning uses Wilson-known/perceived context, never omniscient history;
5. investigation tactics may be valuable for information/discrimination as well as material progress.

It introduces no new state-owning system. Durable belief identity follows the typed `EpistemicClaim` model in `DOMAIN_MODEL.md` / `DOMAIN_VOCABULARY.md`.

## Remembered empty quantities (checking old food)

A quantity belief of zero is Wilson's remembered expectation, not current World truth. Its age (`BeliefEntry.observed_age`) is reset by new evidence and by an in-view refresh, and advances with elapsed time otherwise. After `BeliefStore.EMPTY_STALE_SECONDS` without perception the expectation is `STALE_EMPTY`: a remembered-empty source is then offered only as a fallback when no stocked-or-unknown source exists, and it still counts as known food for the investigation fallback. The crossing into `STALE_EMPTY` is reported once as a periodic reconsideration. Aging uses only Wilson-owned beliefs and perception access; it never reads World quantity.

---

## Last-seen location and searching (#133; headless only)

**State.** A location claim is an ordinary `RELATION` belief (`at_place`, `inside`, `on_top_of`, `held_by`, `carried_by` or `attached_to`) with its observed age. Each subject has at most one current location claim; newer accessible evidence replaces it. No new store, no World mirror. It persists with `BeliefStore`; the number kept is bounded (`GUARDS_AND_CALIBRATION.md` §11.1).

```text
RememberLocation(subject, location, evidence)      written only from perception; resets age
QueryLastSeen(subject) -> location, age, status    KNOWN | MISSING | UNKNOWN
MarkNotThere(subject, ObservationCoverage)         KNOWN -> MISSING
DeriveSearchPlaces(subject) -> Place[]             bounded, stably ordered
```

**Use.** The location gives the believed distance for effort and where to go. A thing moved while Wilson was away keeps its old claim: he goes to the old place.

**Not there.** When Wilson is at the location with enough coverage for that subject and does not perceive it, the claim becomes `MISSING`. The old place is kept as the search origin, and an expectation mismatch triggers reconsideration. Closed or occluded places give no coverage of their inside, so they contradict nothing.

**Searching.** "Search this place for X" is an ordinary candidate, one place per step. Places come from Wilson's memory only: around the last-seen place, containers there, places where that kind was seen, and places tied to a suspected taker. Its value is what he wants X for (N or L) plus curiosity about unsearched places, minus effort. A searched place is no longer unknown, so the worth falls and the search ends by itself; at most four places per search, kept in bounded continuation context. A search that stops may leave a want "find X".

**Dispositions** (no new trait; scene 41, "The Thing Is Gone"):

| Wilson | Difference comes from |
|---|---|
| curious | higher curiosity value, searches more places |
| gives up fast | low curiosity, need pressure reduces optional worth |
| low presence belief | unknown ordinary cause; blames nobody without evidence |
| high presence belief | suspects Gerald or the unseen presence at once (`BEHAVIORAL_MODEL.md` §16-17) |

Finding X later (perception) restores `KNOWN` and may revise the attribution.

**Acceptance:** nothing hidden is read; a moved object is sought at the old place; no `MISSING` without coverage; a search always terminates; restore mid-search keeps the claims; two dispositions search different numbers of places with the same seed; a second object type needs no code.

As built:

- `MISSING` is a flag on the location `BeliefEntry`, next to the searched places; both persist and a new sighting clears them.
- `LocationPerceptionSource` writes claims only for subjects the passive source already perceives, and derives coverage from where Wilson is and what he sees: his place (`HIGH`), what a seen thing holds or carries (`HIGH`), the inside of a seen open container (`EXHAUSTIVE_FOR_QUERY`) or closed one (`LOW`). Only `HIGH` or better contradicts.
- "Around" the last-seen location is the place it is believed to be at, then containers and other things remembered there. "That kind" is anything with every tag Wilson believes the subject has.
- Passive looking never counts as searching. Whoever runs a search step calls `SearchCandidateSource.record_outcome` when it ends, arrived or not.

Open: whether age alone lowers confidence in a location (it does not yet). Suspicion (§12) now supplies the suspects; nothing executes a search yet.

A remembered empty source (above) is sometimes peeked at when it is clearly nearer (at most half the believed distance) than every stocked one, more often when tired (`RememberedSourcePeek`, #111; headless only). One keyed roll per observation of the source.

# 1. Core invariant

```text
actual cause
!= current authoritative World result
!= Wilson observation/evidence
!= Wilson belief
!= Wilson causal attribution
```

Player-private intent and unobserved authoritative provenance never enter Wilson cognition directly.

---

# 2. Typed claim patterns

Investigation operates over typed Wilson-relative claims/patterns rather than arbitrary `predicate + Variant arguments` identity.

Current durable claim families are:

```text
PROPERTY(subject, PropertyId, PropertyValue)
RELATION(subject, RelationTypeId, object)
EVENT(subject, EventDefinitionId, perceived_role)
```

Investigation may use **patterns over these typed families**, for example:

```text
RelationClaimPattern(item?, inside, storage)
PropertyClaimPattern(target, structural_integrity, expected range)
EventClaimPattern(subject?, object_moved, target)
```

A pattern is derived/query syntax, not a durable belief identity by itself.

Causal hypotheses are also derived working projections by default. Do not add a persistent `CAUSAL` claim kind merely because an investigation needs temporary cause comparison; promote a new typed claim family only if representative behavior requires durable causal belief with stable semantics.

---

# 3. ObservationCoverage

Non-observation is not automatically evidence of absence.

```text
ObservationCoverage
  scope: DomainSubjectRef / bounded claim-query scope
  modality
  coverage_class: LOW | MEDIUM | HIGH | EXHAUSTIVE_FOR_QUERY
  claim_pattern?
  diagnostics
```

Examples:

```text
quick glance into cluttered storage
→ LOW/MEDIUM

careful inspection of a small open container for a rope-sized item
→ EXHAUSTIVE_FOR_QUERY
```

Only sufficient coverage may produce strong contradiction/negative evidence for claims such as:

```text
RelationClaim(item, inside, container)
RelationClaim(item, expected_at, place)
RelationClaim(component, attached_to, host)
```

Coverage is derived and normally not persisted.

---

# 4. ExpectationMismatch

Expectation comparison preserves what was expected and why current evidence conflicts.

```text
ExpectationMismatch
  expected_claim / typed claim pattern
  expectation_confidence
  observed_evidence_refs
  observation_coverage_ref?
  mismatch_kind
  mismatch_strength
```

Typical kinds:

```text
EXPECTED_PRESENT_BUT_ABSENT
EXPECTED_ABSENT_BUT_PRESENT
EXPECTED_VALUE_DIFFERENT
EXPECTED_RELATION_DIFFERENT
EXPECTED_EVENT_DID_NOT_OCCUR
UNEXPECTED_EVENT_OCCURRED
```

Mismatch is derived evidence for salience/investigation, not durable memory by itself.

---

# 5. InvestigationContext

A bounded working context groups related observations around one unresolved problem.

```text
InvestigationContext
  investigation_id
  subject/problem claim pattern
  originating expectation refs
  collected evidence refs
  active hypotheses
  unresolved questions
  recent tactic signatures
  opened_at
  bounded expiration/completion policy
```

It is temporary working/continuation state, not a global suspicion store or new psychological primitive.

Example problems:

```text
missing storage materials
repeated fire failures
animal disappearance
unexpected object relocation
shelter damage of unclear cause
food repeatedly disappearing
```

It may end when cause becomes sufficiently resolved, material goal is recovered, Wilson abandons/suspends it, context expires/consolidates or stronger priorities intervene.

---

# 6. AnomalyPattern

Multiple evidence items may produce a derived pattern summary.

```text
AnomalyPattern
  evidence_refs
  bounded semantic features
  support quality
```

Possible features:

```text
repetition band
same subject/category/place family
destination diversity
personal-salience targeting
physical-direction consistency
known-actor compatibility
similarity to selected prior episodes
```

Do not persist arbitrary pattern objects indefinitely. Durable consequences belong in existing cognition owners if normal learning admits them.

---

# 7. CausalHypothesis

Causal attribution remains inspectable and Wilson-relative.

```text
CausalHypothesis
  cause_class
  subject_ref?
  supporting_evidence_refs
  opposing_evidence_refs
  prior_support
  current_support
  unresolved_conflicts
```

Canonical broad cause classes:

```text
SELF
KNOWN_ACTOR
NATURAL_PROCESS
UNKNOWN_ORDINARY_CAUSE
UNSEEN_PRESENCE
```

`current_support` is not authoritative probability of truth. It is bounded Wilson-relative interpretation.

Presence receives no hidden architectural bonus; it wins only when Wilson-accessible evidence/history supports it comparatively.

---

# 8. PerceivedCausalOpportunity

A hypothesis may require asking whether the candidate cause could plausibly have acted.

```text
PerceivedCausalOpportunity
  hypothesis
  relevant time window
  known access plausibility
  known capability plausibility
  known presence/proximity evidence
  diagnostics
```

All inputs are Wilson-known/perceived claims/history.

Forbidden inputs unless first converted into accessible evidence:

```text
omniscient actor logs
private intervention provenance
unobserved World history
player intent
hidden exact physical opportunity
```

---

# 9. Causal support dimensions

Hypothesis comparison may combine bounded contributions such as:

```text
prior plausibility
pattern fit
physical explanation fit as Wilson understands it
perceived causal opportunity
personal/semantic targeting fit
history similarity
contradictory evidence
explanation-complexity penalty
```

No one contribution is infinite/authoritative.

---

# 10. Investigation tactics and information value

A tactic may be worthwhile because it distinguishes hypotheses.

```text
InvestigationTacticEvaluation
  immediate goal value
  expected information gain
  hypothesis discrimination value
  effort
  perceived risk
  interruption cost
  repetition penalty
```

Examples:

```text
search beside storage
→ distinguishes local spill from relocation

inspect tracks
→ may support/oppose known actor

check personally meaningful location
→ may distinguish random displacement from targeting
```

Exact Bayesian machinery is not required; bounded semantic estimates with provenance are sufficient.

---

# 11. Evidence diversity and saturation

Evidence novelty/diversity matters separately from repetition count.

```text
same evidence pattern repeated
→ diminishing marginal update

new independent/discriminating evidence
→ potentially stronger update
```

This applies to belief confidence, Presence belief/trust, association/habit learning and episode admission as appropriate.

Strong contradiction must remain capable of revising saturated beliefs.

---

# 12. Presence relationship semantics

Presence dimensions remain independent.

One investigation may validly yield:

```text
presence_belief ↑
trust ↓
```

because Wilson has more evidence an unseen agent exists while perceiving the consequences as harmful/frustrating.

No special sabotage relationship state is required.

### Suspicion (decided 2026-12-24 by the operator; implemented headless)

Wilson may hold a weak causal hypothesis about who did something. `SuspicionStore` (Wilson cognition) keeps at most eight hunches, one per thing, and at most four actors he has seen act. `SuspicionService` forms and revises them from what he perceives and remembers only.

| Anomaly | Opens when | Candidates |
|---|---|---|
| `missing` | a thing he believes has a use is not where he remembers it | self, each actor he has seen act, nature, the unseen presence, "don't know" |
| `loss` | he sees a site of his project short of a part and did not see it taken (about the site; implemented headless, #154) | as `missing` |
| `windfall` | an event with `unexplained_gain` and no perceived actor, or an act of his own pays off unexpectedly | self (own act only), nature, the unseen presence, "don't know" |

- One candidate is drawn once, weighted, keyed by run seed, thing and hunch number. Its confidence is its share of the total weight. "Don't know" is always a candidate.
- The unseen presence is a candidate only from `presence_belief` 0.25.
- Seeing another actor do an act whose event has `takes_target` settles it (confidence 1). Seeing the thing held by someone else settles it on that holder; seeing it anywhere else removes the hunch.
- Blaming the presence raises `presence_belief` at the chosen profile's rate; trust moves up for a windfall and down for a loss. An undone hunch takes back half the belief step.
- A known-actor hunch is a suspect for the search for that thing.
- A `missing` hunch that newly blames a known actor or the unseen presence, without his having seen the act (drawn, or the thing found in someone's hands), is appraised once as `suspected_of_taking`. Undoing the hunch raises and refreshes nothing; it leaves no association with the suspect. Anger at the presence has no individual, so no act with a target takes it; an act content declares for that bodiless cause does (`DOMAIN_OPERATIONS.md` §13), such as shouting at the sky. It reveals no player and teaches nothing about the presence.
- There is no candidate for the player. Fervour is the profile's starting `presence_belief` and growth rate, not a trait.

The event traits `takes_target` and `unexplained_gain` are authored content. Owner of the behaviour: `BEHAVIORAL_MODEL.md` §16–17; numbers: `GUARDS_AND_CALIBRATION.md` §11.8.

---

# 13. Persistence

Normally persist only admitted durable owner outcomes:

```text
BeliefEntry changes
Association changes
Habit changes
selected Episodes
Presence relationship changes
World state
```

Normally derive/reconstruct:

```text
ObservationCoverage
ExpectationMismatch
AnomalyPattern
PerceivedCausalOpportunity
CausalHypothesis working set
InvestigationTacticEvaluation
```

`InvestigationContext` may be minimal resumable continuation state or reconstructed from current/suspended intention plus bounded recent evidence. Do not promote every anomaly into permanent cognition.

---

# 14. Debug/explainability

Useful diagnostics:

```text
ExplainExpectationMismatch
ExplainNegativeEvidence
ExplainInvestigationEvidence
ExplainCausalHypothesis
ExplainAttributionSelection
ExplainInvestigationTactic
```

A trace must explain Wilson's mistaken attribution without exposing hidden player/World truth as a cognition input.

---

# 15. Anti-patterns

Do not introduce:

```text
player_caused_this=true inside Wilson cognition
universal suspicion meter
persistent investigation object for every anomaly
Presence hypothesis always winning with hidden bonus
not_seen = absent without coverage
omniscient actor-opportunity lookup for Wilson
LLM-generated unrestricted new cause classes
arbitrary predicate/argument belief identity
```

---

# 16. Regression target

`Sabotaged Storage` and related scenes should permit:

```text
same authoritative current World result
+ different Wilson-accessible histories/evidence
→ different plausible causal interpretations
```

while preserving actual cause separately and keeping all persistent cognition changes grounded in typed claims/evidence/owner-local learning.

**Result: PASS as a domain contract; concrete full investigation runtime remains system breadth, not unfinished structural foundation.**
