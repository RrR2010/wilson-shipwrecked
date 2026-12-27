Status: OPEN

# Needs, mood, ambition, works and storage: design

- **Date:** 2026-12-27. **Base:** `f9748df`. **Consumes:** [2026-12-26-long-term-fun-and-content.md](2026-12-26-long-term-fun-and-content.md) ("the report").
- **Nature:** a design to implement. No code exists yet and no canonical file was edited; section 12 lists what must change there. Every number is a starting point.
- **Revised** after an outside review: the changes are in place, and section 14 lists what was taken and what was not.
- **Builds on:** `docs/handoffs/DUET_BOREDOM_AND_COMFORT.md`, in progress. Wave A starts after it merges.

## 0. Para o operador

### Como funciona

Wilson passa a ter quatro camadas de vontade:

1. **Corpo:** fome, sede, descanso.
2. **Segurança e bem-estar:** conforto, estoque, casa, diversão.
3. **Companhia e expressão:** animais, enfeites, estátuas.
4. **Sonhos:** luxo, partir, dominar uma técnica.

Quanto mais uma camada de baixo aperta, menos as de cima pesam, sem nunca sumirem. Para sobrar tempo para sonhar, o corpo precisa pedir menos. **Hoje ele não deixa:** medi seis vidas de 15 minutos. Wilson come, bebe ou descansa 38 vezes em cada uma, e o intervalo típico entre duas dessas coisas é de 10 segundos. As obras ocupam 0,1% do tempo.

O que ele vive deixa marcas. Um momento importante mexe com o humor por um ou dois dias e alimenta um tema, como fartura ou companhia. Quando um tema domina, nasce uma ambição, em geral entre o segundo e o quinto dia. Ela puxa obras, estoques e aprendizados, e termina quando é alcançada.

Ele também **tenta e erra**. Se uma coisa parece servir, ele tenta, com a confiança que tem: senta no coco, certo de que é um banco, e cai. Quanto maior a certeza, maior o susto. Diante de algo que nunca viu, ele para, olha, dá um palpite, testa e reage. É uma regra geral, não uma cena feita para cada objeto.

### Exemplo: alguns dias de Wilson

- **Dia 1.** Chove, ele acha pouca comida e passa muita fome. À noite, dorme mal.
- **Dia 2.** Come até ficar satisfeito e sobra tempo. Desenha cocos na areia: é a pista de que quer "nunca mais passar fome". Leva comida para perto do acampamento e começa um varal.
- **Dia 3.** Termina o varal e junta comida num caixote. Uma gaivota leva parte. Ele viu, então fica bravo; se não visse, ficaria triste e desconfiado.
- **Dia 4.** Ergue uma cerca em volta. A primeira estaca sai torta; a terceira, firme. Um caranguejo que ele alimentou começa a rondar o lugar.
- **Dia 5.** Caixote cheio e varal pronto: ele festeja, e a ambição acaba. O caranguejo já apareceu em vários momentos bons, e o próximo tema pode ser companhia.
- **Dia 6.** Batendo pedra em ferro, sai uma faísca. Ele se assusta, repete e, na quinta tentativa, a palha seca pega. À noite come a primeira raiz assada, meio queimada.
- **Dia 8.** A tempestade derruba a cerca. Como ela era importante para ele, nasce a vontade de reconstruir.

### Decisões (aceitas pelo operador)

| # | Pergunta | Decisão |
|---|---|---|
| 1 | Quanto dura um dia? | 16 minutos, com uma noite de sono de cerca de 3. Uma visita mostra de um a dois dias |
| 2 | Quanto dura uma obra? | Conforme o peso dela na pirâmide: um estoque que acaba com o medo da fome, 1 a 2 dias; a jangada, vários. Nada é cronometrado: depende do que aparece na ilha e de como ele se organiza |
| 3 | E se ele terminar a jangada? | Ele parte, o mar o devolve, e isso vira história. A vida nunca acaba por aí |
| 4 | Criar duas necessidades lentas, companhia e expressão? | Sim |
| 5 | Quanto ele pode perder de um estoque? | Quase sempre pouco, até 10%. Raramente muito, de 40 a 80%, mais ou menos uma vez a cada 6 a 12 dias, se o estoque fica aberto. A causa aparece antes: comida com cheiro, bichos rondando, tempestade chegando. Fechar e cercar quase elimina o risco. Nunca com o jogo fechado |
| 6 | Quando o painel conta a ambição? | Só depois que a primeira pista apareceu na tela |
| 7 | Fogo entra? | Sim, o ciclo básico: faísca, fogueira, tocha e comida assada. O fogo não se espalha |
| 8 | Quais são os 8 temas do pacote? | Costa, Horta, Naufrágio, Ninhal, Caverna, Mata, Acampamento e Brincadeiras |

### O que você acompanha

A segunda onda vem em três entregas, e você assiste ao jogo entre uma e outra: (a) importância, humor, tentar e errar; (b) estoques e ambição; (c) fogo. Depois do primeiro tema de conteúdo há uma etapa só de desempenho, sem limite de coisas ativas na ilha.

## 1. Baseline and what it says

Six headless lives of 900 s on the first island (three profiles, seeds 1 and 2, `measure_behaviour.gd --list=1`, at `f9748df`), classified by the weightiest reason of each activity. Few runs; only large differences count.

| Share of time | Mean |
|---|---|
| No activity (reactions, looking, waiting) | 47% |
| Body | 22% |
| Line of thought | 11% |
| Curiosity | 8% |
| Emotion / leisure | 6% / 5% |
| Works | 0.1% |

