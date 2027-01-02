Status: OPEN

# Slice 1 working notes (spec: 2026-12-28-interaction-and-mind-spec.md section 4)

Remote branch `runtime/slice1-coconut-scene`, draft PR #298. Recovery: read this file, then
`git log --oneline origin/main..`, then take the first open part. One agent, one part; large files
by grep and short ranges only.

## Parts

Each part has its own focused test and leaves the live game working. Parts 1 to 6 change no choice
of the live game: the planner runs beside today's sources and only logs.

| Part | Contents (spec) | Needs | Done when |
|---|---|---|---|
| [x] **1. Motives** | `Motive`; `MotiveProjection` for needs and emotions, with the quotas (3.4); `condition` on `WorthReason`, one condition counts once across terms (3.5) | - | `motive_projection_test` |
| [x] **2. What he expects of an act** | one read interface over the ledger for the planner: which acts he believes give a condition, chance `p`, firmness, leading cue; authored requirements as conditions (3.3, 3.5) | 1 | every believed act for a condition in stable order; nothing hidden from the World (`act_expectations_test`) |
| [x] **3. Backward planner** | `backward_planner.gd`: OR/AND over conditions, a step factor (1.0), insistence, one doubt once, 4 acts, 48 conditions, no cycles; the formula table of 3.5 as test cases (3.5) | 2 | table values; 4.3 row 1 (equal to 1e-6) met; row 15: counts met, the 5 ms only typically (see below) (`backward_planner_test`) |
| [x] **4. Shadow run**: gate accepted by the owner | planner composed beside today's source behind one switch, its choices logged; `confront` on `strike` and `slam`, for things only, in the shadow reading (4.1 beat 8) | 3 | 4.3 rows 2 to 4 with the decision map, over 30 prepared states, with row 2 at 65%: see "Gate of part 4, accepted" |
| [x] **5. Prepared scene** | the scenario of section 4 as a bootstrap definition, with its one-change variants | - | loads and restores; may run beside 2 and 3, and is used by 4 (`prepared_scene_test`) |
| [x] **6. Goal motives** | open requirements of the active project as `filled:` motives with insistence 0.5; `pull(t)` as a pure function (3.7); `blocked` derived, not yet saved | 3 | 4.3 row 5: met (`goal_motives_test`, `gate_rows.gd`) |
| [x] **7. Interest curve and giving up** | `pull(t)` replaces today's fade; given up at two days with its moment; taken up again on seeing a part that serves (3.7) | 6 | 4.3 row 12: met in every life tried (`goal_over_time_test`) |
| [x] **8. Sign and pause**: built, row for the owner | `sign` on needs, arming, the two moments; pause after relief (3.2, 3.7) | - | 4.3 row 11, first half: not met as written, see below (`sign_and_pause_test`) |
| [x] **9. Venting** | an anger ends for a reason, halving, sweeter joy after vain tries (3.2); 4.3 row 9 unchanged | - | its own test, with 4.3 row 9: met (`anger_ends_test`) |
| [x] **10. Pursuit** | the one record with `returns_to` in `CurrentIntentionStore`, the `thread` gain (3.6), urgent guard | 4, 6 | `pursuit_test`: met |
| [x] **11. Dreams**: built, one control to read | goal format in the loader, seeds, `waiting`, `blocked`, raft sheet, `wreck` tag (3.7) | 6, 8 | 4.3 row 6: met; row 7: met, its control only for a man who has handled things, see below (`dreams_test`, `vain_lives.gd`, `gate_rows.gd`) |
| [x] **12. Save version** | one snapshot version for 7 to 11 (4.2): v33 | 7 to 11 | save and restore at each beat: met (`saved_beats_test`) |
| [x] **13. Live**: built, merged with row 13 missed (operator) | planner replaces the bodily and project reasons, which are deleted with the switch; balloon rows | 12 | 4.3 rows 8, 10, 13, 14; the operator watches (4.5) |
| [x] **14. Canon and full suite** | documents named in 4.2, PR text, what the owner saw | 13 | full suite |

## Operator answers

- A given-up hut may be taken up again if he sees a part that serves.
- **Gate of part 4 accepted:** the step factor is 1.0 and row 2 asks for 65%. Rows 3 and 4 stay as they were. Steps of a
  plan keep the full pull of what is new; only what serves no plan is damped.
