Status: OPEN

# Interaction rules: what acts, things and the world do to each other

> Advisory design, docs only. Third version: rebuilt on the operator's model (acts x traits, two effects per crossing). It is the World part of the engine in `2026-12-27-interaction-experience-memory-engine-design.md`, and holds the **truth of the World**. What Wilson concludes from it is in `2026-12-27-memory-v2-design.md`. Extends §3.3 of the needs design and takes it out of block B4b. Read from `main` at `6e409a5`. Numbers marked *start* are not simulated in the game.

## 0. Resumo em português

**Esta é a parte do mundo** do motor de interação, experiência e memória. Comece pelo documento do motor.

**Você tem razão sobre a matriz.** Ação x objeto dá cerca de 2.080 células, quase todas inúteis, e cresce a cada objeto novo. Ação x característica cresce só quando surge uma característica nova.

**O que fica do seu modelo**

- Ações em árvore: sentidos, movimentos, postura, voz.
- O outro lado são forma, material, estado e ocorrências do mundo.
- Cada cruzamento tem dois lados: **efeito no Wilson** e **efeito no alvo**.
- O mesmo cruzamento pode dar resultados diferentes, por chance.

**O que eu mudo, e por quê**

| No seu modelo | Proponho | Motivo |
|---|---|---|
| Uma matriz para preencher | Uma **lista de regras**; a matriz vira uma visão gerada | Seriam cerca de 3.500 células, a grande maioria vazia |
| Um cruzamento com uma característica | A regra pode pedir **várias** | "Forma caco" sozinha faria um caco de folha cortar a mão. Precisa ser afiado **e** duro |
| Emoção escrita na célula | A célula diz o que o corpo sente (dor, gosto, enjoo). A **emoção é calculada** | Chuva alegra quem tem sede e irrita quem está construindo. O dado é o mesmo |

**Exemplos**

- **Lamber algo podre:** gosto ruim e chance de enjoo. Nada muda no alvo.
- **Tapa num caco de vidro:** corta e dói; o caco fica sujo de sangue.
- **Bater com pedra no coco:** quebra ou não, por chance.
- **Sentar no coco:** ele rola e Wilson cai.
- **Jogar o coco no chão:** pode abrir sem ferramenta. Ação nova, regra que já existe.

Escrevi 40 cruzamentos e conferi no papel (seção 3). 14 já saem das regras e resultados de hoje, 18 de regras gerais novas, 5 precisam de dado próprio e 3 estão certos em não fazer nada.

**Humor**

- **Tentativa sem sentido:** ele faz por tédio, capricho ou superstição. O pior que acontece é um susto, uma careta ou um "ué".
- **Azar raro:** o coco se despedaça e ele perde tudo. Cerca de 3 em 100 em condição normal, mais com uma pedra pesada demais. Assim o motivo aparece na tela, e ele pode aprender.
- **Raro é engraçado; frequente irrita.** Proponho no máximo um azar que custa algo por dia do jogo, e nunca quando ele está em apuros.

**O "Vendo o que deu"** é a primeira correção deste bloco: hoje o código o coloca depois de toda ação sem emoção forte, sem perguntar se algo foi novo.

**Decisões para você**

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Emoção calculada, e não escrita na regra? | Sim |
| 2 | Ações novas | Cheirar e bater no chão agora, porque dá para aproveitar gestos prontos. Jogar, pisar, escorar, tocar e abraçar depois, com animação |
| 3 | Sangue ou sujeira nas coisas? | Sim, como "sujo", leve e lavável |
| 4 | Coco maduro cai mais fácil que o verde? | Sim, conferindo a fome |
| 5 | No máximo um azar que custa algo por dia? | Sim, e nenhum com fome ou sede forte |
| 6 | Gesto do "ué" | Pedir ao Duet; até lá, balão, som e rosto |

## 1. What exists

The World side of the operator's model is already half built. `core_composition.json` has 28 rules of exactly this kind: a stimulus, a condition on form, material or state, and effects. An act or a natural event sends the stimulus.

| Operator's idea | Today | Missing |
|---|---|---|
| Effect on the target | 28 rules, 21 effects, by trait | few acts send a stimulus |
| Effect on Wilson | `hit_back`, `felt_sick`, `knocked`, need relief | a general column; most acts do nothing to him |
| Tree of acts | flat list of 42 + `sit` | groups with shared behaviour |
| World occurrences | rain, dry air, time, falls | no effect on Wilson beyond exposure and blows |
| Several outcomes by chance | odds in some acts; near-limit draw in the rules | every other act always succeeds |

