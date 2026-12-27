Status: OPEN

# Interaction matrix, exploratory learning and the "how did it end" look

> Advisory design, docs only. Extends §3.3 of `2026-12-27-needs-ambition-and-works-design.md` and takes it out of block B4b. Facts were read in `main` at `a382f46`. Numbers marked *start* are proposals, not simulated.

## 0. Resumo em português

São três partes de um sistema só: a **matriz** diz o que pode acontecer, o **olhar** mostra que ele reparou, e o **aprendizado** guarda o que ele concluiu.

**Exemplos**

- **Bater no coco.** Na 1ª vez ele olha, mesmo sem quebrar. Na 2ª, com o mesmo resultado, não olha. Quando quebra, olha de novo e aprende: "bater abre".
- **Chacoalhar o coco duas vezes.** Pode chacoalhar de novo, mas sem olhar.
- **Sentar no coco.** Parece banco, ele senta com confiança, o coco rola e ele cai. Na próxima vez já desconfia.
- **Quer água de coco.** Já funciona hoje em um passo: com sede e sabendo que bater abre, ele busca a pedra e bate. Falta valer também para peças de obra e aparecer melhor no balão.
- **O "ué".** Ele viu cair coco duas vezes e tem certeza. Chacoalha, nada cai, e ele abre as mãos: "ué?". A certeza vira dúvida.
- **Desfazer a dúvida.** Depois ele nota que o maduro cai e o verde não. A dúvida vira uma certeza melhor: "maduro cai".

**Como a confiança anda**

| O que ele viu | Estado | Confiança |
|---|---|---|
| 1 vez | palpite | cerca de 65% |
| 2 vezes, sempre igual | certeza | 95% |
| depois falhou uma vez | dúvida | cerca de 59% |
| achou a condição que explica | certeza com condição | volta a 95% |

Uso 95%, e não 100%, para que um fato novo sempre possa mudar a ideia dele.

**O que descobri**

- O "Vendo o que deu" aparece tanto porque o código o coloca depois de **toda** ação sem emoção forte. Não há teste de novidade. A correção é pequena.
- Das 32 ações com alvo, só 4 têm resposta diferente conforme o objeto (equilibrar, chutar, bater, chacoalhar). 15 não mudam nada no mundo. É por isso que a ilha parece rasa.
- O "ué" já tem ícone e som. Faltam o gesto e a expressão do rosto.

**Decisões para você** (minha recomendação já está no texto)

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Certeza de 95% ou 100%? | 95% |
| 2 | Coco maduro cai mais fácil que o verde? Hoje a chance é igual, então não haveria condição a descobrir. | Sim, com cuidado para não faltar comida |
| 3 | A árvore de aprendizado bloqueia ações? | Não. É só um retrato do que ele sabe |
| 4 | Gesto do "ué" | Pedir ao Duet; até lá, balão, som e rosto |
| 5 | Planos longos (machadinha, cortar, abrir, beber)? | Um passo por vez, sem planejador |

**Entrega:** um bloco, um implementador, um PR, logo depois da A2 e antes da A3 e da contemplação.

## 1. What exists and what is missing

| Piece | Today | Gap |
|---|---|---|
| Consequences by trait | 28 rules, 15 stimuli, 21 effects over form, material and state | few acts send a stimulus |
| Acts | 42 + `sit`; requirements are capabilities | a requirement is both "looks fit" and "works", so an act can hardly fail |
| Failure | `strike`, `balance_on_head`, `drink`, `eat`, `haft`, `chop` | every other act has one outcome |
| Case memory | `ExperienceLedger`: outcomes and effects per act and kinds | no certainty or doubt |
| Hunches | `HunchTable`: weights per perceived feature, not per object; count as one try | none for reading the state of what hangs |
| Expectation | `Lesson.effects` holds expected, occurred and surprise | negative surprise changes liking but shows nothing |
| Chained want | `OneStepConsequence`; `consequence_activity_test` passes | §6 |
| Reports | `capability_interaction_report.gd` and its CLI | no act x thing view |