- In anger he never throws stones at animals: `confront` on `strike` and `slam` is for things only.
- **Decisions of 12 to 24 ms are accepted** as long as the game does not visibly freeze; that he takes longer to act is fine. The 5 ms of
  row 15 is therefore no blocker. Check for stutter at part 13.
- **Row 11, first half:** the pause rule stays as it is, and the row counts only the reliefs at which the rule allows a pause.
  This pause must later become part of the contemplation system already discussed; it is not to grow into a mechanism of its own.
- **After the three logs:** nothing is authored for what follows until the raft has a site. Given up after two days, as built.
- **Dropping what he was after** shows with the same shrug and "Desistiu disso" as giving up a work.

## Decisions and findings

- Every bodily need becomes a motive, not hunger and thirst by name: ids in code are not allowed. For
  energy and comfort the planner (part 3) must add nothing to what their own sources already offer.
- Only `confronted` is projected from emotions; `away_from` and `freed` come with their slices.
- An emotion about a kind (no body) gives `confronted:kind/<kind>`.
- "The strongest" of two reasons with one condition is by value before the band weight, as today
  inside a term.
- No live source declares a condition yet. Today anger and frustration about one thing add up; with a
  shared condition they count once, so declaring it is a change of behaviour for parts 4 and 13.
- `confront` data must not be added to the live `strike` and `slam` before part 13, or the live game
  changes: part 4 needs a way to read it in shadow only. It must also hold
  the "things only" limit.
- `WorthReason.with_value` keeps condition and band when a source weighs a reason again. Before, a
  band set on a reason would have been lost there (no source sets one today).
- Part 2 is `act_expectations.gd` (`ActExpectations`), one instance for each decision. No live code
  uses it yet. Conditions map to the ledger's effects: `relieved:<need>` is `feels:`, `given:<feature>`
  is `gives:` (so `given:what_hangs` is "what hangs comes down"). A requirement uses the same words,
  so what opening gives is what eating asks for.
- **Firmness, a choice made here:** today's ledger has none. `firm = 1 - 0.7^n`, with memory v2's rate;
  n is the fair tests with these kinds, or the lessons of the whole line for an imagined thing. So a
  new kind opens the question again, and told but never tried is not sure at all. Memory v2 replaces it.
- The leading cue is the strongest positive one present, a feature before the act on a tie. The base cue
  is named with its act (`act:strike`), or every pair of acts would seem to share one doubt.
- For part 3: a `held_by:` condition has no act in `acts_giving`; it is reached by fetching, as today.
  A requirement with an empty condition (a measure, a category, an absence, his own nature) can be asked
  of no act. One with `ways` is an OR. Chances are before daylight, place firmness and freshness, which
  today's source multiplies in afterwards.
- For part 3: two readings of `OneStepConsequence` have no condition yet, a tool of a kind he would
  make (`tool_motives`) and its worth from his own tries only (`_from_tries`).
- For part 4: `confronted:` gives no acts here, since the ledger cannot tell. It comes from `confront` data.
- Part 3 is `backward_planner.gd` (`BackwardPlanner`), one instance for each decision. No live code uses
  it. It asks the surroundings through `ExperienceCandidateSource.surroundings()`, and answers with the
  offers it was given, with only its own reasons (`source` is `planner`, the acts are in `detail`).
- An act is thought of in four ways: as offered; on a thing at hand with a tool missing (one of each
  kind, at most 6); on one of each kind that hangs out of reach; on a thing he only imagines. So food
  at hand does not make a closed fruit worthless. Of an imagined thing only the base cue speaks.
- The planner discounted by 0.9 a step until the owner set it at 1.0; `INDIRECT_DISCOUNT` of today's source is 0.8 and was not changed.
  Plans of one act are equal to today's, longer ones are not.
- **Found in part 2 and corrected there:** `expect` took an act on nothing (rest) for one on an imagined
  thing and left out his own tries with it.
- Checked in play (1,000 steps, seed 1, 200 moments): all 894 planned values equal today's to 1e-6, and
  nothing was added for energy or comfort. Every plan there had one act: at the start he knows no act
  that gives something to eat by opening. The chain shake, strike, eat needs that hunch (the test gives it).