Counted with a throwaway script over 65 things and 32 acts with a target: only `balance_on_head`, `kick`, `strike` and `shake` answer differently by trait, and 15 acts change nothing.

## 2. The rule

```text
rule = act (or occurrence) + conditions  ->  effects on Wilson, effects on the target, chance
```

```json
{"id": "sharp_things_cut", "stimulus": ["touch", "slap", "load", "step"],
 "receiver": {"derived": {"sharp": {"min": 0.5}}},
 "chance": {"from": "stimulus.strength", "to": "receiver.sharp"},
 "wilson": [{"effect": "hurt", "amount": 0.08}],
 "target": [{"effect": "stain", "amount": 0.3}]}
```

**Acts are a tree.** A leaf inherits from its group and overrides only what differs.

| Group | Leaves | Sends | Strength |
|---|---|---|---|
| **Senses** | look closer, *sniff*, lick, *touch* | `look`, `sniff`, `taste`, `touch` | tiny |
| **Movements: hit** | tap (hand), strike (tool), kick, *slam on the ground*, *throw*, *step on* | `slap`, `impact`, `kicked`, `fall`, `step` | 0.15 hand, 0.2 kick, 0.6 tool, 0.8 slam |
| **Movements: handle** | take, put down, shake, eat, drink | `shaking_out`, `dropped`, `taste` | |
| **Posture** | sit, lie, *lean*, balance, drape, *hug* | `load`, `worn` | body weight |
| **Voice** | talk, shout, dance | `noise` | |
| **Making** | lash, drive in, spread, haft, installs | `impact` for driving | workmanship: B4b |
| **None** | rain, thunder, a fall, an animal, time | as today | |

*Italic = new act.* Hearing and seeing stay passive perception; they are not chosen acts.

**Conditions.** Form, material, state, size and weight of the part that is touched, and of the tool. Any number may be joined.

- What two traits make together gets a name once, as a derived trait: `sharp` = edge or point x hardness, `slippery` = wet x smooth. It keeps rules short, as `rolls` and `brittle` already do.
- **The part touched counts.** Licking a closed coconut licks husk, not pulp.

**Effects on Wilson**, a closed list: `hurt`, `sicken`, `taste` (-1 to 1), `wet`, `throw_down`, `startle`, `soothe`, need changes. They are **facts of the body**. No rule names an emotion.

**Effects on the target:** today's list plus `stain`, `squash` and `ring`.

**When several rules fit**

| Case | Result |
|---|---|
| Same group (cracks or shatters) | the most specific one, as today |
| Different groups | all apply |
| Body effects add up | limited to 0.20 of health per act *start* |
| Chance | one keyed draw per group, at commit |

**Offer is separate** (engine, §2: can, looks fit, occurs). A rule existing does not make the act tempting. He is offered what *looks* fit (perceivable traits), by the act's `looks_fit`; absent, the requirements. That is what stops him from eating stones, and what lets him sit on a coconut.

**World and belief never touch.** Rules are read only by the World, at commit. He learns from what he perceived. The rule table is never read by the decision, the memory or the balloon.

## 3. Forty crossings, checked on paper

Source: **E** = answered by today's rules or outcomes; **G** = a new general rule; **A** = needs its own data. "May wrongly blame" is what the memory could pick up.

