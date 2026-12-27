# Engine evaluator

Throwaway judging tool for `../2026-12-27-interaction-experience-memory-engine-design.md`. It is not game code and nothing in the game reads it. It reads the real things, forms and materials from `content/`, but its World rules (`rules.json`) are a small stand-in.

```bash
python evaluate.py examples.jsonl          # readable
python evaluate.py my_cases.jsonl --json   # one result per line
python evaluate.py --check                 # bounds, repeatability, direction of modifiers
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
| **Fun**: would you tell someone about it? | no | a smile | yes |

4. Add flags: `NONSENSE`, `TOO_HARSH`, `FLAT` (nothing felt though something happened), `GRUDGE` (memory out of proportion), `SAME` (pair with no difference), `MISSING_RULE`, `ERROR`.
5. One line per case: `id | scores | flags | one sentence why`. End with the three worst patterns, not a list of cases.

A dull result is not a failure when the crossing is dull. Fun may be 0 for most cases: judge it on the batch.

**A batch passes** when: World and Body average 1.6 or more; Emotion and Modifier 1.5; Memory 1.3; at most 3% `NONSENSE`; at most 5% `GRUDGE` or `TOO_HARSH`; and Fun is 2 in at least 10% of the cases.

**Suggested batches** (about 60 cases each, a different judge per batch, 10 cases shared by all to compare judges): senses; hitting; handling and eating; posture and voice; occurrences; offers. If two judges differ by 2 on a shared case, the rubric is unclear there: say so.

**When he cannot** do the act (no tool, too heavy, nothing to drink) the result is only "he cannot". Score World, leave the rest blank.

**Do not mark `SAME`** when the modifier has no reason to matter (heat and a falling coconut). Say why it should matter, or leave it.

**Known limits:** one crossing at a time; between repeats only needs and boredom move, and nothing fades; the last part of a chain is not simulated; `rules.json` covers about half of the crossings of the rules design.
