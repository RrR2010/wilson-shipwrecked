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
| Quebra um coco, tranquilo | alegria 0,33, surpresa boa 0,20 | perde metade da força em 6 dias |
| Quebra um coco, com muita sede | **alegria 0,77**, alívio 0,40 | em 15 dias, e vira momento marcante |
| Coco na cabeça, tudo em ordem | frustração 0,27, raiva 0,19 | 8 dias |
| Coco na cabeça, tudo ruim | **raiva 0,52**, medo 0,46 | **17 dias**, e gosta menos da palmeira |
| Coco passa raspando, de bom humor | **diversão 0,60** | 5 dias, sem rancor |

**O rancor não cresce sem fim.** Depois de 100 cocos na cabeça, no pior estado possível, o gosto para em -0,78, e a raiva de cada pancada cai, porque ele já espera.

**Os Haiku julgaram 385 casos e acharam defeitos reais.** O que muda na tela depois da correção:

- Ele culpa "redondo", "afiado" ou "casca", e nunca mais um código interno.
- Comer, beber e abrir coisas dão alegria, e não espanto. Espanto fica para o que é estranho.
- Tentar, com sede, e não conseguir já frustra.
- Mais fome faz sacudir a palmeira **mais**, e uma pancada não o faz desistir da única água.
- Dançar ou chutar bola entediado dá mais alegria. No escuro, o trovão assusta mais.

**Não mexi** no que os juízes pediram só por nota: diversão alta em todo caso, cogumelo menos perigoso, calor mudando a dor de um coco. O detalhe está na seção 8.

**O juiz agora vê o que o jogador vê:** gesto, balão, som, rosto e segundos de cada momento, com o que já existe e o que falta. Alegria, surpresa boa, raiva e frustração estão completas hoje. **Falta riso, "ué", dor na cabeça, tombo e o balão que mostra o que ele culpou**: é justamente a parte engraçada.

**E julga o ritmo.** Exemplo de uma sequência: com muita sede, sacode a palmeira, cai um coco; sacode de novo, nada; bate no chão, nada; busca a pedra, abre e bebe, em 30 segundos. Se já levou um coco na cabeça, quase sempre corre para a nascente.

**Decisões para você**

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Estado dele nunca muda a física, só o cansaço, a habilidade e o escuro mudam a chance | Sim |
| 2 | Rir de algo diminui o rancor? | Sim |
| 3 | Fome extrema faz ideias ruins parecerem boas? | Sim, é o que o faz arriscar o cogumelo que já fez mal |
| 4 | Segunda rodada dos Haiku | **Feita e aceita como critério do A2b.** Mundo, corpo e memória passaram; emoção, modificadores e ritmo não |

**O que a segunda rodada mostrou:** ele anda metade do tempo, às vezes 30 s por um gole; repete sentar e sacudir; e só a primeira emoção aparece, escondendo medo e tristeza. As metas, e a lista de arte e sons que faltam, estão na seção 12 de `2026-12-27-interaction-rules-design.md`.

## 1. The engine in one page

```text
x = act or occurrence, target traits, tool, world      what is there
m = his state                                          modifiers
K = what he knows                                      memory

0  offer      can(x, body, hands, skills)  and  occurs(looks, K, m)
              -> the existing weighted draw picks one
1  world      facts   = Rules(x, physical part of m, keyed draw)
2  expect     s_i     = |came_i - expected_i| x gain_surprise(m)      expected = K, or what its look promises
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
hope    = sum( known result, or a guess x looks' ) x worth of it now
occurs  = hope + 0.35 x curiosity x looks' x (1 - hope) + 0.25 x boredom x (1 - looks') + habit + taste
          - (0.5 x expected pain or 0.8 x expected illness) x (1 - 0.7 x distress)
```

