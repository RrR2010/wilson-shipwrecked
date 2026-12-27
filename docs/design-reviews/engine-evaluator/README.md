# Engine evaluator

Throwaway judging tool for `../2026-12-27-interaction-experience-memory-engine-design.md`. It is not game code and nothing in the game reads it. It reads the real things, forms and materials from `content/`, but its World rules (`rules.json`) are a small stand-in.

```bash
python evaluate.py examples.jsonl          # readable
python evaluate.py my_cases.jsonl --json   # one result per line
python evaluate.py --check                 # bounds, repeatability, direction of modifiers
python sequence.py sequences.jsonl c1 --seed 2   # chained steps with a clock; no id = all
```

## A case (one JSON object per line)

| Field | Meaning |
|---|---|
| `id` | unique. The draw does not use it: two cases with the same act, target, tool and state meet the same luck |
| `act` or `occurrence` | an act of `rules.json`, or `falls_on_head`, `grazes_head`, `rain`, `thunder`, `gull_steals` |
| `offer: true` | also (or only) show what he can do and what occurs to him |
| `target`, `tool` | a kind from the content, or `{"traits": {...}, "cues": {...}}` |
| `state` | `rotten`, `wet`, `damp`..., 0 to 1 |
| `mods` | `hunger thirst energy` (1 = in great need), `mood` (-1 to 1), `attention fatigue fear skill dark company boredom superstition hot legs_hurt` (0 to 1) |
| `want`, `useful` | the present goal (`water`, `food`, `fun`...); `{"progress": 0.8}` = what he finds useful now |
| `knows` | what he already expects: `{"gives:water": {"expect": 0.9, "firm": 0.8}}`; optional `cue` |
| `knows_acts`, `habits`, `cannot` | for `offer`: `{"strike": {"gives:water": 0.9, "hurts": 0.1}}`, `{"kick": 0.5}`, `["lash"]` |
| `source`, `just_did`, `weather` | extra suspects for the blame |
| `world` | `wall_ahead`, `open_work` |
| `force` | `{"shell_splits": true}`: choose the outcome instead of drawing it |
| `repeat`, `seed` | same thing n times; another draw |

## How to judge

1. Write cases in **pairs**: the same crossing with one modifier changed. Never judge a single number alone.
2. Run them. Do **not** change `params.json` or `rules.json`; report instead.
3. Score each case 0, 1 or 2.

| Question | 0 | 1 | 2 |
|---|---|---|---|
| **World**: could this happen to this thing? | absurd | odd but explainable | plain |
| **Body**: right effect and size? | wrong | too weak or strong | right |
| **Emotion**: would a viewer expect the top two? | no | one of them | both |
| **Modifier**: did the pair move the right way? | wrong way or nothing | too little or too much | right |
| **Memory**: is the blame right, or wrong in a way he could believe? | senseless | dull | right or funny |
| **Offer** (when shown): would he think of this now? | no | partly | yes |
| **Fun today**: would you tell someone, with what the game shows now? | no | a smile | yes |
| **Fun complete**: and if everything missing existed? | no | a smile | yes |

**Judge fun with the presentation, not from the numbers.** Each step has a `viewer` block: gesture, balloon, sound, face, and how many seconds it holds him. Picture the scene from that block.

- `now` = in the game. `like X` = the game shows X in its place: it reads, but less well. `missing` = the viewer gets nothing.
- *Fun today* counts `now` in full, `like X` in part and `missing` as nothing. *Fun complete* assumes a good version of all of it.
- A gap between the two is a finding about art or sound, not about the engine. Name the missing piece.
- Under 0.3 only the face changes (`face only`): small on purpose.

`presentation.json` is that list. It was read from the game's look files and from the sound files on 2026-12-27. The engine is not in the game yet, so `now` speaks only of picture and sound.

4. Add flags: `NONSENSE`, `TOO_HARSH`, `FLAT` (nothing felt though something happened), `GRUDGE` (memory out of proportion), `SAME` (pair with no difference), `MISSING_RULE`, `ERROR`.
5. One line per case: `id | scores | flags | one sentence why`. End with the three worst patterns, not a list of cases.

A dull result is not a failure when the crossing is dull. Fun may be 0 for most cases: judge it on the batch.

