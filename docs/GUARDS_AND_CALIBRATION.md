# Guards, Stability and Bounded Self-Calibration

## Status and purpose

This document defines architectural and behavioral guardrails that keep Wilson Shipwrecked stable over long-running autonomous simulation without flattening personality, history, risk or emergent stories.

It builds on `ARCHITECTURE.md`, `STATE_REQUIREMENTS.md`, `BEHAVIORAL_MODEL.md` and `SCENE_VALIDATION.md`.

The central principle is:

> Self-calibration may stabilize opportunity and competition, but must not rewrite Wilson, world truth or history merely to force target metrics.

The intended result is **bounded homeostasis**, not opaque adaptive difficulty or an online learning system with unrestricted authority.

---

# 1. Guard taxonomy

Use four distinct layers of protection.

## 1.1 Domain invariants

Hard correctness constraints that must never be violated.

Examples:

- normalized values remain inside their declared domains;
- quantities cannot become negative unless the domain explicitly supports debt;
- probabilities/weights cannot become NaN/Infinity;
- invalid physical actions never execute;
- an entity cannot be simultaneously in mutually exclusive authoritative states;
- no offline catch-up death;
- LLM output cannot bypass authoritative validation;
- resurrection rules remain authoritative and cannot be overwritten by psychological update logic.

These are not balance knobs. Violations are bugs.

## 1.2 Local behavioral guards

Each mutable behavioral concept limits its own growth, decay and contribution.

Examples:

- bounded association values;
- diminishing returns on attachment reinforcement;
- bounded habit contribution;
- confidence saturation;
- dependency gain caps;
- finite emotional duration;
- project continuation bias caps.

These protect one subsystem from becoming numerically explosive.

## 1.3 Cross-system guards

Prevent positive feedback loops involving multiple valid systems.

Examples:

```text
likes rock
→ chooses rock
→ habit strengthens
→ chooses rock more
→ attachment strengthens
→ chooses rock forever
```

or:

```text
player helps
→ dependency rises
→ Wilson waits
→ player helps because Wilson waits
→ dependency rises further
```

Cross-system guards limit monopoly without pretending the underlying history did not occur.

## 1.4 Population / simulation health guards

Measured over long windows and many seeds.

These do not directly alter Wilson state. They detect unhealthy emergent distributions such as:

- one intention family occupying most waking time;
- zero project completion;
- excessive death frequency;
- no experimentation;
- excessive experimentation;
- rare-event starvation;
- runaway dependence;
- permanent idle loops;
- memory growth without bound.

They are primarily development-time calibration signals. A restricted subset may drive bounded runtime pressure adjustments.

---

# 2. General numerical policy

## 2.1 Prefer naturally bounded domains

Where a concept is semantically normalized, define a hard valid range.

Current examples:

```text
association.valence   [-1, +1]
association.attachment [0, 1]
presence_belief        [0, 1]
trust                  [-1, +1]
dependency             [0, 1]
belief confidence      [0, 1]
habit strength          [0, 1]
traits                  bounded canonical ranges
```

Values must never rely on an eventual downstream clamp to remain valid.

Updates themselves should respect the domain.

## 2.2 Use saturation rather than linear accumulation

Repeated identical evidence should produce diminishing changes.

Conceptually:

```text
remaining headroom = max - current
update = evidence_strength × learning_rate × remaining_headroom
```

The exact formula is an implementation/balance choice, but the required behavior is:

- early evidence can matter;
- repeated identical evidence has diminishing impact;
- contradictory evidence can still move established values;
- no value grows without bound.

For signed variables, movement toward each boundary should depend on remaining distance to that boundary.

## 2.3 Bound decision contributions independently

Each `IIntentionEvaluator` contribution should have a declared semantic range before combination.

Example conceptual budget:

```text
NeedEvaluator              bounded
HabitEvaluator             bounded
CuriosityEvaluator         bounded
RiskEvaluator              bounded inhibition
SuggestionEvaluator        bounded
ProjectEvaluator           bounded
OpportunityUrgency         bounded normal range
```

Do not allow one evaluator to emit arbitrary magnitudes that implicitly redefine every other evaluator's scale.

Immediate emergency is a separate decision regime rather than an evaluator returning `+1e9`.

## 2.4 Avoid hidden multiplication cascades

Multiplication is useful for semantic modulation, but uncontrolled products can collapse to zero or explode relatively.

Bad conceptual pattern:

```text
score *= hunger
score *= attachment
score *= habit
score *= mood
score *= director
...
```

Prefer a small number of explicitly meaningful transforms, then bounded combination.

Traits should modulate the term they semantically affect rather than multiply the entire candidate score.

---

# 3. Guarding traits

Traits are stable run-level disposition, not continuously learned values.

Current traits:

```text
curiosity
risk_tolerance
independence
```

Guards:

- set from the player-chosen profile (`BEHAVIORAL_MODEL.md` §4.4), inside a narrow Wilson-canonical range (curiosity about 0.55-0.85);
- do not drift from ordinary outcomes;
- do not dynamically normalize toward population means;
- resurrection does not rewrite them;
- self-calibration never edits them to correct behavior statistics.

If future design allows trait shaping, it should be rare, bounded and explicit rather than an incidental side-effect of every action.

Reason: automatically changing traits to correct action distributions would erase run identity.

---

# 4. Drive guards

Current drives:

```text
hunger
thirst
energy
comfort
stimulation
```

## 4.1 Domain bounds

Each drive has a hard valid physiological/behavioral domain.

Time advancement and actions must saturate at endpoints rather than overflow.

## 4.2 Nonlinear urgency

Extreme physiological states should become disproportionately important without becoming global hard scripts.

Desired behavior:

```text
comfortable hunger → weak pressure
moderate hunger    → meaningful pressure
extreme hunger     → overwhelming normal deliberation pressure
```

Immediate threats can still override.

## 4.3 Stimulation anti-runaway

Stimulation must not create perpetual activity.

Guards:

- successful optional activity provides temporary stimulation relief;
- repeating the same stimulation source gives diminishing relief/value;
- low energy increases effort penalty for demanding stimulation activities;
- comfortable idle/rest remains valid;
- boredom raises optional candidate relevance, not random-action probability globally.

This creates variation without making Wilson hyperactive.

---

# 5. Association guards

Association contains:

```text
valence     [-1,+1]
attachment  [0,1]
```

## 5.1 Diminishing reinforcement

Repeated near-identical ordinary events should rapidly lose marginal impact.

Forty normal uses of the favorite rock should not push attachment through any conceptual ceiling or overwhelm all alternatives.

## 5.2 Subjective event strength

Association updates should use subjective consequence, not only objective event type.

Example:

```text
Gerald steals food while Wilson starving
> stronger negative impact
Gerald steals surplus food after eating
> weaker impact
```

## 5.3 Attachment does not universally increase action desire

Attachment raises relevance/attention when the subject is contextually involved. It must not be added as a universal positive action bonus.

This prevents high attachment to Gerald from forcing Wilson to approach Gerald constantly.

## 5.4 Slow drift, evidence-led reversal

Without interaction, association may drift slowly toward neutral where appropriate.

Meaningful contradictory encounters should dominate reversal.

Established grudges/preferences should resist one contradictory event but remain reversible over repeated evidence.

## 5.5 Anti-lock-in interaction with habits

Preference + habit feedback requires diminishing returns and repetition fatigue/stimulation effects.

The game should allow a favorite routine to remain recognizable while occasionally losing to novelty, urgency or another preference.

---

# 6. Belief/confidence guards

## 6.1 Proposition-level confidence only

Avoid a global `knowledge level` that can explode or become meaningless.

Confidence belongs to an individual claim.

## 6.2 Evidence quality caps update strength

Conceptual evidence quality order:

```text
clear direct observation / diagnostic experiment
> repeated consistent observations
> category inference
> coincidence
> suggestion without observed confirmation
```

Player suggestion alone is not authoritative evidence.

## 6.3 One observation cannot create universal certainty

Generalization has bounded scope and confidence.

A single stone opening a coconut must not establish a universal physical law at maximum confidence.

## 6.4 Contradictions remain effective near saturation

Confidence saturation must not make beliefs mathematically irreversible.

Strong counterevidence should still move a high-confidence belief.

## 6.5 Exception handling prevents category collapse

One anomalous subtype should normally produce an exception/subtype belief before erasing a broad useful prior.

Example:

```text
stones usually hard
+
pumice-like stone unexpectedly fragile
```

should not immediately become:

```text
stones are not hard
```

---

# 7. Habit guards

Habits are a major positive-feedback risk.

## 7.1 Bounded habit strength

Habit reinforcement saturates.

## 7.2 Bounded decision influence

Maximum habit strength does not equal guaranteed execution.

Habit contributes a bounded bias and can lose to:

- urgent needs;
- current commitment;
- salient novelty;
- strong danger;
- directed opportunity;
- environment invalidation.

## 7.3 Cue-without-action extinction

A habit should weaken especially when:

```text
cue occurs
+
action is available/relevant
+
Wilson repeatedly does something else
+
no serious negative consequence follows
```

This is stronger evidence of extinction than passive elapsed time.

## 7.4 Repetition fatigue

Repeated execution may strengthen habit while simultaneously reducing stimulation value.

This intentional opposing feedback prevents established routines from consuming all discretionary time.

## 7.5 No emergency override

Habits never bypass the immediate-threat regime.

---

# 8. Emotion guards

Emotions are transient behavioral modifiers, not persistent accumulating bars.

Guards:

- fixed/bounded intensity domain;
- finite time horizon;
- subject/cause scoped where possible;
- decay after event context;
- repeated triggering may create durable belief/association updates, but not an ever-growing emotion reservoir;
- emotion modifies relevant evaluations rather than globally multiplying all choice scores.

Examples:

```text
fear(subject)
→ threat salience / avoidance

anger(culprit)
→ confrontation / reduced patience toward culprit
```

A fear of mushrooms must not globally suppress unrelated beach exploration.

Start bounds: at most 4 active emotions; intensity at or above 0.85 clears unrelated wants. Lasting effects go to associations, beliefs and the ledger; there is no mood.

---

# 9. Project guards

## 9.1 Few simultaneous persistent projects

At most three works of one definition stand (not given up, or with something of them left) and 32 records are kept in all; the oldest given up with nothing standing leaves first. `interest` is within [0,1].

Keep active/paused project count small enough for player readability.

This is a narrative guard as much as a CPU guard.

## 9.2 Bounded continuation bias

Current-intention inertia and completion proximity may strongly favor continuation but cannot indefinitely suppress physiological urgency.

## 9.3 Stage checkpoints

After a meaningful project stage, continuation pressure should normally fall enough for ordinary life to re-enter competition.

## 9.4 Resource conflict remains open

Do not reserve all future-compatible resources for a project as soon as it begins.

Reservation occurs only where an actual action/stage commits a participant.

## 9.5 Stalled project pressure cannot grow forever

A project lacking resources should not accumulate arbitrary hidden urgency until it dominates everything.

Instead it may:

- produce procurement intentions when contextually useful;
- lose salience temporarily;
- remain paused;
- eventually be reconsidered/abandoned if conditions meaningfully change.

A site project does the second and fourth: its interest only falls while stalled (§11.11), so time never adds pressure.

---

# 10. Presence relationship guards

State:

```text
presence_belief [0,1]
trust           [-1,+1]
dependency      [0,1]
```

## 10.1 Separate update channels

Helpful and harmful anomalies may both increase presence belief.

Trust direction depends on perceived consequence and attribution.

Dependency depends on reliable assistance and Wilson behavior, not merely trust.

This prevents one scalar feedback loop.

## 10.2 Attribution-confidence gating

Do not update trust/dependency strongly when Wilson has low confidence that the presence caused the event.

## 10.3 Dependency gain has diminishing returns

Repeated identical assistance cannot push dependency upward linearly forever.