- 38 body acts per life (17 eat, 13 drink, 8 rest). Median gap between two of them: 10 s. About one gap of 90 s or more per life.
- **Cause, by arithmetic.** Each body need rises 0.006/s, so an empty bar presses again (0.45) in 75 s, and three bars take turns. Relief worth is zero below 0.45, so he stops eating as soon as hunger stops pressing and is back shortly after.
- Curves and priority weights cannot fix this. The rates and the size of a meal can.

## 2. Needs and time

### 2.1 Bands

`NeedDefinition.level` becomes `band` (1 to 4). A pressure is one of two kinds:

- **Bar:** state in `DriveState`; rises with time, falls through acts.
- **Lack:** derived at each decision from beliefs and memories; nothing is stored. It is zero when he believes he has enough.

| Band | Bars | Lacks |
|---|---|---|
| 1 Body | hunger, thirst, energy | none |
| 2 Safety and well-being | comfort, stimulation (now band 2, was level 4) | stock, home |
| 3 Others and expression | company, expression (new, slow) | none |
| 4 Dreams | none | none: the pull comes only from the ambition |

- `stock` lack = the strongest remembered shortage of a need x (1 - believed store / target). No remembered shortage, no lack.
- `home` lack = share of cover, bed and seat he does not believe he has near his usual sleeping place.
- `company` starts rising only after a first good moment with an animal; `expression` only once stimulation and comfort have both been under 0.55 for 300 s **in total**, not in a row; once started it never resets. Both are capped at 0.8, so they never read as emergencies.
- Luxury is a **quality tier** of comfort works, not another bar.

### 2.2 One priority rule

Every worth reason carries a band. One rule replaces `level_factor`, the focus shrink and the distress case in `DecisionRules.worth`:

```text
weight(band) = 1 - 0.75 x strongest pressure below that band
```

- Company and expression count at half when they press on band 4.
- **Lacks and stimulation press on bands 3 and 4 with at most 0.25**, so those bands keep at least 81% of their weight on their account. A missing home or an empty store may last for days; it must not silence dreams that long. The full lack still strengthens the works and stocks that answer it (4.3). Comfort, being soaked or cold, presses in full.
- Distress (strongest emotion that does not widen reach) counts as a band-2 pressure on bands 3 and 4. It does not mute the emotion term itself.
- Unchanged: the damping of danger (outing 0.9, harm 0.4), the desperation exception for curiosity, the optional cap 0.75, the immediate-threat regime.
- The weight never reaches zero, so a hungry Wilson can still dream, less. One act serving several needs already adds their reasons in `DecisionCore._merge`; this is how he pursues several bands at once.

Reason bands: curiosity, liking, thread, window and suggestion are band 2, so ordinary play is not muted by its own boredom. Work reasons take the band of the work's meaning (section 4).

### 2.3 Day, rates and meals

The World gets a day clock in `EnvironmentState` (`daylight_phase` exists and never changes today).

| Quantity | Now | Start value |
|---|---|---|
| Day | none | 960 s, about 780 awake and 180 asleep |
| Hunger / thirst per second | 0.006 / 0.006 | 0.0020 / 0.0026, half while asleep |
| Energy per second | 0.006 | 0.0009 |
| Stimulation per second | 0.005 | 0.0035 awake, 0 asleep |
| Sleep | `rest` relieves 0.55 in 4.8 s | long interruptible act, 0.0039/s, worth more at dusk; `rest` stays as a short pause of 0.10 |
| A meal | ends below 0.45 | goes on to 0.15 while the source is at hand |

**Meals.** While he continues the same relief, pressure is computed from 0.15 instead of 0.45. This uses the existing `continuation_goal`; its three-in-a-row limit becomes a field of the need.

**When he leaves to eat.** Not at 0.45, where pressure is still zero. The relief must be worth more than the walk plus the idle floor (0.12). For a source 25 m away (effort about 0.14 on the first island) that is hunger near 0.67 and thirst near 0.63; beside the source, about 0.60. One trip then refills about 0.5.

**Expected result, calculated, not simulated:** a day uses 1.74 of hunger and 2.26 of thirst, so 8 to 9 trips. At about 28 s each (25 m at 1.5 m/s, acts, one look) that is about 30% of the waking day; if he left at 0.55 it would be 10 to 11 trips, up to 38%. With a store beside the camp a trip costs about 14 s, or 17%. **Stock buys free time**, and this is what makes band 2 pay for bands 3 and 4.

`weakenings` must be recalibrated with these rates: death from neglect stays possible and rare.

### 2.4 Time budget (acceptance ranges)

Share of the waking day, by the band of the weightiest reason, walking included. Reference island, three profiles, three seeds, two days.

| Measure | Target | Judged from |
|---|---|---|
| Band 1 | 25 to 40%; at most 25% once he has a store | A1; with a store, B5 |
| No activity | at most 25% | A1 |
| Stretches of 90 s or more with no body activity | at least 4 a day | A1 |
| Band 2 | 25 to 35% | A3, again at B5 |
| One family of action in any hour | at most 40% | A3 |
| Band 4 | 8 to 18% while an ambition is open | B6 |
| Bands 3 and 4 while a body need is at 0.8 or more | at most 5% of that time | B6 |
| Band 3 | 8 to 18% | C7 |

Before its block a row is recorded, never failed.

If a target fails, adjust in this order: rates, relief amounts, distances, then the 0.75. Never add a scripted exception.

## 3. Importance, freshness and mood

### 3.1 One measure

```text
importance = size x zest
size = max(relief x pressure before it, harm, value gained or lost, effort invested, what he learned, authored fun)
zest = max(surprise, freshness, effort invested, extreme urgency)
```

All inputs are in 0..1. Relief alone stops at level 3. The seven cases of the report (§4.1) are the reference table.

