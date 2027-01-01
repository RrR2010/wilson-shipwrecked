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
| [ ] **3. Backward planner** | `backward_planner.gd`: OR/AND over conditions, 0.9 a step, insistence, one doubt once, 4 acts, 48 conditions, no cycles; the formula table of 3.5 as test cases (3.5) | 2 | table values; 4.3 row 1 (equal to 1e-6) and 15 |
| [ ] **4. Shadow run** | planner composed beside today's source behind one switch, its choices logged; `confront` on `strike` and `slam`, for things only, in the shadow reading (4.1 beat 8) | 3 | 4.3 rows 2 to 4 with the decision map, over 30 prepared states |
| [ ] **5. Prepared scene** | the scenario of section 4 as a bootstrap definition, with its one-change variants | - | loads and restores; may run beside 2 and 3, and is used by 4 |
| [ ] **6. Goal motives** | open requirements of the active project as `filled:` motives with insistence 0.5; `pull(t)` as a pure function (3.7); `blocked` derived, not yet saved | 3 | 4.3 row 5 |
| [ ] **7. Interest curve and giving up** | `pull(t)` replaces today's fade; given up at two days with its moment; taken up again on seeing a part that serves (3.7) | 6 | 4.3 row 12 |
| [ ] **8. Sign and pause** | `sign` on needs, arming, the two moments; pause after relief (3.2, 3.7) | - | 4.3 row 11, first half |
| [ ] **9. Venting** | an anger ends for a reason, halving, sweeter joy after vain tries (3.2); 4.3 row 9 unchanged | - | its own test, with 4.3 row 9 |
| [ ] **10. Pursuit** | the one record with `returns_to` in `CurrentIntentionStore`, the `thread` gain (3.6), urgent guard | 4, 6 | pursuit test |
| [ ] **11. Dreams** | goal format in the loader, seeds, `waiting`, `blocked`, raft sheet, `wreck` tag (3.7) | 6, 8 | 4.3 rows 6 and 7 with its control |
| [ ] **12. Save version** | one snapshot version for 7 to 11 (4.2); until then those fields are not saved, so 7 to 11 stay off `main` | 7 to 11 | save and restore at each beat |
| [ ] **13. Live** | planner replaces the bodily and project reasons, which are deleted with the switch; balloon rows | 12 | 4.3 rows 8, 10, 13, 14; the operator watches (4.5) |
| [ ] **14. Canon and full suite** | documents named in 4.2, PR text | 13 | full suite |

## Operator answers

- A given-up hut may be taken up again if he sees a part that serves.
- In anger he never throws stones at animals: `confront` on `strike` and `slam` is for things only.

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