| # | Crossing | Wilson | Target | May wrongly blame | |
|---|---|---|---|---|---|
| 1 | lick + rotten | taste -0.8, sick 35% | | metal, colour | G |
| 2 | lick + salty material | taste -0.3, a little thirst | | shape | G |
| 3 | lick + sweet flesh | taste +0.5 | | colour | G |
| 4 | lick + iron, brass | taste -0.2 | | rust colour | G |
| 5 | lick + sharp edge | small cut | stained | glass being clear | G |
| 6 | sniff + rotten | bad smell; learns it is rotten | | | G |
| 7 | sniff + stone | | | | quiet, correct |
| 8 | look into + shine | sees himself | | | E |
| 9 | touch + sharp point | prick | | | G |
| 10 | tap + sharp glass shard | cut, pain | stained | dry, clear, shard | G |
| 11 | tap + stone | pain, small | | grey, round | G |
| 12 | tap + cloth | | | | quiet, correct |
| 13 | strike with stone + coconut | | splits, or not | the stone's shape | E |
| 14 | strike + full bottle | | shatters, spills | green | E |
| 15 | strike + brass bell | startle, small | rings; animals look | shine | G |
| 16 | strike with a glass tool + stone | cut | the **tool** shatters | the stone | G |
| 17 | strike with an edge + young palm | | falls after some blows | | E |
| 18 | kick + leather ball | | flies and rolls | colour | E |
| 19 | kick + big stone | toe hurts | | | E |
| 20 | kick + crab | pinched 30% | runs | red | A |
| 21 | shake + palm with coconuts | blow on the head, sometimes | falls, by ripeness | the weather | E |
| 22 | shake + soaked cloth | a little wet | sheds water | | E, Wilson side G |
| 23 | shake + full closed crate | hears something inside | | | G |
| 24 | slam + coconut | | splits, or not | | E, new act |
| 25 | slam + cloth | | | | quiet, correct |
| 26 | throw stone + gull | | flies off, or a miss | | A |
| 27 | throw coconut + rock | | the coconut takes the blow | | E, new act |
| 28 | step on + sharp shell | cut foot | stained | beach | G |
| 29 | step on + wet and smooth | slips, falls | | the leaf | G |
| 30 | step on + ripe fruit | | squashed | | G |
| 31 | sit + coconut | thrown down | rolls away | green | G |
| 32 | sit + sound crate | rests | | | E |
| 33 | sit + thin or rotten board | thrown down | breaks | its colour | G |
| 34 | balance + wet or full | drops it, maybe on his toe | falls | | E |
| 35 | drape + soaked cloth | wet: soothing in heat, bad in cold | | the cloth's colour | G |
| 36 | talk + buoy | soothes, by attachment | | | A |
| 37 | shout + gull | | flies off | | A |
| 38 | eat + red mushroom | sick, by toxicity | eaten | red (often right!) | E |
| 39 | none + rain starts | wet | wets, fills | **the dance he just did** | E |
| 40 | none + thunder | startle | | the place | A |

Totals: 14 E, 18 G, 5 A (20, 26, 36, 37, 40) and 3 rightly quiet (7, 12, 25), which need only a mark.

**Where the plain model gives nonsense**

| Nonsense | Cause | Guard |
|---|---|---|
| A shard of leaf cuts | one trait decides alone | derived traits; joined conditions |
| Kicking a pebble breaks his toe | no size or weight | weight in the condition (exists) |
| He licks pulp through a closed husk | traits of the whole thing | the part touched |
| Rotten + salty + iron = unbearable lick | effects just add | limit per act |
| Rain always irritates | emotion fixed in the cell | emotion calculated |
| He tries to eat a stone, 1,700 ways to waste a day | every crossing is an offer | `looks_fit` |
| Barefoot or in a boot, the same cut | Wilson's own state ignored | not now; a condition on `wilson` can come later |
| A slap opens a coconut one day | chance with no floor | near-limit draw only, as today |

**Verdict:** the form is sound. Today's rules and new general ones cover 32 of the 40. The 5 with their own data are animals, company and thunder, which are not about matter.

## 4. Emotion comes from body, surprise and situation

| Input | Example |
|---|---|
| What the body felt | pain, bad taste, wet |
| How unexpected it was | the memory's expectation |
| What he wanted | thirst, a work under way |
| Who caused it | an animal, himself, nobody |

Rain + thirst = joy. Rain + open work = frustration. Rain + neither = little. The existing `EmotionAppraisalService` already works this way; it needs body effects as input instead of event names. The equation, with his state as modifier, is in `2026-12-27-interaction-experience-memory-engine-design.md` (§3 and §4).

**Impact drives sound and gesture.** Below 0.3 only the face; from 0.3 a short sound and gesture; from 0.75 the long ones. The sound side already has this split (`weight` in `sound_look.json`).

### 4.1 The "huh?"

When something expected at 0.60 or more does not come. Icon (`doubt.svg`) and sound (`confusion`) exist. The moment, one row for the face and a `shrug` clip do not. Until the clip exists: icon, sound and face over `idle_low`. A stronger emotion replaces it.

## 5. The "how did it end" look

**Cause.** `AttentionService._moments_for` adds a 1.5 s look whenever an act ends with no fresh emotion. It never asks whether anything was new. A2 weakens familiar emotions, so it would now show up more.

| Case | Look |
|---|---|
| First try of this act on this kind | full; half if he already had a good guess |
| A result he never saw from it | full |
| Surprise of 0.5 or more | in proportion |
| Anything else | none: he goes straight on |

Under 0.4 s it is dropped. A "huh?" replaces it. The arrival glance is separate and unchanged.