## 10.4 Dependency requires behavioral expression

Dependency should rise more strongly when Wilson actually changes behavior because help is expected, e.g. waits or requests intervention.

This prevents invisible assistance alone from automatically making Wilson helpless.

## 10.5 Non-response primarily reduces expectation/dependency

When Wilson explicitly expects help and none arrives:

- assistance expectation falls;
- dependency may fall;
- trust falls only modestly unless context made help especially expected.

Ordinary player silence does nothing.

## 10.6 Independence modulates acquisition, not hard cap

High independence slows dependency formation but does not make it impossible.

Self-calibration must never rewrite independence because dependency became high.

---

# 11. Intention competition guards

All numbers are starting points for calibration (not implemented).

## 11.1 Small candidate set

Candidate generation is bounded before evaluation. Wilson never scores all entities x verbs x goals.

| Bound | Start value |
|---|---|
| subjects considered (of those he knows of) | 12, chosen as below |
| fillers per role / bindings per action | 4 / 6 |
| candidates after merging | 64 |
| fetches per activity / wants / active emotions | 3 / 3 / 4 |
| experience cases (least informative, then oldest, removed first) | 256 |
| hunch lines / cues per line / cues present in one try | 96 / 16 / 12 |
| remembered locations (oldest unattached removed first) | 64 |
| seconds a refused attempt is remembered (`BeliefStore.REFUSAL_STALE_SECONDS`) | 180 |
| associations (least felt about, then least experienced, removed first) / habits (weakest first) | 128 / 64 |

A subject that could not complete a plan in a role takes no filler place: a condition about the bound roles alone that is false or unknown rules it out before the cap.

When he knows of more than 12 things, the places are (starting values):

| Places | Who takes them |
|---|---|
| 4 | what he believes relieves a pressing bodily need, at once or one step later; needs take turns, the most pressing first, each with its best thing |
| 2 | what an emotion (strongest first), a want or an active project is about |
| 3 | tools and intermediates (operator decision, 2026-12-25): what is only of use together gets in as a whole group (below) |
| 1 | the nearest by the point he remembers for it; rotates where content gives no points |
| 1 | a thing of a kind he has never tried anything with |
| 1 | rotation |

Groups are derived from the authored actions and assemblies, never from content names: (a) for an act by which a thing in a need place relieves that need, one thing for each other role, or, when nothing fills the role, the parts of an assembly that would; (b) the parts of an assembly he has none of; (c) for a thing he has put together, it and one thing to use it on. A group must make a whole plan (so at most 3 fetches), gets in whole or not at all, and the groups take turns at going first. An assembly of more than 3 parts never gets in this way. A project needs no group: its source sees every thing he knows of.

A place nobody takes rotates too. The same state and decision number give the same things, and the source keeps why each got in (`last_selection`). A thing kept for a need, or in a group, also keeps a filler place in the act it is kept for, and a plan made wholly of such things is not dropped by the binding cap.

A subject skipped by a cap gains priority next time. Work happens on triggers only, never per frame.

## 11.2 Plausibility floor and draw

| Constant | Start value |
|---|---|
| idle floor (worth of looking around) | 0.12 |
| relative floor | half of the best |
| rung weights, routine to whim | 1, 1, 0.8, 0.6, 0.05 |
| weight exponent (rung best and candidate worth) | 3 |
| minimum worth for a losing runner-up to become a want | 0.30 |
| want bonus / want lifetime | 0.05 / about 5 min |

Technically possible but contextually meaningless options stay outside the draw.

## 11.3 Hysteresis

Switch margin 0.10 plus 0.15 x progress of the current step. An option just left loses 0.15, fading over 30 s, unless its situation changed. Need bands keep their own hysteresis. Need pressure or emotion intensity at or above 0.85 clears unrelated wants. Immediate emergency bypasses hysteresis.

## 11.4 No added noise

There is no temperature. Chance exists only in the "what now?" draw. Boredom, emotion or an LLM proposal never increases global randomness; boredom only opens rungs.

## 11.5 Candidate family anti-monopoly

Development metrics should detect if one candidate family consumes an excessive fraction of discretionary decisions.

Runtime correction, if used, should target repeated opportunity selection through temporary diminishing novelty/repeat value, not by editing Wilson's personality.

## 11.6 Urgent needs

Desperation (`DOMAIN_OPERATIONS.md` §13) leaves curiosity whole only while the pressing need has no familiar solution, and never for an option with perceived danger. How much it is worth is not calibrated.

Test invariant: once a need of the body (band 1) reaches about 0.82 and Wilson knows a near, safe solution he trusts, no combination of optional reasons is worth more. This holds by construction of the worth formula, without a priority hack. It bounds ranking; a close lower option can still be drawn when he is free. An indirect motive (§11.7) is need relief, not an optional reason: it stays below the direct solution of the same need by itself, but with optional reasons or a second need it can outrank it.

## 11.7 Learning from a try (implemented headless)

| Constant | Start value |
|---|---|
| learning rate (share of the surprise one try teaches) | 0.30, a field of the ledger so that a trait may later set it |
| added for harm, on the `hurts` line only | 0.40 x harm |
| weight per cue | -1..1 |
| prediction and chance | 0..1 |
| a hunch counts as | 1 try |
| hunch strong enough for the `similar` rung | 0.10 |
| hunch strong enough for the `familiar` rung | 0.50 |
| one step of consequence, share of a direct solution | 0.8 |

Saturating by construction: the step is proportional to the surprise. When a line is full, the weakest cue goes and the base `act` cue stays. When the table is full, the line with least total weight, then least used, then longest unused goes. Past twelve present cues, the roles take turns in name order. No forgetting over time and no extra weight for rare features; his own cases already protect what he knows. Starting knowledge uses the same rule.

## 11.8 Suspicion (implemented headless; calibration starts)

