Status: OPEN

# Interaction matrix and the "how did it end" look

> Advisory design, docs only. How he learns is in `2026-12-27-memory-v2-design.md`; the two are one system. Extends §3.3 of `2026-12-27-needs-ambition-and-works-design.md` and takes it out of block B4b. Facts were read in `main` at `a382f46`. Numbers marked *start* are proposals, not simulated.

## 0. Resumo em português

São três partes de um sistema só: a **matriz** diz o que pode acontecer, o **olhar** mostra que ele reparou, e a **memória** guarda o que ele concluiu. A memória tem documento próprio.

**Exemplos**

- **Bater no coco.** Na 1ª vez ele olha, mesmo sem quebrar. Na 2ª, com o mesmo resultado, não olha. Quando quebra, olha de novo e aprende: "bater abre".
- **Chacoalhar o coco duas vezes.** Pode chacoalhar de novo, mas sem olhar.
- **Sentar no coco.** Parece banco, ele senta com confiança, o coco rola e ele cai. Na próxima vez já desconfia.
- **Quer água de coco.** Com sede e sabendo que bater abre, ele já busca a pedra e bate. A sequência inteira, da palmeira ao gole, está no documento de memória.
- **O "ué".** Ele já viu cair coco e conta com isso. Chacoalha, nada cai, e ele abre as mãos: "ué?". A memória perde peso.
- **Entender o porquê.** Depois ele nota que o maduro cai e o verde não. A memória ganha um ramo: "verde, quase nunca".

**O que descobri**

- O "Vendo o que deu" aparece tanto porque o código o coloca depois de **toda** ação sem emoção forte. Não há teste de novidade. A correção é pequena.
- Das 32 ações com alvo, só 4 têm resposta diferente conforme o objeto (equilibrar, chutar, bater, chacoalhar). 15 não mudam nada no mundo. É por isso que a ilha parece rasa.
- O "ué" já tem ícone e som. Faltam o gesto e a expressão do rosto.

**Decisões para você** (minha recomendação já está no texto)

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Coco maduro cai mais fácil que o verde? Hoje a chance é igual, então não haveria condição a descobrir. | Sim, com cuidado para não faltar comida |
| 2 | A árvore de aprendizado bloqueia ações? | Não. É só um retrato do que ele sabe |
| 3 | Gesto do "ué" | Pedir ao Duet; até lá, balão, som e rosto |

**Entrega:** um bloco, um implementador, um PR, logo depois da A2. Em seguida vêm a memória nova (dois PRs), a A3 e a contemplação.

## 1. What exists and what is missing

| Piece | Today | Gap |
|---|---|---|
| Consequences by trait | 28 rules, 15 stimuli, 21 effects over form, material and state | few acts send a stimulus |
| Acts | 42 + `sit`; requirements are capabilities | a requirement is both "looks fit" and "works", so an act can hardly fail |
| Failure | `strike`, `balance_on_head`, `drink`, `eat`, `haft`, `chop` | every other act has one outcome |
| Case memory | `ExperienceLedger`: outcomes and effects per act and kinds | no fading and no conditions: memory v2 |
| Hunches | `HunchTable`: weights per perceived feature, not per object; count as one try | none for reading the state of what hangs |
| Expectation | `Lesson.effects` holds expected, occurred and surprise | negative surprise changes liking but shows nothing |
| Chained want | `OneStepConsequence`; `consequence_activity_test` passes | longer chains and preference: memory v2 |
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

**When:** an effect expected at 0.60 or more does not come. Its strength is the size of the surprise times freshness, so a repeated miss fades, and each miss lowers the expectation anyway. This block uses the expected chance of today's ledger; memory v2 replaces the number, not the rule.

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

## 5. Learning sits on memory v2

**Owner of the rules: `2026-12-27-memory-v2-design.md`.** Learning is a memory with a weight that rises, falls and fades; a strong contradiction with a visible difference makes a branch. There are no stored or derived labels of certainty and doubt.

What each side gives the other:

| Matrix gives memory | Memory gives matrix |
|---|---|
| more different results, each with a visible cause | the expected chance, for the "huh?" and the look |
| the visible features of what took part | whether this act is new to him |
| outcomes that can fail | what he wants to try next |

**A condition must be true in the World.** Today `let_fall` uses a flat share of 0.8, whatever the ripeness, so there is nothing to discover. Proposal, built with memory v2: the share may depend on a state band, as data. *Start:* green 0.4, turning 0.9, dry 1.0. This cuts early food, so check hunger before keeping it.

**The learning tree** is a drawing of what he knows, never a gate:

```text
thirst <- drink <- "drinkable" <- strike (coconut + something hard)   0.89
                               <- strike (round, brittle thing)       hunch only
hunger <- eat   <- "edible"    <- shake (palm)                        0.80
                                    when green                        0.35
```

Nodes are needs, work parts and capabilities; edges are an act and what it was done with. Nothing is unlocked and nothing is forbidden. Two views: what the World allows (from content) and what he believes (from a save). A wrong belief shows as an edge the World does not have.

## 6. Chained want

One step works today, fetching the stone included, and shaking a palm for a coconut already counts what the coconut would give. This block changes nothing here except that the balloon shows what the act is for, already in the reason's detail. Longer chains, preference and a work's missing part belong to memory v2 (§5 there). The limit of three fetches and one act stays.

## 7. The tool

`tools/content/interaction_matrix.gd`, run without a window:

```text
godot --headless --path . --script tools/content/interaction_matrix.gd -- --pack=<json> --out=<file.html> [--strict]
```

- One domain class, `InteractionMatrixReport`, builds the data. The tool writes it as JSON and as one self-contained HTML page. The in-game view, later, with the object inspector, reads the same class.
- **It asks the real code** (requirements, outcomes, composition rules), never a copy of them. The throwaway page being made now may lend its layout only.
- Page: acts by things; filter by family, trait and gap; a cell opens into looks fit, works, outcomes, rules that answer, what it can teach. The learning tree tab and `--save`, which colours both by what he believes, come with memory v2.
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
- Saved: only the expectation of an attempt under way. That needs one snapshot version. Tree and matrix are rebuilt.
- Engine independent; the HTML writer stays in `tools/`.
- When built, update `DOMAIN_OPERATIONS.md` §13 (looks fit) and §15 (`load`), and the attention limits in `GUARDS_AND_CALIBRATION.md` §11.19.

## 9. Delivery

**Block A2b, one implementer, one PR, after A2 (#260, merged).** In this order, so that the end can be cut:

| Commit | Contents | Focused test |
|---|---|---|
| 1 | look rule, `confusion` moment, face, fallback; expectation kept with the attempt | the table of §4; a miss expected at 0.9 shows it, one at 0.3 does not; restore mid-act |
| 2 | report, page, gap baseline | a new thing by data only gets its row; one bad fixture per flag |
| 3 | `family`, `looks_fit`, `load`, failure outcomes | round thing throws him, flat one holds; an unfit-looking thing is never offered |
| 4 | first encounter | an urgent need cuts it; a familiar thing never triggers it |

Commit 1 alone answers the current complaint. If time runs short, commit 4 can wait.

- **Then memory v2**, in two PRs (§8 there), then A3 and contemplation.
- **Leaves B4b:** all of §3.3 (trying, expectation, first encounter). **B4b keeps:** trials (§4.9), workmanship, wear, weather, their signs and lines. Trials then reuse expectation and `confusion`.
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
| Average hunger and thirst | baseline of A2 | no worse by more than 0.05 |

Nine lives, same seeds before and after, plus 15 minutes watched by the operator.

## 11. Risks

- **Empty time.** Removing the look frees about 7% of the run. If it becomes idling, the cause is lack of things to do; do not refill it with looks.
- **Too many falls.** Failure needs a trait that causes it, and his own memory lowers repeats.
- **Block size.** Commit 3 touches the World and many acts. The cut line is above.