| Level | From | Consequence |
|---|---|---|
| 1 whisper | 0.10 | face, small balloon |
| 2 reaction | 0.35 | a moment of attention, voice |
| 3 celebration or grief | 0.55 | remembered, feeds a theme, may leave a mood mark |
| 4 milestone | 0.75 | mood mark for days, album entry |

- **Derived, never stored.** `EmotionAppraisalService` computes it once per occurrence.
- **It replaces** the separate stakes there (`FULL_RELIEF`, `FULL_EFFORT_TRIES`, `SURPRISES`), `STRONG_FROM` and the setback-only joy at completion. Appraisals still say *which* emotion; importance says *how much*.
- **Freshness is one function.** `ExperienceLedger.Entry.freshness()` already exists: 1/(1 + repetition), recovering in 900 s. Importance and boredom both read it. If the boredom block lands another repetition memory, Block B4 merges the two and keeps one.
- **Boredom:** relief of `stimulation` = min(0.5, importance). The fixed amounts in `need_reliefs` become `fun`, an input of size. A place, thing or result seen for the first time therefore relieves boredom with no list of acts.
- **The sum.** The bar rises 2.7 a day. An ordinary day should bring about six moments of level 1 (0.2 each), five of level 2 (0.42), one of level 3 (0.5, the ceiling) and one of level 4 every four days: about 3.9 of relief. He is calm on such a day and bored on one with half as much. Measure these counts in B4; they also feed section 6. Until B4 the fixed amounts stay and are only checked against the 2.7.

### 3.2 Mood

Mood is at most **six marks**, held by a new `MoodStore`: `{cause (event, subject or kind), sign, strength, half_life, theme}`.

- Only levels 3 and 4 leave marks. Half-life: 0.5 day at level 3, 1.5 days at level 4. A new mark with the same cause refreshes and never adds up. The weakest goes when there is no room.
- Mood = saturating sum of the marks, in -1..1.
- **Effects:** gait, voice, pace and idle poses; an additive shift of reach of at most 0.10; the pull of `dwell` and `admire`. It does not multiply worth and takes no control.
- The panel shows any mark with its cause: "triste: a cerca caiu".

**Sadness** is a new emotion in content. Loss of something valued raises anger when he perceives a culprit and sadness when he does not. A later suspicion may turn it to anger through the existing `suspected_of_taking`.

### 3.3 Trying, failing and first encounters

One general rule, never a scene per object.

- **Trying is not succeeding.** An act is offered when the thing *looks* fit for it, by what he perceives and believes. The World then decides by its real traits. A round coconut looks like a seat; it rolls.
- **Expectation.** The chance he believed in is kept with the attempt. Surprise = the distance between it and the result, and it enters `zest`. A confident fall is therefore a bigger moment than a doubtful one, and an unexpected success a bigger joy.
- **First encounter:** stop, look, guess, test, react. It uses the existing attention moments, hunches and `look_closer`. Its length follows how unlike known things it is: seconds for a variation, the full sequence for an anchor. Danger or an urgent body need cuts it short.
- A failure teaches through the ordinary ledger; the same mishap soon fades by freshness.
- No act that looks unfit is offered for the sake of a joke.

## 4. Works

### 4.1 One goal record, three kinds

`ProjectInstance` becomes the record of anything he wants to bring about. There is no parallel quest system.

| Kind | Slots are | Done when |
|---|---|---|
| **build** | parts at a site | every essential slot is filled (as today) |
| **stock** | an amount of things that match a condition, in one store | he believes the amount is there |
| **feat** | things to find out or manage | he believes he has done it |

Limits: one active and two shelved **builds or stocks** (as today), plus one feat beside them.

### 4.2 Build: function, meaning, structure

- **Function (required):** what it changes. Closed list; each word is one generic rule that reads the finished site.

| Function | Effect | Rule |
|---|---|---|
| `covers` | keeps rain off | exists |
| `collects` | fills with rain | exists for vessels; extend to sites |
| `rests` | sleep relieves more | new factor on the relief |
| `seats` | comfort and leisure there | `sittable` exists |
| `dries` | dries what hangs; slows decay | new effect parameter |
| `keeps` | holds things (section 5) | new |
| `fences` | actors do not act on what is inside | new check in `ActorActService` |
| `attracts` / `repels` | changes where actors go | new weight in actor choice |
| `grows` | hosts growth | exists for hosts |
| `eases` | work done beside it goes better | new term in odds |
| `marks` | expression relief when made or admired; a landmark | new relief; it relieves stimulation until the expression bar exists (C7) |
| `burns` | holds a fire: room for fuel, warmth, light, cooking (section 5.1) | new |
| `floats` | allows the departure attempt | new act |

- **Meaning (required):** one of six. It replaces `outcome` and sets the band.

| Meaning | Band | Typical functions |
|---|---|---|
| safety | 2 | covers, fences, repels |
| plenty | 2 | keeps, collects, dries, grows |
| company | 3 | attracts, seats |
| beauty | 3 | marks |
| mastery | 4 | eases |
| leaving | 4 | floats, marks (a signal) |

A comfort work serves `safety`; a luxurious one declares `band: 4`. A feat takes the band of the meaning in **its own sheet**: usually company for `know` and mastery for the rest.

- **Structure:** one of six templates: `stake`, `frame`, `heap`, `pit`, `lashing`, `platform`. A template owns sockets, install acts and the default slots. The loader expands template + work sheet into the existing `AssemblyDefinition`, host entity and `SiteProjectDefinition`, so nothing downstream learns a new format.
- **Series:** function x structure x meaning is the space to brainstorm in. A sheet may say `like: <other work>` and list only the differences.

### 4.3 Pull

Today a project is worth at most 0.35 and the walk costs up to 0.25. A new term `WORK` replaces the project part of `LIKING`:

```text
pull = 0.35 x interest + 0.10 x share of the stage standing
     + 0.15 x lack it answers + 0.15 x serves the ambition        (0..0.75)
```

