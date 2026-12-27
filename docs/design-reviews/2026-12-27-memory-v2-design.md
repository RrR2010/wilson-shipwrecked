Status: OPEN

# Memory v2: learning that weighs, fades and branches

> Advisory design, docs only. It is the base of `2026-12-27-interaction-matrix-design.md`: the matrix says what can happen, this says what stays in his head and what he does with it. Code facts read in `main` at `6e409a5` (after A2). Numbers marked *start* were worked out by hand or with a small script, not simulated in the game.

## 0. Resumo em português

**A ideia.** Aprender é guardar uma memória com **peso**. Cada experiência aumenta ou diminui o peso. O tempo apaga aos poucos. Quando algo contraria muito o que ele sabia, e há uma diferença visível, nasce um **ramo** ("com o maduro, cai"). Não há etiquetas de certeza ou dúvida.

**Como o peso anda** (exemplo: chacoalhar derruba coco)

| O que ele viu | Quanto ele espera |
|---|---|
| caiu 1 vez | 65% |
| caiu 2 vezes | 82% |
| caiu 3 vezes | 89% |
| caiu 2 vezes, depois falhou | 50%, e ele faz "ué?" |
| caiu 10 vezes, depois falhou | 82%: um "ué?" forte, mas ele continua acreditando |

**Palmeira, coco, quebrar, beber: cabe no plano de hoje?** Sim. Cada ação é uma decisão separada, então o limite de três buscas e uma ação não muda. O código já faz metade disso: chacoalhar vale mais porque ele lembra que coco abre. Faltam três coisas:

1. **Gosto.** Hoje nada na ilha tem sabor, e o gosto fica preso ao coco individual, que some quando é usado.
2. **Vontade que segue.** Depois que o coco cai, ele precisa lembrar por que o derrubou.
3. **Valor que atravessa mais passos,** por uma regra geral.

**E a nascente?** Hoje ela sempre ganha. Com o gosto, pela conta inicial, ele escolhe a palmeira em 11% a 38% das vezes, mais quando a sede é leve e menos quando aperta. É o "às vezes" que você pediu.

**O que a psicologia sugere e eu usaria**

- Lembranças vividas viram conhecimento, em boa parte no sono: ele "arruma" a memória ao dormir.
- O que é lembrado e usado dura mais. O que não é usado enfraquece.
- Surpresa pequena ajusta a memória; surpresa grande cria outra.
- O sentimento ruim costuma apagar antes do bom.
- Escolhemos muito pelo que lembramos ter gostado.

**Decisões para você**

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Refazer tudo ou evoluir o que existe? | Evoluir. Quase tudo já existe; falta ligar |
| 2 | Ele pode esquecer o que aprendeu? | Sim, devagar. O básico (beber mata a sede) nunca some |
| 3 | Dar sabor às comidas e bebidas? | Sim. É o que cria preferência |
| 4 | Cada Wilson com um paladar próprio? | Depois, com habilidades (C7) |
| 5 | Jogos salvos antigos | Converter o aprendizado seria possível, mas hoje versões antigas não são abertas. Recomendo começar vida nova |
| 6 | Ordem | Matriz e "Vendo o que deu"; memória; vontades e gosto; A3; contemplação |

**Entrega:** dois PRs, um depois do outro, com você assistindo entre eles.

## 1. What the research offers

Read through search results, abstracts and excerpts, not full papers. It is a source of rules that feel right, not a model of the brain to copy.