- **Cost** (`tools/step_cost/measure_planner_cost.gd`, first island, this machine):

  | Case | Conditions | Look-ups | Median | Worst |
  |---|---|---|---|---|
  | 73 things in sight, start | 4 | 15 | 2.3 ms | 7.0 ms |
  | 219 things in sight, start | 4 | 13 | 2.9 ms | 9.0 ms |
  | 1,000 steps played | 6 | 35 | 2.7 ms | 7.8 and 11.6 ms in two runs |
  | 73 things, a hunch from every act to every feature | 8 | 154 | 11 ms | 36 ms |
  | 219 things, the same | 8 | 131 | 12 ms | 36 ms |

  It does not grow with the number of things, but with what he believes acts give. The same plan
  repeated varies about threefold, so the worst times are partly the machine. **Row 15 is not shown to
  hold:** the worst decision is over 5 ms. Keeping the shape between decisions was not built: what it
  would save, the index of acts, is about 0.2 to 0.6 ms. Decide in part 4 whether the bound is the
  median or the cost per call must come down.
- He remembers where at most 64 things are (`MAX_REMEMBERED_LOCATIONS`), so with 219 things in sight he
  forgets what hangs, and the planner with it. The measurement gives it all that hangs.
- Not in part 3: "blocked" and "no way known: investigate" (part 6), and `tool_motives` and `_from_tries`.
- The 5 ms bound (row 15) is judged on the median for now. The worst case is **open** and must be settled
  before part 13.
- Part 5 is `content/scenarios/coconut_scene.json`. It may declare through the common bootstrap what he
  already believes, the striking hunch included. Ordinary play gives him no such starting knowledge.
- Part 4 is `planned_offers.gd` and `shadow_decisions.gd`, switched on by
  `AutonomyComposition.decide_in_shadow()`; nothing in the game calls it. 150 steps with and without it
  save the same text in two variants (`shadow_decisions_test`).
- `confronts` on `strike` and `slam` is read by the shadow only. "Things only" is said as
  `receives_impact`, which no animal shows: he cannot perceive a category, so "not an animal" stayed unknown.
- **Map corrected:** it did not apply what he sees of places from where he stands, so hanging coconuts
  were only "in the grove". Maps made before this may lack options that depend on it.
- Before part 13: a blow in anger does not yet cost a tired body more, as a kick does today; emotions
  about no body stay with today's source; anger and frustration about one thing count once.

- Part 6 is `goal_motives.gd` (`GoalMotives`), read by the planner only. One motive for each open slot of the stage he works
  on; two slots filled by one act are one motive. The work under way only: a shelved one and founding keep today's reasons.
- A part at hand is worth exactly today's goal reason. With none at hand, the act that gets one carries it, as
  shake then lay_over. That a part stays up is taken for granted until his own tries say otherwise.
- **Blocked** is derived at each decision: three fair tests with those kinds without one success, and no other way. The
  ledger keeps no order, so "in a row" is read as "never once". A new act or a new kind opens it again by itself.
  Shelving a blocked work is part 11's.
- **No way known:** he looks into a thing whose look hints at the feature, or that shares at least half of what he
  perceives with a thing he knows to have it (**0.5 is a choice made here**).
- **Mended in part 4's code:** the shadow dropped what the last part of a work is worth to comfort. It now keeps it.
- **Row 5** (`roof_hangs`: the roof hangs from a palm he can shake): 81.0%, 83.4% and 82.4% on seeds 1 to 3 with the goal, 0.0%
  without, all else equal. Rows 2 to 4 did not move.
- **Cost:** where he knows no way at all, a decision with 70 offers takes about 12 ms for one such part and 24 ms for four (median, this
  machine). It belongs to the open item on row 15, to be settled before part 13.
- The goal reason of the planner is keyed by work and slot, not by the kind of work: the words for it come with part 13.

- Part 7 is behind one switch, `AutonomyComposition.pull_over_time()`, which the game does not ask for: interest still fades
  there. With the switch, the count of seconds runs to two days, in the field the save already has.
- With it on, time and blows shelve nothing. A work is given up at two days, or when blows leave no interest. It may be taken up
  again on coming back to the site beside a part that serves, and the two days start anew. Shelved works count the time as well.
- **The moment** (`give_up`) waits until his hands are free, then shows: a shrug, and "Desistiu disso" in the panel. The balloon with
  the work crossed out is part 13's. A moment still waiting when the game is saved would be lost: part 12.
- **Row 12** (`no_roof`: hut under way, no roof to be had): five whole lives, seeds 1 to 5. In each the hut was given up two days after it was
  left, and its moment came at once or within eleven steps (6 s). Not run: the 100 lives of 4.3.