| Candidate | Weight |
|---|---|
| don't know | 1.0, always |
| self | 0.1; 0.6 when last seen in his hands, or for a windfall of his own act |
| nature | 0.3 (missing), 0.5 (windfall, loss) |
| actor seen taking before / only seen acting | 0.8 / 0.2, plus 0.4 when last seen where the thing was |
| unseen presence | 1.5 x `presence_belief`, only from 0.25 |

Presence credit: 0.1 x profile growth per blame, saturating; trust +-0.05; an undone hunch returns half the belief step. Profiles (start belief, growth): explorer 0.20, 1.0; cautious 0.45, 1.5; stubborn 0.05, 0.5. At most 8 hunches and 4 known actors, oldest dropped.

`suspected_of_taking` applies only from hunch confidence 0.3, and only for a thing he is attached to or pursuing (stake as for a seen loss). Content must give it a lower intensity than the same emotion's event appraisals (load refuses otherwise); the fixture uses 0.55 against 0.7 and 0.8. With these weights a remembered taker usually keeps the presence below 0.3.

A confront act that means walking to someone adds 0.20 x tiredness of effort over one done from afar, so a tired Wilson shouts where a fresh one chases.

A `loss` hunch (a site short of a part, §11.12) has no confidence floor, because the loss itself is certain and only its cause is guessed: a known actor, the presence or nature raises `suspected_of_taking`; "don't know" and self raise nothing.

## 11.9 What a lesson changes (implemented headless; calibration starts)

| Constant | Start value |
|---|---|
| valence per unit of relief less harm / per unit of signed surprise | 0.2 / 0.1 |
| attachment per try / per unit of absolute surprise | 0.05 / 0.15 |
| attachment from which a thing is valued | 0.2 |
| habit gain / loss per try | 0.15 / 0.10 |
| habit that acts (routine, liking reason) | 0.2 |
| liking reason from a habit / an association | strength x 0.20 / valence x 0.15 |
| episode importance of a first outcome | 0.5 |
| surprise above which relief was not counted on | 0.5 |
| intuitions of one act and need, summed | below 0.50 |
| suffered lessons per step | 4 |
| harm at which the fear it raises is fullest | 0.5 |

All updates saturate in their owners; a lesson touches each owner once. Liking and habit are optional reasons, so what presses below their band shrinks them.

## 11.10 Project work offer (implemented headless; calibration starts)

| Constant | Start value |
|---|---|
| pull (`GOAL` term, 0 to 0.75): interest / share of the current stage that stands / lack it answers / serves the ambition | 0.35 / 0.10 / 0.15 / 0.15 |
| lack | the pressure of the need it serves |
| effort of a step of the ambition (no ambition exists yet) | x 0.4 |
| another of a kind that already stands | from a lack of 0.25, over 30 m from each that stands, none of its kind under way |
| shelved project | half that value |
| last essential part missing | one step of consequence (§11.7: 0.8) for the need the project serves |
| parts offered per slot / fetches per plan | 4 / 3 |
| the same part that did not hold, from the second time in a row | pull x 0.6 each (`HOPE_AFTER_TRY`, §11.19) |
| `rain_wears_cover` / `storm_tears_cover` | 0.0001 / 0.001 integrity per second: about 0.1 a day, so a cover holds some five days |

A far part for a work nobody needs stays under the idle floor (0.35 - 0.25). The reason is optional and speaks from band 2, so a pressing body shrinks it: a known urgent thirst stays above site work. The last-part reason is need relief (§11.6): when the served need presses about as hard as thirst, finishing can tie or outrank drinking.

## 11.11 Project interest (implemented headless; calibration starts)

| Quantity | Value |
|---|---|
| interest at start / range | 1.0 / 0..1 |
| a part set | +0.35 |
| an install that does not stay, or a part seen gone | -0.10 each |
| grace without a part | 300 s |
| fade after the grace | linear, 1.0 in 1200 s |
| active shelved at | 0.25 |
| abandoned at | 0 |
| coming back to the site with a part that serves | raised to 0.5, at most once per 600 s |
| active / shelved site projects | at most 1 / 2 |

A long step ends like many short ones: the fade is cut where the active project is shelved.

## 11.12 Project disturbance (implemented headless; calibration starts)

| Quantity | Value |
|---|---|
| installed parts other actors may take | one per work per 600 s, whoever takes; loose things first |
| setbacks counted per project | up to 3, cleared when it is whole again |
| stake of the joy at finishing | (parts set since it was last whole + setbacks) / 3 |
| stake of a loss from a project site | pursued (0.5) |

The wait bounds the steal-and-restore cycle even when he puts every part back at once, however many takers there are. It is saved with the actors. Interest (§11.11) bounds his side of it.

## 11.13 Project idea (implemented headless; calibration starts)

| Quantity | Value |
|---|---|
| chance per eligible moment, definition and thing | 0.03 x curiosity |
| wait after an idea | 600 s |
| ideas in `HYPOTHESIS` at once / per definition | 1 / 1 |
| untried in `HYPOTHESIS` until set aside | 600 s |
| failed installs in a row that make it unworkable | 3 |
| tried guesses remembered per slot | 8 |

The rate is calibrated in the decision study before step 19 (target: about one idea in two short runs).

---

## 11.14 Exploring (implemented headless; calibration starts)

"Go look" (`ExploreCandidateSource`) is one more option in the same draw; at most one destination per motive is offered. No existing weight changed.

| Constant | Value | Meaning |
|---|---|---|
| `HOPE` | 0.5 | chance an unlooked place holds what a need asks for: need motive = pressure × `HOPE` × doubt × unknown |
| `NOVELTY` | 0.35 | boredom relief of a way never followed, at full boredom pressure |
| `REVISIT_SECONDS` | 600 | a place left this long is half unknown again: unknown = age / (age + 600) |
| `EXPOSED_HARM` | 0.5 | believed harm of an outing in rain or night with no known shelter near; scaled by distance from shelter / full walk, then by the ordinary danger term (so risk tolerance decides how much it weighs) |
| `VISIT_RADIUS` | 8 m | this close to a place's point he has been there |
| `REFRESH_SECONDS` | 20 | how often a visit is perceived again while he stays |
| `WANTED_LIKING` | 0.15 | liking reason to search for a missing thing that is only on his mind or liked |

