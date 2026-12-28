Status: OPEN

# Experience gate, lean version

How a change is judged for fun before and after it is built. It follows the blueprint's [Experience Quality Gate](../system-model-blueprint/EXPERIENCE_QUALITY_GATE.md) and [Experience Evaluation and LLM Review](../system-model-blueprint/EXPERIENCE_EVALUATION_AND_LLM_REVIEW.md) (PR 273), cut to three evaluators. It is not game code.

| File | What it is |
|---|---|
| [EVIDENCE_TEMPLATE.md](EVIDENCE_TEMPLATE.md) | the evidence package of one case |
| [evaluator-spectator.md](evaluator-spectator.md) | instructions: the spectator |
| [evaluator-contrarian.md](evaluator-contrarian.md) | instructions: the critic who argues against |
| [evaluator-longevity.md](evaluator-longevity.md) | instructions: repetition and the long run |
| [example-clothes-line.md](example-clothes-line.md) | a filled example |
| [operator-cases.md](operator-cases.md) | 20 comparisons for the operator to judge (in Portuguese) |
| [operator-cases-key.md](operator-cases-key.md) | what each comparison tests; **never given to an evaluator** |

## Rules

1. **What is seen and why it happened are separate.** A player cannot read the trace, so an evaluator first judges what the player gets.
2. **Judge sequences.** A case is 20 seconds to a few minutes, with what came before it that the player could have seen. A lone event is judged only for readability.
3. **Prefer comparing two versions.** "Is B better than A, and why" is steadier than "is this fun".
4. **Three independent evaluators.** Each runs alone, with no sight of the others.
5. **Numbers are alarms only.** An alarm sends a case to the gate; it never passes or fails it.
6. **No single score.** Disagreement is kept and shown.

## Steps

```text
two versions (or one) -> evidence package -> spectator, contrarian, longevity (independent)
   -> one page of synthesis -> promising | conditional | support | revise | reject
   -> the operator plays the disputed ones
```

| Evaluator | Gets | Does not get | Covers these blueprint lenses |
|---|---|---|---|
| Spectator | SEEN | CAUSE, hypothesis | experience designer, player lens, narrative |
| Contrarian | SEEN, then CAUSE and hypothesis | other reviews | adversarial, friction |
| Longevity | SEEN of several occurrences, repetition counts | CAUSE | variety, longevity |

The integrator of the blueprint is whoever writes the synthesis. It does not average. A failure the contrarian ties to a SEEN time, and that nobody else answers, means `revise`.

## Calibration with the operator

1. The operator judges the 20 comparisons without seeing the key.
2. Each evaluator judges the same 20, blind.
3. Use 15 to adjust instructions. Keep 5 aside and never adjust on them.
4. An evaluator that disagrees with the operator on 2 or more of the 5 held-out cases is not trusted alone for that kind of case.
5. Run 4 cases again with A and B swapped. A preference that follows the position is noise.
6. Record the model, the instruction version and the date. Calibrate again when either changes.

## Alarms (numbers that send a case here)

| Alarm | Start value |
|---|---|
| The same act on the same thing, three times with no new result | any |
| No visible reaction or thought | over 60 s |
| Walking, share of waking time | over 35% |
| The same gag shown big | over 2 in 10 minutes |
| Costly mishaps a game day | over 1 |
| A goal open with no progress | over 2 game days |
| A loss with no visible cause | any |

## Cost

One case is about 1,000 to 2,000 words of evidence per evaluator. A small model is enough for a first pass; the operator decides which. A round of 20 comparisons is 60 runs.