- **The live game is the same** after parts 6 and 7: 700 steps of the scene and of the first island, two seeds each, save the
  same text as before them.
- Part 8 is behind one switch, `AutonomyComposition.show_needs()`, which the game does not ask for. `sign` on a need is the name of its
  moment; hunger has `belly` and thirst `dry_mouth`, the others none (**thirst is a choice made here**). The sign and the look around wait
  for free hands, as giving up does, and for an end that moves him in no other way. Rising through both bands at once is one sign.
- **The pause** follows one act that eases by 0.25 or more a need that has a sign, so neither sleep nor play. "No need above 0.45" leaves
  boredom out, as what presses on his body does elsewhere; "no threat" is no fear of harm that shows. It lasts 6 s, up to 8 s the dreamier he is.
  It holds no thought yet: seeds and waiting dreams are part 11's.
- **Row 11, first half, is not met as written** (`tools/decision_map/pause_lives.gd`, first island, seven lives of 2,400 steps led by the
  planner): 6 of 38 large reliefs (16%) had their pause. At 25 another need was still above 0.45, most often energy or thirst; 5 came within
  240 s of a pause; at 8 nothing stood in the way. The rule was left as the specification has it: **the owner decides** whether the row
  means the reliefs at which the rule allows a pause (recommended), or whether the 0.45 is raised. Of 8 blocked reliefs looked at
  closely, 2 would pass at 0.55.
- Parts 8 and 9 add to what part 12 must save: `shown_needs`, `eased` and `pause_age` of `AttentionStore`, and `blows` of an emotion.
- Part 9 is behind one switch, `AutonomyComposition.end_anger_for_a_reason()`, which the game does not ask for. An emotion that calls for
  confronting is vented when its subject changes all at once before his eyes (split, broke, rolled off), when the event says `sends_off`
  (only `chased` does), or at the third answer in vain. A blow allowed by `confronts` counts as an answer. Venting marks it answered, as
  today, and halves it. Other answers (celebrating, keeping away) end as today.
- A fresh cause keeps the count of vain answers, or failing at the thing he is angry at would never let it end.
- "A relief" is one act that eases a need of the body by 0.25; what is only fun soothes nothing. It halves without answering.
- "Joy" is every emotion that calls for celebrating (joy and pride), when it follows vain tries of the same act on the same things.
- **In the scene** (`hurt`, 8 seeds, led by the planner) his anger ended in all 8 because the coconut gave way.
- **Row 9** (one shake of `palm_1`, 120 seeds): he is hit in 52 (43%), the same with the switches of parts 8 and 9 and without.
- **Found, not mended:** two runs started from one loaded layout share the emotions it lists, so the second finds them faded or answered.
  Load the layout again for each run.
- **The live game is the same** after parts 8 and 9: 500 steps of the scene and of the first island, two seeds each, save the same text.
- Part 10 is `pursuit.gd` (`Pursuit`), owned by `CurrentIntentionStore`, behind one switch, `AutonomyComposition.hold_pursuit()`, which
  the game does not ask for. It acts on choices the planner leads; today's choices pursue nothing.
- It keeps `age`, not `since`: no owner here knows the clock. Beside the fields of 3.6 it holds `act` and `sought`, what he is doing for it
  and the effects that would show it led on, so that a failure can be told after a load. **Part 12 must save all of it**, `returns_to` too.
- **Choices made here:** an act takes up something new to pursue only when it would bring about a fifth of what he wants
  (`IN_EARNEST`), or when that is his weightiest reason; one that also serves what he is after never changes it. A failure is a try that
  happened and showed none of what it was for. When a pursuit ends, what waited takes its place for the seconds it had left.
- "Dropping it shows" uses the moment of giving up (the shrug, "Desistiu disso"), after two failures, or after 300 s when he had turned to
  something else. At it to the end, or reached or calmed, nothing shows.
- **The urgent guard** is in `PlannedOffers`. "Curiosity" includes the pull of what is new. A search for the need is an act that relieves it,
  but no direct relief. "The rest of the plan" is reckoned as the walk and acts of this step, once for each slot still open.
- Rows 2 to 5 did not move (76.1%, 27.9%, 62.9%, 81.0% on seed 1).
- Part 11 is `DreamService`, `GoalDefinition` and the pack section `goals`, behind one switch, `AutonomyComposition.dream()`, which the
  game does not ask for. The raft is data. Works with a site keep their own record in `projects`.
