Status: OPEN

# Memory v2: learning from features, with weight, error and feeling

> Advisory design, docs only. The memory part of the engine in `2026-12-27-interaction-experience-memory-engine-design.md`. Second version: rebuilt on the operator's model, in which a memory joins the act with some of the target's features. The World's truth is in `2026-12-27-interaction-rules-design.md`. Code read in `main` at `6e409a5`. Learning numbers come from throwaway scripts over 38 real things of the catalogue, not from the game.

## 0. Resumo em português

**Esta é a parte da memória** do motor de interação, experiência e memória. Comece pelo documento do motor.

**Seu modelo funciona, com um ajuste importante.** A ideia central está certa: cada memória junta a ação com algumas características sorteadas do alvo, e ele pode culpar a errada. O ajuste é **como** as características dividem a culpa.

**O problema de sortear e somar cada uma sozinha.** Se cada característica aprende por conta própria, a superstição quase não passa. Testei com 150 Wilsons lambendo coisas podres:

| Depois de ficar doente | Sorteio, cada uma por si | Sorteio com **erro dividido** e peso por tipo |
|---|---|---|
| 1 vez | 11% culpam o podre | 38% |
| 2 vezes | 17% | 76% |
| 4 vezes | 21% | 94% |
| 8 vezes | 43% | 100% |

**O que muda na regra**

1. As características **dividem um mesmo erro**. Se "podre" já explica o enjoo, "metal" não ganha nada.
2. O sorteio é **ponderado pelo tipo de efeito**. Enjoo combina com gosto e estado; dor combina com forma e material. É o que a psicologia encontrou em animais.
3. Esse peso pode virar **personalidade**: um Wilson mais supersticioso sorteia mais ao acaso.

**A emoção cai e a memória cresce, como você descreveu.** Sai da mesma conta:

| Vez | O quanto ele já espera | Surpresa que sente |
|---|---|---|
| 1ª | 0% | 100% |
| 2ª | 65% | 35% |
| 3ª | 82% | 18% |
| 5ª | 94% | 6% |

Dois cuidados: dor e gosto ruim **não** somem com a repetição, só o susto some; e o que é sorte de verdade (abre ou não abre) nunca perde toda a graça.

**Querer água de coco.** Ele pergunta à memória "o que dá água de coco?" e volta passo a passo: beber, quebrar, derrubar. Cada passo é uma decisão, então o limite de hoje (três buscas e uma ação) não muda. Pela conta, ele escolhe a palmeira em vez da nascente em 11% a 38% das vezes, mais quando a sede é leve.

**Superstições boas de ver** (também é daqui que saem tentativas sem sentido)

- Dançou, choveu, e passa a dançar quando quer chuva.
- Passou mal com cogumelo vermelho e evita tudo que é vermelho.
- Levou um coco na cabeça num dia nublado e desconfia de nuvens.

**Uma armadilha.** Quem evita não descobre que estava errado. Por isso a memória precisa enfraquecer com o tempo: ele volta a tentar depois de alguns dias.

**Decisões para você**

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Refazer a memória do que as ações causam? | Sim, essa parte. Ela fica **mais simples** que hoje. Momentos marcantes, lugares e fatos ficam |
| 2 | Quão supersticioso? | Pouco por padrão, com variação por perfil |
| 3 | Ele pode esquecer? | Sim, devagar. O básico (água mata a sede) nunca some |
| 4 | Sabor e gosto por tipo de coisa? | Sim, é o que cria preferência |
| 5 | Jogos salvos antigos | Começar vida nova |
| 6 | Ordem | Olhar, regras e humor; memória; vontades; A3; contemplação |

## 1. What the research says

Read through search results, abstracts and excerpts, not full papers.