| Finding | Use here |
|---|---|
| Working memory holds about [3 to 5 items](https://pmc.ncbi.nlm.nih.gov/articles/PMC2864034), best seen as the [active part of long-term memory](https://bps.org.uk/psychologist/value-simple-theory-working-memory) | **Take.** "On his mind" is at most four pointers to what he already knows, not a fourth store |
| Fast, separate records of episodes and slow general knowledge; [sleep helps move and transform them](https://www.nature.com/articles/s41593-019-0467-3), favouring [what matters to the person](https://www.nature.com/articles/nrn2762.pdf) | **Take.** Episodes + learned links + features, with a tidy-up at sleep |
| Memory has [how well it is stored and how easily it comes](https://bjorklab.psych.ucla.edu/research/); spaced use and recall make it last | **Take.** Two numbers: weight and firmness. Repeats close together firm less |
| Activation [falls with time and rises with use](https://arxiv.org/pdf/1306.0125), and [current context adds to it](https://arxiv.org/pdf/2505.05083) | **Take the shape.** One stored strength and a half-life, not the list of every past use |
| A mismatch opens a memory to change; [a larger one forms a new memory instead](https://discovery.ucl.ac.uk/10164630/1/1-s2.0-S0361923023000138-main.pdf) | **Take.** Small surprise moves the weight, large one makes a branch |
| Unlearning is [new learning tied to a context, not erasure](https://pmc.ncbi.nlm.nih.gov/articles/PMC4943327) | **Take in part.** A branch leaves the parent alive. No return of old habits by itself |
| Many value choices [sample past experiences](https://pmc.ncbi.nlm.nih.gov/articles/PMC4891701) | **Take.** Liking comes from what he lived |
| Bad feelings [fade faster than good ones](https://www.apa.org/news/press/releases/2003/06/happy-memory), though not for everyone or for trauma | **Take, small.** The hook `EpisodeMemory.pace()` is already there |
| Goal-directed acts follow the present value of the result; [habits do not](https://pmc.ncbi.nlm.nih.gov/articles/PMC3055420) | **Take.** Habits stay a small, separate push |
| People tend to [resume an interrupted task](https://www.kog.psy.unibe.ch/e48276/e1785865/s41599-025-05000-w1_ger.pdf); that they remember it better did not hold up | **Take the first only**, for the thread of a want |
| [Generative agents](https://arxiv.org/pdf/2304.03442) pick memories by recency, importance and relevance | **Take the three factors**; no language model |
| Game planners such as [F.E.A.R.'s](https://pages.cs.wisc.edu/~dyer/cs540/handouts/gdc2006_orkin_jeff_fear.pdf) search whole action plans | **Leave.** Wilson should drift and be tempted, not execute |

**Also left out:** sleep stages, exact capacities, unconscious repression, false memories planted by others, a graph of everything linked to everything.

## 2. What exists, and its fate

| Today | What it holds | Fate |
|---|---|---|
| `ExperienceLedger` cases (256) | act + kinds: counts per outcome and effect, relief, harm, freshness | **Evolves.** Same owner; each effect becomes a link with weight, firmness and branches |
| `HunchTable` (96 lines) | act + effect: a weight per feature | **Kept.** It is the prior for things never tried |
| `EpisodeStore`, `EpisodeMemory` (64) | strong moments that fade and lose detail | **Kept.** Gains a part in the tidy-up, and slower fading of good ones |
| `AssociationStore` (128) | liking and attachment **per individual thing** | **Kept for attachment** (his buoy). Taste moves to the link, by kind |
| `HabitStore` (64) | need + act + **the exact things** | **Kept, keyed by kind.** Today a habit cannot form around anything that is used up |
| Recall by likeness | what he sees wakes a strong memory | **Kept.** May also put its thing on his mind |
| `LineOfThought`, up to 3 wants | going on with a thing or a purpose | **Kept.** Gains the end purpose (§5) |
| `BeliefStore`, places, suspicion, presence | facts about things, places and others | **Unchanged** |

Nothing is merged into one big store. Facts, moments, links and habits fade and are used in different ways. What they share is one small rule, `Fading` (§3.2), instead of a formula in each.

```text
NOW       on his mind: up to 4 pointers, seconds to minutes
LIVED     episodes: how it felt, losing detail, hours to days
LEARNED   links: "this act on this kind gives that", days to a whole life
  priors  hunches by feature
  reflex  habits by need
```

## 3. The link

```text
Link   act + kinds [+ condition] -> effect
  weight     0..1    how much he expects it
  firm       0..1    how settled it is
  liking    -1..1    how good it was
  usual      up to 6 visible features present when it worked
  lived_at   run clock
  branches   up to 3 links with one condition each
```

Effects stay the closed list of today: `feels`, `hurts`, `gives`, what comes down.

### 3.1 What one experience does

```text
error  = (1 if it came else 0) - expected
weight = weight + (0.65 - 0.50 x firm) x error
firm   = firm + 0.30 x (1 - firm) x spacing
```

`spacing` is 1 for a try a minute or more after the last and 0.3 for one right after. The table assumes spaced tries:

| Seen | Weight | Firm |
|---|---|---|
| came | 0.65 | 0.30 |
| came twice | 0.82 | 0.51 |
| came three times | 0.89 | 0.66 |
| twice, then missed | 0.50 | 0.66 |
| three times, then missed | 0.61 | 0.76 |
| ten times, then missed | 0.82 | 0.98 |

- For something that works 8 times in 10, the average weight after 30 tries is 0.79. It follows the truth and leans to the recent.
- **The weight can always fall.** Even at full firmness an error moves it by 15%.
- Only a **fair test** counts, as today: nothing hanging, nothing learned.
- Wrong beliefs remain possible, and useful for comedy.
- With no link yet, he expects what the hunches say. The first try starts from there.

### 3.2 Fading

```text
half-life      = 2 days x 20^firm          (a day is 960 s)
expected now   = prior + (weight - prior) x 0.5^(age / half-life)
```

| Firm | 0.30 | 0.51 | 0.66 | 0.90 | 1.00 |
|---|---|---|---|---|---|
| Half-life in days | 4.9 | 9.2 | 14 | 30 | 40 |

- He fades **towards the hunch**, not towards zero: he forgets the coconut, not that hard round things open.
- Using or recalling the link resets its age. Recall alone never raises the weight, so thinking cannot make something true.
- Starting knowledge of the basic needs keeps at least half of its weight, so he can never forget how to stay alive.
- What fades below 0.05 of difference from the hunch is dropped. Trying it again is a first encounter again, look included.
- Computed when read, from the clock. Today the ledger ages every case on every step; that loop goes away.

### 3.3 Branches

A branch is born only when all three hold:

1. the error is 0.5 or more;
2. the link was firm enough to be contradicted (0.5 or more);
3. a visible feature differs from `usual`: ripeness, wet, full, size, colour.

It takes the difference the hunches already find most telling, else the rarest one he knows. The parent then moves by only a quarter. With no visible difference, the weight just falls.

```text
shake palm -> something falls        0.80
   when what hangs is green          0.35   (born from the "huh?")
```

- **Reading:** the branch whose condition is present, mixed with the parent by the branch's firmness.
- **It may be the wrong reason.** He may blame the rain. More tries correct it, and that is a good story.
- A branch less than 0.15 away from its parent melts back into it at sleep.
- Curiosity: a young branch earns the existing curiosity term, so he may test the green one again.
- This needs the visible state of **what hangs** as a feature, and a World where ripeness matters (matrix design, §5).

### 3.4 The tidy-up at sleep

Once, when a sleep ends, in key order and spread over steps:

1. Links behind the day's strongest episodes (at most 8) gain 0.1 firmness.
2. Branches melt or stay.
3. Weak episodes that a link already covers go first.
4. If a store is over 90% full, the least worth keeping goes.

He may wake with one visible result: a thought about yesterday's strongest link. Contemplation's `dream` uses it later.

## 4. Taste and preference

- **World:** an optional `flavour` number, -1 to 1, on materials and things. *Start:* spring water 0.1, coconut water 0.8, pulp 0.5, rotten -0.8. New food gets it from its material.
- **He learns it only by tasting.** Pleasure of one try = relief share x 0.3 + flavour x 0.7 - harm. `liking` moves towards it at the rate of §3.1.
- **Kind, not individual.** Drinking coconut water makes him fond of coconut water, not of that coconut.
- **Dulled by repeats** through the existing freshness: ten in a row stop being a treat.
- **In the decision:** the liking of the end of the want enters the existing `liking` term, up to 0.35 (its cap today), times the expectation that he gets there. The bands of A1 already weaken it when a need presses.
- It counts only when the need it answers is above calm. A treat is not a reason to drink for ever.
- **Emotion from memory:** a strong first taste is an episode ("delight"). Seeing a palm may recall it, which puts the coconut on his mind. Losing or missing what he is fond of hurts more through the existing appraisal.

## 5. Developed actions without a project

### 5.1 What happens today

`shake` on a palm with a coconut is already worth something for thirst: chance it comes down x 0.8 x what striking a coconut gave him x 0.8 x what drinking does. So the value already crosses two links, through a special case. Then:

- a direct drink always wins; `consequence_activity_test` asserts it at every thirst it tries;
- each special case (what hangs, tools, one step) has its own code;
- nothing keeps "for the coconut water" from one act to the next, beyond a general pull to go on.

### 5.2 One rule: value flows back along links

```text
worth of having X = best over his links that use X:
                    expected x (worth of what it gives) x 0.9
```

It starts at pressing needs, tastes above calm and, from A2, the missing part of an open work. It goes back **at most three acts**. It replaces the three special cases.

- Only links he expects at 0.5 or more pass value beyond the first act. He experiments one step ahead, and builds on what he knows.
- Nothing is planned. He gets a reason for the **first** act only, does it, and decides again.
- **The plan limit stays: three fetches and one act.** Shake, strike and drink are three decisions, each inside the limit. What changes in canon is the sentence "one step only: no plan, no recipe and no chain" (`DOMAIN_OPERATIONS.md` §13): value may cross three links; planning still may not.

### 5.3 The thread of a want

When the winner's value came from further on, the end goes on his mind: `{end: coconut water, for: thirst, next: something falls}`.

- An act that serves the same end gets the existing `thread` term, as if it had the same purpose.
- It ends when he gets it, when the need calms, after 300 s, or after two failures in a row. A danger or stronger need interrupts; if the end is still on his mind, he may resume.
- At most one thread; the three loose wants stay.
- **Dropping it is visible:** a short "deixa pra lá", never a silent change.

### 5.4 Does the palm ever beat the spring?

Worked out with today's decision formulas, for: shake expected 0.90, strike 0.75, drink 0.97, liking 0.8, effort 0.10 for the palm, and 0.05 for the spring or a coconut on the ground. Shares are for these two options alone.

| Thirst | Palm chosen | With a strong spring habit | Coconut already on the ground |
|---|---|---|---|
| 0.45 | 38% | 15% | 68% |
| 0.60 | 23% | 13% | 48% |
| 0.75 | 17% | 12% | 37% |
| 0.90 | 14% | 11% | 30% |

So the palm wins sometimes, more when he can afford it. Other wants compete too, and a far palm loses more. The one knob is the weight of liking.

## 6. What the viewer sees

| Moment | On screen |
|---|---|
| Starting a chain | balloon: palm, with a small coconut-water icon as the end |
| It worked again | nothing: he is used to it |
| A firm expectation failed | "ué?": hands open (matrix design, §3.1) |
| A branch was born | looks at the thing, then the feature icon: "será que é o verde?" |
| A treat | delight on the first tastes, then calmer |
| Gave up | "deixa pra lá" |
| Forgot | hesitates before the act, as with something almost new |
| Learning tree (tool, later in game) | line width = weight, solidity = firmness, colour = liking, forks = branches |

The statistics panel gains: links known, branches, forgotten, threads finished and dropped, treats chosen over the nearest source.

## 7. Bounds, cost, determinism, save

| Held | Limit | Goes first |
|---|---|---|
| Cases | 256, as today | least firm, then oldest |
| Branches | 3 per link, 128 in all | nearest to the parent |
| Features in `usual` | 6 | commonest |
| Hunch lines / episodes / attachments / habits | 96 / 64 / 128 / 64, as today | as today |
| On his mind | 4, one of them the thread | oldest |

- **Long lives:** every store has a fixed limit, so a life of 100 days weighs the same as one of 10. Firm links outlive weak ones, and the six lasting episodes stay.
- **Cost:** fading is computed when read. The value flow is built at most once a decision and reused until a link or a need changes. Budget 0.5 ms, the same as recall, measured with `tools/step_cost` on a full store. The tidy-up handles a few entries a step.
- **Determinism:** run clock only, sorted keys, values rounded to a millionth, no new random draw. The only draw is the one the decision already makes.
- **Save:** one snapshot version per PR (31 today). Loading rebuilds the value flow. Older versions are refused today and stay refused. If wanted, counts could be converted: `weight` from the old chance, `firm = 1 - 0.7^tries`, liking zero.
- **Authority:** cognition only. Links learn from perceived results. They never read World truth or the matrix.
- **Canon to change when built:** `DOMAIN_MODEL.md` §15 (links, and "nothing is forgotten with time"), `DOMAIN_OPERATIONS.md` §13 (value across links, liking), `GUARDS_AND_CALIBRATION.md` §11.1, §11.7, §11.9, §11.18, `BEHAVIORAL_MODEL.md` §12 (thread), `STATE_REQUIREMENTS.md`.

## 8. Delivery

| Order | Block | Contents | Focused tests |
|---|---|---|---|
| 1 | **A2b. Matrix** (matrix design) | look rule, "ué?", acts that can fail, first encounter, the tool | its own list |
| 2 | **M1. Memory that weighs** (PR) | links, firmness, fading, branches, tidy-up; ripeness matters; habits by kind; learning tree | table of §3.1; long step equals short steps; a firm link can still fall; ripe and green part; the basics never vanish; full store stays in bounds; restore in mid-sleep |
| 3 | **M2. Wants and taste** (PR) | flavour, liking on links, value flow replacing the three special cases, the thread, work parts as an end | table of §5.4 by many seeds; palm to water with no project; thread dropped with a sign; same seed, same life; cost |
| 4 | **A3** | goal sheets; `know` reads link weight | as planned |
| 5 | **Contemplation** | `recall` and `connect` read links; "on his mind" already exists | as planned |

- **Why the matrix first:** it fixes the look the operator complains about, with what the ledger already has, and gives memory more results worth remembering.
- **Why two memory PRs:** M1 changes what he believes and M2 what he wants. Together, nobody could tell which one caused a problem.
- **Why before A3:** goals ask "does he know?", and works will use the same value flow. Building A3 first would mean reworking both.
- One implementer for both. A cheaper agent may take flavour data, words, fixtures and the runs.
- If time is short, leave out of M1 the tidy-up at sleep; nothing else depends on it.

## 9. How to measure

Nine lives of 32 minutes, same seeds before and after each PR.

| Measure | Target *start* |
|---|---|
| Palm-to-water chains finished, no project | at least 1 per life where he has learned both steps |
| Share of thirst answered by coconut when both are known | 10% to 35% |
| Threads finished, out of those started | over 60% |
| Threads dropped without a sign | 0 |
| Branches per life / wrong ones later corrected | 1 to 5 / at least one across the nine lives |
| Average thirst and hunger | no worse than A2 by more than 0.05 |
| Forgotten basics | 0 |
| Added cost per decision, full store | under 0.5 ms |

## 10. Risks

- **Fondness starves him.** Bands and the calm rule should prevent it; the need averages will tell.
- **Chains look like a robot's plan.** Temptation between steps is wanted. Do not raise the thread to force endings.
- **Branches on noise.** Early misses in random acts may create false reasons. The three conditions and the melting limit it; the count per life shows it.
- **Forgetting reads as a bug.** Without the hesitation on screen, the viewer sees a Wilson who got worse.
- **Replacing three special cases moves every choice.** Keep their present tests as the starting contract; only "the spring always wins" changes on purpose.