**How well a need is answered** (the doubt in the need motive is what is left of 1): for each thing he believes relieves it, firmness (§11.15) × min(1, worth / (pressure × `HOPE`)); the best one counts. A source that promises less than a look elsewhere may, such as a last sip in a cup, leaves the rest as doubt.

**The full walk** (the distance at which the effort term saturates) is now the island's span: the largest distance between two place points, never under the former 30 m.

## 11.15 Fading memory of places (implemented headless; calibration starts)

Only where content gives places points. `firmness = 0.4 + 0.6 × 600 / (600 + age)`, age = seconds since the thing was last in view (`LocationMemory.FIRMNESS_FLOOR`, `HALF_AGE_SECONDS`). The bodily-need, boredom and curiosity reasons of an act are multiplied by the least firm participant; landmarks (content flag) and things in view stay at 1. It never forgets by time and nothing expires. A need whose known answers are not firm leaves doubt, which is what makes "go look" worth something again. Things in view no longer age: location perception now tells learning what is in view (this also keeps remembered quantities of things in view current).

## 11.16 Wanting a tool (implemented headless; calibration starts)

A making act whose product is not at hand takes a bodily-need reason (source `tool`) from his own tries with such a thing: the chance it came in those tries × the worth of what it gave or relieved, × `INDIRECT_DISCOUNT` once more for the making. It needs a try of his own (a seeded hunch is not enough) and, when that try had a target, a thing of the target's kind at hand. No new constant.

## 11.17 Need curves, bands, day and sleep (in the running scene; calibration goes on)

Contract: `DOMAIN_OPERATIONS.md` §13. Data: `content/core_needs.json`, the `day` section, the `sleep` act and `need_reliefs` of `content/catalogue.json`; a profile's `need_curves`.

| Value | Meaning |
|---|---|
| hunger, sleep, comfort, stimulation exponent 1.5; thirst 1.2 | at 0.9 thirst presses 0.79 against hunger's 0.74 |
| exponent bounds 0.5 to 4 | what a need or a trait may declare |
| `BAND_PRESS` 0.75 | at full pressure below it, a band keeps a quarter of its weight |
| stimulation `presses` 0.25 | boredom alone takes at most 0.19 from the bands above |
| `OUTING_DAMPING` 0.9 / `HARM_DAMPING` 0.4 | what a full body pressure takes from the danger of an outing / of an act |
| day 960 s: day to 0.73, dusk to 0.80, night to 0.95, dawn | about 780 s awake and 180 asleep |
| rates per second: hunger 0.0020, thirst 0.0026, energy 0.0012, stimulation 0.0035 | asleep: half, half, none, none |
| `satisfied_at` 0.15, `in_a_row` 6 (sleep 1) | where a meal ends, and its most acts |
| sleep 180 s at 0.0039 per second; a rest or a sit 0.05 | a night takes 0.70 of the tiredness |

Tune first the day's length, `body_rate` and `BAND_PRESS`; the others follow from them.

## 11.18 Memory by likeness (implemented headless; calibration starts)

Contract: `DOMAIN_OPERATIONS.md` §13.

| Value | Meaning |
|---|---|
| `STRONG_FROM` 0.5 | the least intensity that is remembered |
| `HALF_LIFE` 5400 s | time in which strength halves |
| `DETAIL_SECONDS` 600, 1800, 3600 | when each level of detail is lost |
| `CLARITY` 1, 0.9, 0.7, 0.45 | how much of a reaction each level can still wake |
| `FORGOTTEN_BELOW` 0.1 | a weaker memory goes |
| `LASTING_FROM` 0.85, `MAX_LASTING` 6, `LASTING_FLOOR` 0.5 | the few that stay for good, and the strength they keep |
| `LEAST_LIKENESS` 0.3, `LEAST_REACTION` 0.1 | below these nothing is recalled |
| `RELIVED_FROM` 0.4 | living something this like the original brings the older memory back in full |
| `FRESH_SECONDS` 60 | a new memory is not recalled at once |
| `MEMORY_WAIT` 300 s, `THING_WAIT` 120 s | rests between recalls of one memory and by one thing |
| `CALMED` 0.5 | what each harmless closer look leaves of that thing's reaction |
| `REINFORCED` 0.3 | the share of lost strength a recall can give back |
| `COMPARED_PER_STEP` 4, `MAX_NOTICED` 32, `MAX_REMINDERS` 32, `RARITY_SAMPLE` 12 | bounds on work and on what is held |

What hurt him answers before what did not, whatever the strengths: with the birth memory of something round, a red buoy would otherwise only wake longing in a Wilson once hurt by something red.

Cost, measured with `tools/step_cost/measure_recall_cost.gd` on a development machine in the study island, with a full store (64 memories) and four things to compare, over several runs under varying load: median 0.1 to 0.3 ms, 95% 0.15 to 0.6 ms, worst 0.25 to 1.6 ms, against a budget of 0.5 ms. With nothing new in sight about 0.01 ms, and the thought 0.02 to 0.05 ms. Looking a full store over, every 10 s, with one memory settling to its last detail: median 0.3 to 0.7 ms, worst 0.5 to 1.1 ms.

## 11.19 Attention, line of thought and hands (calibration starts)

Contract: `DOMAIN_OPERATIONS.md` §13 and §15. Content declares (`content/catalogue.json`, `attention` and `hands`):

| Value | Meaning |
|---|---|
| `look_seconds` 1.5 | taking in how an act ended |
| `reaction_seconds` 3 | the longest a feeling of full strength shows |
| `arrival_seconds` 2 | looking around after reaching a place |
| `line_of_thought` 0.3 | the most a line of thought draws, before steadiness; `Term.THREAD` never exceeds 0.35 |
| `nearby_metres` 9 | what counts as near, and the distance at which mere interest has halved |
| `leisure_worth` 0.25, `leisure_seconds` 75 | most that contemplating is worth, and the time until he is ready for it again |
| `hands` 2 | room in his hands; `bulky` things (size L, a box-like hollow of size M or more, or weight 1.5 or more) take two |
| `unfolds` at most 8 s | how long an event may take to end |

