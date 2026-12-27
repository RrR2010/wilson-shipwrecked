Status: OPEN

# Interaction, experience and memory engine

> Advisory design, docs only. This is the base: what he can do, what he did and with what, his state at that moment, and what stays. Two parts have their own document: `2026-12-27-interaction-rules-design.md` (the World's rules) and `2026-12-27-memory-v2-design.md` (how lessons are learned and used). All numbers are *start* values. They come from the script in `engine-evaluator/`, not from the game.

## 0. Resumo em português

**Motor de interação, experiência e memória.** "Matriz" fica só como nome da tela de consulta. O motor responde a quatro perguntas, nesta ordem:

1. **O que ele pode fazer, e o que lhe ocorre?** Corpo, mãos e conhecimento dizem o que é possível. A aparência da coisa, a necessidade, a curiosidade e o tédio dizem o que vem à cabeça.
2. **O que aconteceu?** O mundo decide, pela ação e pelas características.
3. **O que ele sentiu?** O mesmo fato pesa diferente conforme o estado dele.
4. **O que ficou?** Quão forte é a lembrança, quem leva a culpa e se ele passa a gostar mais ou menos.

**Seus modificadores entram como multiplicadores com limite.** Cada um só pode mexer em certas partes. Fome e humor **nunca** mudam se o coco quebra; mudam o que ele sente e o que lembra.

**Seus exemplos, com os números do modelo** (0 a 1)

| Situação | O que sente | Lembrança |
|---|---|---|
| Quebra um coco, tranquilo | surpresa boa 0,53, alegria 0,17 | perde metade da força em 5 dias |
| Quebra um coco, com muita sede | **alegria 0,75**, alívio 0,39 | em 16 dias, e vira momento marcante |
| Coco na cabeça, tudo em ordem | frustração 0,27, raiva 0,19, até ri um pouco | 8 dias |
| Coco na cabeça, tudo ruim | **raiva 0,52**, medo 0,46, sem graça nenhuma | **17 dias**, e gosta menos da palmeira |
| Coco passa raspando, de bom humor | **diversão 0,63** | 5 dias, sem rancor |

**O rancor não cresce sem fim.** Depois de 100 cocos na cabeça, no pior estado possível, o gosto para em -0,78, e a raiva de cada pancada cai, porque ele já espera.

**Para os Haiku:** está pronto um script que recebe uma combinação e mostra efeitos, emoções, memória e gosto. Vai junto um guia de notas. Eles julgam **pares** (a mesma situação, mudando só um modificador) e não mexem nos números.

**Decisões para você**

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Estado dele nunca muda a física, só o cansaço, a habilidade e o escuro mudam a chance | Sim |
| 2 | Rir de algo diminui o rancor? | Sim |
| 3 | Fome extrema faz ideias ruins parecerem boas? | Sim, é o que o faz arriscar o cogumelo que já fez mal |
| 4 | Rodar os Haiku antes de programar? | Sim: 6 lotes de uns 60 casos |

## 1. The engine in one page

```text
x = act or occurrence, target traits, tool, world      what is there
m = his state                                          modifiers
K = what he knows                                      memory

0  offer      can(x, body, hands, skills)  and  occurs(looks, K, m)
              -> the existing weighted draw picks one
1  world      facts   = Rules(x, physical part of m, keyed draw)
2  expect     s_i     = |came_i - expected_i(K)| x gain_surprise(m)
3  felt       G, B    = saturate( gain(m) x sum( size_i x relevance_i(m) x (floor_i + (1 - floor_i) x s_i) ) )
4  emotion    e_j     = Table_j(G, B, pain, who did it, loss, goal, m)
5  strength   M       = gain_memory(arousal, m)
6  memory     K'      = K + learn(facts, cues, error, M)
7  liking     L'      = L + rate x M x (V - L),   V = good - bad
```

**The two general forms.** Everything else is a table.

```text
gain_c(m)   = clamp( exp( sum_j A[c][j] x m_j ), 0.5, 2 )
saturate(v) = 1 - exp( -1.5 x v )
```

- **Bounded.** Any mix of modifiers can at most halve or double a channel.
- **Saturating.** Three bad things at once are worse than one, never three times worse.
- **By data.** `A`, sizes, floors, the emotion table and the blame table are JSON. A new modifier is a new column.
- **Deterministic.** Only stages 0, 1 and 6 draw, each with its own key.

## 2. What he can do, and what occurs to him

Three filters, kept apart. The first is truth, the second is appearance, the third is his mind.

| Filter | Asks | Reads | If it fails |
|---|---|---|---|
| **Can** | is it possible for him now? | reach, hands, weight, a hurt leg, exhaustion, known techniques | not offered; the reason is shown in the tool |
| **Looks fit** (0 to 1) | does this thing invite it? | only traits he can perceive: flat invites sitting, round kicking, closed breaking | still possible, but only as a whim |
| **Occurs** (0 to 1) | why would he think of it now? | need, want, memory, curiosity, boredom, habit, taste, fear | possible, but does not cross his mind |

```text
looks'  = looks ^ (1 - 0.5 x distress)               in need, less fitting things look possible
hope    = sum( known result, or a guess x looks' when never tried ) x worth of it now
occurs  = hope + 0.35 x curiosity x looks' + 0.25 x boredom x (1 - looks') + habit + taste
          - 0.8 x expected harm x (1 - 0.6 x distress)
```

- Curiosity and whim fade with distress. Eating and drinking are never whims.
- Acts at 0.05 or more, at most six per thing, go to today's decision. This stage makes candidates; **it does not decide**.
- *What he knows* enters twice: techniques open acts (can), and lessons change hope and fear (occurs). An act with a known result needs no fitting look.
- Failing "can" for lack of a tool is useful: it is what makes him want one (M2).

**Same coconut, four moments** (script)

| Moment | Comes to mind |
|---|---|
| Stone in hand, calm, never tried | strike 0.28, slam 0.26, tap 0.23, kick 0.22, throw 0.20: all curiosity |
| Very thirsty, knows it opens | **strike 0.77**, slam 0.32, tap 0.18 |
| Very thirsty, empty hands | slam 0.32, tap 0.18; strike impossible: nothing in hand |
| Ship bell, bored | throw, balance, kick, shake, sit, all near 0.19: whims |

A red mushroom that made him ill: calm, eating it does not occur to him; starving, it is the first idea (0.31).

## 3. His state: what each modifier may touch

| Modifier | Offer | World chance | Felt | Emotion | Memory strength | Blame |
|---|---|---|---|---|---|---|
| **Needs** | yes | **never** | relevance of what relieves them; `distress` amplifies the bad | anger up, amusement down | up | |
| **Mood** | | **never** | good up, bad down; and the reverse | amusement | | |
| **Expectation** (from memory) | hope, fear | **never** | through surprise | "huh?", wonder | through the error | known cues are drawn more |
| **Goal or want** | yes | **never** | reaching or missing it | joy, frustration | through arousal | |
| **What he finds useful now** | yes | **never** | relevance | | | |
| **Attention** | curiosity | **never** | surprise | | up | |
| **Fatigue** | effort | **lowers success, raises mishaps** | bad up, good down | | down | |
| **Skill** | known techniques | **raises success** | | | | |
| **Darkness** | | **as fatigue** | | | | |
| **Company** | | **never** | good up, bad softer | embarrassment | | |
| **Fear, alert** | | **never** | surprise | fear | | |
| **Boredom** | whims | **never** | | | | |
| **Superstition** (profile) | | **never** | | | | flattens the draw |
| **Familiarity** | | | not a modifier: it is expectation plus firmness | | | |

- `distress = 1 - product(1 - 0.7 x need^1.5)` over hunger, thirst and tiredness. All at 0.2 gives 0.18; all at 0.8 gives 0.88.
- `relevance = 0.25 + 0.75 x worth now`. The body's facts, such as pain, always count in full.
- **One exception,** already in the rules design: a costly rare mishap is blocked in great need. It is a kindness of the rules, not his feelings.
- **World truth stays apart.** Stage 1 never sees mood, needs or memory. Stages 2 to 7 see only what he perceived, and never write to the World.

## 4. Emotion

Each emotion is one base, times a bracket of modifiers, held between 0 and 1.

| Emotion | Base | Raised by | Lowered by |
|---|---|---|---|
| pain, disgust | the body fact | | repetition, down to the floor |
| **anger** | bad | who did it (animal 0.55, thing 0.25, unknown 0.15, weather 0.10, himself 0.05), distress, a blocked goal | |
| **frustration** | bad x 0.5 | blocked goal, loss | distress (it turns into anger), disgust |
| sadness | bad | loss | someone to blame |
| fear | pain or startle x surprise | distress, alert | |
| joy, relief | good | goal reached; distress, for relief | |
| wonder | something new | | bad, distress |
| **amusement** | something odd x surprise | mood | bad, distress |
| embarrassment | a fall | company | pain |
| confusion ("huh?") | expected 0.60 or more, did not come | | bad |

The strongest one sets sound and gesture: under 0.3 only the face, from 0.3 short, from 0.75 long.

## 5. Memory strength, blame and liking

```text
arousal = 1 - (1 - G) x (1 - B) x (1 - 0.4 x surprise)
M       = clamp( exp( 1.5 x (arousal - 0.55) + 0.35 x distress + 0.4 x attention - 0.3 x fatigue ), 0.5, 2 )
weight  : rate = (0.65 - 0.50 x firm) x M, at most 0.9, shared by the cues drawn
firm   += 0.30 x M^1.25 x (1 - firm)
half-life = 2 days x 20^firm
V       = good - bad + 0.5 x amusement      (without the discount for surprise)
```

*Attention here runs from -1 to 1.* With `M = 1` this is exactly the memory document's rule.

- **Blame** is drawn by how well each cue fits the effect. What it fell from counts most. Above 0.8 of arousal only **two** cues are drawn and the strong ones weigh more: a shock is remembered more narrowly, and so is learned harder.
- **What made him laugh is held against nobody.** The grazing coconut ends slightly liked.
- **Liking uses the state of the moment.** Coconut water drunk in great thirst is loved more, for ever a little.

**Why no grudge runs away**

1. Every update moves *towards* a value inside -1 to 1, by a step of at most 0.9. It cannot pass it.
2. The second blow surprises less, so it is felt less and teaches less: "bad" falls from 0.75 to 0.27 in ten blows, anger from 0.52 to 0.18.
3. Mood moves by at most 0.15 per event and returns to rest. It changes the bad by at most 28%, so bad mood does not feed itself.
4. Half-life stops at 40 days. With no new blow, any grudge fades.

After 100 blows in the worst state, liking rests at -0.78. The script also checks 4,000 random combinations, six times each: all stay in bounds, and repeat exactly.

## 6. Worked numbers

From `engine-evaluator/examples.jsonl`. "Good / bad" is stage 3.

| Case | Good / bad | Strongest emotions | Memory (M, half-life) | Liking |
|---|---|---|---|---|
| Opens coconut, calm | 0.25 / 0 | wonder 0.53, joy 0.17 | 1.06, 5 d | +0.09 |
| Opens coconut, **very thirsty** | 0.75 / 0 | joy 0.75, relief 0.39 | 1.97, 16 d | +0.34 |
| Opens another, sure of it | 0.07 / 0 | none | 0.53 | +0.04 |
| Sure it opens, **it bursts** | 0 / 0.88 | frustration 0.79, "huh?" 0.62, sadness 0.42 | 2.00 | -0.40 |
| Coconut on the head, **needs met** | 0 / 0.57 | pain 0.48, frustration 0.27, anger 0.19, amusement 0.19 | 1.42, 8 d | -0.22 |
| Coconut on the head, **needs low** | 0 / 0.75 | anger 0.52, pain 0.48, fear 0.46 | 2.00, 17 d | -0.34 |
| Grazes him, good mood | 0 / 0.22 | amusement 0.63, wonder 0.33 | 1.04, 5 d | +0.03 |
| Grazes him, needs low, bad mood | 0 / 0.40 | fear 0.38, anger 0.27 | 1.55, 10 d | -0.18 |
| Licks rotten, sick | 0 / 0.78 | disgust 1.00 | 1.72, 12 d | -0.35 |
| The same, distracted and tired | 0 / 0.80 | disgust 1.00 | 0.84, 4 d | -0.24 |
| Slaps a glass shard | 0 / 0.42 | pain 0.48, fear 0.27 | 1.24, 7 d | -0.17 |
| Fifth slap on it | 0 / 0.19 | pain 0.19 | 0.64 | -0.29 |
| Sits on a coconut, alone | 0 / 0.39 | amusement 0.37, embarrassment 0.27 | 1.21, 6 d | -0.08 |
| The same, with company, hungry, tired | 0 / 0.48 | embarrassment 0.67, no amusement | 1.17, 6 d | -0.18 |
| Rain, thirsty, had just danced | 0.51 / 0.18 | joy 0.36, relief 0.23; the dance may get credit | 1.66, 11 d | +0.15 |
| Rain on an open work | 0.25 / 0.73 | frustration 0.48, sadness 0.34 | 1.74, 12 d | -0.22 |
| Gull steals food, hungry | 0 / 0.80 | anger 0.66, frustration 0.47 | 1.99, 17 d | -0.36 |
| Spring water, very thirsty | 0.33 / 0 | joy 0.33, relief 0.17 | 0.92 | +0.24 |
| Coconut water, very thirsty | 0.89 / 0 | joy 0.89, relief 0.46 | 2.00, 17 d | +0.40 |
| Taps the ship bell | 0 / 0.32 | amusement 0.44, fear 0.28 | 1.14, 6 d | -0.04 |
| Shakes a trusted palm, nothing falls | 0 / 0.45 | "huh?" 0.70, frustration 0.30 | 1.31 | 0 |

Half-life is left out where he already knew the thing. **The palm itself:** over 500 draws it is blamed in about 80% of the blows either way; its mean weight is 0.25 with needs met and 0.36 with needs low, and the second lasts twice as long.

**Chance, by the physical modifiers only:** opening a coconut is 0.58 by default, 0.97 skilled, 0.25 tired and in the dark. Bursting it is 3%, 1.8% and 6.7%.

## 7. Where it comes from

Read in search results and abstracts, not full papers.

| Finding | Use here |
|---|---|
| Emotion follows how an event is [judged](https://annualreviews.org/doi/abs/10.1146/annurev-psych-122216-011854): relevance to goals, good or bad, control, who caused it, novelty | stages 2 to 4. I did not find support for my exact anger weights; they are design |
| Strong arousal [helps memory settle](https://pmc.ncbi.nlm.nih.gov/articles/PMC33638), up to a point; [too much can hurt it](https://pmc.ncbi.nlm.nih.gov/articles/PMC5438110) | `M`, with a ceiling. The downturn is left out: here extreme moments get narrower, not weaker |
| Starlings prefer the food [they learned when hungrier](https://pmc.ncbi.nlm.nih.gov/articles/PMC2806750), even when no longer hungry | liking uses the state of the moment |
| Arousal favours [what already stands out](https://pmc.ncbi.nlm.nih.gov/articles/PMC3110019); [disputed](https://link.springer.com/content/pdf/10.3758/s13414-019-01756-x.pdf) | two cues instead of three |
| Hunger goes with [more anger and irritation](https://pmc.ncbi.nlm.nih.gov/articles/PMC9258883) in daily life; mixed evidence | distress raises anger |
| Funny is [wrong and harmless together](https://leeds-faculty.colorado.edu/mcgrawp/pdf/mcgraw.warren.2010.pdf) | amusement |

## 8. Testing it with cheap agents

`engine-evaluator/evaluate.py` takes one combination per line and prints offer, chances, effects, emotions, memory with the blamed cues, and liking. `README.md` there has the case format and the rubric.

- **Rubric:** World, Body, Emotion, Modifier, Memory, Offer and Fun, 0 to 2 each, plus flags such as `GRUDGE`, `FLAT` and `NONSENSE`.
- **Pairs, always.** A judge compares two cases that differ in one modifier. "Is 0.52 right?" has no answer; "should he be angrier than there?" does.
- **Judges do not tune.** They report patterns; one person changes the tables and reruns everything.
- **Six batches of about 60**, with ten shared cases to see whether judges agree.
- After the block is built, the game's own tool (rules design, §7) reads the real rules, and this script is deleted.

## 9. Delivery

No new block. The engine is built inside the planned ones.

| Block | Stages |
|---|---|
| Before A2b | Haiku batches; tables corrected once |
| **A2b** | 0 (can, looks fit, whim), 1, and 2 to 4 on today's expectation |
| **M1** | 5, 6, and expectation from the new memory |
| **M2** | 7, and hope along several steps |

- One domain service per stage, reading one table file. The needs, body, memory and project owners keep their own writes, after the commit.
- Nothing new is saved: gains and emotions are derived. Memory lines are already in M1's snapshot.
- Focused tests: the coconut pairs of §6 as **order** (angrier, longer), never as exact numbers; bounds over random states; the World gives the same result for any mood and hunger.

## 10. Risks

- **Many tables, few eyes.** About 90 numbers. The pairs exist so that nobody tunes them one by one.
- **The script judges single moments.** Rhythm, repetition over a day and long chains only show in the game.
- **Its rules are a stand-in**, about 40 of them. A strange World answer may be the stand-in's fault: flag `MISSING_RULE`.
- **Everything memorable.** `M` starts near 1 for a calm lesson. If batches show most above 1.5, lower the arousal term first.
- **Anger at objects may read as cruelty.** Keep it as gesture and words; no act of revenge is added here.