- It is weighted by the band and stays inside the optional cap.
- A far part for a work nobody needs stays below the idle floor (0.35 - 0.25 = 0.10). With a need or an ambition behind it, it rises above. That difference is intended.
- **Effort counts 0.4 when the step serves the current ambition.** Otherwise a new dream work with a body pressure of 0.5 would be worth 0.50 x 0.625 - 0.25 = 0.06, under the floor of 0.12, and would never start.

| Pull test case, farthest part (effort 0.25) | Worth | Result |
|---|---|---|
| Nobody needs it, nothing presses | 0.35 - 0.25 = 0.10 | idle floor wins |
| It answers a full lack, nothing presses | 0.50 - 0.25 = 0.25 | he goes |
| New dream work of the ambition, 0.5 pressing below | 0.31 - 0.10 = 0.21 | he goes |
| Same, 0.8 pressing below | 0.20 - 0.10 = 0.10 | body first |
| Same, no home and an empty store (0.25 at most) | 0.41 - 0.10 = 0.31 | he goes |

- The last-part bonus toward the served need stays.
- `interest` stays as it is. A project of the current ambition does not fade.

### 4.4 Ideas, instances and size

- **An idea expires.** A `HYPOTHESIS` with no try for 600 s goes to a new `SET_ASIDE` status and stops blocking others. Meeting an inspiring thing again may bring it back.
- **Several works of one kind.** Identity becomes definition + ordinal, and lookups go by site. Bounds: three standing works per definition, 32 records in all; the oldest abandoned one with nothing standing leaves first. A second one is offered only when the lack it answers is still there or the ambition asks for it.

**How long a work takes is a result, never a timer.** It follows from its parts, how often they turn up, how far they are, what he must learn, what he loses, and how well he manages (carrying in a basket, promising parts, a good tool, skill). Content sets only the parts; the ranges below are measured, from the first part to the last.

| Scale | Weight on the pyramid | Essential parts | Target median |
|---|---|---|---|
| `minor` | a small comfort or safety: seat, fence, fire | 2 to 4 | up to 1 day |
| `major` | ends a band-2 worry: food store, cistern, shelter | 4 to 6 | 1 to 2 days |
| `expressive` | band 3: statue, perch | 4 to 7 | 2 to 4 days |
| `dream` | band 4: raft, luxury | 10 to 18, two of them scarce, and something to learn | 5 to 10 days |

- **They fit the time budget** at about 45 s a part. Band 2 has 195 to 273 s a day. While an open work answers a lack, up to two thirds may go to it (130 to 182 s), so a `major` of 180 to 270 s takes 1 to 2 days. Filling the finished store comes after and is not counted. A dream needs 450 to 810 s and band 4 gives 62 to 140 s a day.
- A `minor` or `major` work whose meaning is in band 4 lives on that band's time: expect 2 to 4 days.
- **Content pack:** seven sheets are above these counts. `campfire` and `hammock` (5 parts), `garden_bed`, `cistern` and `cliff_ladder` (7), `pantry` and `signal_pyre` (8) turn the excess into `improves` slots when they are loaded.
- **It must vary:** over nine lives, the slowest run of a `major` or `dream` work takes at least twice as long as the fastest. If it does not, resources are too regular.
- Outside a range, change the number of parts, their scarcity or their distance. Never add a wait.
- Each stage must look like something on its own, so that a visit always shows progress. In a `dream` work **every essential part** visibly changes the site from the gameplay camera: band 4 is only one or two minutes a day, and each part must show.

### 4.5 Reserve

A live work may **promise** parts he knows of: at most one per empty slot, eight in all. The list is in the project record.

- Using a promised thing for anything else costs 0.20 x (1 - body pressure). Real hunger spends it; whim does not.
- He may carry promised things to the site and leave them there.
- It is his intent, not a World lock. Gerald, storms and the player ignore it.
- A promised thing spent or lost is noted in the history.

### 4.6 History and life after completion

Bounded history per instance: founded, finished, what inspired it, up to four losses (what, believed cause, when), times repaired, parts spent on a need.

Completion always raises an appraisal, with effort = parts set + setbacks. Afterwards:

- **use**, through its function;
- **maintain**: a worn or missing slot is offered again (exists);
- **improve**: optional slots marked `improves`, once nothing essential is missing;
- **admire**: finished works join the targets of leisure, relieving expression with freshness;
- **extend**: the next in its series becomes easier to think of.

### 4.7 Feats

| Type | Slots |
|---|---|
| `unravel` | acts that occur to him, tried on one kind |
| `know` | what an animal eats, fears, where it goes |
| `master` | one act managed in harder conditions |
| `roam` | places reached |
| `collect` | different specimens held or kept |

Progress is derived from his ledger, beliefs and location memory; the record keeps only the type, subject and slots he counts as done. **The end is a belief and may be wrong.** The interface never shows a percentage. A feat starts from a subject that gave him two moments of level 2 or more.

### 4.8 Skills

- Six families: strike, tie, gather, balance, animals, grow. An action declares one, or none.
- A new `SkillStore` holds two numbers per family: what he can do and what he thinks he can do. Practice teaches more after a failure or something new, and less near the top. No decay.
- **Effects:** first the chance (an optional skill term in `ActionOdds`), then workmanship, a World property of the finished part that sets how fast it wears. Speed comes last, if at all.
- What he *thinks* feeds the believed chance of an option he already has. **No skill creates, unlocks or hides an option.**
- A profession is only a label the panel derives from the highest skill and strongest theme.

## 5. Storage and resources

Storage does not exist yet: `inside` is declared, but no act of the island puts a thing in anything.