**A batch passes** when: World and Body average 1.6 or more; Emotion and Modifier 1.5; Memory 1.3; at most 3% `NONSENSE`; at most 5% `GRUDGE` or `TOO_HARSH`; and *Fun complete* is 2 in at least 10% of the cases. *Fun today* has no limit: it orders the art and sound work.

**Suggested batches** (about 60 cases each, a different judge per batch, 10 cases shared by all to compare judges): senses; hitting; handling and eating; posture and voice; occurrences; offers. If two judges differ by 2 on a shared case, the rubric is unclear there: say so.

**When he cannot** do the act (no tool, too heavy, nothing to drink) the result is only "he cannot". Score World, leave the rest blank.

**Do not mark `SAME`** when the modifier has no reason to matter (heat and a falling coconut). Say why it should matter, or leave it.

## Sequences

`sequence.py` chains steps. He picks each one from what occurs to him, and things, needs, memory, emotion, liking and mood carry over. Positions and distances are those of the real island, and so are the walking speed and the speed of the needs.

| Field of a scene | Meaning |
|---|---|
| `things`, `at`, `minutes` | ids of `content/first_island.json` he can use; where he starts; how long |
| `mods`, `want` | as in a case, at the start |
| `knows` | `{"drink\|spring": {"gives:water": 0.9}}` |
| `events` | `[{"at": 90, "occurrence": "rain"}]`, in seconds |

A line reads `clock  what he does [why, and how strongly it occurred to him]`, then what happened, what he felt, his needs, and the viewer block. The last line has the numbers of the whole scene.

**How to judge a sequence.** Read the clock, not only the steps: 5 s of nothing is a breath, 60 s is a hole. Run each scene with seeds 1, 2 and 3. Score each run:

| Question | 0 | 1 | 2 |
|---|---|---|---|
| **Thread**: does each step follow from the last, or from a need? | random | mostly | a small story |
| **Pace**: walking, acting, reacting and quiet in a good mix? | tiring or dead | uneven | good to watch |
| **Variety**: does he repeat himself? | like a machine | somewhat | no, or it is funny |
| **Carry-over**: does what happened change what he does and feels next? | no | a little | clearly |
| **Giving up**: does he stop trying at a believable moment? | never or at once | early or late | right |
| **Surprise**: is there a moment you did not see coming, and that makes sense? | no | small | yes |
| **Fun today**, **Fun complete** | as above | | |

Flags, always with the clock: `TOO_SLOW`, `TOO_BUSY`, `REPEATS`, `HOLE` (40 s or more with nothing to see), `NO_REASON`, `STUCK`, `SILLY` (not even he would try that). One line per run: `id seed | scores | flags | the best moment and the worst, with the clock`. Then compare the pairs: c1 with c2, c3 and c4; d1 with d2 and d3.

**A batch of sequences passes** when Thread, Pace, Variety and Carry-over average 1.4 or more, Giving up 1.3, *Fun complete* is 2 in a third of the runs, and no flag appears in more than a quarter of them.

**Limits of the clock.** The chooser is a stand-in for the game's decision core, so judge rhythm and order, not each choice. A long pause shows as one line, because the thoughts in it are not built. Nothing interrupts a walk. Lessons do not fade within a scene.

## Plan for the second round

Done on 2026-12-27. Results: section 8 of the engine design; what follows from them: section 12 of the rules design.

| Judge | Material | Runs |
|---|---|---|
| 1 | batch 1, senses: the same case file as before | 68 |
| 2 | batch 4, posture and voice: same file | 66 |
| 3 | batch 5, occurrences: same file | 66 |
| 4 | `sequences.jsonl`, scenes c1 to c6 (thirst, hunger, boredom), seeds 1 to 3 | 18 |
| 5 | `sequences.jsonl`, scenes d1 to d4 (six minutes of a day), seeds 1 to 3 | 12 |

- Give the judges this file, not the author's scores and not the first reports. They would lean on them.
- Every judge also scores examples 03, 05, 11, 17 and 22 of `examples.jsonl`, to compare the judges.
- Judges 4 and 5 may add at most two scenes of their own. They change no table.
- One person reads the five reports and sorts each finding: equation, stand-in rules, chooser, or missing art and sound.

## Limits

**Known limits:** `evaluate.py` takes one crossing at a time; between repeats only needs and boredom move, and nothing fades; the last part of a chain is not simulated; `rules.json` covers about half of the crossings of the rules design.