Coconut: hit and nothing breaks (1st) **looks**; again, no; it breaks, **looks**; breaks again, no. Shaken twice: only the first.

**First encounter.** By the share of a thing's features he has never met (*start*): under 0.3 nothing; up to 0.7 he stops and looks; above, he stops, senses it (look closer, sniff) and tries his best guess. Senses first, because they are cheap and reveal traits such as rotten. Danger or an urgent need cuts it.

## 6. Humour

One theory says people laugh when something is [wrong and harmless at the same time](https://leeds-faculty.colorado.edu/mcgrawp/pdf/mcgraw.warren.2010.pdf). So the loss must be real enough to see and small enough to forgive.

### 6.1 Odd crossings

An act on a thing where no useful answer exists. He gets there for his own reasons: boredom, a whim, or a wrong belief (memory v2). It is never inserted for a joke.

| Case | General rule | Result |
|---|---|---|
| Nothing answers | the act group's one small fallback | a shrug, or nothing when marked quiet |
| It rings, rolls or squashes | the rules of §2 | a fright, then a laugh |
| He expected something | the "huh?" | hands open |
| It touches the body harmlessly | `taste`, `wet`, `throw_down` | a face, embarrassment |

- An odd crossing costs at most 0.02 of health.
- Freshness dulls the act he has just done, so a gag does not repeat. *Start:* at most one odd act in ten.
- Examples: licks the bell; sits on the conch, which honks; talks to the coconut before breaking it; balances the boot; dances for the buoy; looks for the sea inside an empty bottle.

### 6.2 Rare outcomes

An outcome may be marked `rare`. It has a base chance and a **cause that raises it**, read from the situation.

| Act | Rare result | Cause that raises it | Base -> with cause *start* |
|---|---|---|---|
| strike a coconut | bursts, all lost | blow far above what the shell bears | 3% -> 15% |
| strike with a tool | the tool breaks | tool more brittle than the target | 1% -> 10% |
| shake a palm | everything falls at once | many hanging, all ripe | 3% -> 15% |
| kick a ball | comes back in his face | a wall or trunk ahead | 3% -> 20% |
| carry something full | trips and spills | running, tired, dark | 1% -> 6% |
| sit on a crate | the lid gives way | damp or old wood | 2% -> 15% |
| eat fruit | a bad bite | nearly stale | 2% -> 10% |

**How rare is funny.** Chance of seeing it at least once:

| Chance per try | in 6 tries | in 12 tries | in 40 tries |
|---|---|---|---|
| 1% | 6% | 11% | 33% |
| 3% | 17% | 31% | 70% |
| 5% | 26% | 46% | 87% |
| 10% | 47% | 72% | 99% |
| 20% | 74% | 93% | 100% |

If he opens about 6 coconuts a day (a guess), 3% is once in five or six days: a story. At 20% it is nearly every day: a nuisance. So 3% is the base, and higher only when the viewer can see why.

**Limits**

- **One costly rare result a day** (food, drink, a tool or a part lost). Harmless ones are limited only by freshness.
- None that costs while hunger or thirst is above 0.75, nor on the last food or water around. The World rule checks this; the Director may also hold one back, and never causes one.
- The draw is the ordinary keyed draw. The time of the last costly one is saved.
- With no visible cause, a rare result may only be harmless or keep its base chance.
- **It feeds memory.** A coconut lost to a heavy stone may teach "big stones waste it", or wrongly blame the rain. His high expectation makes that loss a strong "huh?".

## 7. The tool

`tools/content/interaction_matrix.gd`, run without a window, writes one HTML page and its JSON from the content, using the real rule code.

- **View 1:** acts (tree) x traits, two effects per cell, empty rows folded. This is the operator's matrix, generated.
- **View 2:** pick a thing: everything it answers, with the rule that did it.
- **View 3**, with memory v2: what a Wilson believes, from a save, beside the truth.
- One domain class builds the data, so the in-game inspector can reuse it. The page is not committed; GitHub builds it on each merge.

**New content by data only:** a thing brings its parts and inherits every rule; a material or form brings its numbers; an act names its group. A new kind of stimulus or effect needs code.

| Flag | Meaning |
|---|---|
| `silent_act` | an act that does nothing to anyone, not marked quiet |
| `flat_act` | same answer for every thing, not marked quiet |
| `poor_thing` | fewer than 3 answers of its own |
| `dead_rule` | no thing in the pack fits it |
| `hidden_cause` | an effect depends on a trait he can never perceive |
| `untouched_trait` | a trait no rule reads |
| `no_words` | effect without text; missing clip or sound is a notice |

The count per flag may only shrink.

## 8. Authority, save, canon

- Effects on Wilson go through the existing body and need owners, after commit. Rules mutate nothing themselves.
- Save: `stained` as one more state, and the time of the last costly rare result; one snapshot version.
- Canon when built: `DOMAIN_OPERATIONS.md` §13 (looks fit, act groups) and §15 (Wilson side, new stimuli), `DOMAIN_PROCEDURAL_COMPOSITION.md` (derived traits), `GUARDS_AND_CALIBRATION.md` §11.19 and §11.20.

## 9. Delivery

**Block A2b, one implementer, one PR.** In this order, so that the end can be cut:

| Commit | Contents | Focused test |
|---|---|---|
| 1 | look rule, on the surprise the ledger already gives; M1 later replaces only the number | the four cases of §5 |
| 2 | act groups, the Wilson side of a rule, limits, emotion by the engine's tables | several rules on one act; one draw per group; limit holds; mood and needs never change the World's result |
| 3 | the G rules of §3 for acts that exist, plus `sniff` and `slam`; the offer: can, looks fit, occurs | crossings 1, 10, 11, 31, 33; a leaf shard does not cut; stones are not offered as food |
| 4 | odd crossings and rare outcomes (§6) | the cause raises the chance; one costly a day; none in need; restore keeps the time |
| 5 | the tool, views 1 and 2, flags | a new thing by data gets its answers; one bad fixture per flag |
| 6 | first encounter | an urgent need cuts it |

- **Then** memory v2 in two PRs, A3, contemplation. The "huh?" comes with the first of them, because it needs a good expectation.
- **B4b keeps** trials (§4.9 of the needs design), workmanship, wear and their signs.
- **Other lanes:** `shrug`, throw, step, lean, touch and hug clips; those acts then enter by data.

## 10. How to measure

| Measure | Today | Target *start* |
|---|---|---|
| Time in "Vendo o que deu" | 7% (operator's 33 min run) | under 2% |
| Looks after a repeat with the expected result | nearly all | 0 |
| Acts with more than one answer by trait | 4 of 32 | 14 or more |
| Different body effects in 15 minutes | not measured | 4 |
| Odd acts, out of all acts | not measured | 3% to 10% |
| Costly rare results per game day | not measured | 0.2 to 1 |
| The same gag twice within 10 minutes | not measured | 0 |
| Health lost to experiments per day | not measured | under 0.15 |
| Average hunger and thirst | baseline of A2 | no worse by more than 0.05 |

## 11. Risks

- **A painful island.** More rules hurt than please. Add taste and soothing in the same PR, and watch health.
- **Too many small reactions.** The impact thresholds of §4 decide what is worth showing.
- **Rules that surprise the author.** That is the point, but each one needs view 2 of the tool to be explained.
- **Humour that wears out.** Few gags seen often are worse than none. Judge by the repeats, not by the count.
- **Empty time.** Removing the look frees 7% of the run. If it turns into idling, do not refill it with looks.

## 12. Acceptance criteria from the second round of judging

Five Haiku judges, 200 cases and 30 sequences. "Seen" comes from the judges or is counted in their 30 runs, on the stand-in chooser. Targets are *start* values, read in the **real game**: statistics panel (key G), 15 minutes or more, three seeds.

### 12.1 Block A2b

| # | Seen | Target or check on screen |
|---|---|---|
| 1 | **Walking** is 50% of the time; above 45% in 20 of 30 runs | 35% of waking time or less |
| 2 | **Long walks for little:** 41 walks of 20 s or more, 39 of them for a weak wish (under 0.30), 22 ending in little or no feeling. Worst: about 30 s for one sip | A walk over 15 s needs a body need of 0.45, a work, a new place or a threat; 9 in 10 comply. At the water he drinks until satisfied |
| 3 | **Holes:** 40 s or more with no reaction in 27 of 30 runs, up to 144 s | At most one per 5 minutes, none over 60 s. A pause with visible thought or gaze is not a hole |
| 4 | **Same act on the same thing in a row:** 55 of 624 acts (sit 17, drink 11, shake 10, dance 6, balance 5) | Eating and drinking to satisfaction are one activity, and so is one long sit. For the rest: 3% or less, and never a third time without a new result |
| 5 | **Only the first emotion shows.** 308 of 505 felt moments had two or more; relief, fear, frustration and disgust stayed hidden behind the first | A second emotion of 0.30 or more follows the first for about 1 s, face and balloon sign. Coconut on the head: pain, **then** fear. Lost work: frustration, **then** sadness |
| 6 | **Modifiers that change nothing visible** | For each of needs, mood, fear, company, darkness and tiredness, one pair of the same act differs in gesture, sign, impact level or duration. Not required: heat on a blow, hurt legs on a theft, and the like |
| 7 | **Flat moments:** wet cloth, dry cover, wet touch, a friend's look, a lick of water when very thirsty | Every effect on Wilson not marked quiet shows at least a face. New flag of the tool: `unfelt_effect`. Drinking with thirst of 0.50 or more always gives a short reaction or longer |
| 8 | **Eating a coconut half confuses him** (9 times): it looks like food and does not feed | The half feeds, by its pulp. Tool check: nothing that looks like food (0.50 or more) lacks both food and a bad effect |
| 9 | **Events with no after-effect:** theft and rain, and he goes on as before | Within 10 s of a theft, a fright or lost work, he does something because of it, such as chase, shout, move away or take cover. 3 in 4 cases |

Rows 1 to 4 belong to commit 3 (the offer), 5 to 7 to commit 2, 8 to commit 3, 9 to commit 2. **If the block must be cut, 2, 4 and 5 stay.**

### 12.2 Later blocks

| Seen | Target or check | Block |
|---|---|---|
| **"Huh?" with no reason** (thrown stone, coconut half) | Only when he had **seen** that result before from this act and kind, never from a guess by its look | M1 |
| **Blame on colour**, tied with better causes | Colour is the strongest cause in 10% of the lessons or less. On a tie the balloon shows, in order: thing, state, material, shape, colour | M1 |
| **A lick remembered for 16 days** | A light act (look, sniff, lick, touch) teaches at normal strength at most, half-life under 9 days | M1 |
| **Sick again from the same mushroom.** The reports say so, but the runs do not: he ate the red one once per run, and later the plain one | Kept as a check: while calm, he does not eat within a day what made him ill. The two mushrooms must be told apart at camera distance | M1; model: art |
| **The grudge does not show** | What he blames appears in the balloon; after a blow he hesitates or looks up before shaking again | M1 |
| **Knowing the way changes little** | Thirsty, and knowing the way to coconut water, he starts the chain in 2 of 3 runs, without a pause over 10 s between steps | M2 |
| **A 30 s pause shows nothing** | The targets of the contemplation design: 80% of long pauses with a thought | Contemplation |

### 12.3 Missing art and sound, in order

For the art lane. Until each exists, the stand-in named in `engine-evaluator/presentation.json` plays, and nothing waits for it.

| Priority | Animation (Wilson, same skeleton, no root motion) | Seconds | Balloon sign |
|---|---|---|---|
| **1** | `laugh`, short and long | 2.0 / 3.5 | laugh |
| **1** | `shrug` ("huh?", open hands), and a confused face | 2.0 | exists |
| **1** | `hit_head`: flinch, hand to the head | 2.0 | exists |
| **2** | `tumble`: falls seated and gets up | 2.0 | embarrassment (today a broken thing) |
| **2** | `throw` | 1.0, release at 0.5 | throw |
| **2** | `embarrassed`: looks around, scratches his neck | 2.0 | as above |
| **2** | `relief`: shoulders drop, breathes out | 2.0 | relief |
| **3** | `sniff`, `touch`, `slam` | 1.5, 1.0, 2.0 | sniff, touch, slam |
| **3** | `dance`, a real one, loops | 2.0 | exists |
| **3** | `disgust` face and sign; blood mark on a cut | | disgust |
| **3** | kick, shake, balance, drape: signs of their own | | four signs |

| Priority | Sound | State |
|---|---|---|
| **1** | laugh voice, short (3 takes) and long (2) | not in the catalogue: new entry |
| **1** | `split_husk`, `hit_flesh` (blow to the head) | in the catalogue, not generated |
| **1** | `voice_disgust_short`, `voice_fear_short`, `voice_sad_short` | in the catalogue, not generated |
| **2** | bell ring (planned as local synthesis), `shatter_glass`, `crack_stone`, `break_wood` | planned, not generated |
| **2** | pain voice, short; relief sigh | new entries |
| **3** | throw whoosh; `voice_sad_aloud`; fear aloud | whoosh and fear aloud are new |

The blame balloon needs no art beyond the trait signs already merged (#258): it is code, in M1. The long voices that exist last 4 to 7 s, and a long reaction 3.5 s: either shorter takes, or the voice runs on over the next act.
