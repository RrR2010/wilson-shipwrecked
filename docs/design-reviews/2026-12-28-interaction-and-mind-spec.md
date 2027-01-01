Status: OPEN

# Interaction core and actor mind core: one specification

- **Date:** 2026-12-28, revised 2027-01-01 after the [adversarial review](https://github.com/RrR2010/wilson-shipwrecked/pull/297) (PR 297) and six decisions of the operator. **Base:** `main` at `1bd66a2`; [blueprint](system-model-blueprint/README.md) (PR 273); [gap analysis](2026-12-27-interaction-gap-analysis.md) (PR 274).
- **Nature:** design only. No code, content or canonical file changed, and nothing ran for this revision. Numbers are starting points. "Calculated" means worked out from the formulas of the code; "measured" names who ran what.
- **Precedence:** the format the game already has, extended. The blueprint is direction. Section 8 says where this changes the 2026-12-27 designs.

## 0. Para o operador

**O que é:** o plano único de como o mundo reage e de como o Wilson pensa. Ainda é só documento. Uma revisão independente encontrou problemas sérios. Conferi cada um no código e corrigi o plano.

### O que mudou

| Antes | Agora |
|---|---|
| A jangada passaria na frente da cabana | Fica como sonho. Ele olha o mar e pensa nela, mas só trabalha nela quando a cabana acabar, travar ou for abandonada |
| A obra parada perdia a graça em um dia e meio, sem chamar | Ela chama mais forte por quase dois dias. Depois ele desiste, e dá para ver |
| A jangada podia surgir do nada | Nasce de algo que ele viu (destroço, madeira na praia) e se revela numa pausa olhando o mar |
| O plano se desfazia a cada ato | Ele lembra o que estava fazendo e volta depois de comer |
| Insistia até no que já sabia que não funciona | Insiste só no que ainda não sabe. Depois de três falhas, considera travado |
| A lona ficava "presa no poste", sem corda | A corda existe: molha, gasta, arrebenta e pode ser cortada |
| A sujeira ficava no balde | A sujeira fica na água e vai junto com ela |
| Bichos com mente completa | Primeiro reações e lugares lembrados |
| A parte mais arriscada vinha em sexto lugar | Vem primeiro, com a sua cena do coco |

Saíram por ora: raio, vidro acendendo palha, direção do vento (volta com o fogo) e a tabela que aumentava a piada na terceira vez. Cavar e areia também ficam para depois.

### A primeira fatia: a sua cena

Primeiro sem imagem, para medir. Depois você assiste. Usa só coisas que já estão na ilha.

1. Ele constrói a cabana. A fome aperta, **a barriga dá sinal** e ele olha em volta.
2. Escolhe comida. Pode ser o coqueiro.
3. **De vez em quando** o coco cai na cabeça: dor, susto e raiva. Com fome, bater nele com a pedra passa a valer pelas duas coisas, raiva e comida.
4. O coco abre, ele comemora, bebe e come. A raiva passa **porque deu certo**.
5. Satisfeito, para e olha o mar. Se já viu o destroço ou a madeira, a jangada aparece no balão.
6. Volta para a cabana.

Fome, comer e voltar devem acontecer em 9 de cada 10 vezes. A cena inteira, com o coco na cabeça, perto de 1 em cada 12. Para mostrar a alguém, o jogo começa de um ponto preparado, sem roteiro.

**Se não funcionar** depois de mexer em no máximo três números, duas vezes, paramos e repensamos. Nada mais terá sido construído em cima.

### O que é bom saber

- **Hoje ele quase nunca começa a cabana sozinho:** nenhuma vez nas seis vidas medidas. Por isso a primeira fatia começa com a cabana já em andamento. Fazer ele chegar lá sozinho é trabalho seguinte.
- **As 160 situações:** eu tinha dito que 132 cabiam. Foi otimista. Com o plano corrigido, calculo perto de **110** (entre 86 e 122), depois de tudo construído. Hoje acontecem 12.
- **Desempenho:** melhorou (de 216 para cerca de 55 milésimos de segundo por passo na ilha atual), mas com cinco vezes mais coisas volta ao limite. Há uma etapa só para isso antes dos bichos.

### O que ainda falta você decidir

Nenhuma trava o começo. Sem resposta, sigo a recomendação.

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Depois de desistir da cabana, ele pode retomar um dia? | Sim, se voltar ao lugar e vir uma peça que serve |
| 2 | Com raiva, ele pode bater com pedra em bicho? | Não. Só em coisas. Com bicho ele grita ou corre atrás |

## 1. The whole in one page

```text
INTERACTION CORE (World)                          MIND CORE (one per being that has one)

acts ─┐                                           senses ─> evidence ─> memory, beliefs, places
occurrences ─┤─> stimulus ─> rules ─> effects        │                        │
states ──────┘      ^                   │         body, needs, emotion, goals, attention
                    └── bands, emits ───┘                                 │ motives (derived)
                                        │                                 v
                             events ────┴─> perception        planner (backwards from a condition)
                                                                          │ candidates with reasons
                                             act <── decision (today's two questions) + pursuit
```

1. **Anything that acts sends a stimulus.** A hand, a claw, a falling coconut and the tide speak one language.
2. **Anything that can be acted on is made of parts and materials,** beings included.
3. **Anything that wants something names a condition and how hard it presses.** One planner works backwards from it. State stays with separate owners.

| Piece | On `main` | Added here |
|---|---|---|
| Rule | stimulus + one receiver, chance, rare; 57 rules | up to two more participants |
| Stimulus queue | first in, first out, 32 a step, saved | origin, due time |
| Ties | `attached_to` in works only | a rope that is itself the tie |
| Liquid | a number on the holder | a stock with kind and states |
| Animals | four, timed acts, flee | reactions, remembered places |
| Motives | sources and three consequence helpers | one motive shape, one planner |
| Continuity | suspended intention, agenda wants, line of thought | one pursuit |
| Goals | six building projects, interest that only fades | one interest curve, waiting dreams, blocked requirements |

## 2. Interaction core

### 2.1 Participants and relations

| Participant | What it is | Receives |
|---|---|---|
| Thing | entity with parts | yes |
| Being | entity with a body; Wilson | yes |
| Occurrence | gust, high water: lives for one stimulus or a few seconds | no. It may declare a **visible sign**: a placed sight that perception reads (a boat, a rainbow), pointed at but never acted on |

The ground receives nothing (operator decision 6). When digging matters, a diggable spot will be an ordinary entity, not a new kind of participant.

**A tie is a rope.** The cord is the subject and has one relation per end:

```json
{"relation_type": "tied_to", "subject": "rope_1", "object": "sail_1"}
{"relation_type": "tied_to", "subject": "rope_1", "object": "post_2"}
```

So the rope can wear, get wet, be cut or come back to his hands, and the tie goes with it. Rules never ask for `tied_to`. They ask the derived query **`secured`**: does a sound cord join this to something anchored, or is it a part of a standing work? A work's binding part (`attached_to`) answers through the same query. A being that is `secured` or closed in cannot walk or fly.

Owner: `WorldRelationStore`. Save: relations already persist. Code: `core_relations.json`, a `SecuredQuery` beside `default_world_query.gd`.

### 2.2 Rules

Every new key is optional, so the 57 rules stay valid.

| Key | Meaning |
|---|---|
| `with` | up to two other participants, each named by `as` |
| `effects[].on` | any bound name; default the receiver |
| `body` | `[{on, effect, amount}]` on any being; `wilson` stays as short for the doer |

| Clause | Binds |
|---|---|
| `{"as": "source", "is": {...}}` | what sent the stimulus |
| `{"as": "doer", "is": {...}}` | who acted |
| `{"as": "x", "related": "on_top_of", "end": "above"\|"below", "is": {...}, "each": true}` | what rests on the receiver (`above`) or what it rests on (`below`); with `each`, all of them, at most 8 |
| `{"none": "secured"}` | nothing: the receiver is not held |

Without `each`, the first match in stable key order. A clause that finds nothing means the rule does not fit.

```json
{"id": "gust_takes_loose_cloth", "stimulus": "gust",
 "receiver": {"form": {"axis": "flat"}, "derived": {"bend": {"min": 0.35}}},
 "with": [{"none": "secured"}], "effects": [{"effect": "blow_away"}]}

{"id": "stack_comes_down", "stimulus": "taken_from_under", "receiver": {"size": {"max": "M"}},
 "with": [{"as": "load", "related": "on_top_of", "end": "above", "each": true}],
 "effects": [{"effect": "drop", "on": "load"}]}

{"id": "claw_cuts_cord", "stimulus": "pinch", "receiver": {"form": {"id": "cord"}},
 "effects": [{"effect": "fray", "amount": 0.35}]}
```

Order among rules, chance and rare results stay as today; each clause counts as one check of specificity. Cost: one indexed lookup per clause. Code: `interaction_rule_definition.gd`, `interaction_reactor.gd`, `composition_content_rules.gd`, `interaction_matrix.gd`.

### 2.3 Effects

| Operation | Change |
|---|---|
| `relate`, `create` | declared today, now carried out |
| `unrelate` | any relation, not only `parts` |
| `transfer` | also moves a stock with its states (2.5) |
| `move` | also sends `impact` to what it runs into |
| `change_body` | replaced by `body` entries |

`create` takes only a catalogue object, only from a receiver that gives something up, up to the object's `at_once` on the island.

### 2.4 Queue, chains and delay

A stimulus gains `origin` (the first cause) and `due`. Depth is logged, not limited.

- **Order:** by `due`, then **arrival**. With no delay this is exactly today's order, so draws do not move.
- **Cycles:** the same rule on the same target fires once per origin, for stimuli of unit `once` only. What lasts (`per_second`: heat, smoke, rain) accumulates by time as today and has no such limit, so a fire goes on heating. The fired set is kept only while that origin has something waiting.
- **Bounds:** 32 a step (today), 128 waiting; past that the newest is refused and logged.
- **Later:** seconds use `after` on `emits`. Hours and days are a state axis that reaches a band, as rot does.
- **Counting** is a state: three blows are `strain += 0.34`.

Owner: `StimulusStore`. Save: `origin`, `due` and the fired set.

### 2.5 States that reach others, and water

A band's `gives_off` gains `to`: `area` (today), `touching`, or `holder`.

**Water has an identity.** What a vessel holds is a **stock**, owned by the World on its holder:

```json
{"holder": "bucket_1", "stock": {"kind": "water", "amount": 3.0, "states": {"taint": 0.2}}}
```

- Pouring carries the states, mixed by amount: 2 clean + 1 at 0.6 gives 3 at 0.2. An emptied vessel keeps nothing of them.
- "Drinkable" comes from the stock, not from the vessel. Straining and boiling lower `taint`; a rotten fruit inside (`to: holder`) raises it.
- It replaces `EntityInstance.quantity` where that means liquid. One kind and one state to start. Coconut water, today a property of the half, moves to a stock in the same step.

**Fire does not spread** (operator decision). One rule on `heat` could allow it later.

### 2.6 Bodies

- An animal's body axes live in `EntityInstance`, like the states of any thing. `ActorRuntimeState` gains nothing physical.
- Wilson is not an entity, so the reactor cannot reach him. `WilsonBodyState` gains the same small read and change interface.
- Instant facts (hurt, startle, taste) are felt and not stored. Lasting ones (`wound`, `chill`, `moisture`, `sick`) are axes.
- **One cause for cold and wet:** the body state is the cause and `comfort` reads it. The rain exposure that raises `comfort` directly goes away in that step.

Only the existing lifecycle decides death.

### 2.7 Occurrences

```json
{"id": "gust", "sends": "gust", "strength": [0.3, 0.9], "per_day": {"clear": 0.3, "rain": 1.0, "storm": 6.0},
 "warning": {"seconds": 8, "sign": "leaves_rustle"}, "reaches": "exposed", "picks": 3}
{"id": "high_water", "sends": "sea", "at_day_fraction": [0.15, 0.65], "height": {"clear": 0.3, "storm": 0.8},
 "warning": {"seconds": 20, "sign": "water_line"}, "reaches": "below_height"}
```

- Draws are keyed by run seed, day, occurrence and ordinal.
- Night cold and sunshine are **not** occurrences. They use today's per-second exposures, spread over ten groups.
- Two high waters a day, raised by weather (standing decision). The mussel renewal reads the same clock.
- **Storm damage has one owner.** Today `storm_tears_cover` wears covers at 0.001 a second until a part gives way. The gust replaces that rate; slow rain wear stays.

| Guard for what he built (all causes together) | Value |
|---|---|
| Parts one occurrence may take | 1 |
| Costly losses a game day | 1 (`costly_at`, today) |
| Warning first, visible and audible | as in the data |
| Which part | only one that is loose, worn or exposed |
| Game closed | nothing is lost |

Owner: new `OccurrenceStore`; save: next due time and the one under way.

### 2.8 Events

An event keeps `origin` for diagnostics and presentation; a mind never reads it. Perception marks `cause_seen` when the same observer also perceived the source within 2 s. Blame and staging use that mark.

## 3. Mind core

### 3.1 Animals: reactions and places first

Operator decision 5: no full minds yet. An animal has a body, senses, **a reaction list, a hunger timer and up to three remembered places** (good or bad).

```json
{"id": "gull_thief", "senses": {"sight": 14, "smell": 6}, "places": 3, "hungry_every": 240,
 "react": [{"to": "shout", "act": "fly_off", "marks_place": "bad"}, {"to": "thrown_down", "act": "stare"}],
 "acts": [{"id": "gull_takes_food", "on": "hungry", "wants": ["edible", "graspable"], "may_take": ["loose", "hanging", "held"]}]}
```

- No motives, planner, emotion store or memory lines for animals. Small lines remain the approved later step, if places prove too little.
- `ActorRelationshipStore` stays the only record of what an animal is to Wilson.
- Every being draws from its own keyed stream, as animal acts already do. Nothing but Wilson advances `decision_number`.

### 3.2 Needs and emotion

Shapes stay. Additions, all general:

| Rule | Owner |
|---|---|
| **A need shows before it acts.** Entering the pressing band (0.55) or the urgent one (0.80) opens a 2 s sign and a 2 s look around, at the end of the act under way. It arms again once the need falls below 0.45. Data: `"sign": "belly"` on the need | `AttentionStore` |
| **An emotion ends for a reason.** Today one act vents anger for good, even a blow that misses, while the feeling goes on fading over 90 s. Now a confronting act vents it only if the thing gave way (opened, broke, was sent off), or after three tries. Venting halves what is left. A relief of 0.25 or more halves anger and frustration | `EmotionStore` |
| **Winning after trying is sweeter:** joy x (1 + 0.15 x vain tries just ended, at most 3) | appraisal |
| **Care:** a being in distress raises a motive to free it, `0.35 x expressiveness x (0.5 + 0.5 x relationship)` | derived |

### 3.3 Memory

Memory v2 as designed, later (slice 5). Until then the planner reads today's ledger, which already holds `gives:`, `feels:` and `brings_down` lines, through one interface.

| Blueprint family | Owner |
|---|---|
| Working | `AttentionStore` |
| Episodic | `EpisodeStore` |
| Facts and places | `BeliefStore`, location memory |
| Causal | `ExperienceLedger` and `HunchTable`, later memory v2 lines |
| Liking | lines for kinds; `AssociationStore` for one individual |
| Habits | `HabitStore`, only for a time or a place |

A line says what a result goes with. What an act **requires** is its authored requirement. The planner needs both and never takes one for the other. Starting knowledge belongs to memory v2's first part, not to this document.

### 3.4 Motives

A **motive** is what anything that wants something hands to the planner. It is derived at each decision and stored by nobody. The name `want` stays with `AgendaWant`.

```json
{"condition": "relieved:hunger", "pressure": 0.14, "band": 1, "insistence": 0.0, "source": "need"}
{"condition": "filled:rain_shelter~1/roof", "pressure": 0.41, "band": 2, "insistence": 0.5, "source": "goal"}
{"condition": "confronted:coconut_2", "pressure": 0.39, "band": 2, "insistence": 0.0, "source": "emotion"}
```

It says what and how hard, never what an act would give. Chance, share of the deficit and how unknown something is belong to the act.

| Source | State owner | Condition | Pressure | In slice 1 |
|---|---|---|---|---|
| Need | `DriveState` | `relieved:<need>` | today's curve | hunger, thirst |
| Emotion | `EmotionStore` | `confronted`, `away_from`, `freed` | 0.75 x intensity | confronted |
| Goal | `ProjectStore` | its open requirements | 3.7 | the hut |
| Curiosity, boredom, liking, habit, suggestion | as today | as today | as today | stay in today's source |
| Expected loss | beliefs, lines | `safe:<thing>` | value of the thing x believed chance | no: with the tide |

**At most 12 motives are planned for, by quota:** needs 4, goals 4, curiosity 2, emotion and suggestion 2. Unused places pass on in that order. One list by size would leave curiosity out.

### 3.5 The planner

It works over conditions, not once per motive. A condition is an OR (acts that give it). An act is an AND (its own requirements).

```text
Q(condition) = 1                                             if he believes it holds
             = max over acts a of  p(a) x 1.0 x product of Q(r) over its unmet requirements r
value of a plan = pressure x share x Q                       (the step factor is 1.0 since part 4; it was 0.9)
p(a) = p + insistence x (1 - firm) x (1 - p)                 p, firm: what he expects and how sure he is
```

- **A plan of one act gives exactly today's `need_relief`:** pressure x share x chance.
- **A met requirement costs nothing.** A missing one is priced by its best way. Each missing part offers its first act, and the nearest or easiest wins by effort.
- **Where things are** counts: the believed location's firmness multiplies, as today.
- **One doubt counts once.** Steps that rest on the same leading cue take the lower chance, not the product.
- **Insistence** is 0.5 for an adopted goal and 0 elsewhere (standing decision). It is hope about what he does not know, so it fades as he learns, and a sure zero stays zero.
- **Blocked:** after three informative failures in a row with no other way, a requirement is `blocked`. A new line about it or a new kind of thing clears it. Stored on the goal.
- **No way known:** investigate what looks fit, worth `pressure x looks fit x 0.6 x (1 - firmness of that line)`. The second vine tempts less than the first.
- **Output:** the first act, with its fetches, as today's `WorthCandidate`. It keeps **its own rung**: a goal does not make a strange act familiar.

| Bound | Value |
|---|---|
| Acts in a chain | 4, for every source. The owner's scene already needs three (shake, strike, eat) |
| Conditions opened per decision | 48; the rest are dropped and counted |
| Fetches inside one act | 3 (today) |

What insistence does, for a raft whose pressure is 0.55 (calculated):

| First act | Chain of chances | Without | With 0.5, all unknown | With 0.5, half sure | Sure |
|---|---|---|---|---|---|
| push a log | 1.0 | 0.55 | 0.55 | 0.55 | 0.55 |
| chop a young palm | 0.6, 1.0 | 0.33 | 0.44 | 0.39 | 0.33 |
| haft a hatchet | 0.8, 0.6, 1.0 | 0.26 | 0.40 | 0.33 | 0.26 |
| knap a stone | 0.5, 0.8, 0.6, 1.0 | 0.13 | 0.30 | 0.20 | 0.13 |

**One act for two motives.** `WorthReason` gains a `condition`. The same condition counts once across terms (the strongest), different conditions add up. By default it is the term plus today's key, so today's results do not move. Striking a coconut that hurt him while he is hungry adds `confronted` and `relieved:hunger` with no special case.

The merge does **not** join "eat this" and "store this": those are different acts, and one coconut cannot do both. When two plans begin with the same fetch and there is enough for both, the fetch alone becomes the candidate, with both reasons. That comes with storage (slice 5).

**What is kept between decisions:** only the shape (which acts lead to which condition), until a line or a known kind changes. Values are worked out each time.

Code: new `motive.gd`, `motive_projection.gd`, `backward_planner.gd` in `domain/cognition`. It replaces the bodily reasons of `ExperienceCandidateSource` and `OneStepConsequence` (`motives`, `tool_motives`, `bringing_down_motives`), then the requirement derivation of `SiteProjectCandidateSource`. Explore, cover and leisure stay as sources. `DriveCandidateSource` and `BelievedOpportunityCandidateSource` serve only the frozen old scene and its tests, and go with it.

### 3.6 Holding a plan together

Only the first act is chosen, so four steps in a row at 60% each would happen 13% of the time. One small record prevents it:

```json
{"pursuit": {"condition": "relieved:hunger", "source": "need", "since": 2031.0, "failures": 0,
             "returns_to": {"condition": "filled:rain_shelter~1/roof", "source": "goal", "left": 210}}}
```

- **Owner:** `CurrentIntentionStore`. Saved.
- First acts that serve the same condition gain 0.15 in today's `thread` term. Line of thought uses the same term and the stronger counts, so they never add up.
- It ends when reached, when the need calms, after 300 s, or after two failures. Dropping it shows.
- `returns_to` holds **one** earlier pursuit with its clock stopped. A third replaces it. It is not a stack, and it gives a pull, not an automatic return.

What brings him back is then three things: the suspended slot (threats only), the pursuit and the goal's own record. Agenda wants and line of thought stay in slice 1 and are measured; whichever adds nothing goes.

**Urgent guard.** With a body need at 0.80 or more, goal and curiosity reasons count only on acts that relieve it. Exception: a goal that `answers` that need, when he knows no direct relief and the rest of the plan fits in 120 s.

### 3.7 Goals: one interest curve, and dreams that wait

```text
goal pressure = 0.35 x pull(t) x interest + 0.10 stage + 0.15 lack it answers + 0.15 serves ambition    (at most 0.75)
```

`interest` is stored as today and moves only with progress and setbacks. `pull(t)` is derived from the seconds since the last progress (`idle_seconds`, stored today):

| Since last progress | `pull` | What is seen |
|---|---|---|
| up to 300 s | 1.00 | working, or off for a meal |
| 300 to 960 s (one day) | rises to 1.25 | he glances at it, goes back |
| to 1,600 s | 1.25 | it calls |
| 1,600 to 1,920 s (two days) | falls to 0 | he looks and turns away |
| 1,920 s | given up | he looks at it, a shrug, a balloon with the work crossed out |

There is no impatience state. Today's fade (1,500 s from full interest to abandoned) goes away. Time alone no longer shelves a work: it is shelved when blocked or when another is taken up. A given-up work may be taken up again as today, on seeing a part that serves.

**A requirement is met when he believes it is** (`ProjectInstance.met`, as today). A plank the sea leaves on the site counts when he sees it there.

**Dreams wait.** A goal has the states `waiting`, `active`, `paused` (with its reason), `completed` and `abandoned`. At most one work is active. A goal that appears while another is active is `waiting`: thought about, never offered as work. It may start when no work is active:

- the hut is finished;
- the hut is blocked: every open requirement is `blocked`;
- the hut was given up.

Today's code already founds no second site beside an active one. The rule keeps that and extends it to dreams.

**Where a dream comes from.** Something he saw leaves a **seed** in `ProjectIdeaStore`. A pause at the sea reveals it, and it becomes a `waiting` goal in `ProjectStore`. Without a seed the pause shows only the sea.

```json
{"id": "raft", "meaning": "leaving", "scale": "dream",
 "born_from": [{"sees": {"tag": "wreck"}}, {"sees": {"form": "log", "place": "beach"}}],
 "shown_by": "look_at_sea",
 "requires": [{"id": "logs", "part": {"role": "float", "count": 3, "fits": {"form": "log"}}}]}
```

Themes come later as a second way in: they choose among seeds and make them ripen sooner. A great discovery adds enough to its theme to cross 0.6 at once, so it can still found a dream alone (standing decision) without a second rule.

**The pause after relief.** A meal or drink that removes 0.25 or more, with no need above 0.45 and no threat, opens a pause of 6 to 8 s, at most once in 240 s. It is a moment of attention, not an option competing with the hut. The chain of thoughts of the contemplation design starts from it later. In slice 1 it holds one thought: a seed or a waiting dream, otherwise nothing.

### 3.8 What makes it funny

No joke is inserted. Three things the model already has are made visible.

| Ingredient | Mechanism |
|---|---|
| An error with a visible cause | a wrong belief or a rare result whose source he and the viewer saw (`cause_seen`) |
| The same culprit again | **not** a multiplier on surprise, which falls with repetition. A separate appraisal: the same culprit spoiled the same aim again, so anger or laughter grows by 0.2 each time, up to three. From the fourth he guards against it or gives up. Counted over his last four meetings with it within two days, from episodes |
| Someone watching | an animal's `react`; if he sees the watcher within 2 s, a short exchange of looks |

Guards: one costly mishap a day, the same gag shown big twice in 10 minutes at most, odd acts under 10%, under 0.15 of health a day.

### 3.9 Cost

| Case (existing step cost tool, single runs by the reviewer, seed 1, no drawing, machine in use) | Things | Steps | Mean per step |
|---|---|---|---|
| First island | 73 | 120 | 42 ms |
| First island, longer | 76 | 1,000 | **55 ms** |
| Things x3 | 214 | 120 | 102 ms |
| Things x5 | 354 | 120 | 123 ms |

- The 216 ms quoted before dates from 2026-12-25 and no longer describes the game. The budget is 125 ms a step at 4x **with drawing inside it**, so there is still no room at x3 to x5. Cost also grows with what he knows, and the larger cases ran only 120 steps.
- **The old planner figure was wrong.** About 5,000 look-ups was for one wanted condition. Twelve planned apart would be about 62,000. Planning once over 48 conditions, with 12 things and 12 cues each, is at most about 6,900.
- Nobody has built the planner, so its time is unknown. The slice counts the work and limits it.

## 4. First slice: the owner's scene

**Goal.** Prove that hunger, anger and a goal can share one currency, on things already on the island and on the final formats. What is added is data on existing things, one goal sheet and code that stays. The old reasons are deleted when the new ones pass.

**Prepared state** (through the ordinary scenario bootstrap): he knows `drive_in`, `spread` and `lash`; the hut has two posts and no roof; hunger 0.50, thirst 0.30; a palm with two green coconuts within 15 m; a stone near it; a cloth or frond that serves as roof within reach; he has seen the wreck. Variants change one thing each.

### 4.1 Beat by beat

| # | Beat | What makes it happen | Exists | To build |
|---|---|---|---|---|
| 1 | Builds the hut | goal motive | project, offers, parts | motive from the goal; `pull(t)` |
| 2 | Hunger breaks in | hunger crosses 0.55 between two acts | needs, short acts | nothing |
| 3 | Belly sign, looks around | the need's sign opens two moments | look-around moment, `look_around` pose | `sign` on the need; the moment; arming |
| 4 | Decides in view | balloon: food, then the first thing of the plan | balloon | the plan's end and first step in the intention |
| 5 | Shakes the palm **for food** | hunger ← eat ← open coconut ← coconut down ← shake | belief that shaking brings things down | planner |
| 6 | It hits his head, or not | 30% for each that falls near | all | nothing: luck stays luck |
| 7 | Pain, fright, anger | felt equation; hunger feeds anger (0.25 calm, 0.52 at hunger 0.60) | all | nothing |
| 8 | Hits **that** coconut with the stone | `confronted` and `relieved:hunger` on one act | strike; the draw | `confront` on `strike` and `slam` in data, for things only; venting of 3.2 |
| 9 | It opens | 45% a blow with a stone of hardness 0.7, 83% in three | all | nothing |
| 10 | Celebrates | joy, sweeter after vain tries | `dance_at` | the bonus of 3.2 |
| 11 | Drinks and eats | needs; two halves | all | pursuit keeps the subject |
| 12 | Anger passes | it gave way, and he was relieved | slow fade | halving of 3.2 |
| 13 | Looks at the sea | pause after relief | pose, act | the moment |
| 14 | Thinks of a raft | a seed is revealed | balloon | seeds, raft sheet, `waiting` |
| 15 | Back to the hut | goal pull + `returns_to` | goal pull | pursuit |
| 16 | The raft waits | only one active work | rule for a second site | the same rule for dreams |

**Beat 8, calculated.** At hunger 0.60 the need curve gives a pressure of 0.14 (an earlier version reckoned 0.46). Anger is worth 0.39 before its band weight of 0.89, and the meal behind the blow about 0.08. Strike comes to about 0.34 after fetching the stone and kick to 0.31, so strike takes about 57% between the two. Kick also carries some curiosity and boredom left out here, so the target below is lower. The traces of today that value anger near 0.6 start from thirst 0.7.

### 4.2 What is built, in order

| Part | Contents | Check before going on |
|---|---|---|
| **1a. Planner in shadow** | `Motive`, projection, planner, `condition` on reasons, `confront` data. Runs beside today's source and only logs | 4.3, rows 1 to 5 and 15 |
| **1b. The beats** | sign, pursuit, venting, pause, interest curve, seeds, `waiting`, blocked, raft sheet | rows 6 to 14, headless |
| **1c. Live** | the planner replaces the old bodily and project reasons, which are deleted with the shadow switch; balloon rows | the operator watches (4.5) |

- **Save:** one new snapshot version, in 1b (pursuit, seeds, `waiting`, `blocked`, blows on an emotion, `idle_seconds` past its present cap). Part 1a saves nothing.
- **Content:** no new object or model. Data: `sign` on needs, `confront` on two acts, a `wreck` tag on the hull, the raft sheet with one requirement so that it can be priced. It is written in the goal format of the needs design, which the loader learns to read here; the hut keeps its present sheet until slice 2.
- **Presentation:** existing clips (`hit_head`, `strike`, `cheer`, `frustrated`, `shrug`) and balloons. A hand on the belly has no clip yet: the sign uses the low posture and a hunger balloon until the art lane adds one.
- **Canon when it lands:** `DOMAIN_OPERATIONS.md` §13 and §14, `GUARDS_AND_CALIBRATION.md` §11, `MUTATION_AUTHORITY.md`, `STATE_REQUIREMENTS.md`.

### 4.3 It passes when

Rows 1 to 5 and 7 read exact probabilities over 30 prepared states with the decision map tool, with no sampling. Row 6 repeats the try in 20 seeds. Rows 8 to 12 run the prepared scene 100 times (up to 600 s each): about ±6 points at 90%, ±10 at 50%. Rows 13 and 14 are six seeds of five days, the same seeds on `main` and on the branch.

| # | Check | Threshold |
|---|---|---|
| 1 | Plans of one act give today's worth | equal to 1e-6 |
| 2 | Hungry (0.60 to 0.75), laden palm near, no loose food: the first act is a step to food, a search made first of all for food included | 65% or more (owner; it was 70%) |
| 3 | A palm he knows within 15 m, among other food: shaken for hunger | 25% to 50% |
| 4 | Hurt by a coconut while hungry: a blow that may open it, against the other answers to anger | 60% or more |
| 5 | A goal raises a small act he would otherwise ignore | 3 times its share or more |
| 6 | A requirement that cannot be met stops being tried; a false line is revised | three vain tries at most |
| 7 | Hut active and raft seeded: the raft is never offered as work. **Control:** with the waiting rule off, the raft takes over 20% of work choices | 0%; control holds |
| 8 | **The frame:** hunger → sign → food eaten → next work is the same hut, within 180 s of eating | 90% or more |
| 9 | Hit on the head, given a shake | 25% to 45%, as today |
| 10 | The whole scene with the coconut on the head, per hunger episode | 4% to 15% |
| 11 | Pause after a large relief; with a seed, the raft shown at that pause or the next two | 50%; 80% |
| 12 | Hut left alone in a calm life: its offer grows, then it is given up at two days with its moment | every run |
| 13 | Time on goals, of waking time | 8% to 25% |
| 14 | Time with a need at 0.80 or more, against `main` | at most 0.5 points more |
| 15 | Planner, worst decision, with 76 and 214 things | at most 48 conditions and 6,912 cue look-ups; under 5 ms here |

If the control of row 7 fails, the check proves nothing and the raft's numbers must be looked at first.

**Running time.** At about 50 ms a step of 0.5 s, 100 scenes are near 1.7 h and the long lives near 1 h for each side, on one process. Several processes cut that.

### 4.4 Stop rule

At most three numbers may move: insistence (0.5), discount (settled at 1.0, its limit) and the pursuit bonus (0.15). Two rounds. If rows 2, 4, 8 or 13 still fail, the one currency is wrong as designed. Work stops, the live game stays on today's reasons, and the operator gets the figures. No other slice starts before this one passes.

### 4.5 What the operator watches

Three runs of about four minutes from the prepared state, at normal speed, panel closed:

1. **The frame**, without the accident.
2. **The accident**, with a seed chosen because the coconut does fall on him. That is choosing the run, not scripting it.
3. **Later that day:** the hut goes on; at a pause he thinks of the raft and returns to the hut.

Three questions: Did you know he was hungry before he moved? Did you see why he hit the coconut? When he went back to the hut, did it look like his own idea? A "no" sends the beat back, even when the numbers pass.

## 5. After the first slice

| Slice | Contents | Why here |
|---|---|---|
| **2. Things that hold** | rope ties, `secured`, stock, `with`, `relate`, `create`, queue fields; clothes line **and** gust together; how the hut starts in ordinary play | the loss arrives with its answer |
| **3. Performance** | the step cost at 214 and 354 things | before anything that moves |
| **4. Crab, then gull, then Gerald** | reactions, places, bodies | one species at a time |
| **5. The rest, one at a time** | memory v2 with starting knowledge; tide with expected loss and waiting; stores and shared fetches; themes, mood, contemplation; fire, smoke, wind direction | each needs the ones before |

- Each slice bumps the snapshot version once.
- Existing behaviour is checked with golden events where nothing should change (slice 2) and by distributions where it should.
- **Gate:** the contrarian evaluator looks at each visible step; all three look at each slice. The definition stays in [experience-gate/](experience-gate/README.md).
- **Waiting and looking ahead** come with the tide: the motive *expected loss* ("the sea takes what lies there" x the value of the thing), and one operator *wait*, only with a believed time and a limit.

**Example for slice 2, calculated.** A vine hangs by the camp. Curiosity alone makes tugging it worth 0.115, under the idle floor of 0.12. Once a wet cloth gives him the idea of a clothes line (pressure 0.38), no known way to get a tie exists and the vine looks fit (0.7). Investigating it adds 0.16 and the tug becomes worth 0.21. After two vines that broke, he is surer and the third tempts less.

**Long term against hunger is not proven.** The earlier story rested on one act that both ate and stored a coconut, which cannot happen. The earlier toy model also gave the goal 52% of his time, against a target of 8% to 18% for dreams. Rows 13 and 14 of the first slice are the first real test.

## 6. The 160 situations, recounted

| | Fits | In part | No |
|---|---|---|---|
| First version of this document | 132 | 21 | 7 |
| The review's sample of 40, as I had marked it / as the reviewer did | 29 / 20 | 8 / 17 | 3 / 3 |
| This revision, all rows read again | 116 | 37 | 7 |

- The first count was too generous and applied its own rule unevenly. From the sample, about **91** really fitted that version (95% range 67 to 109).
- Of the nine that fell in the sample, four return with the corrected model (A4, A36, A60, B36). Five of 29 still fall, which gives about **109 (86 to 122)**. Use that, not 116: my own reading was the generous one.
- "Fits" means the finished design can express it with data, after all slices. It does not mean that it happens. Today 12 do.

Every row not listed here fits.

| Missing | In part | No |
|---|---|---|
| Marks that mean something: writing, counting, naming, rites | A5, A20, A40, A54, A72, A76, A78, B6, B56 | A79, A80, B69 |
| Fire spreading (by decision) | | A12, B14, B39 |
| Ground: digging, sand, shade (by decision, for now) | A11, A57, B9, B13, B76 | |
| Exchange, offering, debt, apology | A15, A77, B46, B48 | |
| Keeping still for another; feigning; checking daily on something hoped for | A8, A21, A49, B12 | |
| Animals: danger to him, territory, following, marching in line | B20, B26, B59, B70 | |
| Noticing an absence; suspecting an unseen agent | B7, B44, B66 | |
| Improvised works; moving a built thing; getting lost | A6, A56, A62 | |
| Sun through glass (cut) | B18 | |
| Rationing; a level table | A32 | A64 |
| Physics, or a guard by decision | A9, A17, B79 | |

## 7. The review, finding by finding

**Settled in this document**

| Finding | Result | Section |
|---|---|---|
| P1 motive and act mixed | accepted | 3.4, 3.5 |
| P2 joint requirements, depth | accepted, with one change: depth 2 for needs is **rejected**, because the owner's scene needs three acts | 3.5 |
| P3 insistence on the hopeless | accepted; 0.5 kept with its new meaning | 3.5 |
| P4 rope, P5 water, P6 cycles | accepted | 2.1, 2.5, 2.4 |
| P7 two homes for a body, P8 ground and sights, P9 piles | accepted | 2.6, 2.1, 2.2 |
| C1 nothing holds a plan | accepted, plus one remembered pursuit: a single slot would forget the hut at the first meal | 3.6 |
| C2 one act, two wants | accepted; verified in `DecisionCore` | 3.5 |
| C3, O1 two curves | accepted; the shape follows operator decision 2 | 3.7 |
| C4 starving and dominating | accepted: quotas, guard exception, rung stated | 3.4 to 3.6 |
| C5 truth and belief | accepted | 3.5, 3.7 |
| C6 waiting, looking ahead | accepted, built with the tide | 5 |
| O2, O3, O6, O7, O8, O9 double owners | accepted | 3.1 to 3.7 |
| O4 storm twice, O5 repetition | accepted | 2.7, 3.8 |
| M1, M2, M3, M5, M6 order and sources | accepted; M2 verified | 3.5, 4, 5 |
| M4 shadow comparison | accepted | 4.3 |

**Rejected or corrected**

| The review says | Why not |
|---|---|
| Anger has only time to end it | `EmotionAppraisalService` already vents it at the first answering act, even a miss. The fix is when it vents |
| `confronted` is met by any act that sends a blow | the existing `responses` list does it with one word of data. "Any blow" would also admit tapping, and stoning animals |
| The first slice needs no save change | pursuit, seeds and waiting goals must survive a load. One version |
| A raft sheet exists | none does; the slice adds it |
| A gull's choice could change Wilson's draws (M8) | animal acts already use their own keyed stream. Kept as a rule, not a defect |

**Cut, as the review proposed:** lightning, sun through glass and the `near` clause, full minds for gull and parrot, the intensity table, impatience as a state, bands that override derived numbers, the chain depth limit, the milestone rule, three evaluators at every step. Wind direction waits for smoke.

**Deferred, with the slice that owns it**

| Item | Slice |
|---|---|
| Ending the overlap of agenda wants and line of thought (O3) | measured in 1, decided in 2 |
| Body states read by `comfort` (P7) | 4 |
| Visible signs of occurrences (P8) | 5, with the first one that needs it |
| Mussel renewal on the tide clock (O8) | 5, tide |
| Themes ripening seeds (O9) | 5, themes |
| Grouping of save changes (M7) | one version per slice |
| Diggable spots | none planned |

## 8. Standing decisions, and what changes in the 2026-12-27 designs

**Standing:** fire does not spread; `with` clauses on today's rule; insistence 0.5; a great discovery can found a dream; planner before memory v2; two tides a day; works, not free relations; no mod work. **Replaced by the six new decisions:** impatience per goal, small memory lines for animals now, a raft that competes with the hut.

| Design | Change |
|---|---|
| Interaction rules | more participants; body effects reach any being |
| Experience engine | its `hope` stays for the short run; `blocked` covers the long one |
| Memory v2 | §5 (value flowing back) becomes the planner; its thread becomes the pursuit |
| Needs and works | interest no longer only fades; one curve; `waiting` goals; themes ripen seeds |
| Contemplation | the pause after relief is one more way to start; a dream needs a seed or an open goal |

## 9. Verified and assumed

**Verified in code or data at `1bd66a2`:** the merge key and facts per term; `need_relief`, goal value, bands and floors; interest fade and abandonment; no second site beside an active one; ideas and their store; venting of emotions; anger by distress and agent; strike odds, knock chance and `confront` data; the queue order; `_entity` being null for Wilson; `quantity` on entities; storm wear; the keyed stream of animal acts; which sources the running game uses; six project sheets and no raft, theme or ambition code.

**Taken from the review, not run again:** the step costs (single runs) and the counts over six lives (one profile). **Calculated:** every worth, share and range in sections 3 to 6.

**Assumed:**

- that ground points can carry a height for the tide;
- that the prepared state can be written with today's bootstrap seeds (`map_state.gd` already builds projects, beliefs and a ledger that way);
- that the sample of 40 stands for the 160; both readings are one reader's;
- that existing clips and balloons are enough to read the scene. Section 4.5 tests it.