- Need narrows curiosity instead of killing it: what may serve the need keeps it, the rest fades. A better mood raises curiosity and whims, darkness lowers curiosity. Eating and drinking are never whims.
- **A want adds to the need**, `1 - (1 - need) x (1 - 0.8)`, so more hunger always pulls more.
- **Expected harm never rules out relief of a great need** (0.75 or more): such an act stays at 0.10 or more. One blow makes him hesitate, not die of thirst.
- Tiredness puts him off by degrees, never at a hard cut. It also makes sitting attractive.
- Acts at 0.05 or more, at most six per thing, go to today's decision. This stage makes candidates; **it does not decide**.
- *What he knows* enters twice: techniques open acts (can), and lessons change hope and fear (occurs). An act with a known result needs no fitting look.
- Failing "can" for lack of a tool is useful: it is what makes him want one (M2).

**Same coconut, four moments** (script)

| Moment | Comes to mind |
|---|---|
| Stone in hand, calm, never tried | strike 0.27, slam 0.25, tap 0.23, kick 0.22, throw 0.20: all curiosity |
| Very thirsty, knows it opens | **strike 0.89**, slam 0.45, tap 0.33 |
| Very thirsty, empty hands | slam 0.45, tap 0.33; strike impossible: nothing in hand |
| Ship bell, bored | **tap 0.50**, because it looks like it rings; throw, balance and kick near 0.25 |

A red mushroom that made him ill: calm, eating it does not occur to him; starving, it is the first idea (0.35).

**The guess is a lesson too.** What the look promises (this seat rests, this water quenches, this edge cuts) is the first expectation. It is kept as one more cue, "how it looks", so it shares the error and is corrected by experience. Without it, everything done for the first time was a total surprise.

## 3. His state: what each modifier may touch

| Modifier | Offer | World chance | Felt | Emotion | Memory strength | Blame |
|---|---|---|---|---|---|---|
| **Needs** | yes | **never** | relevance of what relieves them; `distress` amplifies the bad | anger up, amusement down | up | |
| **Mood** | curiosity, whims | **never** | good up, bad down; and the reverse | amusement | | |
| **Expectation** (from memory) | hope, fear | **never** | through surprise | "huh?", wonder | through the error | known cues are drawn more |
| **Goal or want** | yes | **never** | reaching or missing it | joy, frustration | through arousal | |
| **What he finds useful now** | yes | **never** | relevance | | | |
| **Attention** | curiosity | **never** | surprise | | up | |
| **Fatigue** | effort | **lowers success, raises mishaps** | bad up, good down | | down | |
| **Skill** | known techniques | **raises success** | | | | |
| **Darkness** | curiosity | **as fatigue** | | fear | | |
| **Company** | | **never** | good up, bad softer | embarrassment up, fear down | | |
| **Fear, alert** | | **never** | surprise | fear | | |
| **Boredom** | whims, fun | **never** | relevance of fun | joy | | |
| **Liking** of the thing | taste | **never** | good up; and the reverse for bad | | | |
| **Superstition** (profile) | | **never** | | | | flattens the draw |
| **Familiarity** | | | not a modifier: it is expectation plus firmness | | | |

- `distress = 1 - product(1 - 0.7 x need^1.5)` over hunger, thirst and tiredness. All at 0.2 gives 0.18; all at 0.8 gives 0.88.
- `relevance = 0.25 + 0.75 x worth now`. The body's facts, such as pain, always count in full.
- **One exception,** already in the rules design: a costly rare mishap is blocked in great need. The blow then simply does not break it: the other chances stay the same. It is a kindness of the rules, not his feelings.
- **World truth stays apart.** Stage 1 never sees mood, needs or memory. Stages 2 to 7 see only what he perceived, and never write to the World.

## 4. Emotion

Each emotion is one base, times a bracket of modifiers, held between 0 and 1.

