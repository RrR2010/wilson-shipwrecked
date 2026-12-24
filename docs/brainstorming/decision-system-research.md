# Decision system: research and design input

Status: CONSUMED (2026-12-24). Exploratory (Refs #131). **Not canon and not implemented.** Canon stays in `BEHAVIORAL_MODEL.md`, `SIMULATION_ORCHESTRATION.md` and `DOMAIN_OPERATIONS.md`. All numbers are illustrative.

Target: an autonomous, Sims-like queue driven by needs, emotions and traits, but less linear: actions cancel each other, extreme states jump or clear the queue, and a bored, curious Wilson sometimes does something far outside routine.

## 1. What exists

Paths are under `src/`.

| Piece | Where | Note |
|---|---|---|
| Score | `domain/cognition/decision_candidate.gd:47` | `base + salience + belief + urgency + bias`. No effort, danger or information term |
| Selection | `domain/cognition/decision_router.gd:37-55` | Plain argmax with stable-key tie-break. No seeded choice, although `BEHAVIORAL_MODEL.md` §11.4 asks for it |
| Continuity | `decision_router.gd:15` | `current_intention` is accepted and ignored: no inertia or switch margin in scoring |
| Triggers | `application/simulation/reconsideration_gate.gd:9`, `simulation_orchestrator.gd:262` | Good base: nothing is re-decided without a trigger |
| Sources | `simulation_orchestrator.gd:264-280`; composed in `tools/living_simulation/living_simulation.gd:471-700` | Drive, belief, project, habit, investigation, two authored sources |
| Not composed in the living scene | `immediate_threat_candidate_source.gd`, `domain/player/player_suggestion_candidate_source.gd` | Exist and are tested, but the living host passes no threat source and no suggestion source |
| Drive hysteresis | `domain/cognition/drive_state.gd:14-17,93` | Enter/exit bands: reuse |
| Suspension | `current_intention_store.gd:12,36`; `decision_commit_coordinator.gd:24` | One slot, filled only by an immediate threat |
| Cancel | `application/simulation/interrupting_decision_commit_coordinator.gd` | Replaces the intention and interrupts the action if its `InterruptionClass` allows (`domain/actions/action_definition.gd:8`) |
| Plan | `current_intention_state.gd:12` | One intention; no steps (`selected_step_id` is the simulation step) |
| Traits, emotions, seeded choice, novelty | — | Not found in `src/` |

**Scale problem to fix first.** Belief confidence (0..1) is *added* to base scores of 0.04-0.10 (`drive_backed_believed_opportunity_candidate_source.gd:60-66`), while the shelter project is 0.35 (`living_simulation.gd:620`). With high confidence, a barely pressing need outranks any project: certainty acts as desire. Confidence should **multiply** expected benefit.

## 2. Research

Source status: **[v]** read in a source in this session, **[s]** search summary only, **[m]** from memory, not verified.

| System | Finding | Take | Avoid |
|---|---|---|---|
| The Sims | Objects carry a possibility check and **advertisements** of the needs they satisfy; autonomous Sims pick the behaviour that maximises happiness; advertisements attenuate with distance and are scaled by personality [v: [Forbus & Wright](https://qrg.northwestern.edu/papers/Files/Programming_Objects_in_The_Sims.pdf)]. The same notes suggest "skeptical Sims" that discount adverts that did not deliver [v] | Content declares what it may offer; distance = effort; learn from disappointment | Adverts read by Wilson as truth: here they must come from **beliefs** |
| | Random pick among the top few; need curves that weigh low needs much more [m] | Seeded pick in a top band; convex urgency | |
| The Sims 3/4 | Traits must affect autonomy [s: [Evans](https://gdcvault.com/play/1012294/Modeling-Individual-Personalities-in-The)]. Player reports of dropped, overwritten or stuck queued actions and idle Sims with red needs [s, anecdotal: [EA forums](https://forums.ea.com/idea/the-sims-4-bug-reports-en/actions-frequently-dropping-from-queue/13744635)]. Visible queue, moodlet emotions, whims, multitasking [m] | Visible queue as the legibility surface; whims as short self-set wishes | Silent drops; queues that hold stale entries |
| Utility AI / IAUS | Considerations normalised and **multiplied** (any zero vetoes); oscillation is countered by commitment bonus, weights and cooldowns, which the author notes do not eliminate it [v: [Lewis, Game AI Pro 3 ch. 13](http://www.gameaipro.com/GameAIPro3/GameAIPro3_Chapter13_Choosing_Effective_Utility-Based_Considerations.pdf)]. Compensation factor for many-factor products; "dual utility" (priority rank, then weight) [m] | Vetoes, response curves, commitment bonus, per-candidate trace | A pure product of many terms: hard to explain here; keep veto + bounded sum |
| RimWorld | Mental break tiers (about 35% / 20% / 5% mood, shifted by traits) [s: [wiki](https://rimworldwiki.com/wiki/Mental_Break_Threshold)]. Recreation **tolerance**: repeating a type gives less; bored above 50%, released below 30% [s: [wiki](https://rimworldwiki.com/wiki/Recreation)]. Priority-ordered think tree [m] | Novelty as tolerance with hysteresis; authored outburst behaviours at extremes | A global mood bar (canon §14 rejects it); breaks that remove all agency |
| Dwarf Fortress | Unmet needs erode focus; personality decides which needs matter and how much; focus is separate from mood [s: [wiki](https://dwarffortresswiki.org/index.php/Need)] | Traits set weights of needs, not behaviours | Dozens of hidden facets nobody can read on screen |
| GOAP (F.E.A.R.) | Goals compete; a planner chains actions with preconditions, effects and costs; it replans using knowledge gained from failure [v: [Orkin 2006](https://pages.cs.wisc.edu/~dyer/cs540/handouts/gdc2006_orkin_jeff_fear.pdf)] | Fail → record → choose differently | A* over world state: #131 explicitly has no planner |
| HTN | Compound tasks decompose into primitive steps run in order [s: [Humphreys](https://www.taylorfrancis.com/chapters/edit/10.1201/9780429055058-9/exploring-htn-planners-example-troy-humphreys)] | Short authored *methods* (fetch → act → watch) as the step queue | Deep hierarchies |
| Curiosity research | Intrinsic reward = **learning progress**, steering away from both the predictable and the unlearnable [s: [Oudeyer](https://arxiv.org/pdf/1802.10546)] | Novelty decays with tries; hopeless experiments lose appeal | Raw novelty as reward: an endlessly surprising thing captures the agent |

## 3. Proposed design

### 3.1 Assessment of the working proposal

"Mental state changes both breadth and score" holds, with five changes:

1. **Breadth is discrete tiers, not a width.** Explainable and testable.
2. **Choose a tier, then a candidate inside it.** Otherwise hundreds of generated experiments outnumber three routines, and odds depend on how much content exists.
3. **Breadth is not monotonic in urgency.** A pressing need narrows to what solves it; desperation with no known solution widens it again (#131 contract item 4).
4. **Boredom opens tiers, curiosity values the unknown, neither adds noise.** This keeps canon ("boredom must not simply increase randomness").
5. **Nonsense comes from authored expressive actions** with loose requirements (wear, balance, offer, talk to), not from arbitrary action-object pairs.

### 3.2 Decision frame (derived, not saved)

Inputs: drive urgency (`u`), transient emotions, traits (canon has three: curiosity, risk tolerance, independence). Output: open tiers and term multipliers.

| Tier | Content | Opens when | Prior |
|---|---|---|---|
| T0 routine | habit, project, current | always | 1.0 |
| T1 known | learned interaction, belief | always | 1.0 |
| T2 analogy | same capability tags as a known interaction | `curiosity × u_stim ≥ 0.2`, or urgent need unsolved by T0/T1 | 0.7 |
| T3 invention | requirements met, outcome unknown | `curiosity × u_stim ≥ 0.35` and fear < 0.3, or desperation | 0.5 |
| T4 whim | expressive, no practical purpose | `u_stim ≥ 0.7`, curiosity ≥ 0.6, nothing pressing, fear 0, cooldown free | 0.15 |

### 3.3 Score

```text
veto first: not plausible under beliefs → excluded
S = N + K + L + E_m + C + P − E − D

N need relief   u² × expected_effect × belief_confidence
K reveals       0.5 × curiosity × novelty × (0.5 + 0.5 × u_stim)
L liking        habit, association, project value        (≤ 0.35)
E_m emotion     intensity × authored fit × 0.8
C continuity    0.10 + 0.10 × progress                   (current only)
P suggestion    0.25 × (1 − 0.6 × independence)          (decays on insistence)
E effort        distance, steps                          (0..0.3)
D danger        perceived × (1 − 0.7 × risk_tolerance) × (1 + fear), ≤ 0.6
```

Selection: drop `S < 0.10`; inside each tier keep `S ≥ 0.75 × tier best`; tier weight = `prior × best^4`; seeded draw of tier, then of candidate with weight `S^4`.

Novelty: `1 / (1 + tries)`, keyed by `(action, capability set of participants)`, so a second similar rock is only half new; it recovers slowly. This needs a bounded durable "tried" record owned by cognition: pruned episodes would otherwise make old things new again.

### 3.4 Steps and the visible queue

- One current **intention** holding a method of at most 3-4 authored steps. #131 admits a single prerequisite step today; more is a product decision (Q2).
- **Open interests**: up to 3 bounded entries (what, why, progress, expiry). They are a *candidate source*, not a stack: they return only by winning normal competition. `DOMAIN_MODEL.md` §17 already lists "suspended interests" as a source.
- The existing single suspended slot stays for threat restore only, so `AGENTS.md` still holds.
- The on-screen queue is a **projection**: remaining steps, suspended intention, then interests. Nothing else is stored.

### 3.5 Interrupting

| Verb | Trigger | Effect on current |
|---|---|---|
| Finish step | minor change | kept |
| Cancel | challenger wins and current is no longer wanted or valid | interrupted and dropped |
| Jump | challenger > current + 0.15 (urgent need, strong emotion, opportunity window) | becomes an open interest |
| Clear | immediate threat, or an emotion at extreme | plan dropped; threat uses the separate regime and the suspended slot |

Anti-thrashing: drive hysteresis (exists); decide only on triggers (exists); switch margin 0.15; continuity bonus growing with progress; switch at step boundaries unless threat; cooldown on the candidate just left; at most one jump per N seconds; respect `InterruptionClass`. Emotions and opportunities need to raise a trigger (`STRONG_ANOMALY`, `MAJOR_EVENT_OR_OPPORTUNITY`), or they cannot interrupt anything. Every cancel or failed step records a reason: no silent drops.

### 3.6 Emotions

Transient fear, anger and joy, each a bounded value with source and expiry, raised from perceived events (canon §14: no mood). Fear closes T3/T4 and scales D. Anger raises confrontation of the culprit. Joy favours repeating. Extremes admit authored outbursts that still compete and are logged. Because they change decisions, they must be saved or rebuilt deterministically.

### 3.7 Connections

| System | Enters as |
|---|---|
| World events | evidence → triggers, emotions, opportunity urgency |
| Capability tags, crafting | tier generation: requirement matching on beliefs (#131) |
| Gerald | perceived actor: subject of candidates and culprit of emotions; relationship stays in `ActorRelationshipStore` |
| Traits | weights in frame and score only |
| Memory | beliefs (N), tried record (K), habits and associations (L), #133 last-seen (E) |
| Player suggestion | P, plus it may admit a tier-closed candidate if plausible (Q4) |
| Projects | T0 candidate; progress feeds C |

### 3.8 Explainability and determinism

Trace per decision: trigger, frame (open tiers and why), candidates with each term, vetoes, draw, winner, what was cancelled. A player-facing line comes from the two largest terms ("bored and curious", "hungry").

Draws use a keyed hash of `(run seed, decision counter, candidate stable key)`, not a shared stream, so insertion order and new sources do not shift outcomes. The #131 contract notes a persisted run seed does not exist yet. Cap subjects, bindings and candidates per tier.

### 3.9 Suggested slices

1. Term-based score, confidence as multiplier, current-intention margin.
2. Seeded draw and trace.
3. Curiosity trait, tiers T0-T3, tried record.
4. Jump/interests; threat source in the living scene.
5. Emotions, then T4 whims.

Calibrate over many seeds: share of picks per tier, switches per minute, needs left red.

## 4. Worked examples

Traits unless stated: curiosity 0.8, risk tolerance 0.5, independence 0.5. `u = (value − 0.45) / 0.55`, clamped (matches `drive_state.gd:42`).

**1. Bored and safe.** Stimulation 0.85 (`u` 0.73, `u²` 0.53), nothing pressing.

| Candidate | N | K | other | S | chance |
|---|---|---|---|---|---|
| skip stones (T0, tried 6×) | .53×.5 = .26 | .05 | L .20, E −.05 | .46 | 66% |
| blow the conch (T3, new) | .53×.7×.5 = .19 | .35 | E −.05, D −.02 | .46 | 33% |
| put a coconut shell on the crab (T4) | .53×.6×.4 = .13 | .35 | E −.10, D −.10 | .28 | 1% |

If the player suggests the conch: `P = .175`, `S = .64`, conch 64%, stones 35%, whim 1%. A strong nudge, not a command.

**2. Hunger jumps the queue.** Building (step progress 0.6): `S = .35 + .16 − .10 = .41`; challenger needs > .56. Known food: `S ≈ u² × .95`. Hunger 0.62 → .09; 0.80 → .39; 0.90 → .64: jump, shelter becomes an open interest and later competes again with its project value.

**3. Desperate, no known food.** Hunger 0.90 (`u²` 0.67), not bored.

| Candidate | N | K | E, D | S | chance |
|---|---|---|---|---|---|
| search the wreck (T1) | .13 | .10 | −.10, 0 | .13 | 21% |
| throw a rock at the coconuts (T2, knows shaking drops them) | .23 | .20 | −.10, −.13 | .20 | 79% |
| eat an unknown mushroom (T3) | .16 | .20 | −.02, −.39 | −.05 | rejected |

With risk tolerance 1.0 the mushroom's D falls to .18 and `S = .16`: odds become about 17 / 65 / 18%. Same rules, another Wilson.

**4. Gerald steals a tool during building** (current `.41`, needs > .56). Chase: `E_m = anger × 1.0 × 0.8`, `E .12`, `D .03`. Anger 0.9 → `.57`: jumps, shelter parked. Anger 0.7 → `.41`: a shouted reaction beat, keeps working. Repeated thefts raise anger through Wilson's association with Gerald.

**5. Palm falls mid-experiment.** Separate threat regime, no score comparison: experiment suspended, dodge. Fear 0.8 then closes T3/T4 and multiplies D by 1.8. The restored experiment is revalidated; if the conch is now buried or fear makes it unattractive, it is dropped with a logged reason.

## 5. Open product questions

1. **How often may Wilson do nonsense?** (a) rare, about 1-2% of bored decisions; (b) noticeable, 5-10%; (c) player-visible "mood for mischief" episodes. Canon §11.4 excludes unmotivated actions, so (a)-(c) should count boredom + curiosity as the motive and say so.
2. **How long are plans?** (a) one prerequisite step (#131 today); (b) authored methods of 3-4 steps (proposed); (c) a planner.
3. **What does the player see?** (a) only animation and thought beats; (b) current action plus a short "on my mind" list (proposed); (c) full Sims-like editable queue, which conflicts with suggestions never being commands.
4. **Can a suggestion open a closed tier?** (a) no, only reweights (canon-safe); (b) yes, if plausible and not dangerous.
5. **Emotion set.** (a) fear + anger first; (b) plus joy; (c) plus named states such as sadness, which canon holds unvalidated.
6. **Extreme states.** (a) only clear the queue; (b) also authored outbursts (proposed); (c) temporary loss of control.
7. **Are traits fixed?** (a) fixed per run; (b) drift slowly with history.