A profile's `steadiness`, `dreaminess` and `expressiveness` (0 to 1, neutral 0.5) scale line of thought, leisure, and the length of reactions (0.7 to 1.3 times).

In code (`LineOfThought`, `AttentionService`, `ExperienceCandidateSource`):

| Value | Meaning |
|---|---|
| 1, 0.7, 0.6, 0.4 | shares for the same thing, purpose, kind, neighbourhood |
| `REPEATED` 0.2, `ENOUGH` 5 | the very same act again; activities with one thing until it draws no more |
| `HALF_SECONDS` 45, `TURN_SHARE` 0.6 | fading with time and with each activity since |
| `HOPE_AFTER_TRY` 0.6 | from the second vain try in a row, what each one more leaves of the hope in it; forgotten after 120 s |
| `SHOWS_FROM` 0.3, `STOPS_FROM` 0.45 | the feeling that shows, and the one that stops him on his way |
| `PRESSED_FROM` 0.7, `PRESSED_SHARE` 0.5 | bodily pressure from which moments are half as long |
| 3 moments of 8 s, 5 activities, 6 tries, 48 kinds of sight, 16 happenings | bounds on what is held |

## 11.20 Blows, falls and hiding (calibration starts)

Contract: `DOMAIN_OPERATIONS.md` §15, `DOMAIN_MODEL.md` §7.

| Value | Meaning |
|---|---|
| `knocks.chance` 0.3 | that what comes down hits whoever is under it |
| `knocks.harm` 0.2, `most` 0.05 | vitality for a blow of force 1, and the most one takes; recovery and the floor are those of every weakening |
| `knocks.light` 0.05 | a softer blow is not felt (a leaf) |
| `let_fall.share` 0.8 shaken, 0.35 kicked | before weight, for each loose thing |
| `roll_off.distance` 2.8 | metres for a weightless ball; at most 2.9 |
| `UNDER` 0.5, `FAR_OUT` 6 (`ComingDown`) | metres past the reach that still count as under; distance from the middle of a region past which a thing is sent back inward |
| `hangs` 2 coconuts, 1 frond | on each palm |
| `unsteadiness` 0.1 + 0.75 × roll + 0.3 when long − 0.1 × flatness; 0.05 when limp | chance that a thing slips off his head; wet adds a draw of 0.1 + 0.4 × moisture, with something in it one of 0.25 + half of it |
| `balanced` 0.25, `slipped_off` 0.12 | boredom a balancing act takes away, so what keeps falling comes to be worth less |
| `every` 220, `unseen_within` 8, `roams` 60 | the thief: seconds between thefts, metres, seconds in an empty place |

Feelings, offers, rare results and first encounters (contract: `DOMAIN_OPERATIONS.md` §13 and §15; the `feelings` table is content):

| Value | Meaning |
|---|---|
| `USED_TO` 0.35, `FAINT` 0.1 | what an expected effect keeps of its strength; fainter than this is no feeling |
| `gain_limits` 0.5 to 2 | how far his state may weaken or strengthen a feeling |
| `SECOND_SHARE` 0.6 | time of the second feeling about one moment |
| `LONG_WALK_SECONDS` 12.5, `LONG_WALK_NEED` 0.45 | a leg longer than this, as the crow flies, asks for a reason; a need from there on is one |
| `ODD_APART` 9, `ODD_BOREDOM` 0.25, `ODD_NEED` 0.6 | activities between two odd ones; what boredom adds to one; the need above which none comes to mind |
| rare: at most 0.25; `HEAVY_BLOW` 2 | chance of a rare result; times the toughness that a blow must have |
| `STOPS_FROM` 0.3, `TRIES_FROM` 0.7, `PULL` 0.35 | share of new characteristics to stop, and to try it; the most the thing draws |
| 30 s, 60 s, 12 things | how long it stays on his mind, time between two encounters, things seen from afar he still has to come near |

`ENOUGH` and `HOPE_AFTER_TRY` came out of measuring: without them he drank from an empty puddle and stayed with one bottle for minutes.

A line of thought counts an act on a thing as `REPEATED` when it is anywhere in the activities he remembers, not only the last: eating and shaking in turn at one plant had each counted as new.

## 11.21 Boredom, cover and pace (calibration starts)

Content declares (`content/catalogue.json`, `boredom`, `exposures[].cover`, `movement`); content without a block keeps the earlier behaviour.

| Value | Meaning |
|---|---|
| `stay_metres` 6, `stay_seconds` 90, `stay_gain` 1.0 | keeping to one spot this long, or to one kind of thing for the last activities, makes boredom rise twice as fast |
| `continuity_loss` 0.8, `far_discount` 0.7 | at full boredom: share of the line of thought and of the walking effort lost |
| `untried` 0.3, `unvisited` 0.9 | what an act never tried, and a place never seen, are worth to a fully bored mind |
| `new_place` 0.35, `new_thing` 0.03, `new_result` 0.2, `first_try` 0.2 | relief of boredom by discovering; a place again gives less each time |
| `cover.metres` 5, `urge` 0.6 | how near a thing with `canopy` covers; what rain alone makes cover worth |
| `held_share` 0.7 | what a covering thing in his hand keeps off |
| `walk` 1.5, `run` 3.0 | metres per second; he runs on fear 0.3, a bodily need of 0.65 or an act in `hurried_acts` |
| `rises` | seconds he takes getting up after `rest` (3.5) and `sit` (1.5) |

**Repeating loses its fun** is one rule, `Novelty.worth_left(times) = 1 / (1 + times)`: the relief of a repeated act, its expected worth, coming back to a place and what he feels about an outcome of his own act or a change he sees all use it.