| Emotion | Base | Raised by | Lowered by |
|---|---|---|---|
| pain, disgust | the body fact | | repetition, down to the floor |
| **anger** | bad x who did it (animal 0.40, thing 0.25, unknown 0.15, weather or himself 0.10) | distress (up to three times), a blocked goal | |
| **frustration** | bad x 0.5 | blocked goal, loss | distress (it turns into anger), disgust |
| sadness | bad | loss | someone to blame |
| fear | pain or startle x surprise | distress, alert, darkness | company |
| joy | good | goal reached | bad |
| relief | good that eased a need | distress | bad |
| wonder | an unexpected result that is not plain need relief or pain | | good, bad, distress |
| **amusement** | something odd x surprise | mood | bad, distress, a fright |
| embarrassment | a fall | company | pain |
| confusion ("huh?") | expected 0.60 or more, did not come | | bad |

**Success at something uncertain pleases by itself** (0.5 x surprise), and fades once he is sure. **Trying for what he wants and failing** counts as bad even without a firm expectation.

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

- **Blame** is drawn by how well each cue fits the effect. What it fell from counts most, and an event is its own first suspect. Cues are only what can be shown: kind, material, colour, state, tool, place, and shape in five plain words (sharp, round, hollow, flat, thin). Common colours and materials count less than rare ones. Size is never a cue. Above 0.8 of arousal only **two** cues are drawn and the strong ones weigh more: a shock is remembered more narrowly, and so is learned harder.
- **What made him laugh is held against nobody.** The grazing coconut ends slightly liked.
- **Liking uses the state of the moment.** Coconut water drunk in great thirst is loved more, for ever a little.

**Why no grudge runs away**

1. Every update moves *towards* a value inside -1 to 1, by a step of at most 0.9. It cannot pass it.
2. The second blow surprises less, so it is felt less and teaches less: "bad" falls from 0.75 to 0.29 in ten blows, anger from 0.52 to 0.20.
3. Mood moves by at most 0.15 per event, **less the further it already is** (`x (1 - |mood|)` in the same direction), and returns to rest. It counts what he felt, not the bare result, so familiar pleasures stop lifting it. The first version had neither, and the sequences showed it: mood reached its maximum in six ordinary minutes. Now it ends near 0.4.
4. Half-life stops at 40 days. With no new blow, any grudge fades.

After 100 blows in the worst state, liking rests at -0.78. The script also checks 4,000 random combinations, six times each: all stay in bounds, and repeat exactly.

## 6. Worked numbers

From `engine-evaluator/examples.jsonl`. "Good / bad" is stage 3.

| Case | Good / bad | Strongest emotions | Memory (M, half-life) | Liking |
|---|---|---|---|---|
| Opens coconut, calm | 0.47 / 0 | joy 0.33, wonder 0.20 | 1.15, 6 d | +0.24 |
| Opens coconut, **very thirsty** | 0.77 / 0 | joy 0.77, relief 0.40 | 1.89, 15 d | +0.40 |
| Opens another, sure of it | 0.10 / 0 | none | 0.64 | +0.13 |
| Sure it opens, **it bursts** | 0 / 0.89 | frustration 0.81, "huh?" 0.61, sadness 0.42 | 2.00 | -0.40 |
| Coconut on the head, **needs met** | 0 / 0.57 | pain 0.49, fear 0.33, frustration 0.27, anger 0.19 | 1.42, 8 d | -0.26 |
| Coconut on the head, **needs low** | 0 / 0.75 | anger 0.52, pain 0.49, fear 0.46 | 2.00, 17 d | -0.34 |
| Grazes him, good mood | 0 / 0.21 | amusement 0.60, wonder 0.34 | 1.03, 5 d | +0.03 |
| Grazes him, needs low, bad mood | 0 / 0.40 | fear 0.38, anger 0.27 | 1.55, 10 d | -0.18 |
| Licks rotten, sick | 0 / 0.78 | disgust 1.00 | 1.72, 12 d | -0.35 |
| The same, distracted and tired | 0 / 0.80 | disgust 1.00 | 0.84, 4 d | -0.24 |
| Slaps a glass shard | 0 / 0.36 | pain 0.39, frustration 0.17 | 1.05, 5 d | -0.14 |
| Fifth slap on it | 0 / 0.20 | pain 0.19 | 0.65 | -0.30 |
| Sits on a coconut, alone | 0 / 0.39 | amusement 0.28, embarrassment 0.27 | 1.21, 6 d | -0.10 |
| The same, with company, hungry, tired | 0 / 0.48 | embarrassment 0.67, no amusement | 1.17, 6 d | -0.18 |
| Rain, thirsty, had just danced | 0.51 / 0.18 | joy 0.32, relief 0.19; the dance may get credit | 1.66, 11 d | +0.15 |
| Rain on an open work | 0.25 / 0.73 | frustration 0.48, sadness 0.34 | 1.74, 12 d | -0.22 |
| Gull steals food, hungry | 0 / 0.80 | anger 0.68, frustration 0.47 | 1.99, 17 d | -0.36 |
| Spring water, very thirsty, sure of it | 0.52 / 0 | joy 0.52, relief 0.27 | 1.22 | +0.36 |
| Coconut water, very thirsty | 0.76 / 0 | joy 0.76, relief 0.39 | 1.98, 17 d | +0.43 |
| Taps the ship bell | 0.58 / 0.32 | joy 0.33, amusement 0.29, fear 0.28 | 1.62, 10 d | +0.25 |
| Shakes a trusted palm, nothing falls | 0 / 0.49 | "huh?" 0.68, frustration 0.33 | 1.37 | 0 |