| Finding | Use |
|---|---|
| Cues present together [share one prediction error](https://link.springer.com/content/pdf/10.3758/BF03210755.pdf): a cue that already explains the result blocks the others | **Core.** The fix to the operator's model |
| The same model [fails to re-judge the past](https://pmc.ncbi.nlm.nih.gov/articles/PMC4729633) and needs an extra unit for [combinations](https://sites.socsci.uci.edu/~lpearl/courses/readings/MelchersEtAl2008.pdf) | Known limits, accepted |
| [Skinner's pigeons](https://psychology.hanover.edu/classes/Learning/papers/Skinner%20Superstion%20%281948%20orig%29.pdf): food by the clock strengthened whatever the bird was doing | **Take**: "what he just did" is a cue for unexplained events |
| A later study [found species-typical behaviour instead](https://about.illinoisstate.edu/vfdouga/files/2019/10//Staddon_Simmelhag_1971.pdf) | Chance alone is not enough: some links must come easier |
| [Rats link illness to taste and shock to sights and sounds](https://link.springer.com/article/10.3758/BF03342209) | **Core.** Weights by kind of effect |
| [What is judged bad is avoided, so the error is never corrected](https://ideas.repec.org/a/inm/ororsc/v12y2001i5p523-538.html) (the "hot stove" effect) | **Core.** Fading, and retry under need |
| People attend more to [cues that predict well](https://hull-repository.worktribe.com/output/439918/attention-and-associative-learning-in-humans-an-integrative-review) | Take: known cues are drawn more often |
| Learners can [keep one guess until it fails](https://cocosci.dreamhosters.com/Liz/BonawitzWSLS.pdf) | Supports a few features at a time, not all |
| Happiness of the moment [follows expectation and surprise](https://pmc.ncbi.nlm.nih.gov/articles/PMC4143018), not the total earned | **Core.** Emotion by error |
| ["Wanting" and "liking" are separate](https://pmc.ncbi.nlm.nih.gov/articles/PMC6137142); wanting [also depends on the body's state](https://pmc.ncbi.nlm.nih.gov/articles/PMC3325516) | **Take**: liking is stored, wanting is computed |
| Responses [habituate, faster to weak events, and recover](https://pmc.ncbi.nlm.nih.gov/articles/PMC2754195) | Take: strong pain keeps showing |
| Acquired likes weaken with counter-evidence but remain substantial (Hofmann and others, 2010, as later papers cite it) | Liking changes slower than expectation |
| In a chain, [each step gets its value from the next](https://pmc.ncbi.nlm.nih.gov/articles/PMC1332928) | **Take**: value flows back |
| Reward that comes [only sometimes is given up later](https://pmc.ncbi.nlm.nih.gov/articles/PMC3335979) | Emerges in part; not forced |
| Strong moments fade but persist; [sleep helps consolidate](https://www.nature.com/articles/s41593-019-0467-3); [bad feelings fade faster](https://www.apa.org/news/press/releases/2003/06/happy-memory) | Keep today's episodes; small tidy-up at sleep |
| About [3 to 5 things in mind](https://pmc.ncbi.nlm.nih.gov/articles/PMC2864034) at once | Three features per lesson; four things on his mind |

**Left out:** full Bayesian inference (needs every hypothesis), Skinner's view that inner states can be ignored (here they are the show), sleep stages, trauma.

## 2. One memory line

```text
line   act (or occurrence) -> effect
  cue      weight -1..1    how much this feature makes him expect it
           firm    0..1    how settled that is
           at              when it was last used
```

- **Cues:** the act itself, kind, material, colour, shape in plain words (sharp, round, hollow, flat, thin), states, the tool's material, "how it looks" (the first guess), and, for unexplained occurrences, what he just did. Only what he perceives and what can be shown on screen: size and internal form names are not cues.
- **Effects,** closed list: `feels:<need>`, `hurts`, `sickens`, `gives:<capability or kind>`, and `pleases` (signed: how good it was).
- **Expectation** = sum of the weights of the cues present, held between 0 and 1.

So "slap + clear + shard + dry = pain" is one line with three cues. "Coconut" is just one more cue: what he knows of this kind and what he guesses about new things live in the same place.

**The code already has this heart.** `HunchTable` holds one weight per feature and updates them by a shared error. Today it only advises, as "one try", beside a second store of counts by kind. v2 makes it the main memory and drops the second.

## 3. The mathematics

### 3.1 One experience

This is the calm case. The engine (§5) multiplies the rate and the firmness by the strength of the moment `M`, 0.5 to 2, and draws two cues instead of three in a shock.

```text
expected = sum of weights present
error    = came - expected
attended = three cues, drawn by salience (keyed draw)
each attended cue:  weight += error x (0.65 - 0.50 x firm) / 3
                    firm   += 0.30 x (1 - firm)
```

When it does **not** come, the error goes to the cues that made him expect it, plus the most striking new one, which may become negative ("green: no"). That is how he learns exceptions without any special branch.

**Same thing, again and again:** expects 0.65, 0.82, 0.90, 0.94. After two successes and one miss, 0.50. After ten and a miss, 0.82.

### 3.2 Who gets the credit

Four ways to learn, 150 Wilsons each, random things and states. "Right" = the strongest cue is the true cause. "Chance" = it is a colour, size, wetness or the weather.

| After N times ill | Random 2, each alone | Random 3, shared error | **Weighted 3, shared error** |
|---|---|---|---|
| 1 | right 11%, chance 49% | 9%, 54% | **38%, 28%** |
| 2 | 17%, 41% | 24%, 36% | **76%, 5%** |
| 4 | 21%, 43% | 45%, 21% | **94%, 0%** |
| 8 | 43%, 29% | 69%, 11% | **100%, 0%** |

- **Each alone** learns "how often it went wrong when this was there". Innocent features that often appear together with the cause stay guilty. For pain from hard things it was still right only 31% of the time after 16 pains.
- **Shared error** clears the innocent, because the guilty one leaves nothing to explain.
- **Weights by effect** do in 2 lessons what plain chance does in about 8.
- Pain is slower than illness: 45% right after 2, 73% after 8. Hardness hides behind many materials.

**This depends on good weights.** The table uses weights I chose knowing the true cause. For illness, at half strength he is right 53% of the time after 2 and 79% after 4. With the wrong favourite (material above state), 36% and 56%. He still gets there, only later. Expect the game to land between the columns.

**Salience** = how striking (rare) x how well it fits the effect x how well it has predicted before.

| Effect | Fits well | Fits badly |
|---|---|---|
| sick, taste | state, material, kind | weather, size, shape |
| pain | material, shape, act | weather, freshness |
| breaks, gives | shape, material, tool | colour |
| falls, slips | shape, wet, size | colour |
| unexplained event | what he just did, place | |

The table is content. A `superstition` value in the profile flattens it towards equal chances. At full flatness he behaves like the middle column, still learning in the end.

### 3.3 Chance outcomes

- With an outcome that comes 8 times in 10, his expectation settles around 0.79 and wobbles.
- The average surprise that is left is 2p(1 - p): 0.50 for a coin flip, 0.32 at 80%, 0.10 at 95%. **Emotion falls to the level of the real uncertainty, not to zero.** Opening a coconut stays a little exciting. This is right, and it differs from "less and less each time".
- He cannot tell bad luck from a hidden cause. Good: he will invent one.
- **A rare disaster** (3%, rules design §6.2) shakes him and passes: after ten good openings, one burst coconut takes his expectation from 0.98 to 0.82. The feeling is strong exactly because he was sure.

### 3.4 Combinations

- **Growth.** With 8 features there are 92 combinations of up to three, per act and effect. Storing combinations explodes; storing one weight per feature does not. That is why the memory is a sum and the drawn features are only who learns this time.
- **What a sum cannot learn:** "either alone is fine, together it is bad". World rules rarely say that, and derived traits (`sharp`) hide most cases. I tried adding pairs of features: no gain on the three rules tested. **Do not build them now.**

### 3.5 Avoidance, fading and safety

A wrong "this makes me ill" is never corrected if he always avoids it. Three exits:

| Exit | Effect |
|---|---|
| Fading | half-life 2 days x 20^firm: 5 days after one calm lesson, 9 after two, 17 after one shock in great need, 40 at most |
| Curiosity | faded or doubtful lines earn it |
| Real need | desperation already lets him risk more |

He retries when expected harm falls under 0.5: about 2 days after one calm bad experience, 7 after a strongly learned one, and up to 14 after one shock in great need. A day is 960 s, so the viewer sees both the fear and its end.

**Survival guards**

- The basic links (drinking helps thirst, eating helps hunger, rest and sleep help energy) never lose more than half their weight.
- One act costs at most 0.20 of health, and below 0.4 of health he does not try for curiosity what he expects to hurt.
- The last known source of water or food is never ruled out by expected harm alone.
- **Bounds:** 160 lines, 12 cues each, so at most 1,920 numbers with their firmness. The weakest and longest unused goes first. A life of 100 days weighs the same as one of 10.

## 4. Feeling and liking

Two readings of the same moment, as the operator proposed:

```text
emotion shown = size x (floor + (1 - floor) x surprise)
liking        = the line "pleases", moving towards how good it really was
```

| Kind of effect | Floor *start* | Result |
|---|---|---|
| pain, sickness, bad taste | 0.35 | still winces the tenth time, no longer shocked |
| relief of a need | 0.50 | water in great thirst is good even when sure |
| pleasure of taste and rest | 0.20 | a quiet smile |
| discovery, breaking, falling things | 0 | fades to nothing |

- **Emotion falls, liking stays.** Liking does not grow for ever: it settles at how good the thing is.
- Liking learns at half the speed of expectation, so a favourite survives one bad day.
- `pleases` uses the same cues, so he may come to like "white and soft" things in general.
- **Wanting** is computed, never stored: liking x how much the need asks x freshness. A tenth coconut in a row is no treat.
- `V`, the pleasure that liking moves towards, uses his state at that moment (engine, §5).
- A strong moment is still an episode, as today. Seeing something alike wakes it.
- *World data:* `flavour` on materials. Spring water 0.1, coconut water 0.8, pulp 0.5, rotten -0.8.

**Unexplained occurrences.** When something starts with no act behind it (rain, a fall), the line is `occurrence -> feeling`, and what he did in the last 20 s is one of the cues that can be drawn, with low salience. One coincidence rarely sticks; two make a dance for rain. Shared error undoes it as he dances in vain.

## 5. Developed actions without a project

**Value flows back along the lines:**

```text
worth of having X = best over lines "act gives Y" that need X:
                    expected x worth of Y x 0.9
```

It starts at needs, at tastes and at the missing part of an open work, and goes back at most three acts. To want coconut water he asks which lines give it, then which things he knows carry the cues of those lines, then what gives those things.

- **Only the first act is chosen.** He does it and decides again. The plan limit of **three fetches and one act stays**; shake, break and drink are three decisions. What changes in canon is "no chain": value may cross three known acts, planning still may not.
- Beyond the first act, only lines expected at 0.5 or more count.
- It replaces three special cases of today: one step ahead, what hangs, wanting a tool.
- **Cost.** At most 160 lines, three passes, and only lines that lead to something wanted: about 12 lines x 12 things x 12 cues a pass, some 5,000 look-ups. Kept until a line, a need or a known thing changes. Budget 0.5 ms; to be measured, and spread over steps if above.
- **Wrong links make wrong plans.** If he believes red things give water, he will chase red things. That is wanted.

**The thread.** The end goes on his mind (`for: coconut water`). Acts that serve it get the existing thread term. It ends when reached, when the need calms, after 300 s or after two failures, and dropping it is shown ("deixa pra lá").

**Palm against spring**, with today's decision formulas: shake expected 0.90, strike 0.75, drink 0.97, liking 0.8 at the present cap of 0.35, effort 0.10 for the palm and 0.05 for the others.

| Thirst | Palm | With a strong spring habit | Coconut already on the ground |
|---|---|---|---|
| 0.45 | 38% | 15% | 68% |
| 0.60 | 23% | 13% | 48% |
| 0.75 | 17% | 12% | 37% |
| 0.90 | 14% | 11% | 30% |

Shares are for these two options alone.

## 6. The operator's model: kept, changed, rejected

| Idea | Verdict | Why |
|---|---|---|
| Memory = act + some features -> effects | **Kept** | It is the right unit, and generalises to new things |
| Features drawn at random, with mistakes | **Kept, weighted** | Pure chance is right 24% of the time after two lessons; weighted, 76% |
| Each feature with its own confidence | **Changed** | They must share one error, or superstition does not pass |
| Several effects in one node | **Changed** | One line per effect, sharing the same draw. Each can be right or wrong alone |
| Emotion falls as memory grows | **Kept**, with a floor | Pain must not vanish; luck keeps some emotion |
| Each node reinforces the feeling | **Changed** | Liking moves towards the real pleasure; otherwise it grows without end |
| Search the memory for what gives X | **Kept** | Bounded to three acts |
| Same crossing, different results | **Kept** | Expectation becomes a rate |
| Emotion written in the crossing | **Rejected** | The same rain pleases or annoys |
| A full table | **Rejected** as data, kept as a view | About 3,500 cells, most of them empty |

**From my previous version, dropped:** branches (a negative cue does the job), counts by kind, and a separate liking store by kind.

## 7. What happens to today's code

| Today | Fate |
|---|---|
| `HunchTable` | **Becomes the main store**: firmness, fading, salience |
| `ExperienceLedger` cases | **Reduced** to "tried": act + kind, results seen, freshness. The look and curiosity need it |
| `FeatureCues` | **Kept**, gains kind and just-did; the alphabetical limit becomes the weighted draw |
| `Lesson`, `ExperienceRecorder` | **Kept**: they already carry expected, came, surprise |
| `OneStepConsequence` and its two sisters | **Replaced** by the value flow |
| `EmotionAppraisalService` | **Adapted**: reads body effects and surprise |
| `AssociationStore` | **Kept** for attachment to one thing or animal |
| `HabitStore` | **Kept**, keyed by kind; today it is by exact thing, which is used up |
| `EpisodeStore`, recall, places, facts, suspicion, presence | **Unchanged** |

- **Truth and belief.** The World reads rules and never memory. Memory is written only from what he perceived, and may hold lines no rule has. The two share the vocabulary of traits and effects, nothing else.
- **Determinism:** the draw is keyed by run seed and act ordinal; sorted cues; run clock; rounding to a millionth.
- **Save:** one snapshot version per PR (31 today). Older versions are refused already. The value flow is rebuilt on load.
- **Canon when built:** `DOMAIN_MODEL.md` §15, `DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11.1, §11.7, §11.9, `BEHAVIORAL_MODEL.md` §12, `STATE_REQUIREMENTS.md`.

## 8. What the viewer sees

| Moment | On screen |
|---|---|
| He draws a conclusion | the thing, then the icon of the cue he blames |
| He counted on it and it failed | "ué?" |
| Avoids something harmless | shies away, with the icon of the feared trait |
| Starts a chain | the palm, with the end as a small icon |
| Gives up | "deixa pra lá" |
| Learning tree (tool, later in game) | acts, effects and cues; width = weight, colour = liking; wrong ones marked against the truth |

Showing the blamed cue is what makes a mistake funny instead of random. It is not optional.

## 9. Delivery

| Order | Block | Contents | Focused tests |
|---|---|---|---|
| 1 | **A2b** | the look, interaction rules, humour, the tool | its own list |
| 2 | **M1. Memory by features** (PR) | lines, shared error, weighted draw, firmness, fading, guards; emotion on the new expectation, moment strength; "ué?"; blamed cue on screen; just-did; ripeness matters; learning tree | tables of §3.1 and §3.2 (ranges, many seeds); an innocent cue is cleared; retry after avoidance; basics never vanish; long step equals short steps; full store in bounds; restore mid-act |
| 3 | **M2. Wants and taste** (PR) | flavour, `pleases`, value flow, thread, work parts as an end, habits by kind | table of §5; palm to water with no project; dropped thread shows; today's consequence tests, except "the spring always wins"; cost |
| 4 | **A3** | goal sheets | as planned |
| 5 | **Contemplation** | reads lines and the things on his mind | as planned |

- A2b first: it fixes the look and gives memory effects worth learning. With today's acts there is little to learn from.
- M1 and M2 apart: one changes what he believes, the other what he wants.
- Before A3, because goals ask "does he know?" and pull by the same value.
- A cheaper agent may take flavours, the salience table, words and runs.
- **If time is short,** M1 can leave out just-did and the learning tree.

## 10. How to measure

Nine lives of 32 minutes, same seeds before and after.

| Measure | Target *start* |
|---|---|
| True cause is the strongest cue after 4 or more lessons | 70% or more |
| Wrong beliefs alive at any time | 1 to 4 |
| Wrong beliefs later corrected | at least half |
| Palm-to-water chains with no project | at least 1 per life that knows the steps |
| Thirst answered by coconut when both are known | 10% to 35% |
| Average thirst and hunger | no worse than A2 by more than 0.05 |
| Deaths or basics lost through a wrong belief | 0 |
| Added cost per decision, full store | under 0.5 ms |

## 11. Risks

- **Few lessons per life.** Illness came about once in 16 random licks in the script. Rare effects may never be learned right; strong ones should be learned faster, as harm is today.
- **The script is not the game.** He chooses what he tries, which skews what he sees. The ranges will move.
- **Generalising too far.** After two bad stones he may fear everything grey. Kind and material weigh more than colour to limit it.
- **Sums over many weak cues** can reach a strong expectation about something new. That is a guess, and is offered as one.
- **Unreadable mistakes.** If the blamed cue does not read on screen, all this looks like bad luck.
- **Two rewrites close together** (rules, then memory). Watch the game between the PRs.