- **How it runs:** what he sees leaves a seed (`ProjectIdeaStore`); the pause after a relief, or `shown_by`, brings it to mind and it becomes a
  `waiting` record in `ProjectStore`, its clock stopped. With no work under way (done, given up, shelved) it is taken up, and a work makes
  it wait again. The pause carries the goal as `thought`; drawing it in the balloon is part 13's.
- `wreck` is a category of the hull's kind, read through the kind he believes it to be. It is not a tag he perceives, so the live game is the same.
- **Blocked** is a work shelved with `blocked` set: every open slot of its stage has only ways that failed him three times. It is asked
  again at each decision and goes on when there is another way. A slot for which he knows no way at all is not blocked: he still hopes.
- **Row 6** (`vain_lives.gd`: fronds hang and nothing ever falls; 20 seeds of 2,400 steps): at most three tries in 20 of 20. 15 shelved the hut, after
  which none tried again; the other 5 had tried twice. The row's second half, "a false line is revised", was not measured.
- **Row 7:** waiting, the raft is never offered as work (0%). The control **misses for a man who has just arrived: 2.0%**, where over 20% is asked.
  The log is worth most of all he could do (0.39 against 0.21 for the roof), but taking one up is an act new to him, and a goal does not make a
  strange act familiar (3.4), so it is out of his reach in most states. For one who has handled things (the map's `experienced` history) it is
  **82.4%**, and 82.1% on a second set of states. That history was added after the miss was seen; no rule or number was changed. `gate_rows.gd` prints both.
- **82% is a lot:** the raft would push the hut aside if it did not wait. What a dream is worth once it is active has to be looked at in rows 13 and 14.
- **Row 11, second half:** on the first island (six lives of 2,400 steps, `pause_lives.gd`) every life had a seed, and the raft came at the first pause in the
  five that had one; the sixth had no pause. Too few for a rate. First half in the same lives: 5 pauses of 33 large reliefs (50% asked).
- **Open, for the owner:** nothing is authored for what follows once he has had the three logs in hand. The raft then asks for nothing and is given
  up after two days. Proposed: leave it so until the raft has a site of its own.
- **The live game is the same** after part 11: 500 steps of the scene and of the first island, two seeds each, save the same text.
- **Part 12 must save** the seeds, `WAITING` and `blocked` of a record, the records of goals without a site with what counted (`met`), and a moment's `thought`.
- Part 12 is snapshot version 33. Older saves are refused, as with every version before. It holds all that parts 7 to 11 listed, and what he has yet to let
  go of (`giving_up` and `dropping`), which moved from `AttentionService` to `AttentionStore` because it can wait over many steps.
- Two lives of the scene, with everything switched on, were saved at the first of each beat and loaded: the loaded run made the same choices and had
  the same state to the bit 12 steps later. What those lives did not come to (what waits for a pursuit, a shelved work) is tested field by field.

## Gate of part 4: rows 2 to 4 are missed

`tools/decision_map/coconut_scene_map.json` is row 4; rows 2 and 3 are the same with variants `hungry`
and `other_food`, hunger 0.60 to 0.75 and no anger. Mean over 30 states and 3 profiles.

| Row | Asked | Live | Planned | Planned, discount 1.0 |
|---|---|---|---|---|
| 2. step to food, hungry | at least 70% | 0% | shake 17.8% | 25.8% |
| 3. same, other food near | 25 to 50% | 0% | shake 17.1% | 23.3% |
| 4. strike or slam among answers to anger | at least 60% | 0% | 26.4 + 14.6 = 41.0% | 42.0% |

In row 2 a search of the beach, also for the need, takes 56.6% more; it is not the step the row asks for.

- The direction is right: the planner finds shake, strike, eat, and blows that the live game does not offer.
  The amounts are too small.
- Of the three numbers that may move (4.4), only the discount reaches these rows: insistence is 0 for
  needs and emotions, and pursuit is not built. At its limit of 1.0 all three still fail. It was put back to 0.9.
- **Cause in rows 2 and 3:** the need curve (exponent 1.5) gives hunger 0.60 a pressure of about 0.14,
  where section 4 reckoned 0.46. The chain's chance is 0.47, so the shake is worth about 0.10. Novelty
  alone is worth 0.30 to an act he has not done here.
- **Cause in row 4:** the meal behind the blow is worth 0.08, not the 0.20 reckoned. Shouting is new to
  him (0.30) and costs no effort, so it draws level with the blow.
- Not the whole cause (shares of all choices): with curiosity 0 the three are 13.6%, 3.9% and 44.5%. With hunger 0.80 to 0.95
  they are 19.9%, 19.3% and 61.6%: only row 4 passes, in states it was not meant for.
- With a made-up past instead of none, rows 2 and 3 are the same live and planned: in that past his
  shakes brought nothing down.
- **Consequence under 4.4:** one of the two allowed rounds is used, and a second cannot change the result
  for these rows. Parts 6 on wait for the operator.

## Would he learn the striking hunch by himself?

Four lives of 1,500 steps on the first island (seeds 1 to 4, shadow on): none learned that striking
gives something to eat, and no blow with a tool (strike) is in what they tried. One slammed a dry coconut open once. The shadow
differed in 5 of 1,162 decisions, so without the hunch the planner changes almost nothing in ordinary play.

## Gate of part 4, second round: not met

The owner approved three changes. All of them are read by the planner only, so the live game is as before.

- **New things pull less** (`PlannedOffers`, `Rules.novelty_left`): curiosity and novelty keep 1.0 to 0.2 of their
  pull, by the strongest need (from 0.45 to 0.80 of its value) or the strongest emotion that calls for confronting
  or avoiding. Need curves are untouched. **A choice made here:** a step of a plan for the need keeps its pull, since a
  need narrows interest to what serves it; an emotion spares nothing. Damping everything alike gave rows 2 to 4
  62.0%, 13.3% and 61.4%.
- **He supposes** (`ActExpectations`): a look may carry `hints` (`shut_husk` in `core_composition.json`: edible,
  drinkable). On such a thing an act marked `forces` (strike, slam) is given a chance of 0.35, as one try beside
  his own. Nothing is stored, and only a need that asks makes use of it. Frustration reaches the same blows through `confronts`.
- **Words on a thing** count half as an answer to anger (`wasted_on` on `shout_at`).
- **A search counts as a step to food** only when food is his weightiest reason for it. Most of the 56.6% of
  the first round was a wish to see the beach. The spec's arithmetic now uses the real need curve.

`tools/decision_map/gate_rows.gd` reads the rows. Seed 1 is the gate's own 30 states, the others are a check:

| Discount | States | Row 2 (70 or more) | Row 3 (25 to 50) | Row 4 (60 or more) |
|---|---|---|---|---|
| 0.9 (then) | seed 1 | 69.4% | 21.0% | 61.6% |
| 0.95 | seed 1 | 72.9% | 24.3% | 62.3% |
| 0.98 | seed 1 | 74.9% | 26.5% | 62.6% |
| 0.98 | seeds 2, 3 | 65.4%, 66.4% | 24.7%, 25.0% | 61.4%, 61.5% |
| 1.0 | seed 1 | 76.1% | 27.9% | 62.9% |
| 1.0 | seeds 2 to 5 | 66.7 to 68.3% | 26.0 to 26.6% | 61.6 to 62.1% |

- **Row 4 holds** everywhere. **Row 3** holds only with the discount at its limit, where a further act costs nothing.
- **Row 2 passes only on the states the discount was chosen on**, and misses by 2 to 3 points on four other sets. It is not
  counted as met.
- What takes the rest in row 2: work on the hut (about 18%), seeing the beach (about 6%), idling (about 5%).
- Both tuning rounds of 4.4 are used.

### Gate of part 4, accepted

The owner set the discount at 1.0 and row 2 at 65%. On the last two rows of the table above all three rows then hold, on
all five sets of states. Of the three numbers of 4.4 the discount is now at its limit and cannot move again.

## Does he learn to open a coconut with no prior knowledge?

Six lives of 2,500 steps on the first island, seeds 1 to 6, led by the planner (`tools/decision_map/hunch_lives.gd`,
a switch the game never sets), discount 0.9: **five of six** found it, at steps 480 to 920 (4 to 8 minutes). In all
five slamming did it, in two also striking. The sixth slammed four times in vain. In the first round, led by
today's choices, none of four did in 1,500 steps.

**What changes in play once the planner is live:** hungry or angry, he leaves curiosities aside; hungry or thirsty, he
beats shut fruit before he knows what is in it; angry at a thing, he hits it more often than he shouts at it.

## Gate of part 13: row 13 is missed, so the live switch is held

The planner is built in as the only reading (`Planning`; the shadow run and its switches are gone), but it stays on a branch of its
own. By 4.4 the live game keeps today's reasons until the owner has seen the figures. Nothing was tuned: both rounds were used.

| Row | Asked | Found | |
|---|---|---|---|
| 2, 3, 4, 5 | 65+, 25 to 50, 60+, 3 times | 76.1%, 27.9%, 62.9%, 81.0% against none | met, seed 1 only |
| 7, hut and raft | 0%, control over 20% | 0%; control 82.4% for a man of experience, 2.0% for one newly arrived | control fails for the newly arrived |
| 8, the frame | 90% | 27 of 30 | met with nothing to spare (30 lives, not 100) |
| 10, the whole scene | 4 to 15% | 9 of 30 (30%), variant `hungry` | above the band |
| 13, time on goals | 8 to 25% | 6.6% on average; seeds 3 to 6: 4.1, 11.3, 5.7, 5.4 | **missed** |
| 14, urgent need | at most 0.5 points more | 26.5% against 30.5% before | met on average; seeds differ by up to 50 points, so it says little |

- Rows 13 and 14 are four lives of 9,000 steps (4.7 days), not six; before this part the same seeds spent 4.8, 1.5, 4.6 and 6.1% on goals
  (4.3%). Two short lives of 3,000 steps gave 3.4 and 7.0% against 5.9 and 2.5%.
- **Step time**, four lives at once on one machine: middle 77 ms (85 before), 1 in 100 above 1.0 to 1.3 s (0.9 to 1.3 before), worst 6.1 s (4.5
  before). The step runs beside the drawing, so the picture does not freeze, but he stands still while a step of over 0.5 s is worked out.
- The base scene has a frond at hand: he finishes the hut in about 30 s, before hunger. `hungry` is the variant to watch.
- **`helpless`, a rule added here:** when nothing he knows eases an urgent need beyond a faint guess, what is new is neither damped nor
  taken away. Without it a man who knows nothing idled in 40 of 40 choices.
- **His own blow is no new wrong, added here:** hurt by what he strikes or kicks in anger does not raise that anger again. Without it
  he kicked, was hurt and raged up to ten times over.
- `known_and_desperate_test` asks for the spring in 24 of 40 choices, no longer 30 (28 found): opening a coconut is now a plan for thirst too.
- Tools: `scene_lives.gd` (rows 8, 10), `goal_time.gd` (rows 13, 14, step time); the game scene takes `--pack=` and `--variant=`.

## Part 14: what the owner saw in the coconut scene (on the held branch, seed 3, `hungry`)

- **Two startles:** one per falling coconut, each a surprise though he was shaking the palm for them. Now one reaction per cause: a hurt
  first, then a second only if it makes him hit or flee. What his own act was expected to do surprises less; a small surprise shows as wonder.
- **Anger from nowhere:** pain and anger were felt, but two surprises took the two places. An anger that drives an act now shows before it.
  While angry he neither studies nor stops for new things.
- **Hands:** eating, drinking and sleeping ask for empty hands (`empty_handed`); he puts the rest down first.
- **Looking from afar:** `reads_from` (admire, 8 m) and `overlooks` (the sea, from a beach he has been to).
- **Two joys:** a bite raised joy and delight, both shown. Only the stronger shows.
- **Open:** in three lives of 15 minutes he admired from 8 m or less every time, but never looked at the sea: the walk costs more than looking
  at the sky, which is free. `project_disaster_test` fails ("it did not stay"); it fails on part 13 too. The gate rows were not run again.
- Tool: `tools/experience_trace/beat_trace.gd` prints what is drawn, beat by beat.

## Merge of slice 1

- **Accepted by the operator:** he watched the scene and accepts the merge with row 13 missed (6.6% against 8). The stop rule of 4.4 no longer holds the switch.
- **Open, for a later cheap task:** the walk to look at the sea is now rare (make a viewpoint walk cheap when nothing presses).
- **Open, same task or another:** the drained shell is studied as a new thing.
- **Mended: anger with no cause on screen.** A coconut that hit his head (pain, then anger) was drawn falling to the ground. What the knock event names is now drawn down onto his head and then to where it lies, for any falling thing; odds and outcomes did not change. The pain shows at the step of the blow, about half a second before the thing arrives.
- **Suite:** `project_disaster_test` was changed on purpose (angry, he shouts when given a free step, and after a part does not stay he tries again by himself until blocked); the reference traces were recorded anew, since the planner leads every choice.