Half-life is left out where he already knew the thing. **The palm itself:** over 500 draws it is blamed in 80% of the blows with needs met and 72% with needs low, where only two cues are drawn; its mean weight is 0.24 against 0.32, and the second lasts twice as long.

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
- Pairs meet the **same luck**: the draw is keyed by the crossing, not by the case.

**First round** (six Haiku judges, 385 cases). "After" is the same files rerun and rescored **by me, the author**: read it as a guide, not as a pass. Cases whose result did not change keep the judge's score.

| Batch | World | Body | Emotion | Modifier | Memory | Fun is 2 |
|---|---|---|---|---|---|---|
| 1 senses | 2.00 -> 2.00 | 1.60 -> 1.82 | 1.24 -> 1.47 | 0.65 -> 0.95 | 0.50 -> 0.90 | 1% -> 1% |
| 2 hitting | 1.94 -> 2.00 | 1.63 -> 1.81 | 1.37 -> 1.71 | 1.50 -> 1.88 | 1.37 -> 1.71 | 6% -> 6% |
| 3 eating, shaking | 1.82 -> 1.97 | 1.67 -> 1.87 | 1.10 -> 1.72 | 1.71 -> 1.80 | 1.50 -> 1.81 | 2% -> 2% |
| 4 posture, voice | 1.89 -> 1.98 | 1.38 -> 1.86 | 0.89 -> 1.53 | 0.71 -> 0.91 | 1.18 -> 1.85 | 11% -> 5% |
| 5 occurrences | 1.95 -> 1.98 | 1.94 -> 2.00 | 1.82 -> 1.92 | 1.11 -> 1.38 | 1.65 -> 1.88 | 6% -> 6% |
| 6 offers | 1.73 -> 1.97 | | | 1.41 -> 1.63 | | 10% -> 7% |

Offer: batch 3 1.25 -> 1.75, batch 4 1.40 -> 2.00, batch 6 1.85 -> 1.98. Counted by script: internal codes among the blamed cues 26% -> 0; wonder in the top two of a first moment 54% -> 33%; impossible offers 66 -> 0. **Fun still fails everywhere, and Modifier fails in batches 1, 4 and 5.**

| Fault of | What was wrong |
|---|---|
| **The equation** | no first guess, so all was surprise; relief depended on surprise; boredom, dark and liking touched too little; anger grew with no one to blame; a want hid the real need; harm could rule out survival; size and form codes as cues |
| **The stand-in rules** | no balance, dry cover, shout, bell as fun, wet touch, sharp graze; every falling thing hurt alike; no check of what an act can be done to |
| **The script** | the act ignored the need for a tool; thirst moved the opening chance from 0.58 to 0.60; the draw depended on the case name; "food" and "hunger eased" counted as two things; rare cues were not favoured |