**The familiar moves him less.** The intensity of `savoured`, `better_than_expected`, `goal_reached_after_effort` and `goal_failed` is multiplied by the largest of the freshness of the act (`ExperienceLedger.Entry.freshness()`, before this try), its surprise and its effort (tries in a row / 3); that of `unexpected_change` by `worth_left` of the times seen. First times, surprises and hard-won things stay whole; harm, fear and anger do not fade this way. "After effort" counts the tries that came to nothing just before, not every failure he ever had.

This rule is the place to swap in the measure of importance (`design-reviews/2026-12-26-long-term-fun-and-content.md` §4.1). The line of thought keeps its own `REPEATED`/`ENOUGH` shares (§11.19): they bound continuity, not relief.

## 11.22 Planner, pursuit and goals (in the running scene; calibration goes on)

| Value | Start |
|---|---|
| step factor of a plan; acts in a chain; conditions opened per decision | 1.0; 4; 48 |
| motives planned for (needs, goals, curiosity, emotion and suggestion) | 12 (4, 4, 2, 2) |
| insistence of an adopted goal | 0.5 |
| fair tests without success before a requirement is blocked | 3 |
| pursuit: `thread` gain, seconds it lasts, failures, share that takes it up | 0.15, 300 s, 2, 0.2 |
| urgent guard: body need from which goal and curiosity count only on acts that relieve it | 0.80 |
| work pull since last progress | 1.0 to 300 s, up to 1.25 at 960 s, down from 1,600 s, given up at 1,920 s |
| pause after a relief of 0.25 or more | 6 to 8 s, at most once in 240 s |

# 12. Memory growth guards

Memory is a storage and behavioral runaway risk.

## 12.1 Episode admission threshold

Not every action becomes an autobiographical episode.

Create/select episodes based on importance drivers such as:

- surprise;
- consequence;
- attachment;
- emotion;
- meaningful choice;
- rarity;
- project/relationship milestone.

## 12.2 Consolidation

Repeated ordinary episodes consolidate into:

- beliefs;
- associations;
- habits;
- aggregate project/relationship facts.

Then redundant individual episodes may fade.

## 12.3 Bounded active recall context

Decision and LLM context receive only selected relevant memories, never the full run history by default.

## 12.4 Preserve exceptional history

Do not solve memory growth by aggressively deleting precisely the unusual events that create personal stories.

Use significance + redundancy, not only age.

---

# 13. Event Director guards

## 13.1 Cooldowns and eligibility

Rare events require explicit cooldown/frequency envelopes and prerequisites.

## 13.2 No pity timer for every piece of content

The game should not guarantee all rare content appears in every run.

Self-calibration may prevent pathological starvation of broad event classes, but should not turn rarity into a checklist.

## 13.3 Directed-scene budget

Limit the fraction of active play dominated by strongly directed scenes.

The normal living-diorama simulation remains the default.

## 13.4 Event pressure cannot invalidate history

The director may create opportunities and temporary bias, but must not rewrite beliefs, traits, inventory or relationships to manufacture eligibility.

---

# 14. God Power guards

## 14.1 Hard currency bounds

God Power has defined min/max/cap semantics. Offline accumulation is capped.

## 14.2 Generation and streak saturation

Passive non-intervention acceleration reaches a cap. It does not grow exponentially forever.

## 14.3 Intervention cost stability

Costs primarily reflect causal/physical magnitude and improbability.

Do not dynamically make an intervention expensive merely because Wilson happens to care deeply about the target.

## 14.4 Reward farming protection

If amusing scenes grant God Power, repeated near-identical behavior should have strongly diminishing or zero repeat reward.

Prefer milestone/novelty-based reward over raw event count.

---

# 15. Death-frequency guards

Death is allowed and important, but uncontrolled autonomous death frequency can destroy attachment.

A single curiosity-driven experiment may weaken Wilson but never kills him by itself (operator decision, 2026-12-24).

## 15.1 Never directly lower Wilson's risk tolerance at runtime to hit a target death rate

That would rewrite personality.

## 15.2 Control opportunity pressure instead

Safe runtime-adjustable levers include bounded changes to:

- frequency of catastrophic environmental opportunities;
- clustering/cooldown of lethal hazards;
- availability of ordinary safer alternatives;
- director-generated high-risk opportunities.

These operate on the world/opportunity distribution, not Wilson's identity.

## 15.3 Preserve legitimate consequences

Once a grounded lethal situation exists, do not secretly nerf physics because recent global death rate is high.

Self-calibration acts before opportunity generation, not after Wilson commits to a visible consequence.

---

# 16. Headless health metrics

Calibration must be based on distributions across many seeds and long horizons, not on anecdotal single runs.

Recommended development metrics include:

## Choice / activity

- waking idle fraction;
- action-family distribution;
- intention switch rate;
- aborted-action rate;
- repeated-action streak lengths;
- candidate-set size distribution;
- percentage of choices where top candidates are close vs dominant.

## Drives

- time spent in extreme hunger/energy states;
- crisis frequency;
- recovery time;
- proportion of decisions dominated by each drive.

## Exploration / knowledge

- experiment frequency;
- useful discovery frequency;
- repeated failed experiment loops;
- confidence saturation distribution;
- false-belief lifetime;
- successful correction frequency.

## Associations / habits

- attachment distribution by subject class;
- number of highly attached subjects;
- habit strength distribution;
- average habit lifetime;
- habit execution share;
- extinction frequency;
- favorite-choice monopoly rate.

## Projects

- projects started/completed/abandoned;
- completion-time distribution;
- percent waking time spent on projects;
- stalled-project duration;
- resource-conflict outcomes.

## Presence/player relationship

- presence belief trajectory;
- trust trajectory;
- dependency trajectory;
- wait-for-miracle frequency;
- refusal/suggestion acceptance distribution;
- fraction of interventions Wilson notices;
- attribution accuracy / false-positive rate.

## Narrative rhythm

- ordinary routine time;
- microevent frequency;
- rare-event frequency;
- directed-scene fraction;
- event clustering;
- persistent-consequence frequency;
- recurrence/callback rate.

## Risk/death