| Class | Derived from | Room | Example |
|---|---|---|---|
| Portable | `container`, graspable, not `bulky` | 4 | bag, basket |
| Movable | `container`, `bulky` | 12, moved with both hands | crate, jar |
| Large | a finished work with `keeps` | 30 | pantry, cistern, woodpile |

- The class is **derived**, never authored. Room: size S takes 1, M takes 3, L takes 8. Liquids use the existing `quantity`.
- **New acts:** `put_in` and `take_out`. Room is a World check at commit; a full store is a perceived refusal. Moving a container moves its contents.
- **A store always has a purpose.** Things are only stored for a live `stock` goal, which records why:

| Purpose | Born from | Target |
|---|---|---|
| never go hungry or thirsty again | a remembered level-3 shortage | one day of that need |
| a build | four or more parts missing | its empty slots |
| departure | the `leaving` ambition | food, water and rope in its sheet |
| practising a technique | a `master` feat | the pieces to practise on |
| keeping a fire (arrives with the fire PR) | a finished work with `burns` | one night of fuel, kept dry |

- When the purpose ends, the things stay, free to use. A stock below half its target reopens.
- **Decay** exists; a store changes its speed.
- **Losses** are usually small and rarely serious:

| Loss | Takes | How often |
|---|---|---|
| Ordinary: one theft, a gust | one or two things, at most 10% (always at least one) | at most one per store per 600 s (the existing site wait, extended) |
| Serious: a storm | 40 to 80% | keyed draw per storm: 10% for an open heap, 2% for a closed store |
| Serious: a raid | 40 to 80% | keyed draw per theft, by the situation (below) |

- **A raid has a visible cause.** Chance per theft = 0.02 + 0.04 if the store is open + 0.04 if what it holds smells + 0.03 for each other animal near, up to 0.09. A closed store, or a fence that stops the animals present, makes it zero. Animals drawn by the smell gather **before** they raid, so the player sees it coming; so does Wilson, if he looks. A storm announces itself in the sky.
- At most one serious loss per store in three days. Something always remains.
- **The sum, calculated, not simulated.** One theft per 600 s in a day of 960 s allows 1.6 at most; expect about one. Today's weather gives about 0.85 storms a day.

| Store | Serious losses a day | One every |
|---|---|---|
| Open, clean | 0.085 storm + 0.06 raid | about 10 days |
| Open, smelly, one other animal near | 0.085 + 0.13 | about 8 days |
| Closed | 0.017 + 0 | over 40 days |

  (Three days of wait plus the average time to the next.) Range to measure for open stores: 6 to 12 days.
- A serious loss reaches importance level 3 or 4: grief or anger, and perhaps a repair ambition. Never while the game is closed.
- He knows a store by what he last saw in it. Finding less than he expected feeds the existing suspicion.

### 5.1 Fire, basic cycle

Fire is World state on a thing, built from what composition already has (state axes, stimuli, contact rules). **It never spreads:** a flame passes only through an act of Wilson.

| Piece | Design |
|---|---|
| Material trait | `burns` 0..1 (new): high for wood, leaf, fiber, husk, cloth, paper, wax; zero for stone, metal, shell, glass |
| Derived capabilities | `fuel` (burns, not soaked), `tinder` (fuel, very thin or loose, dry), `spark_source` (flint or iron) |
| State `fire` | out, burning, embers, spent. Burns for a time set by size and `burns`, then becomes ash. Rain puts it out unless covered |
| State `cooking` | raw, cooked, burnt, for food near a flame. Cooked: more satiety, less toxicity, slower decay. Burnt: little satiety and a funny face |
| Gives | warmth (comfort at night, dries things and him), light at night, smoke he can see from afar |

- **Learning.** Striking a `spark_source` on something hard may raise `sparked`; near tinder, it may catch. He learns both through the ordinary ledger and hunches; nothing is granted. Odds are fixed until skills arrive, then use the `strike` family.
- **Acts:** `strike_spark`, `light` (from a flame), `feed_fire`, `cook`. The campfire is a `minor` work: structure `heap`, function `burns`. The torch is an ordinary assembly, fuel on a `structural_member`: portable, short-lived, able to light another fire.
- **Harm:** touching a flame gives a small burn and a lesson, never death. Animals keep away, as with `repels`.
- **Needs:** no new bar. Warmth is comfort (band 2); cooking serves hunger (band 1).

## 6. Ambition

A new `AmbitionStore` (Wilson cognition) holds the six theme weights, at most one open ambition and the last eight closed.

```text
moment of level 2 to 4 -> theme weight -> ambition -> next step -> reached | faded | replaced
                                                                   reached, then lost -> repair
```

