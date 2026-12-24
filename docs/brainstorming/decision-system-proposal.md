# Decision system: proposal

Status: CONSUMED (2026-12-24, Refs #131). Accepted content now lives in canon (`DOMAIN_OPERATIONS.md` §13, `BEHAVIORAL_MODEL.md`, `GUARDS_AND_CALIBRATION.md` §11, `SCENE_VALIDATION.md` §13, `PROJECT_CONTROL.md`); where this file differs, canon wins. Part 3 is answered on #131. Original proposal status: **not canon, not implemented.** It builds on [decision-system-research.md](decision-system-research.md) and says where it departs from it. All numbers are starting points for calibration. Code claims were checked on `main` at `4996373`; paths are under `src/`.

- **Part 1** (two pages): the design, for discussion.
- **Part 2**: the detail an implementer needs.
- **Part 3**: decisions that belong to the operator.

---

# Part 1. Overview

## The idea

Wilson always has one **activity**, and up to three **wants** waiting behind it. That is his queue. Needs, emotions, traits, memory, the world, Gerald and the player all influence the queue in the same way: they make some option worth more or less to him, on one shared scale.

He only ever asks himself two questions:

| Question | When | How it is answered |
|---|---|---|
| **"What now?"** | He is free: something ended, failed or was abandoned | A weighted, seeded draw among good options. This is where surprise lives |
| **"Is this worth stopping for?"** | He is busy and something changed | No dice. The new option must clearly beat what he is doing |

Keeping the dice out of the second question matters. If chance is drawn again every time something changes, rare acts stop being rare and nothing gets finished. In a toy model (§2.13), redrawing every 3 seconds with no switching cost took Wilson from about 0.3 to 11 abandoned activities per minute, and left him at maximum hunger 29% of the time.

## What sets his state of mind

Two numbers are computed each time he decides. Neither is stored.

- **Focus** (0 to 1): how much the worst bodily need occupies him. High focus shrinks the value of everything optional.
- **Reach** (0 to 1): how far from routine he will look. It rises with curiosity combined with boredom or monotony. It also rises, less far, when a need is pressing and he knows no solution.

Reach opens the rungs of a ladder:

| Rung | Example | Reach needed |
|---|---|---|
| Routine | continue the shelter, eat known food | 0 |
| Familiar | something he has done and remembers how it went | 0 |
| Similar | new object, but like one he knows | 0.20 |
| New | can be tried, outcome unknown | 0.40 |
| Whim | lick a stone, talk to a coconut | 0.60 |

So the state of mind changes both **breadth** (which rungs are open) and **value** (what each option is worth), as you proposed.

## What an option is worth

```text
worth = bodily need it relieves + optional reasons − effort − perceived danger

optional reasons = boredom relief + curiosity + liking/habit/project
                   + emotion + suggestion + closing window
                   (capped, then reduced by focus)
```

A need counts only as much as Wilson **believes** the option will help. Today belief is added to the score instead of multiplying it, so being certain works like being hungry (§2.12).

## How the queue moves

| What happens | Effect |
|---|---|
| **Finish** | Activity ends, he asks "What now?". Wants compete with everything else |
| **Cancel** | The activity stopped making sense. Dropped, with a reason |
| **Jump** | Something clearly better appears. The old activity becomes a want |
| **Clear** | An overwhelming need or emotion. Wants that do not serve it are dropped, with a reason |
| **Threat** | A falling palm. Separate reflex path with no scoring, as today |

A want is an intention, not a promise. It fades, and it returns only by winning. That is what makes this less linear than The Sims.

## What makes stories

One new memory, the **experience ledger**, records what Wilson did to what kind of thing and what he saw happen. From that single record come learned interactions, curiosity about the untried, getting tired of repetition, and disappointment.

An example using only general rules, with nothing written for the scene:

> Nothing new has happened for ten minutes and Wilson is curious. Reach passes 0.60 and he talks to a coconut. It relieves boredom, and he grows slightly attached to that coconut. He does it again on other days. Gerald takes the coconut. Losing something he is attached to, with a visible culprit, raises anger. The chase beats the shelter work, which becomes a want.

## How content grows

A new object, need, trait, emotion or action is a row of data that uses a small fixed vocabulary (§2.9). Code changes only when that vocabulary itself needs a new word.

## What could make this fail

1. **It works but nobody can see it.** Rich decisions behind identical animations look random. Every action needs at least a readable pose, and the reason must show.
2. **Too little content.** With 14 things to try, the toy Wilson exhausted novelty in two hours. Variety must come from combinations and a changing world.
3. **Wilson only tries things that work.** If options are generated from the conditions for success, he never fails and never surprises (§2.3).
4. **Everything arrives at once and cannot be tuned.** The new scene can be built in one go, but the rules should first run without graphics on a small test island (§2.15).

---

# Part 2. Design

## 2.1 Mental state

| Layer | Contents | Stored? | Owner |
|---|---|---|---|
| Needs | hunger, energy, comfort, stimulation, **thirst (new)** | yes | `DriveState` |
| Traits | curiosity, risk tolerance, independence; fixed for the run | yes, **new store** | `TraitProfile`, Wilson cognition |
| Emotions | fear, anger, joy; each with intensity, subject, cause and expiry | yes, briefly, **new store** | `EmotionStore`, Wilson cognition |
| Focus, reach | derived per decision | no | decision pipeline |

```text
u(need)        = existing DriveState.urgency: 0 below 0.45, 1 at 1.0
pressure(need) = u^1.5
focus          = highest pressure among needs other than stimulation

restlessness   = max( u(stimulation), monotony )
monotony       = time since something was new to him / 10 min, capped at 1   (from the ledger)
reach          = max( curiosity × (0.3 + 0.7 × restlessness),
                      min(0.5, pressure of a need with no familiar solution) )
                 + small shift from joy (≤ 0.15), clamped to 0..1
```

- **Why monotony.** Boredom alone does not work as the gate. Wilson relieves boredom long before it gets high: in the toy model stimulation stayed below about 0.71 for 95% of activity endings, and whims happened **zero** times in two hours. The research's gate (`u_stim ≥ 0.7`) needs stimulation of about 0.84. With monotony added, whims came out at about 3 per hour for curiosity 0.8, 1 for 0.7 and none for 0.55.
- **Desperation stops at 0.5**, so it opens "new" but never "whim". A starving Wilson tries odd food; he does not chat to coconuts.
- **Curiosity and boredom stay different** (canon §5). Boredom wants anything *fresh*. Curiosity wants what is *unknown*.
- Traits stay in a narrow range and never drift (`GUARDS_AND_CALIBRATION.md` §3).

## 2.2 Emotions

Emotions come from **appraisal**: perceived evidence compared with what Wilson wants, expects and cares about. Appraisals are a closed list: `harm_expected`, `goal_blocked_by_actor`, `lost_something_valued`, `better_than_expected`, `goal_reached_after_effort`. Associations scale intensity, so repeated thefts by Gerald anger him more.

Each emotion is always **about something**. Fear of a palm raises the perceived danger of palms and that place, not of everything. The research proposed that fear closes experimentation and scales all danger. Canon forbids that: "a fear of mushrooms must not globally suppress unrelated beach exploration" (`GUARDS_AND_CALIBRATION.md` §8).

Lasting effects go to associations, beliefs and the ledger. There is no mood.

## 2.3 Where options come from

All sources produce the same kind of candidate and read **only** beliefs, perception and Wilson's own state.

| Source | Rung |
|---|---|
| Projects, habits, wants | routine |
| Ledger: this action on this kind of thing had this result | familiar |
| Ledger evidence for things with the same tags, not this kind | similar |
| Attempt conditions met, no evidence | new |
| Actions marked `expressive` | whim until tried, then familiar with that subject |
| Player suggestion, Director | adds its reason to a matching candidate, or proposes one |

Three rules keep this sound:

1. **Attempt conditions are separate from success conditions.** To *try* joining two things, Wilson needs two things he can hold and something that ties. Whether an axe results is decided by the World at commit. The #131 draft matches candidates against an action's `requirements`, and `ActionExecutionService.start` refuses to start when they fail. If success conditions are placed there, Wilson only ever attempts what works, which gives away the answer and removes failure. An action therefore needs an **ordered list of outcomes**, chosen at commit from World truth, the last being "nothing useful happens". Today one resolution is fixed at start.
2. **Duplicates merge.** Two reasons for the same act form one candidate with both reasons. `SIMULATION_CONTRACTS.md` requires this, but the orchestrator only appends and sorts. Today a suggestion to eat would compete against Wilson's own wish to eat instead of supporting it.
3. **Gathering is the only chaining.** If the only thing missing is a participant, the activity becomes fetch, fetch, act: at most three fetches and one act. Any other unmet condition excludes the candidate. This is derived, so it needs no authored methods per action (research) and no planner. #131 allows a single step, which cannot collect stone, handle and fibre.

## 2.4 Worth, on one scale

0 means indifferent. About 1 means he can think of nothing else.

| Term | Formula | Range |
|---|---|---|
| **N** bodily need | Σ pressure × share of the deficit removed × believed chance it works | 0..1 |
| **B** boredom relief | the same formula for stimulation; the drop shrinks with repetition | 0..1 |
| **K** curiosity | 0.35 × curiosity × unknown | 0..0.35 |
| **L** liking | habit ≤ 0.20, association ±0.15, project ≤ 0.35 | −0.15..0.35 |
| **M** emotion | 0.75 × intensity × fit | 0..0.75 |
| **P** suggestion | 0.25 × (1 − 0.6 × independence) × trust factor (0.5 to 1) | 0..0.25 |
| **W** window | how soon the chance disappears | 0..0.20 |
| **E** effort | believed distance, fetches, tiredness | 0..0.25 |
| **D** danger | believed harm × (1 − 0.7 × risk tolerance) × (1 + fear of this subject) | 0..0.75 |

```text
worth = N + min(0.75, B + K + L + M + P + W) × (1 − 0.7 × focus) − E − D
```

- `share of the deficit removed = min(1, expected drop / (need − 0.45))`. A single berry is worth less when starving.
- Boredom is a need, but it sits with the optional reasons. Otherwise a very bored Wilson could prefer a game to food while starving.
- **Guarantee to test:** once a need reaches about 0.82 and Wilson knows a near and safe solution he trusts, no combination of optional reasons can beat it. This holds by construction, without special priority.
- Director bias uses P's budget. Attachment raises how readily he notices a thing, not its worth (`GUARDS_AND_CALIBRATION.md` §5.3).
- Compared with the research: boredom counted three times there (in N, in K and in the gate). Here it is in B and reach only. Continuity appeared twice (bonus and margin). Here it is only the switching cost below.

## 2.5 "What now?"

1. Keep candidates on open rungs. If the last step taught him something and the goal is unresolved, compete **only among ways to continue that goal**, at most three times in a row. This is canon's tactical scope.
2. Drop anything worth less than 0.12 (the worth of idly looking around) or less than half of the best.
3. Pick a rung with weight `rung weight × best³`, using 1, 1, 0.8, 0.6 and 0.05 from routine to whim.
4. Pick a candidate inside that rung with weight `worth³`.

Choosing the rung first means 200 generated experiments do not drown three routines. Idle is always a candidate, so doing nothing for a while is a choice and not a bug.

**Determinism.** Each candidate gets its own number from a keyed hash of `(run seed, decision number, candidate key)`. Adding an object or reordering sources does not change the draw of the others. No shared random stream is used.

## 2.6 "Is this worth stopping for?"

```text
switch if  worth(best new) > worth(current, recomputed) + 0.10 + 0.15 × progress of current step
```

There is no draw and whims cannot take part. The switch waits for a safe point when `InterruptionClass` forbids stopping.

| Trigger | Question asked |
|---|---|
| Activity ended, failed or is impossible | What now? |
| Need entered a higher band, strong emotion, closing window, player signal | Worth stopping for? |
| Idle for about 10 s | What now? |
| Immediate threat | neither; reflex path |

**Against thrashing:** need bands with hysteresis (exist), switching cost that grows with progress, no dice while busy, and an option he just left loses 0.15, fading over 30 s, unless its situation changed.

**Against stalls:** every activity step has a time limit, and every failure to move or start raises `ACTION_INVALIDATION` with a reason. Today a rejected start or a blocked route is only written to the trace. No trigger follows, so Wilson waits until something else wakes him.

## 2.7 The agenda (the queue)

```text
Agenda
  current      activity: goal, reason, steps left (≤ 4), progress
  suspended?   one slot, only for threat interruption (exists)
  wants[≤ 3]   goal, bindings, reason, strength, expiry (about 5 min)
```

A want is created when a jump displaces an activity, when a strong runner-up of a different motive loses a draw (worth ≥ 0.30), or when something needed is missing ("find the stone").

A want is a candidate source with a small bonus (0.05). It never restores itself, is not a stack and has no order of execution. The weakest drops out when a fourth arrives. The screen shows wants by current worth.

**Clear** happens at need pressure ≥ 0.85 or emotion intensity ≥ 0.85.

This departs from the research, where the visible queue only listed remains of interrupted work. Letting runners-up in is what makes it a queue of intentions: the player sees "next: swim", then sees Wilson change his mind.

## 2.8 Learning, novelty, habits and memory

**Experience ledger** (new, owned by Wilson cognition)

```text
key    (action, perceived kind of each participant)
value  counts per perceived outcome, felt relief or harm, first and last time
```

| Derived | How | Fades? |
|---|---|---|
| believed chance it works | outcome share; borrows from same-tag things while evidence is thin | by contradiction |
| unknown | falls with evidence, more slowly if outcomes vary | no; it does not regrow with time |
| freshness | falls with recent repetition | recovers in about 15 min |
| monotony | time since the last first-time outcome | — |

The research used one "novelty" value that recovers with time. That would make Wilson forget he already knows the answer. *Unknown* and *stale* are different things.

The ledger is where `LearnedSemanticInteraction` gets its evidence. #131 therefore needs no separate store for learned interactions. It records **outcomes**, not failures, so it respects the ban on universal failure counters (`DOMAIN_MICRO_LOOP.md` §9), but that section needs a clarifying sentence.

- **Habits:** existing `HabitStore`. A cue plus repeated activity strengthens it; it feeds L.
- **Associations:** existing `AssociationStore`; feeds L and emotion intensity.
- **Place memory (#133):** a belief about where a thing was last seen, with age. It gives believed distance for E. If the thing is not there, that is evidence, and "search nearby" becomes an ordinary candidate. A curious Wilson searches longer because K is higher; a hungry one gives up because focus shrinks K. No impatience trait is needed.
- The living scene currently learns beliefs only. Associations, habits and episodes have learning services, but that scene does not use them.

## 2.9 Adding content by data only

| To add | Declare | Example |
|---|---|---|
| Object | kind, material, tags, properties, what can be perceived and how | opened coconut: `container`, `drinkable` |
| Action | roles, **attempt** conditions, ordered outcomes, duration, interruption class, flags, pose | below |
| Need | rate, start value, label | thirst: rate, "thirsty" |
| Trait | range, which terms it scales | risk tolerance: scales D |
| Emotion | appraisals that raise it, fade time, responses | anger: `goal_blocked_by_actor` → `confront(subject)` |

```text
action: taste
  roles: actor, target
  attempt: target within reach
  outcomes: [target edible and harmful → felt_sick; target edible → ate_a_bit; otherwise → tasted_nothing]
  flags: exploratory, expressive          pose: bring_to_mouth
```

With this row alone, Wilson can taste a berry (useful), a mushroom (risky) or a stone (silly).

**Closed vocabulary, changed only in code:** the nine worth terms, reach shifts, appraisals, emotion responses (`avoid`, `confront`, `repeat`, `celebrate`), rungs, the predicate grammar and the World effects.

**Load checks:** unknown tags, a need that nothing can relieve, an action with no fallback outcome, an emotion with no fade, an `expressive` action without a pose.

This is not possible today: the list of needs is a constant (`drive_state.gd:14`), relief is defined per action, and execution is composed by hand per intention.

## 2.10 Connections and ownership

Every arrow into a decision is a **read**. Every change goes through the owner's command, after the World accepted an outcome or Wilson perceived something.

| System | Owner | What decisions read | What writes to it |
|---|---|---|---|
| World, weather, events | World | nothing directly; only what was perceived | action outcomes, World rules |
| Tags, crafting | content + World | *believed* tags and properties | transformations at commit |
| Needs | `DriveState` | pressure (N, B) | time; grounded relief |
| Traits | `TraitProfile` | weights | run creation only |
| Emotions | `EmotionStore` | M, D, reach shift | `EmotionAppraisalService`, from evidence |
| Beliefs, last seen | `BeliefStore` | N, E, D | perception, learning |
| Experience | `ExperienceLedger` | N, B, K, monotony | perceived own outcomes and felt relief |
| Habits, associations | existing stores | L | `ExperienceLearningService` |
| Agenda | `CurrentIntentionStore`, extended | current, wants | decision commit coordinator only |
| Projects | `ProjectStore` | L, stage progress | grounded contributions |
| Gerald | `ActorStateStore`, `ActorRelationshipStore` | what Wilson sees him do | his own rules |
| Suggestion | `PlayerRunState` | P | player input |
| Presence | `PresenceRelationship` | trust, as a factor in P | attribution |
| Director | `DirectorStateStore` | bounded bias | Director |

- **Gerald** keeps his simple rules, but they should select by tag ("unguarded and edible"), and his acts must reach the World as events. Today the living scene passes him no stimuli, and he only walks a fixed route. Wilson's opinion of Gerald is an association, separate from Gerald's opinion of Wilson.
- **Suggestions** are an ordinary reason. A suggestion may raise reach by one rung for that candidate alone (decision 7).

## 2.11 Explainability

Each decision records: question asked, trigger, focus and reach with their inputs, candidates with every term and its source record, exclusions with reason, draw numbers, winner, and what happened to the agenda.

- **Player:** one short line from the two largest terms ("bored, never tried this"), plus the wants.
- **Developer:** "why this?", "why not that?" for any candidate, and replay of one decision from seed and state.
- Nothing leaves the agenda without a recorded reason.

## 2.12 Current code: keep, change, drop

| Piece | Verdict |
|---|---|
| Orchestrator order, World commit, perception boundary, `ReconsiderationGate` | keep |
| `DriveState` bands, hysteresis and `urgency()` | keep; make the need list data |
| Belief, habit, association, episode stores; interruption classes; threat regime and suspended slot | keep |
| `DecisionCandidate` | change: named terms with sources, rung, lead motive |
| `DecisionRouter` | change: two questions and the seeded draw. Today it takes the maximum and ignores `current_intention` |
| `CurrentIntentionStore` | change: add steps and wants |
| `ProjectCandidateSource`, habit, suggestion and Director sources | change: emit terms on the shared scale |
| Per-intention executors | replace with one generic step executor |
| `DriveBackedBelievedOpportunity…`, `NeedDrivenInvestigation…`, `DriveCandidateSource` | drop once the ledger source covers their cases |
| `AuthoredChest…`, `AuthoredToolOpportunitySource` | drop (already planned by #131); they read World truth |

Two scale defects are confirmed:

- **Belief works as desire.** A barely pressing need with a confident belief scores about 1.2 (0.1 base + 0.95 belief + 0.2 urgency), against a fixed 0.35 for the shelter. Any pressing need with a known target wins.
- **Rain outranks starvation.** The rain habit is `TACTICAL`, and the router picks any tactical candidate before looking at others. Rain should raise discomfort and compete normally.

## 2.13 Worked numbers

Curiosity 0.8, risk tolerance 0.5 and independence 0.5 unless stated. Chances of success and harm are assumed inputs.

**Bored, nothing pressing** (stimulation 0.85, reach 0.65)

| Option | Rung | Worth | Chance | Chance if the player suggests the log |
|---|---|---|---|---|
| Strike the log with a conch | new | 0.57 | 63% | 73% (worth 0.67) |
| Skip stones, somewhat stale | familiar | 0.40 | 35% | 25% |
| Talk to a coconut | whim | 0.46 | 3% | 2% |
| Continue the shelter | routine | 0.24 | below half of best | — |

**Hunger interrupts the shelter** (step 60% done)

| Hunger | Food | Shelter | Needed to interrupt | Result |
|---|---|---|---|---|
| 0.70 | 0.24 | 0.28 | 0.47 | keeps building |
| 0.80 | 0.43 | 0.23 | 0.42 | jumps; shelter becomes a want |
| 0.90 | 0.65 | 0.17 | 0.36 | jumps |

**Starving, no known food** (hunger 0.90; reach 0.5 from desperation)

| Option | Risk tolerance 0.5 | Risk tolerance 0.8 |
|---|---|---|
| Strike a closed coconut | 0.27, 69% | 0.29, 50% |
| Search the wreck again | 0.16, 18% | 0.16, 10% |
| Taste a red mushroom | 0.17, 13% | 0.30, 40% |

**Gerald steals a tool** during shelter work (0.54 needed). Anger 0.9 gives the chase 0.61, so it jumps. Anger 0.7 gives 0.46: he shouts and keeps working.

**Toy model.** A 100-line throwaway script (12 seeds, 2 simulated hours each; one hand-made list of activities, no space or world). It exposed the monotony problem and the redraw problem. It says nothing about the real game's rates, and it is not in the repository.

## 2.14 Performance and bounds

| Bound | Start value |
|---|---|
| Subjects considered: perceived first, then remembered | 12 |
| Fillers per role, bindings per action | 4, 6 |
| Candidates after merging | 64 |
| Fetches per activity, wants, active emotions | 3, 3, 4 |
| Ledger entries (oldest, least informative removed first) | 256 |

- Actions are indexed by the tags their roles need, so cost follows what is nearby and not the size of the catalogue.
- Work happens on triggers only, never per frame. "Worth stopping for?" can skip rungs above familiar.
- A subject skipped by the cap gains priority next time; otherwise the thirteenth object would never exist for Wilson.
- Cost must be measured with the probe. No timing was measured for this proposal.

## 2.15 Build order

This fits #131's plan: requirements first, then a new scene in one go. Steps 1 to 8 run headless. From step 4 they run on a **test island without graphics**, made of the same content the new scene will use.

| # | Step | Proof |
|---|---|---|
| 1 | Worth terms, merging, two questions, seeded draw, trace, persisted run seed and decision counter | the tables in §2.13 as tests |
| 2 | Generic step executor (move, fetch, act), time limits, failure triggers | no stall under blocked routes |
| 3 | Needs and traits as data; thirst | a sixth need by data only |
| 4 | Entity definitions, perceivable tags, outcome lists; ledger; generic candidate source (#131 steps 1 and 3) | second object works with no code |
| 5 | Reach, ladder, expressive actions | whims appear only when curious and restless |
| 6 | Agenda wants; jump, clear | wants return, expire and are explained |
| 7 | Emotions; threat source; Gerald's acts as World events | theft → anger → chase → return |
| 8 | Place memory and search (#133) | four dispositions of "The Thing Is Gone" |
| 9 | New scene, readable poses, reason line; calibration; old scene and old sources removed | §2.16 |

#131's World steps (renewal, transformation, creation, assembly) can proceed in parallel. The axe needs assembly **and** step 4. The current scene stays untouched as a reference until step 9.

## 2.16 Verification

**Rule tests:** bounds and finiteness of every term; the urgent-need guarantee; same seed and state gives the same choice under reordered input; adding an unrelated candidate changes no other draw; save and load in the middle of an activity; nothing hidden is read; every agenda exit has a reason.

**Probe over at least 50 seeds.** First envelopes to argue about:

| Measure | Start envelope |
|---|---|
| Whims per simulated hour, curious Wilson | 2–4 |
| Abandoned activities per minute | < 0.5 |
| Longest time with neither activity nor chosen idle | < 2 s |
| Time at maximum need while a known solution exists | about 0 |
| Largest share of one activity family in free time | < 40% |

**What "emergent story" means here.** A **story chain** is a path in the trace where an event changed Wilson's state, that state was among the two largest terms of a later decision, and that decision changed the World or another actor. Each term carries its source record, so chains can be counted automatically. We track:

- chains per hour with at least three links across at least two systems;
- distinct chain shapes per run, and how much two seeds overlap (low is good);
- **callbacks**: decisions caused by something more than five minutes old.

**The test that can prove us wrong:** switch off one system at a time (traits, emotions, ledger, wants) and compare. If chains and variety barely change, that system is decoration and should be cut.

**Human check:** the operator watches three ten-minute runs, retells them from memory, and we compare that with the trace. A chain nobody noticed does not count.

## 2.17 Canon that must change

| Document | Change |
|---|---|
| `BEHAVIORAL_MODEL.md` §5, §11.4, §12 | thirst; restlessness as the motive for whims; wants |
| `DOMAIN_MODEL.md` §15, §17 | thirst, emotions and ledger in cognition; agenda |
| `DOMAIN_OPERATIONS.md` §13 (#131 draft) | attempt versus outcome conditions; up to three fetches; ledger as evidence for learned interactions |
| `DOMAIN_MICRO_LOOP.md` §9 | outcome evidence is allowed; failure counters stay banned |
| `SIMULATION_ORCHESTRATION.md` §9–12 | the two questions; executor failure as a trigger |
| `STATE_REQUIREMENTS.md` §4, §9.2, §16 | persistence of thirst, wants, emotions, ledger and seed |
| `GUARDS_AND_CALIBRATION.md` §11.2, §11.4 | rung weights; what counts as a motive |
| `MUTATION_AUTHORITY.md`, `AGENTS.md` | new owners; wants are bounded interests, not an intention stack |

## 2.18 Where this departs from earlier ideas

| Earlier idea | Here | Why |
|---|---|---|
| Research: a separate condition per tier | one reach number and one threshold per rung | new influences add to one number |
| Research: whims gated by high boredom | monotony added | the level is rarely reached |
| Research: novelty recovers with time | unknown and stale are separate | he should not forget answers |
| Research: fear closes experiments | fear is about its subject | canon |
| Research: independence alone scales suggestions | trust included | canon §18 |
| Research: authored multi-step methods | derived fetch chain | no authoring per action |
| #131: candidates from action requirements | attempt conditions only | failure must be possible |
| Operator: build it all, then test in the scene | same, plus a headless test island first | many new rules at once cannot be tuned by eye |

---

# Part 3. Operator decisions, by impact

**1. How much common sense does Wilson have when he experiments?** This decides whether the axe takes minutes or days.
- (a) *Blind:* he may tie a berry to a crab. Very funny, may never find the axe.
- (b) *Plausible:* he combines things whose visible traits suggest a use, such as hard, long or stringy, and often fails.
- (c) *Inventor:* he mostly tries things that work.
- **Recommendation: (b)**, with blind combinations left to whims.

**2. What is the queue?**
- (a) *A display of leftovers:* only interrupted work appears.
- (b) *Real but loose wants:* "next: swim" appears, and he may change his mind when Gerald shows up.
- (c) *A Sims queue:* ordered, executed in sequence.
- **Recommendation: (b).**

**3. How often does he do nonsense?**
- (a) About once per simulated hour.
- (b) 2 to 4 per hour when curious and restless, none otherwise.
- (c) Episodes: ten minutes of licking stones, then normal.
- **Recommendation: (b)**; (c) can come later as an emotion.

**4. Can curiosity seriously hurt or kill him?**
- (a) Never: a bad mushroom means a stomach ache.
- (b) It can weaken him; death comes only if he then ignores other problems.
- (c) One bite can kill.
- **Recommendation: (b).** It fits "death possible but rare" and leaves the player time to act.

**5. What do extreme states do?**
- (a) Only reorder: starving Wilson drops everything and eats.
- (b) Also allow outbursts that still compete: furious Wilson kicks his own shelter.
- (c) Loss of control: he rages and ignores food.
- **Recommendation: (b)**, after (a) works.

**6. What does the player see of his mind?**
- (a) Only poses and thought bubbles.
- (b) The current activity with a short reason, and up to three wants.
- (c) The same, on demand when Wilson is selected.
- **Recommendation: (c)**, so the diorama stays clean.

**7. Can a suggestion push him beyond what he would consider?** You suggest licking the stone to a calm Wilson.
- (a) No: it only strengthens options he already has.
- (b) One rung further, if he does not think it dangerous.
- (c) Anything possible, and he may refuse.
- **Recommendation: (b).**

**8. Which emotions come first?**
- (a) Fear and anger: palm and Gerald scenes.
- (b) Plus joy: he repeats a lucky trick and overreaches.
- (c) Plus sadness: he sits where the lost coconut used to be.
- **Recommendation: (b).** Canon still considers sadness unproven, but the coconut story is a good argument for it later.

**9. How long can a plan be?**
- (a) One preparation step: pick up, then use.
- (b) Up to three fetches, then act: enough for the axe.
- (c) Real planning: he makes an axe in order to cut wood in order to build.
- **Recommendation: (b).** Longer efforts belong to projects.

**10. How different is each run's Wilson?**
- (a) Always the same.
- (b) Recognisably Wilson, with a noticeable lean: one tries everything, another repeats routines.
- (c) Extremes: a coward or a daredevil.
- **Recommendation: (b).** A curiosity range of about 0.55 to 0.85 means that some Wilsons almost never do nonsense, which is worth accepting knowingly.