- dangerous-action frequency;
- near-death frequency;
- death rate per in-game day;
- death cause distribution;
- intervention save rate;
- resurrection frequency.

## Memory/performance

- active episode count;
- consolidation/deletion rate;
- average relevant-memory query size;
- simulation cost by phase;
- decision reconsiderations per simulated minute.

---

# 17. Health envelopes, not single targets

Do not calibrate toward exact scalar targets such as:

```text
death_rate = exactly 0.031/day
```

Use broad acceptable envelopes and distributions.

Example conceptual policy:

```text
healthy:
  project time neither ~0% nor ~90%
  habits visible but not monopolizing
  dependence can become high in some runs but not almost every assisted run
  rare events genuinely rare but not globally unreachable
```

Different seeds and Wilson trait variation should produce legitimate variance inside the envelope.

---

# 18. Runtime self-calibration: allowed levers

Runtime adaptation should be conservative, slow and bounded.

Good candidates:

## 18.1 Event pressure / cooldown normalization

If event opportunities have clustered excessively, increase cooldown pressure temporarily.

If broad environmental novelty has been absent for an unusually long period, gently increase eligible ordinary novelty opportunities.

## 18.2 Anti-repeat opportunity pressure

Repeated selection of the same discretionary activity can temporarily reduce its novelty/stimulation contribution without weakening the underlying habit/attachment.

This changes short-term attractiveness, not history.

## 18.3 Resource/ecology replenishment envelopes

Keep basic renewable resources inside authored ecological availability ranges where required to avoid dead worlds, without spawning resources directly in response to Wilson's hidden needs.

A resource source always recovers: no permanent depletion and no over-harvest slowdown (decided 2026-12-24, #128; not yet implemented as a general rule). Whether a destroyed thing recovers depends on the object and is decided case by case.

## 18.4 Director pacing

Maintain broad rhythm between ordinary time, microevents and rare/directed opportunities.

Do not force a specific story; only regulate opportunity density.

## 18.5 Computational budgets

Adapt candidate search breadth, memory-query budget or background update cadence within semantic-safe limits to preserve performance.

---

# 19. Runtime self-calibration: forbidden levers

Do not automatically change these merely to improve health metrics:

```text
Wilson traits
learned beliefs
association valence/attachment
habit strength/history
presence belief/trust/dependency
project progress
physical properties/rules
past episodes
player God Power balance mid-run beyond documented economy rules
```

These are part of the actual run history/identity.

If a value becomes extreme because of legitimate history, the world should normally create natural opportunities for correction rather than silently normalizing the value.

Examples:

- high dependency can fall when help is absent;
- strong fear can weaken through safe exposure;
- strong habit can weaken through cue-without-action;
- wrong beliefs can encounter counterevidence.

This is **systemic correction**, not hidden stat correction.

---

# 20. Prefer counter-pressure over normalization

A key design rule:

> When a system risks monopolization, first add a semantically valid opposing pressure rather than directly normalizing the stored state.

Examples:

```text
habit repetition
↔ declining stimulation value

project commitment
↔ rising hunger/energy pressure + stage checkpoints

fear avoidance
↔ urgent goals + safe exposure opportunities

dependency
↔ unanswered expectations + independence

attachment lock-in
↔ saturation + novelty + opportunity context
```

This keeps visible behavior causally understandable.

---

# 21. Guard observability

Every evaluator and updater should support development-time explanation.

For a selected decision, debug tooling should be able to show conceptually:

```text
candidate: continue_roof
  project value        +...
  completion proximity +...
  continuity           +...
  hunger inhibition    -...
  effort               -...

candidate: eat_food
  hunger relief        +...
  habit                +...
  switching cost       -...
```

For a state update:

```text
Gerald attachment:
  previous
  event evidence
  bounded delta
  saturation effect
  resulting value
```

This is essential for detecting runaway loops and tuning safely.

Player-facing UI should not expose these numbers.

---

# 22. Guard failure policy

Development builds should treat invariant violations aggressively:

- assert or emit high-severity diagnostics for NaN/Infinity/out-of-domain state;
- log the seed, simulation time, Wilson state and causal event chain;
- capture the last bounded sequence of authoritative events and decisions;
- make failures reproducible headlessly.

Production builds may clamp as a final containment mechanism where necessary, but clamping should generate diagnostics and must not be the primary balance mechanism.

---

# 23. Recommended calibration workflow

Use a layered workflow:

```text
1. unit-test local invariants and update bounds
2. run deterministic scene regression cases
3. run long single-seed simulations
4. run many-seed population simulations
5. compare health distributions
6. identify responsible subsystem/contribution
7. tune local semantic curves/limits first
8. tune cross-system counter-pressure second
9. only then consider bounded runtime pacing adaptation
```

Never begin by adding global correction hacks.

---

# 24. Architectural consequence

The architecture in `ARCHITECTURE.md` should make guards composable:

```text
IIntentionEvaluator
  → bounded contribution contract

ILearningProcessor
  → bounded state-update contract

State owner
  → domain invariant enforcement

Game Orchestrator
  → scheduling/reconsideration budgets

Health Monitor / analytics
  → observation, not arbitrary mutation

Event Director
  → limited runtime pacing adaptation
```

A future `SimulationHealthMonitor` may compute rolling health indicators, but it should be read-only by default. Any adaptive controller must use a narrow explicitly whitelisted set of pacing levers.

---

# 25. Current stance on "self-calibrating"

Wilson Shipwrecked should be **self-stabilizing more than self-balancing**.

Self-stabilizing means:

- state variables saturate;
- repetition has diminishing returns;
- habits can extinguish;
- beliefs can be contradicted;
- dependencies can recover;
- projects yield to life;
- event density is bounded;
- resource/world opportunities remain viable;
- no numeric accumulator grows without control.

Self-balancing would mean changing Wilson or world truth to force desired averages. Avoid that.

The player should be able to create an unusually dependent, fearful, attached or chaotic history. The guard system exists to prevent mathematical/pathological runaway, not to prevent meaningful extremes.