- **Theme.** A moment of level 3 or 4 adds 0.4 x importance to its themes, one of level 2 adds 0.1 x importance. Content maps need, appraisal, subject category and work meaning to themes. Weights saturate at 1 and halve every three days.
- **Birth.** A theme at 0.6 or more, ahead of the next by 0.15, no urgent body need, half a day since the last one closed. Among the theme's sheets, a keyed draw (`ambition|<ordinal>|<sheet>`) weighted by fit to what he lived.
- **The sum.** The counts of 3.1 give about 0.56 a day over all themes (5 x 0.045 + 0.26 + 0.08). A theme with half of that reaches 0.6 on day 3; with 35%, on day 5; an even sixth stops near 0.45 and is never born. A hard first day (one moment of level 4 and one of level 3 on the same theme) gives a birth on day 2.
- **Pursuit.** It gives 0.15 of pull to matching works, stocks and feats, and makes ideas for matching works five times likelier. It never grants knowledge and never opens a work by itself.
- **Reached:** all its conditions hold in his beliefs. Level-4 importance, a mood mark, the theme falls to 0.2, and it ends.
- **Faded:** three days without progress; a small sad mark. **Replaced:** another theme leads by 0.3 for half a day.
- **Repair:** when he sees the result of a reached ambition destroyed, and that loss is level 3 or more, a repair ambition about that same instance may open. It skips the wait but not the priority rule.
- **Hints, in order:** the balloon when he picks a step; what he gathers; a drawing in the sand (a leisure act bound to the theme's icon). The panel names it after the first hint was shown.
- **Leaving.** `floats` allows one attempt per raft. The sea returns him and some of the parts. The attempt closes the ambition as reached; it never ends the run.

## 7. Game closed

At load, a named lifecycle step uses real time away, capped at half a day:

- needs move to at most 0.5 and never past where they would be; renewals and drying advance;
- he may set **one** part he had promised, but never the last of a stage or a work;
- no loss, death, theft, new ambition or feat;
- the return shows one or two facts.

It is a pure function of the saved state and the capped time, so the same save and duration give the same result. `PRODUCT.md` lets the player choose to pause instead; that option stays.

## 8. Keep, change, remove

| Keep | Change | Remove |
|---|---|---|
| Decision core: rungs, draw, two questions, merging | `DecisionRules.worth`: bands replace level and focus shrink; `WORK` term | `term_levels` by term; project part of `LIKING` |
| `DriveState`, curves, hysteresis | rates, band, meal floor, two slow bars | `kind: bodily / boredom` as the thing that picks the term |
| Emotions, appraisals, responses | intensity from importance; sadness | separate stake constants; `STRONG_FROM` |
| `ExperienceLedger` and its freshness | read by boredom and importance | fixed `stimulation` amounts as relief |
| Site projects, interest, losses, revival | identity, history, promises, kinds, meaning | `outcome`; one instance per definition |
| Project ideas and wrong guesses | expiry | an open idea blocking all others for life |
| Assemblies, sockets, install acts | generated from templates | hand-written host + assembly + project triplets, as they migrate |
| Episodes, beliefs, suspicion, habits | episodes admit by importance level | nothing |

The frozen path (`DecisionRouter`, old scene, old `ProjectDefinition`) is not touched.

## 9. Authority, determinism, restore

| State | Owner | Written by |
|---|---|---|
| Bars | `DriveState` | progression, grounded consequences |
| Goals, promises, history | `ProjectStore` | project services, after a grounded commit |
| Mood marks | `MoodStore` (new) | appraisal result |
| Themes, ambition | `AmbitionStore` (new) | one ambition service, at most one transition per step |
| Skills | `SkillStore` (new) | experience recorder |
| Day clock | `EnvironmentState` (World) | world advance |
| Contents, room, wear, workmanship, decay, scattering | World | validated commands |
| Importance, freshness, lacks, band weights, hints, profession | derived | nobody |

- The three new owners belong to Wilson Cognition and extend `StateOwner`. They read beliefs, never World truth.
- **Order in a step:** commit, perception, experience, importance and emotions, mood, projects, learning, ambition, drives, decision.
- **Draws are keyed**, never streamed. The ambition ordinal is saved, so extra decisions do not move its draw.
- **Exact restore:** a new section for each new owner, extended `projects`, `drives` and environment sections, and one schema bump per block that adds state. Unsupported older saves are refused, as today. `exact_restore_test` gains the new owners.

## 10. Content sheets

Words used here: a **kit** is one of the eight content themes of the pack; a **meaning** is one of the six in 4.2. Do not mix them.

### 10.1 Object sheet

```json
{
  "id": "clay_jar", "name_pt": "jarro de barro", "kit": "cave", "layer": "role",
  "parts": [{"role": "body", "form": "flask", "material": "ceramic", "size": "M"}],
  "properties": {"colour": "ochre"},
  "adds": [], "removes": [],
  "arrives": [{"how": "placed", "places": ["cave_mouth"], "from_day": 2}],
  "changed_by": ["brittle_shatters"],
  "used_for": ["store", "work:rain_cistern"],
  "wanted_by": [],
  "at_once": 2,
  "situation_pt": "Guarda água por dias e o derruba ao comemorar.",
  "model": {"reuse": "bottle", "surface": "clay"}
}
```

| Field | Rule |
|---|---|
| `id`, `name_pt`, `kit` | `id` is a unique English snake_case name |
| `layer` | `variation` (about 70%), `role` (25%), `anchor` (5%) |
| `parts` | form, material, size S/M/L; also `joined_to`, `within`, `closed`. **Everything physical follows from this** |
| `properties` | only what parts cannot say: colour, sound, texture, satiety, hydration_relief, toxicity, stock |
| `adds`, `removes` | capability exceptions, each with a reason. More than two means the parts are wrong |
| `arrives` | at least one: `placed`, `drift`, `grows_on`, `comes_from` (an act or a break), `made_by` (a work) |
| `changed_by` | at least one rule or act that alters it |
| `used_for` | at least one for a variation, two for role and anchor: `need:`, `act:`, `store`, `tool:`, `work:` |
| `wanted_by` | actors that seek it, or empty |
| `at_once` | where growth and drift of **this type** stop. Not a limit on the island |
| `situation_pt` | one visible, preferably funny, situation in one sentence |
| `model` | `reuse` + surface, or `new` with one line on the silhouette |
| `cooked` | food only, optional: satiety, colour and name when it differs from the general rule |

A **variation** names `like: <object>` and changes only material, size, state or colour. An **anchor** also gives `first_meeting_pt`: what he notices, guesses and tries.

Vocabulary, all in `content/core_composition.json`:

- **Forms:** chunk, block, sphere, plate, shard, spike, log, rod, hook, sheet, cord, net, tuft, heap, bowl, flask, box, sack, tube, trunk, crown.
- **Materials:** wood, leaf, fiber, husk, green_husk, flesh, fungus, meat, cloth, leather, paper, stone, flint, coral, glass, sand, earth, clay, ceramic, ash, salt, shell, bone, feather, iron, brass, rubber, wax.
- **Derived capabilities, not to be written by hand:** graspable, bulky, container, liquid_container, covering, keeps_off, structural_member, binding_component, impact_surface, receives_impact, cutting_edge, piercing_tip, absorbent, edible, sittable, work_surface, stackable, rolls, brittle, floats, wearable, shakeable, kickable. Fire adds fuel, tinder and spark_source.

### 10.2 Work sheet

```json
{
  "id": "food_fence", "name_pt": "cerca da comida", "kit": "garden", "scale": "minor",
  "function": [{"does": "fences", "radius": 3}],
  "meaning": "safety", "answers": "stock",
  "structure": "stake",
  "site": {"near": "store"},
  "slots": [
    {"id": "posts", "role": "support", "count": 3, "needs": {"capability": "structural_member"}},
    {"id": "ties", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}},
    {"id": "charm", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}
  ],
  "stages": [["posts"], ["ties"]],
  "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}],
  "idea_from": ["theft", "structural_member"],
  "undone_by": ["storm", "wear"],
  "next": "walled_garden",
  "situation_pt": "Ele se tranca do lado de dentro.",
  "model": {"template": "stake", "new": []}
}
```

| Field | Rule |
|---|---|
| `scale` | `minor`, `major`, `expressive` or `dream`, with the part counts of 4.4. **Never a duration** |
| `function` | at least one word of 4.2 with its parameters: `keeps` room; `fences`, `attracts`, `repels` radius and whom; `dries`, `rests`, `eases` factor; `burns` room for fuel |
| `meaning` | exactly one; `band` only to raise a comfort work to luxury |
| `answers` | a need or lack, or absent. Without it the work opens only by idea or ambition |
| `structure` | one of the six templates |
| `site.near` | `camp`, `store`, `source`, `shore`, `high`, `animal:<id>` or `any` |
| `slots` | role, count (without `improves`, they add up to the essential parts), one condition by **trait, never by object**; at least three objects must be able to fill each |
| `stages` | every essential slot once; the first stage must stand on its own |
| `knows` | acts he must have learned; each must be learnable on the island |
| `undone_by` | at least one way to lose or wear it |
| `next`, `like` | its place in a series |

### 10.3 Feat and ambition sheets

```json
{"id": "know_crab", "type": "know", "about": {"category": "animal"}, "slots": ["eats", "fears", "goes"], "meaning": "company"}

{"id": "never_hungry", "meaning": "plenty", "name_pt": "nunca mais passar fome",
 "lived": [{"need": "hunger", "level": 3}],
 "reached_when": [{"stock": {"need": "hunger", "days": 1}}, {"work": {"function": ["dries", "grows"], "count": 1}}],
 "hint": {"icon": "coconut", "drawing": "food"}}
```

`reached_when` is a closed list: `stock`, `work` (by function or meaning), `feat` (by type), `attempt`. Two or three conditions; at least one must be a `major` or `dream` work, or two smaller ones.

### 10.4 Validator

`tools/content/check_sheets.gd` loads the sheets with the normal loader, runs `CapabilityInteractionReport`, and compares what a sheet claims with what the parts give. It prints one line per problem and exits non-zero. **One test runs it over all content; a new object never needs a new test.**

| Refuses | |
|---|---|
| Shape | unknown field, word, id or template; repeated id |
| Object | impossible form and material pair; a claimed use its parts do not support; no way to arrive; nothing changes it; nothing uses it |
| Duplicate | same capabilities, states and reactions as another, unless `variation` |
| Work | no function; a slot fewer than three objects fill; a slot naming an object; an essential part that never arrives; `knows` that cannot be learned; wrong part count; an essential part of a `dream` work with no socket of its own; nothing undoes it |
| Ambition | a condition no content can meet; fewer than two paths to it |
| Pack | layer shares off by more than 10 points; a meaning with fewer than three works |

It warns, without refusing, when more than 30% of a kit needs a new model, or when a work's estimate (parts, arrival rates, distances) falls outside the range of its scale. The estimate is a check on content; the game never reads it.

The report measured 216 ms per step with about 390 things, against a budget of 125 ms at 4x. There is **no limit on active things** (operator decision); the performance block of section 11 lowers the cost instead.

### 10.5 What brainstorming agents receive

Sections 4.2, 4.4, 5.1 and 10, the eight kits, and the current catalogue. Fire belongs mainly to Acampamento, but any kit may use it. For each kit ask for about 12 or 13 objects, 3 or 4 works, one problem and one surprise. **They write sheets only**: no new rule, function, form or material. A wish outside the vocabulary goes in a separate list for the architect.

Brainstorming can start now. Loading the sheets needs wave A.

## 11. Delivery

**Three waves, one implementer each. Waves A and C are one PR each, with one commit per block; wave B is three PRs, each from the merged main, and the operator watches between them.** Only the focused tests listed, plus the tests of what changed. The full suite runs on GitHub after each merge.

| Wave / block | Contents | What the operator sees in 15 minutes | Focused tests |
|---|---|---|---|
| **A1. Day and meals** | day clock and light, sleep, rates, meals, bands in the decision | a proper meal, long free stretches, a night of sleep | band table (6 cases); long step equals short steps for the clock |
| **A2. Works that matter** | `WORK` pull, idea expiry, several per kind, joy at finishing, functions `rests` (bed) and `dries` (rack) | he starts and finishes a minor work | pull table (4.3); idea expires; second instance restores |
| **A3. Work sheets** | templates, functions `marks`, `repels`, `fences`, sheets, validator; the six current works migrated; three new ones by data only | three works that did not exist | the validator over all content; one bad sheet per refusal group |
| **B4. Importance and mood** (PR a) | importance, freshness shared with boredom, marks, sadness, history of works | he celebrates little, grieves a loss, and it lasts | the seven cases; six-mark bound; restore |
| **B4b. Trying and first encounters** (PR a) | section 3.3 | three different mishaps, and he studies something new before touching it | an act that looks fit is offered and fails by the World; a confident failure outweighs a doubtful one |
| **B5. Stores and promises** (PR b) | `put_in`, `take_out`, room, `stock` goals, promises, losses | after a hungry spell he fills a crate and something raids it | room refusal; a promise breaks only under urgency; raid chance by situation; three-day wait |
| **B6. Ambition** (PR b) | themes, ambition, hints, repair; all six meanings as data | drawings in the sand, then works that match them | life-cycle table; same seed, same ambition; restore |
| **B-fire** (PR c) | section 5.1 | sparks, a campfire at dusk, something cooked or burnt | wet tinder never catches; fire never passes without an act; burning restores exactly |
| **Performance** (own PR) | after the first kit, before the others: measure the step, then update far things less often, with the same results on restore | the same island, smoother at 4x | a far thing ends in the same state as a near one over the same time |
| **C7. Skills and feats** | six families, chance then workmanship, five feat types, functions `attracts` and `eases`, company and expression bars | the first and tenth try look different; he studies an animal | options are identical with and without skill; feat ends by belief |
| **C8. Coming back** | game closed, album, mood in the panel, function `floats` and the departure attempt | one or two facts on return; a life told in three sentences | no loss or death while closed; same save, same result |

- **Checkpoint after A1.** Everything rests on body time. Measure the A1 rows of 2.4 on that commit; if they fail, fix them before A2.
- **Why three PRs in wave B.** Its systems affect each other; in a single PR nobody could tell which one caused a problem. Works that need `burns` wait for PR c.
- Three 15-minute lives at the end of each block, nine at the end of each wave or wave-B PR.

**What a cheaper subagent may take**, one at a time, with a closed brief naming files and expected output; the implementer reviews the diff:

| Wave | Mechanical part |
|---|---|
| A | migrate the six works to sheets; bad-sheet fixtures; run the lives and summarise |
| B | `burns` value per material and cooked food data; theme map and ambition sheets; mood and store words in Portuguese |
| C | action-to-family tags; feat sheets; album and return phrases |
| All | snapshot fields once the owner is written; catalogue and tunables rows |

Not to delegate: `DecisionRules`, step order, authority, restore semantics, calibration choices.

- **Content lane, in parallel:** brainstorm now, refine against the validator after wave A, then implement kit by kit. Load **one** kit first, watch it, then do the performance block before the other seven. Works that need `keeps` or `burns` wait for wave B; `attracts`, `eases` and `floats` for wave C.
- **Hand tuning** (`content/tunables.json`): at most three per system. Suggested: day length, body rate multiplier, band weight; work pull, idea rate, promise cost; serious-loss odds.

## 12. Conflicts with canonical contracts

To be edited by the block that implements each, once the operator accepts.

| Contract | Says | This design |
|---|---|---|
| `BEHAVIORAL_MODEL.md` §14, §25; `GUARDS` §8 | no global mood | six caused marks, bounded effect (operator decision) |
| `BEHAVIORAL_MODEL.md` §5 | no loneliness, aesthetic or fun bars | `company` and `expression` bars (operator bands, decision 4); fun stays `stimulation`; no safety bar |
| `BEHAVIORAL_MODEL.md` §25 | no self-efficacy | skill as he believes it, per family |
| `BEHAVIORAL_MODEL.md` §13; `GUARDS` §9.4 | do not reserve future materials | soft promises that he alone keeps |
| `GUARDS` §9.1; `DOMAIN_OPERATIONS.md` §14 | one instance per definition, ever | three standing per definition, 32 records |
| `DOMAIN_OPERATIONS.md` §13; `GUARDS` §11.6, §11.10, §11.17 | levels by term, focus shrink, project in liking | bands by reason, `WORK` term |
| `PRODUCT.md`, principles | no escape objective | unchanged for the game; Wilson may dream of it |
| `PRODUCT.md`, projects | early fire 2 to 5 days; complex work 10 to 20 | ranges by scale, 4.4 (decision 2) |
| `BEHAVIORAL_MODEL.md` §5 | fire and cooking come later | the basic cycle comes in wave B (decision 7) |
| `PRODUCT.md`, offline | partial project progress allowed | one part, no losses |
| `STATE_REQUIREMENTS.md`, `MUTATION_AUTHORITY.md` | no such owners | rows for mood, ambition and skill |

Differences from the report: storage is a kind of project, not a separate reserve system; themes reuse the six meanings; stimulation is band 2, not the lowest; the content pack is brainstormed whole, but one kit is still proven first.

## 13. Risks and limits

- The time budget is arithmetic on straight-line distances. Block A1 must measure it before anything is tuned on top.
- 47% of the time has no activity today. The boredom and walking changes will move that number; measure again before wave A.
- Slower needs mean fewer lessons about food per hour. Check that he still learns what is edible in the first day.
- The moments expected per day (3.1) are a guess, and boredom and ambition both rest on them. B4 measures them before B6 is tuned.
- The six measured lives were not watched on screen.

## 14. Outside review: outcome

All 14 points were checked against the numbers here. None was rejected whole; three were taken differently:

- **Meals (3).** The 13 trips assume he leaves at 0.45. He does not, because relief is worth nothing there. The rates stay; the departure point is now written down and the target is wider.
- **Lacks (1).** The ceiling also covers stimulation, which had the same defect.
- **Performance (12).** The block was added without the suggested ceiling on active things: the operator decided against one.