**Second round, done** (five Haiku judges: batches 1, 4 and 5 again, and 30 sequences). No batch passed. World, Body and Memory did; Emotion, Modifier and rhythm did not.

| Batch | World | Body | Emotion | Modifier | Memory |
|---|---|---|---|---|---|
| 1 senses | 1.93 | 1.76 | **1.41** | **1.19** | 1.72 |
| 4 posture, voice | 1.89 | 1.76 | **0.83** | **0.83** | 1.46 |
| 5 occurrences | 1.92 | 1.70 | **1.00** | **1.44** | 1.82 |

Sequences: pace about 1.1 in the chains and 0.8 in the days, against 1.4 wanted. **My own rescoring above was too kind on Emotion** (1.47, 1.53, 1.92). Part of the gap is the new `viewer` block, which shows only the first emotion. The findings are not tuned here: they are the acceptance criteria of A2b and later blocks, in section 12 of the rules design.

What this round added:

- **What the viewer gets.** Every step prints gesture, balloon, sound, face and seconds, marked `now`, `like X` or `missing`. Complete today, picture and sound: joy, wonder, anger, frustration. With no gesture or voice of their own: amusement, confusion ("huh?"), pain, embarrassment. A laugh is wholly missing.
- **Sequences.** Ten scenes on the real island, 2 to 6 minutes. My first look, 40 seeds a scene, counts only: about 5 to 6 acts a minute; **half of the time walking**; 5 to 13% reacting (the operator's run before A1 had 36%); a longest gap without a strong reaction of about 80 s in the scenes of a day. The judges found it dull.

**Where I disagree with the judges**

- *Every modifier should show in every case.* No. Heat does not change a falling coconut, nor hurt legs a theft. Most remaining `SAME` flags are of this kind.
- *Fun in 10% of any batch.* Drinking and sniffing are the quiet that makes the rest funny. Judge fun on a mixed day of play, not by group of acts.
- *Red mushrooms and rotten meals make him ill too often.* That is their point, and the content sets it (0.8). One lesson is enough to stop him while calm.
- *Eating a rock.* The thing is a rock of mussels, and he eats the mussels. The rock's stone is no longer blamed.
- *No coconut in nine slams at 35%.* Plain bad luck, about 2%. The draw was tested over 27,000 values: 0.358 under 0.35.
- *Rot should change the offer.* He has not smelled it yet.

**Still open:** loneliness is not a need here, so a lonely Wilson is not drawn to Gerald more; talking while sad only cheers him less.

- After the block is built, the game's own tool (rules design, §7) reads the real rules, and this script is deleted.

## 9. Delivery

No new block. The engine is built inside the planned ones.

| Block | Stages |
|---|---|
| Before A2b | Haiku batches: both rounds done |
| **A2b** | 0 (can, looks fit, whim), 1, and 2 to 4 on today's expectation; accepted by section 12.1 of the rules design |
| **M1** | 5, 6, and expectation from the new memory |
| **M2** | 7, and hope along several steps |

- One domain service per stage, reading one table file. The needs, body, memory and project owners keep their own writes, after the commit.
- Nothing new is saved: gains and emotions are derived. Memory lines are already in M1's snapshot.
- Focused tests: the coconut pairs of §6 as **order** (angrier, longer), never as exact numbers; bounds over random states; the World gives the same result for any mood and hunger.

## 10. Risks

- **Many tables, few eyes.** About 120 numbers. The pairs exist so that nobody tunes them one by one.
- **Rhythm is judged on a stand-in.** `sequence.py` chains steps with a clock, but its chooser is not the game's. A whole day only shows in the game.
- **Its rules are a stand-in**, 58 of them. A strange World answer may be the stand-in's fault: flag `MISSING_RULE`.
- **Everything memorable.** `M` starts near 1 for a calm lesson. If batches show most above 1.5, lower the arousal term first.
- **Anger at objects may read as cruelty.** Keep it as gesture and words; no act of revenge is added here.