Counted with a throwaway script over `first_island.json` (65 things, 32 acts with a target; the thing's own requirements only, states and tools ignored): distinct answers by trait are 13 for `balance_on_head`, 6 for `kick`, 5 for `strike`, 2 for `shake`, and 1 for the other 28. Fifteen acts have neither a World effect nor a stimulus: `admire`, `dance_at`, `drape_on_head`, `drive_in`, `gaze_at`, `lash`, `lick`, `look_closer`, `look_into`, `set_out`, `shout_at`, `sit`, `spread`, `talk_to`, `tap`. Some are rightly quiet; the tool must let content say so.

## 2. The matrix is derived, never written

```text
cell(act, thing) = looks fit? -> works? -> what the World answers -> what it can teach
```

| Layer | Source | Read by |
|---|---|---|
| Looks fit | new optional `looks_fit` on the act, over **perceivable** traits; absent = the requirements | what he is offered |
| Works | the act's outcomes, over **real** traits, state and odds | the World, at commit |
| Answer | the outcome's stimulus, then the composition rules | the World |
| Teaches | seen outcome, `feels`, `hurts`, `gives` | the ledger |

`looks_fit` widens only what he tries. Physical impossibility (out of reach, hand full) stays an attempt condition.

**Family.** Each act names one `family`, a closed list. The family gives the default stimulus and the default ways to fail; an act overrides only what differs.

| Family | Acts | Default stimulus | Ways to fail, by real trait |
|---|---|---|---|
| `hit` | strike, tap, kick, chop | `impact` by strength | too hard: hurts the hand or foot; brittle tool breaks; miss |
| `load` | sit | new `load` | rolls: throws him; soft or brittle: gives way |
| `shake` | shake | `shaking_out` | nothing comes; too heavy to move |
| `hold` | take, put_down | `dropped` on a slip | wet or heavy: slips |
| `wear` | balance, drape | `dropped`, `fall` | slips; covers his eyes |
| `taste` | lick, drink, eat | none | bad taste; sick |
| `join` | drive_in, lash, haft, spread, set_out, installs | `impact` for driving, else none | splits, comes loose. Workmanship stays in B4b |
| `look` | look_closer, look_into, gaze_at, admire, sea, sky | none | none; teaches traits only |
| `social` | talk, shout, dance, chase | none | an animal answers by its own traits; a thing stays quiet |
| `rest` | rest, sleep | none | none in this block |
| `animal` | snatch, nibble | none | outside his matrix |

- `load` is the only new stimulus. Its rules read `rolls`, brittleness and softness, so a barrel, a buoy and a coconut answer without being named.
- Only these outcomes are new: `threw_him`, `gave_way`, `slipped`, `hurt_himself`, `nothing_came`. One word each, for all things.
- **A failure needs a cause in the World that can be seen, before or after.** Odds only settle values near a limit, as `InteractionReactor` does today.
- A quiet cell is legal only when the act or family says `"quiet": true`. The act still relieves boredom, by freshness.

## 3. Try, expect, react

1. **Before the act** the expected chance of each effect is kept with the attempt, so later learning cannot rewrite it.
2. **At commit** the World decides.
3. **After**, `surprise = occurred - expected` per effect, as today. It feeds the look (§4), the ledger (§5) and, from B4, importance.

**First encounter**, one rule for all things. `unlike` = the share of its perceived features he has never met.

| `unlike` *start* | What he does |
|---|---|
| under 0.3 | nothing special |
| 0.3 to 0.7 | stops and looks, 1 to 2 s |
| over 0.7 | stops, `look_closer`, a guess in the balloon, then his best-guess act competes with a curiosity bonus |

Danger or an urgent body need cuts it. He guesses from hunches; with none, the balloon shows "?". Contemplation later reuses this and adds nothing to the rule.

### 3.1 The "huh?"

**When:** an effect expected at 0.60 or more does not come. Its strength is the size of the surprise times freshness, so a repeated miss fades, and doubt lowers the expectation anyway.

| Part | Exists | Missing |
|---|---|---|
| Icon | `doubt.svg`, used by `Thought.CONFUSION` for refused attempts | show it for a failed expectation |
| Sound | `confusion` in `sound_look.json` (short curious voice) | it is played by moment, and no moment has this kind |
| Moment | none | `confusion`, 1.2 s *start* |
| Face | none | one row: brows up, small frown |
| Gesture | no shrug among Wilson's 26 clips | a `shrug` clip, hands open, about 1.2 s. Until then `idle_low`, never a freeze |

`confusion` is a moment, not a new stored emotion. If a real emotion is stronger (pain, a laugh), that one shows. Repeated misses still lead to the existing frustration.

## 4. The "how did it end" look

**Cause of the complaint.** `AttentionService._moments_for` adds a `look` of 1.5 s whenever an act ends with no fresh emotion above the threshold. It never asks whether anything was new. A2 makes familiar emotions weaker, so without this fix the look would show up **more**.

**New rule.** One look, only if one of these is true:

| Case | Weight |
|---|---|
| First try of this act with these kinds | 1.0, or 0.5 when a hunch already covers it |
| An outcome never seen from this act and kinds | 1.0 |
| Surprise of 0.5 or more, either way | the surprise x freshness |
| Anything else | 0: he goes straight on |

`seconds = look_seconds x largest weight`; under 0.4 s it is dropped. A failed expectation shows `confusion` instead of the look, never both. A big happening still uses `watch`. The arrival glance (`look_around`) is separate and unchanged.

The ledger already returns "this outcome is new" and the lesson carries the surprise. The service only has to read them.

| Coconut | Look |
|---|---|
| hit, nothing breaks (1st) | yes |
| hit, nothing breaks (2nd) | no |
| hit, it breaks | yes: new outcome |
| breaks again | no, or a short one if he did not expect it |
| shaken twice | the first time only |

## 5. Learning: hunch, certainty, doubt

### 5.1 Levels

Derived from counts the ledger already has, per act, kinds and effect. Never stored.

| Level | Condition | Chance used |
|---|---|---|
| unknown | no try, no hunch | 0 |
| guess | only a hunch from features | the hunch |
| **hunch** | came once in one fair test | today's formula: 0.65 |
| **certain** | came in every fair test, two or more | at least 0.95 |
| **doubt** | came in some tests, not all | today's formula |

Today's formula is `(hunch + times it came) / (1 + fair tests)`. By hand, from no prior hunch, learning rate 0.30:

| Seen | Formula | With levels |
|---|---|---|
| came | 0.65 | 0.65 |
| came, came | 0.84 | **0.95** |
| came, came, missed | 0.59 | 0.59 |
| came, came, missed, came | 0.71 | 0.71 |

So the operator's curve is almost there; only the certainty step is new.

- **Contradiction always wins.** Certainty is a reading of the counts, so one fair miss ends it at once. It never reaches 1.0.
- A long record bends less: 20 hits and one miss still give about 0.94. That is "almost always", not a crisis.
- **Wrong beliefs stay possible.** Two lucky results make him certain of something false.
- **Fair tests only**, as today: shaking a palm with nothing hanging teaches nothing.
- Starting knowledge stays a hunch. He begins with 0.9 for "shaking brings things down", so the first miss already earns a "huh?".

### 5.2 Resolving a doubt

He looks for the visible condition that separates the hits from the misses.

- The features already compete inside `HunchTable`, so "ripe" can gain weight and "green" lose it. But the counts are per kind and ignore state, so after a few tries they drown that signal.
- **Addition:** for an effect in doubt, the entry also counts results per visible state (`ripe`, `wet`, `full`). At most four per effect, least used goes first.
- When one state has two or more tests, all equal, the level is read **for that state**: certain with ripe, doubt with green.
- This also needs the state of **what hangs** as a feature. Today only the features of the palm count.
- Curiosity: a doubt with an untested visible state adds a small bonus to trying it. That is the experiment "and this one, which is dry?".
- When a condition settles, he gets one "aha": the existing `idea` icon and a look.

**The condition must be true in the World.** Today `let_fall` uses a flat share of 0.8, whatever the ripeness, so there is nothing to discover. Proposal: the share may depend on a state band, as data. *Start:* green 0.4, turning 0.9, dry 1.0. This cuts early food, so check hunger before keeping it.

### 5.3 The learning tree

What he knows already forms a graph; it only needs to be drawn:

```text
thirst <- drink <- "drinkable" <- strike (coconut + something hard)   [certain]
                               <- strike (round, brittle thing)       [guess]
hunger <- eat   <- "edible"    <- shake (palm), when ripe             [certain, with condition]
```

- Nodes: needs, goal parts, capabilities. Edges: an act and what it was done with, with its level.
- **It is a projection of ledger and hunches.** Nothing is unlocked, nothing is forbidden, no points. He may try an act he knows nothing about.
- Two views: what the World allows (from content) and what he believes (from a save). A wrong belief shows as an edge the World does not have.

## 6. Chained want

**It works today for one step.** For each act, `chance that it gives X x value of X for a pressing need x 0.8`. With thirst and the learned hunch, `strike` on the coconut wins, fetching the stone included. Two special cases also exist: making a tool he has used, and bringing down what hangs.

| Missing | In this block |
|---|---|
| Only bodily needs pull | yes: the same term for a **missing part of an open work**, valued by the work's `GOAL` pull (A2) |
| The balloon shows thirst and the coconut, not that he is after the water | yes: show what it gives, already in the reason's detail |
| Unsure means rarely tried | yes: levels feed the chance |
| The want can be lost between steps | only through the existing open want; no new memory |
| Two productions in a row (chop, then open, then drink) | **no**. He decides again after each act; each step pulls the next once its result is in view |

The limit stays: **three fetches and one act**. No planner. If lives show him stuck between known steps, a second discounted link limited to *certain* edges is the next thing to consider.

## 7. The tool

`tools/content/interaction_matrix.gd`, run without a window:

```text
godot --headless --path . --script tools/content/interaction_matrix.gd -- --pack=<json> --out=<file.html> [--save=<file>] [--strict]
```

- One domain class, `InteractionMatrixReport`, builds the data. The tool writes it as JSON and as one self-contained HTML page. The in-game view, later, with the object inspector, reads the same class.
- **It asks the real code** (requirements, outcomes, composition rules), never a copy of them. The throwaway page being made now may lend its layout only.
- Page: acts by things; filter by family, trait and gap; a cell opens into looks fit, works, outcomes, rules that answer, what it can teach. Second tab: the learning tree. With `--save`, both are coloured by what he believes.
- States are sampled by band, at most one changed at a time from the initial one. Odds are shown, not rolled.
- The page is never committed. GitHub builds it on each merge and keeps it as an artifact.

### New content, by data only

| New | Gets its cells from | Must bring |
|---|---|---|
| Thing | form + material + size + state | its parts; nothing about acts |
| Act | family + `looks_fit` + requirements | family, its own outcomes, words, a clip or the default |
| Material or form | existing rules over its numbers | its numbers |
| Rule | every thing that fits | a stimulus and an effect that exist |

A new **family**, stimulus kind or effect operation still needs code.

### Gaps it flags

| Flag | Meaning |
|---|---|
| `silent_cell` | offered, nothing happens, not marked `quiet` |
| `flat_act` | same answer for every thing, not marked `quiet` |
| `poor_thing` | fewer than 3 cells with an answer of their own (6 for an anchor) |
| `dead_outcome` | no thing in the pack can produce it |
| `never_fails` | `looks_fit` wider than the requirements, but no failure outcome |
| `unseen_cause` | a failure depends on a trait he can never perceive |
| `unteachable` | an answer that gives him nothing to learn |
| `no_words` | outcome without text; missing clip or sound is a notice |

Counts live in a baseline file that may only shrink, like the architecture guard. A new thing or act may not add a gap.

## 8. Authority, restore, canon

- World decides outcomes; the ledger only learns from what he perceived. The matrix and the tree are projections and are never read by the decision.
- Saved: results per visible state in the ledger entry, and the expectation of an attempt under way. That needs one snapshot version. Levels, tree and matrix are rebuilt.
- Engine independent; the HTML writer stays in `tools/`.
- When built, update `DOMAIN_MODEL.md` §15 (levels, state counts), `DOMAIN_OPERATIONS.md` §13 (looks fit, goal parts) and §15 (`load`, share by state), `GUARDS_AND_CALIBRATION.md` §11.7 and the attention limits.

## 9. Delivery

**Block A2b, one implementer, one PR, after A2 (#260) merges.** In this order, so that the end can be cut:

| Commit | Contents | Focused test |
|---|---|---|
| 1 | look rule, `confusion` moment, face, fallback | the table of §4; a miss at 0.95 shows it, a miss at 0.3 does not |
| 2 | levels and expectation kept with the attempt | the table of §5.1; one miss ends a certainty; restore mid-act |
| 3 | report, page, gap baseline | a new thing by data only gets its row; one bad fixture per flag |
| 4 | `family`, `looks_fit`, `load`, failure outcomes | round thing throws him, flat one holds; an unfit-looking thing is never offered |
| 5 | goal-part motive, first encounter | a missing part makes him strike; an urgent need cuts the encounter |
| 6 | state counts, share by state, learning tree tab | ripe and green separate; an old certainty can still fall |

If time runs short, commit 6 becomes its own small PR. Commit 1 alone answers the current complaint.

- **Leaves B4b:** all of §3.3 (trying, expectation, first encounter). **B4b keeps:** trials (§4.9), workmanship, wear, weather, their signs and lines. Trials then reuse expectation and `confusion`.
- **Contemplation** comes after A3 and reuses the first encounter.
- **Separate lane:** the `shrug` clip.

## 10. How to measure

| Measure | Today | Target *start* |
|---|---|---|
| Time in "Vendo o que deu" | 7% (operator's 33 min run) | under 2% |
| Looks after a repeat with the same, expected result | nearly all | 0 |
| First tries followed by a look or a reaction | not measured | all, except when cut by danger |
| Acts with more than one answer by trait | 4 of 32 | 12 or more |
| Different mishaps in 15 minutes | not measured | 3 |
| "Huh?" moments in 15 minutes | 0 | 1 to 3 |
| Certain, doubtful and conditional effects at the end of a life | not measured | all three appear |
| Hunger with ripeness affecting the fall | baseline of A2 | no worse by more than 0.05 |

Nine lives, same seeds before and after, plus 15 minutes watched by the operator.

## 11. Risks

- **Empty time.** Removing the look frees about 7% of the run. If it becomes idling, the cause is lack of things to do; do not refill it with looks.
- **Too many falls.** Failure needs a trait that causes it, and his own doubt lowers repeats.
- **Certain too soon.** Two results may be few in noisy acts. The number is one constant.
- **Overconfidence changes the balance.** 0.95 raises the pull of known acts, eating included. Compare commit 2 alone.
- **Block size.** Commits 4 and 6 touch the World. The cut line is above.
