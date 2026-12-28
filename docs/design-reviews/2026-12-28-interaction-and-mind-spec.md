Status: OPEN

# Interaction core and actor mind core: one specification

- **Date:** 2026-12-28. **Base:** `main` at `b08973f`; blueprint `docs/system-model-blueprint` (PR 273); [gap analysis](2026-12-27-interaction-gap-analysis.md) (PR 274).
- **Nature:** design only. No code, content or canonical file changed. Every number is a starting point; the numbers of section 4 come from a throwaway paper model, not from the game.
- **Rule of precedence:** the base is the format the game already has, extended. The blueprint is direction. Where this document and a 2026-12-27 design disagree, this document says so.
- **Reuses:** [interaction rules](2026-12-27-interaction-rules-design.md), [experience engine](2026-12-27-interaction-experience-memory-engine-design.md), [memory v2](2026-12-27-memory-v2-design.md), [needs, ambition and works](2026-12-27-needs-ambition-and-works-design.md), [contemplation](2026-12-27-contemplation-design.md).

## 0. Para o operador

**O que é:** a especificação única dos dois núcleos, o de interação (o mundo) e o da mente. Só documento: nada de código nem conteúdo, e nada rodou no jogo.

### A ideia em quatro linhas

1. **Tudo o que age manda um estímulo.** Mão, pinça, coco caindo, maré e fogo falam a mesma língua.
2. **Tudo o que sofre ação é feito de partes e material,** inclusive Wilson e os bichos.
3. **Tudo o que quer alguma coisa diz do mesmo jeito:** qual condição e quanto vale. Fome, curiosidade, emoção, objetivo e ambição usam a mesma moeda.
4. **Um só planejador** anda de trás para frente, da condição até o primeiro ato. Cada dono continua guardando o seu estado.

### Curto e longo prazo

| Pergunta | Resposta |
|---|---|
| Como um objetivo torna interessante um ato pequeno? | Falta um requisito e ele não sabe como conseguir: passa a investigar o que parece servir. O cipó vale 0,115 sem o varal e 0,21 com ele |
| Como o acaso ajuda? | A maré deixa a corda (janela), algo dá certo sem querer, ou um acidente ensina um caminho novo |
| Como nasce uma ambição? | Pelo acúmulo de momentos, como no desenho de obras, ou de uma vez por uma grande descoberta |
| Por que o longo prazo não perde sempre para a fome? | Uma ida serve às duas coisas, o objetivo parado passa a chamar (impaciência) e ele volta ao que fazia. Com necessidade em 0,80 ou mais, a urgência vence |

As três histórias com números estão na seção 4. Elas são contas no papel, não o jogo.

### As 160 situações

**132 cabem, 21 em parte, 7 não** (hoje: 12 acontecem, 17 cabem, 131 não). "Cabe" quer dizer que o modelo consegue expressar com dados depois de construído, não que já aconteça. Não cabem: escrever, contar no papel, dar nome e fazer funeral, resposta numa garrafa, fogo se espalhando e mesa torta.

### Graça e avaliação

- **A graça vem de três coisas,** sem cena roteirizada: erro com causa visível, repetição (na terceira vez ele explode, na quarta desiste ou se protege) e plateia (um bicho olha, ele percebe).
- **Portão de diversão:** três avaliadores independentes, o que se vê separado do porquê, sequências e comparação de duas versões. Há modelo do pacote, instruções e um exemplo em `experience-gate/`.
- **Para você:** 20 comparações em [experience-gate/operator-cases.md](experience-gate/operator-cases.md), para calibrar os avaliadores. Não abra o arquivo de gabarito antes.

### Escolhas para você

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | O fogo se espalha? | Não, por enquanto (como você já tinha aceito) |
| 2 | Formato da regra com mais participantes | Acrescentar uma lista `with` à regra de hoje |
| 3 | O que os bichos lembram | Linhas pequenas: a gaivota volta, aprende a temer um grito |
| 4 | Quanto ele insiste num objetivo adotado, apesar da dúvida | Meio termo (0,5) |
| 5 | Uma grande descoberta funda um sonho sozinha? | Sim |
| 6 | Impaciência por objetivo ou uma só | Por objetivo |
| 7 | Planejador ou memória v2 primeiro | Planejador |
| 8 | Vento com direção | Oito direções, só para fumaça e coisas à deriva |
| 9 | Maré | Duas por dia, mais alta conforme o clima |

### Riscos

- **Desempenho:** o passo já custa mais que o orçamento com muitas coisas na ilha. A etapa de desempenho deve vir antes do vento, da maré e dos bichos.
- **Calibração:** no modelo de papel, o objetivo toma muito mais tempo que a meta. Os pesos de impaciência e ambição precisam ser ajustados no jogo.

## 1. The whole in one page

```text
INTERACTION CORE (World)                         MIND CORE (one per being that has one)

acts ─┐                                          senses ─> evidence ─> memory (lines, episodes, places)
occurrences ─┤─> stimulus ─> rules ─> effects       │                        │
processes ───┘   (queue: depth,       │            body, needs, emotion, goals, attention
                  delay, origin)      │                        │  wants (derived, never stored)
                       ^              v                        v
                       └──── state bands, emits      planner (backwards from a want)
                                      │                        │ candidates with reasons
                            events + body facts ──> perception │
                                                     decision: today's two questions
                                                               │
                                                             act ──> back to the World
```

Three ideas hold it together.

1. **Anything that acts sends a stimulus.** A hand, a claw, a falling coconut, the tide and a burning log speak the same language, and one reactor answers all of them.
2. **Anything that can be acted on is a participant.** Things and beings alike are made of parts and materials, so a rule about soft, wet or heavy covers Wilson, a crab and a cloth.
3. **Anything that wants something states it the same way.** A need, a feeling, a doubt, a goal and an ambition each name a condition and what it is worth. One planner works backwards from that condition. Their state stays with separate owners.

### What exists on `main` and what this adds

| Piece | On `main` today | This spec |
|---|---|---|
| Rule | stimulus + one receiver (traits, state, stock), chance, rare; 57 rules | up to two more participants, effects on any of them |
| Stimulus | from acts, exposure, state bands; queue, 32 a step | origin, depth, delay, cycle limit |
| World causes | rain, dry air, passing time | wind gusts, tide, night, sun, lightning |
| Body | `wilson` effects on whoever did the act | every being has a body; lasting states on it |
| Animals | 4 actors, timed acts, flee | species as a set of mind pieces |
| Decision | terms, rungs, two questions, merge of reasons | same core; reasons come from one want projection and one planner |
| Goals | project record with requirements, goal pull | goals, ambitions, impatience, discovery |
| Memory | ledger, hunches, beliefs, episodes, habits | memory v2 lines as the planner's operators |

## 2. Interaction core

### 2.1 Participants and relations

| Participant | What it is | Example | Changes it go through |
|---|---|---|---|
| Thing | entity with parts | coconut, palm, husk, sail, spring, crate | World commands (today) |
| Being | entity or Wilson **with a body** | Wilson, crab, gull, Gerald | World commands on its body |
| Occurrence | a happening of the world, lives for one stimulus or a few seconds | gust, high water, dusk, lightning | none: it only sends |
| Process | a state of a thing that keeps sending | burning, rotting, smoking | state change (today) |

Occurrences and processes are **sources**, never receivers. There is no `World` participant: every stimulus names what sent it, so a cause can always be shown.

**Relations** keep today's list (`held_by`, `carried_by`, `attached_to`, `inside`, `on_top_of`, `hangs_from`, `at_place`) plus one: **`tied_to`** (traits `bound`, `touches`, `seen_with_other_end`), which holds a thing against gust, tide and theft. A being may be the subject of `inside`, `on_top_of` and `hangs_from` (a gull in a basket, a crab on his foot, Wilson upside down in a failed swing).

```json
{"relation_type": "tied_to", "subject": "sail_1", "object": "post_2"}
{"relation_type": "inside", "subject": "gull_thief", "object": "wicker_basket_1"}
```

| Item | Value |
|---|---|
| Owner | World: `EntityStore`, `WorldRelationStore` |
| In | World commands: create, move, relate, unrelate, change state |
| Out | read ports (`WorldQuery`), semantic change sets |
| Cost | relation lookups by subject and object are already indexed by the reactor |
| Save | relations are persisted; `tied_to` needs no new format |
| Code | `core_relations.json` +1; bodies for beings (2.6) |

### 2.2 Rules: today's format, extended

Every new key is optional, so the 57 rules stay valid and behave the same.

| Key | Today | Added |
|---|---|---|
| `stimulus`, `receiver`, `compare`, `group`, `chance`, `rare` | exist | unchanged |
| `with` | none | up to **two** other participants, each named by `as` |
| `effects[].on` | always the receiver | any name bound by the rule; default the receiver |
| `body` | `wilson` (the doer) | `[{on, effect, amount}]` on any being; `wilson` stays as short for `on: doer` |

A `with` clause is one of five, a closed list:

| Clause | Binds | Example |
|---|---|---|
| `{"as": "source", "is": {...}}` | what sent the stimulus | the tool, the falling stone, the fire |
| `{"as": "doer", "is": {...}}` | who acted | a crab's claw as against a hand |
| `{"as": "x", "related": "on_top_of", "end": "below"\|"above", "is": {...}}` | what the receiver is on, or what is on it | what a heavy stone presses |
| `{"as": "x", "none": "tied_to"}` | nothing: asks that no such relation exists | loose cloth |
| `{"as": "x", "near": 2.0, "is": {...}}` | the nearest match within metres | glass beside straw |

Binding is deterministic: candidates in stable key order, the first that fits. A clause that finds nothing means the rule does not fit.

```json
{"id": "gust_takes_loose_cloth", "stimulus": "gust",
 "receiver": {"form": {"axis": "flat"}, "derived": {"bend": {"min": 0.35}}},
 "with": [{"as": "knot", "none": "tied_to"}],
 "compare": {"strength": "stimulus.strength", "against": "receiver.density"},
 "effects": [{"effect": "unrelate", "relation": "hangs_from"}, {"effect": "blow_away"}]}

{"id": "weight_keeps_the_lid", "stimulus": "lift_lid",
 "receiver": {"form": {"id": "box"}},
 "with": [{"as": "load", "related": "on_top_of", "end": "above", "is": {"derived": {"weight": {"min": 4}}}}],
 "effects": [{"effect": "stay_shut"}], "body": [{"on": "doer", "effect": "startle", "amount": 0.1}]}

{"id": "stack_comes_down", "stimulus": "taken_from_under",
 "receiver": {"size": {"max": "M"}},
 "with": [{"as": "above", "related": "on_top_of", "end": "above"}],
 "effects": [{"effect": "unrelate", "on": "above", "relation": "on_top_of"}, {"effect": "drop", "on": "above"}]}

{"id": "sun_through_glass_lights_straw", "stimulus": "sunlight",
 "receiver": {"derived": {"tinder": true}, "state": {"moisture": ["dry"]}},
 "with": [{"as": "lens", "near": 0.3, "is": {"material": {"id": "glass"}}}],
 "chance": 0.02,
 "effects": [{"effect": "catch_fire"}]}

{"id": "coconut_on_a_crab", "stimulus": "fall",
 "receiver": {"material": {"id": "shell"}, "size": {"max": "S"}},
 "with": [{"as": "source", "is": {"derived": {"weight": {"min": 0.8}}}}],
 "body": [{"on": "receiver", "effect": "hurt", "amount": 0.1}, {"on": "receiver", "effect": "startle", "amount": 0.8}]}
```

**Several rules** follow today's order: different groups all apply; one group, the most specific (each `with` clause counts as one check); effects that end or transform the thing run last.

| Item | Value |
|---|---|
| Owner | content (immutable); `InteractionReactor` reads it |
| In | a stimulus + read ports |
| Out | effect proposals, body facts, events |
| Cost | rules are indexed by stimulus today. `related` and `none` are one indexed lookup; `near` is a spatial query, allowed only on stimuli marked `once` |
| Save | nothing |
| Code | `interaction_rule_definition.gd` (parse, validate, specificity), `interaction_reactor.gd` (bind before `_in_state`), `composition_content_rules.gd`, `interaction_matrix.gd` |

**Options for the format.** (A) `with` clauses on today's rule: one format, 57 rules untouched. (B) a second rule kind for two-thing interactions: simpler parser, two places to look. (C) the blueprint's full role system with priority and cooldown: most general, rewrites every rule. **Recommended: A.** None of the 160 situations needs more than two extra participants.

### 2.3 Effects

| Operation | Today | Change |
|---|---|---|
| `change_state`, `transfer`, `emit`, `remove`, `split`, `become`, `let_fall`, `move`, `strike_back` | carried out | `move` also sends `impact` to what it runs into (thing against thing) |
| `unrelate` | only `parts` | any relation of the list |
| `relate` | declared, not carried out | carried out: `{relation, to: <name>}` |
| `create` | declared, not carried out | carried out: `{object, count, at: beside\|in\|hand}` |
| `change_body` | declared, not carried out | replaced by `body` entries (2.2) and state axes on bodies (2.6) |

```json
{"id": "tie_around", "operation": "relate", "parameters": {"relation": "tied_to", "to": "with.post"}}
{"id": "spit_an_ember", "operation": "create", "parameters": {"object": "ember", "count": 1, "at": "beside"}, "event": "ember_flew", "perceived_by": ["look", "hear"]}
{"id": "blow_away", "operation": "move", "parameters": {"distance": 6.0}, "event": "blown_away", "event_traits": ["sudden"], "perceived_by": ["look"]}
```

**`create` is bounded:** only a catalogue object; only from a rule whose receiver gives something up (a state, a part, stock); at most `at_once` of that object on the island (the sheet field of the needs design), counted by the World.

| Item | Value |
|---|---|
| Owner | the owner of what changes; only World effects here |
| In | proposal from the reactor |
| Out | commit, events with `perceived_by`, change set |
| Cost | constant per effect |
| Save | created things are entities; `created_ordinal` for stable ids |
| Code | `effect_definition.gd` (carry out three operations), `default_world_command_port.gd` (relate, create), `coming_down.gd` (collision on the way) |

### 2.4 Stimuli, chains, delay and the limit against cycles

A stimulus today is `{stimulus, strength, source, target, doer, bindings}`. It gains three fields:

| Field | Meaning |
|---|---|
| `origin` | id of the first cause: an act execution, an occurrence, or the entry into a state band |
| `depth` | 0 for the first; a child is its parent + 1 |
| `due` | simulation time from which it may be delivered |

| Limit | Value | What happens at it |
|---|---|---|
| Links per step | one (today) | the next waits a step, so a chain can be seen |
| Stimuli per step | 32 (today) | the rest wait |
| Depth of a chain | 6 | dropped and logged |
| The same rule on the same target within one origin | once | refused: this is what breaks A → B → A |
| Waiting with `due` | 128 | the oldest harmless one is dropped and logged |

```json
{"stimulus": "fall", "strength": 0.8, "source": "coconut_4", "target": "crab_1", "origin": "occurrence:gust:day3:1", "depth": 2, "due": 2051.5}
```

**Two kinds of "later".** Seconds: `emits` takes `after` (the branch cracks, then falls 2 s later). Hours and days: a **state axis** that changes with `passing_time` and emits on entering a band, as decay does today. Rot in a post, a wound that festers and a rope that weakens in the sun are axes, not timers. Delivery reads conditions then, so a consequence whose cause was removed does not happen.

**Counting is a state.** "The third blow" is `strain += 0.34`; the band `broken` emits. No rule counts.

**A state may change traits.** A band may override derived numbers, which covers wet rope that tightens, wet sail that weighs more and a rusty blade that cuts less:

```json
{"id": "rust", "applies_when": {"material": {"id": "iron"}}, "bands": [{"id": "bright", "from": 0}, {"id": "rusty", "from": 0.5, "adds": {"derived.sharp": -0.4}}]}
```

| Item | Value |
|---|---|
| Owner | World: `StimulusStore` |
| In | acts, occurrences, band entries, effects |
| Out | delivery in (due, stable key) order |
| Cost | bounded by the two caps; slow states keep today's 10 groups |
| Save | the queue is persisted today; + `origin`, `depth`, `due` and the fired set of origins still waiting. One snapshot version |
| Code | `stimulus_store.gd`, `interaction_reactor.gd` (`_deliver`, `_entered`), `state_axis_definition.gd` (`adds`) |

### 2.5 Processes: states that reach others

`gives_off` on a band already sends smell to an area. It gains a reach:

| `to` | Reaches | Example |
|---|---|---|
| `area` (today) | what is within the stimulus's reach, downwind when wind has a direction | smell, smoke, warmth of a fire |
| `touching` | what touches it | heat of a flame, wet cloth |
| `holder` | what contains it | a rotten fruit fouling a spring or a bucket |

```json
{"id": "fire", "bands": [
  {"id": "out", "from": 0},
  {"id": "embers", "from": 0.1, "gives_off": [{"stimulus": "heat", "to": "touching", "strength": 0.2}]},
  {"id": "burning", "from": 0.4, "gives_off": [{"stimulus": "heat", "to": "touching", "strength": 0.6}, {"stimulus": "smoke", "to": "area", "strength": 0.5}]}]}
{"id": "taint", "applies_when": {"capability": "liquid_container"}, "bands": [{"id": "clean", "from": 0}, {"id": "foul", "from": 0.5}]}
{"id": "fruit_fouls_water", "stimulus": "foulness", "receiver": {"form": {"cavity": {"min": 0.4}}, "stock": true}, "effects": [{"effect": "taint", "amount": 0.1}]}
```

| Item | Value |
|---|---|
| State owner | World: the state is on the thing |
| In | state changes |
| Out | stimuli to the area, to what touches, or to the holder |
| Cost | only things in a band that gives off; today's 10 slow groups |
| Save | states are persisted today |
| Code | `state_axis_definition.gd` (`to`), `interaction_reactor.gd` (`_advance_group`, contacts index) |

**Open choice: does fire spread?** The operator accepted "fire never spreads" (needs design 5.1).

| Option | What it gives | Price |
|---|---|---|
| A. No spread (**recommended for now**) | A12, B14, B39 do not happen; the rest of fire works | none |
| B. Only to dry tinder touching it, at most one new fire per origin | the roof scare, the blocked path | a new way to lose a work; needs the guards of 2.7 |
| C. Free spread with a cap | dramatic | can wipe a camp while nobody looks |

B needs no new mechanism: one rule on `heat` with `"chance"` does it, so it can be turned on by data later.

### 2.6 Bodies

A being has a body made like a thing, so the same rules reach it.

```json
{"id": "wilson", "body": {"parts": [{"role": "body", "form": "body", "material": "skin", "size": "L"}]}}
{"id": "crab", "body": {"parts": [{"role": "shell", "form": "chunk", "material": "shell", "size": "S"}], "moves": ["walk", "dig"]}}
{"id": "gull", "body": {"parts": [{"role": "body", "form": "chunk", "material": "feather", "size": "S"}], "moves": ["walk", "fly"]}}
```

| Kind of body fact | Examples | Stored |
|---|---|---|
| Instant (today) | hurt, startle, throw_down, taste, wet touch | not stored: felt, then over |
| Lasting state | `wound`, `chill`, `sick`, `moisture` | state axes on the body, changed by `passing_time` |

```json
{"id": "wound", "applies_when": {"being": true}, "bands": [{"id": "none", "from": 0}, {"id": "cut", "from": 0.2}, {"id": "festering", "from": 0.6, "emits": [{"stimulus": "fever", "strength": 1.0}]}]}
{"id": "aloe_soothes", "stimulus": "dressed", "receiver": {"being": true}, "with": [{"as": "source", "is": {"material": {"id": "aloe"}}}], "effects": [{"effect": "heal", "amount": -0.3}]}
```

| Item | Value |
|---|---|
| Owner | World: `WilsonBodyState` for him, `ActorRuntimeState` for animals |
| In | body entries and state effects |
| Out | felt facts to the mind of that being; perceptible bands to observers |
| Cost | a handful of beings; same slow groups |
| Save | new axes on bodies; one snapshot version |
| Code | `wilson_body_state.gd`, `actor_runtime_state.gd`, `interaction_reactor.gd` (`_composition_of` accepts beings; `_feel` no longer requires the doer to be Wilson) |

Death stays where it is: only the existing lifecycle decides it, and no new effect here lowers vitality below today's limits.

### 2.7 Occurrences: wind and tide, pulled by the weather

```json
{"id": "gust", "sends": "gust", "strength": [0.3, 0.9],
 "per_day": {"clear": 0.3, "rain": 1.0, "storm": 6.0, "drought": 0.3},
 "warning": {"seconds": 8, "sign": "leaves_rustle"}, "reaches": "exposed", "picks": 3, "direction": true}

{"id": "high_water", "sends": "sea", "at_day_fraction": [0.15, 0.65],
 "height": {"clear": 0.3, "rain": 0.4, "storm": 0.8, "drought": 0.2},
 "warning": {"seconds": 20, "sign": "water_line"}, "reaches": "below_height"}

{"id": "lightning", "sends": "strike", "per_day": {"storm": 0.2}, "warning": {"seconds": 3, "sign": "flash"}, "reaches": "tallest", "picks": 1}
{"id": "sunshine", "sends": "sunlight", "while": {"weather": "clear", "phase": "day"}, "every": 30, "reaches": "exposed"}
{"id": "nightfall", "sends": "cold", "while": {"phase": "night"}, "every": 30, "reaches": "uncovered"}
```

- **Draws** are keyed by (run seed, day, occurrence, ordinal), so restore and time acceleration give the same weather and the same gusts.
- **Tide** needs a height on each ground point. Points under the water line receive `sea`; a flooded point is slow to cross.
- **Direction.** A gust or a day carries one of eight directions, used only for where smoke, smell and drifting things go.

**Guards for what he built** (operator decision: rarely, in part, with a visible cause):

| Guard | Value |
|---|---|
| Parts of a work one occurrence may break or take | 1 |
| Costly losses a game day, all causes together | 1 (the existing `costly_at`) |
| Warning before it | at least the `warning` above, on screen and audible |
| Which part | only one that is loose, worn or exposed; a part well set, tied, covered or stored holds |
| Game closed | nothing is lost |

| Item | Value |
|---|---|
| Owner | World: new `OccurrenceStore` (name avoids today's `HappeningStore`, which times how an event unfolds) |
| In | weather, day clock, run seed |
| Out | stimuli with `origin` = the occurrence; a warning event |
| Cost | a scan of exposed loose things only when one fires; `picks` bounds it |
| Save | next due time per occurrence and the one under way. One snapshot version |
| Code | new `occurrence_service.gd`, `occurrence_definition.gd`; `environment_state.gd` (direction); ground content (heights) |

### 2.8 Events: what the world tells the minds

Effects already name an event and the senses that can catch it. Two additions:

- **Cause chain.** An event keeps `origin`. Diagnostics and the presentation read it. A mind never does: it gets only what it perceived.
- **Visible cause.** Perception marks an event `cause_seen` when the same observer also perceived the source within 2 s. Blame (memory) and comedy (3.9) use it.

```json
{"event": "blown_away", "target": "sail_1", "origin": "occurrence:gust:day6:1", "perceived_by": ["look"], "cause_seen": true}
```

| Item | Value |
|---|---|
| Owner | World emits; Perception builds evidence |
| In | commits |
| Out | `WorldEvent` → `PerceptualEvidence`, per observer |
| Cost | only beings within a sense's range |
| Save | nothing new (pending events resolve within the step) |
| Code | `world_event.gd` (`origin`), `perception_access_resolver.gd` (hearing) |

## 3. Mind core

### 3.1 Pieces, turned on by species

A mind is a set of pieces. A species turns on only what it uses, in data. No piece knows a species by name.

| Piece | Holds | Owner | Wilson | Gerald (parrot) | Gull | Crab |
|---|---|---|---|---|---|---|
| Body | parts, lasting states | World | yes | yes | yes | yes |
| Senses | ranges by sense | content + perception | sight, hearing, smell, touch, taste | sight, hearing | sight, smell | touch, sight (short) |
| Needs | bars and lacks | Cognition (`DriveState`) | 5 bars + lacks | hunger, stimulation, company | hunger, safety | hunger, safety |
| Emotion | current emotions, mood | `EmotionStore`, `MoodStore` | full table | fear, joy, curiosity | fear, anger | fear |
| Memory | lines, episodes, places | Cognition stores | 160 lines, episodes, places | 24 lines, 4 places | 12 lines, 3 places | 6 lines, home |
| Decision | how it picks | derived | `full` | `opportunity` | `opportunity` | `reactive` |
| Continuity | what it goes back to | intention, goals, habits | intention, agenda, goals, ambition | home, habits, one target | home, habits | home |
| Expression | how it shows | content | balloon, face, voice | call, imitate, stare | call, hop, stare | claw tap, freeze, stare |

| Tier | How it chooses |
|---|---|
| `reactive` | a stimulus or event triggers an act from a weighted list; no planning |
| `opportunity` | wants from needs and emotion + the planner at depth 1 (one act on something it senses) |
| `full` | all wants, the planner at depth 3, goals and ambition |

```json
{"id": "crab", "body": {"parts": [{"role": "shell", "form": "chunk", "material": "shell", "size": "S"}], "moves": ["walk", "dig"]},
 "mind": {"senses": {"touch": 0.2, "sight": 3}, "needs": ["hunger", "safety"], "emotions": ["fear"],
          "memory": {"lines": 6, "places": 1}, "decision": "reactive", "home": "burrow", "react": ["claw_tap", "stare"]},
 "acts": [{"id": "crab_takes_cloth", "on": "seen_loose", "wants": ["covering"], "may_take": ["loose"], "then": "to_home"},
          {"id": "crab_cuts_cord", "on": "in_reach", "wants": ["binding_component"], "stimulus": "pinch"}]}

{"id": "gull_thief", "body": {"parts": [{"role": "body", "form": "chunk", "material": "feather", "size": "S"}], "moves": ["walk", "fly"]},
 "mind": {"senses": {"sight": 14, "smell": 6}, "needs": ["hunger", "safety"], "emotions": ["fear", "anger"],
          "memory": {"lines": 12, "places": 3}, "decision": "opportunity", "habits": true, "react": ["call", "hop_away", "stare"]},
 "acts": [{"id": "gull_takes_food", "wants": ["edible", "graspable"], "on": "seen_unattended", "may_take": ["loose", "hanging", "held"]}]}
```

| Item | Value |
|---|---|
| In | evidence, its own body facts |
| Out | at most one intention |
| Cost | `reactive` costs nothing between events; `opportunity` decides on its timer or on an event |
| Save | per being: needs, emotions, lines, places, intention. One snapshot version |
| Code | `actor_profile_definition.gd` (the `mind` block), `actor_act_definition.gd` (`on`, `may_take`; `every` stays as one trigger), `actor_act_service.gd`, `actor_runtime_state.gd`; `actor_behavior_rule.gd` goes with the old scene |

Non-Wilson state stays apart from Wilson's stores (`ActorRelationshipStore` is not `AssociationStore`), as `AGENTS.md` requires.

**Open choice: what animals remember.** (A) nothing: simplest, no habits. (B) **small lines** (recommended): the same memory structure, capped, so a gull returns where it once ate and learns to fear a shout. (C) Wilson's full memory: cost and no gain on screen.

### 3.2 Body and senses

| | Body | Senses |
|---|---|---|
| State owner | World (2.6) | none: ranges are content; what was sensed is evidence |
| In | effects | stimuli, events, world queries |
| Out | felt facts; visible states | `PerceptualEvidence` per observer |
| Data | `{"body": ...}` | `{"senses": {"sight": 14, "hearing": 10}}` |
| Cost | slow groups | sight and smell exist; hearing runs only on events that declare `hear` |
| Save | state axes | nothing |
| Code | 2.6 | `perception_access_resolver.gd`, a hearing source beside `smell_perception_source.gd` |

### 3.3 Needs, emotion, mood

Unchanged in shape. Needs and lacks follow the needs design (bands, meals, lacks); emotion follows `FeltEquation`.

| | Needs | Emotion and mood |
|---|---|---|
| State owner | `DriveState` | `EmotionStore`, new `MoodStore` |
| In | time, grounded consequences | felt facts, surprise, goal progress, appraisals |
| Out | pressure per need | emotions; pressures from mood |
| Example | hunger 0.60 → pressure 0.60^1.5 = 0.46 | coconut on the head: pain 0.49, fear 0.33 (engine design §6) |
| Cost | constant | per felt occurrence |
| Save | exists | exists; + mood marks (at most 6) |
| Code | `core_needs.json` | `emotion_appraisal_service.gd` (world as agent; care) |

One emotion-born want is new: **care**. A being in distress that he perceives (a bird in a net, a fish stranded) raises a want to free it, worth `0.35 x expressiveness x (0.5 + 0.5 x relationship)`.

### 3.4 Memory

Memory v2 as designed, with two settled points.

**Mapping onto the blueprint's families** (the gap analysis left it open):

| Blueprint family | Here | Owner |
|---|---|---|
| Working | attention moments, "on his mind" | `AttentionStore` |
| Episodic | episodes | `EpisodeStore` |
| Semantic, facts | beliefs, places | `BeliefStore`, location memory |
| Semantic, causal | **memory v2 lines** (cue → effect) | `ExperienceLedger` with `HunchTable` as main store |
| Associative and affective | `pleases` lines; attachment to one thing or animal | the same lines; `AssociationStore` |
| Procedural | habits; skills | `HabitStore`; new `GrowthStore` |

**Lines are the planner's operators.** A line `strike + round + husk → gives:water (0.75, firm 0.5)` is read forwards to expect and backwards to plan. A wrong line makes a wrong plan, and that is wanted.

```json
{"act": "strike", "effect": "breaks", "cues": {"shape:round": {"weight": 0.46, "firm": 0.5}, "material:husk": {"weight": 0.38, "firm": 0.4}, "tool:stone": {"weight": 0.2, "firm": 0.2}}}
{"act": "occurrence:sea", "effect": "brings:binding", "cues": {"place:shore": {"weight": 0.4, "firm": 0.2}}}
```

| Item | Value |
|---|---|
| In | perceived outcomes only |
| Out | expectation, surprise, operators, liking |
| Cost | 160 lines x 12 cues; budget 0.5 ms a decision (to be measured) |
| Save | memory v2's sections |
| Code | as memory v2 §7 |

No starting knowledge is designed here (operator decision: none for now). Today's birth memories and survival links stay as they are.

### 3.5 One currency and one planner

This is the centre of the design: short and long term are not two systems.

**A want** is what anything that wants something hands to the planner. It is derived at each decision and stored by nobody.

```json
{"condition": "relieved:hunger", "stake": 0.46, "band": 1, "commitment": 0.0, "source": "need"}
{"condition": "filled:clothes_line/tie", "stake": 0.38, "band": 2, "commitment": 0.5, "source": "goal"}
{"condition": "holds:capability:binding_component", "stake": 0.16, "band": 2, "commitment": 0.0, "source": "curiosity", "perishes_in": 120}
```

**Unit of the currency:** today's worth. 1.0 is the full relief of a need that presses as hard as it can. Effort, danger, the idle floor (0.12) and the draw do not change.

**Who states wants** (the state never moves):

| Source | State owner | Condition | Stake | Commitment |
|---|---|---|---|---|
| Need | `DriveState` | `relieved:<need>` | pressure x share of deficit x believed chance (today) | 0 |
| Emotion | `EmotionStore` | `away_from`, `confronted`, `freed` | 0.75 x intensity x fit (today); care as 3.3 | 0 |
| Curiosity | ledger (tried) | `knows:<kind>` | 0.35 x curiosity x unknown (today) | 0 |
| Boredom | `DriveState`, ledger | `relieved:stimulation` | today's | 0 |
| Liking, habit | lines, `HabitStore` | the liked act | today's | 0 |
| Goal | `ProjectStore` | its unmet requirements | see below | 0.5 |
| Ambition | `ProjectStore` (+ `ThemeStore`) | its required goals | lends 0.15 to them | 0.5 |
| Attention | `AttentionStore` | what is on his mind | up to +0.08 (contemplation) | - |
| Suggestion | player state | the suggested act | today's | 0 |

**A goal's stake** (today's `goal_value` plus one input):

```text
V = 0.35 interest + 0.10 stage + 0.15 lack it answers + 0.15 serves ambition + 0.15 impatience     (at most 0.75)
```

**The planner** works backwards from a condition. It replaces `OneStepConsequence` and its two sisters, and the separate path derivation of goals.

```text
plan(want):
  operators = known lines that give the condition
            | requirement words (part: fetch+install, stock: fetch+put_in, visit, practise, know)
            | moves (walk, take, put down)
            | if none: investigate what looks fit (look, touch, try)          <- the gap
  value(first act) = stake x (c + (1 - c) x product(expected)) x (0.9 + 0.1 c)^(k - 1)
  only the first act becomes a candidate; it is chosen or not by today's draw
```

| Bound | Value |
|---|---|
| Depth | 3 known acts (memory v2); committed plan stays 3 fetches + 1 act |
| Beyond the first act | only lines expected at 0.5 or more, except a goal's own requirements |
| Wants considered | 12, highest stake first |
| Cache | until a line, a need band, a goal or a known thing changes |

`c` is the commitment: how much of the stake survives doubt. With c = 0 a long chain of doubtful steps is worth little, which is right for a hungry man. With c = 0.5 he keeps at a goal he adopted:

| Raft, stake 0.55 | Chain of expected results | c = 0 | c = 0.5 |
|---|---|---|---|
| push a log to the shore | 1.0 | 0.55 | 0.55 |
| chop the young palm | 0.6, 1.0 | 0.29 | 0.41 |
| haft a hatchet | 0.8, 0.6, 1.0 | 0.21 | 0.36 |
| knap a stone | 0.5, 0.8, 0.6, 1.0 | 0.10 (never starts) | 0.29 |

**From want to candidate.** The planner's output is today's `WorthCandidate` with `WorthReason`s: the term is the source (`bodily_need`, `curiosity`, `goal`...), the reason's `key` is the condition. Today's merge then does the rest: two conditions served by one act add up; the same condition from two sources counts once.

| Item | Value |
|---|---|
| State owner | none: derived |
| In | wants, lines, beliefs, places, requirement words |
| Out | candidates with reasons and the chain, shown in the why-panel |
| Cost | 12 wants x about 12 lines x 12 things; memory v2 estimated 5,000 look-ups and 0.5 ms; to be measured |
| Save | nothing |
| Code | new `want.gd`, `want_projection.gd`, `backward_planner.gd` in `domain/cognition`; retires `one_step_consequence.gd`, `lesson_consequences.gd` uses; `drive_candidate_source.gd`, `site_project_candidate_source.gd`, `believed_opportunity_candidate_source.gd` become want sources; `decision_core.gd` unchanged |

**Open choice: commitment.** (A) c = 0 for all: nothing long ever starts. (B) **c = 0.5 for adopted goals** (recommended). (C) c = 1: he pursues hopeless chains and never doubts.

### 3.6 How the two horizons meet

**A goal makes a small act interesting.** When no operator gives a requirement, the gap becomes a reason to investigate: `V x looks fit x 0.6`. A vine he would not bother to tug (curiosity 0.115, under the floor) is worth 0.21 when a clothes line needs a tie (story 1).

**Chance advances a goal**, three ways:
1. *A window.* Something that meets an open condition appears near and may not stay (a rope left by the tide, gulls about): +0.20 in today's `window` term, and the effort of a fetch is small.
2. *Done by accident.* A requirement is a state of the world or of his record, however it came about. A coconut that falls and splits counts for "open it in one go" only if he did it; a plank the sea leaves on the site counts when he sets it.
3. *A lesson.* The accident teaches a line, and the line is a new operator: after a coconut breaks on a rock by itself, "drop it on a rock" can be planned.

**A discovery creates an ambition.** The needs design raises theme weights by importance (size x zest) until a theme reaches 0.6. That stays. One addition:

| Option | Rule |
|---|---|
| A. Accumulation only | a single great discovery cannot found a dream |
| B. **Milestone** (recommended) | a discovery of importance 0.75 or more that a sheet lists in `lived.discovery` founds that ambition at once; it is born on screen at the next pause |

**The long term does not always lose to hunger.**

| Mechanism | Effect | Where from |
|---|---|---|
| A band never weighs zero | at hunger pressure 0.72 a band-4 want still weighs 0.46 | today |
| Meals go on to 0.15 | long stretches with no body want | needs design |
| One act, two wants | a fetch that feeds him and fills the pantry adds both | today's merge + planner |
| Effort counts 0.4 on the way to an ambition | the far part is still worth going for | needs design |
| **Impatience** (new) | +0.25 per waking day without progress while hunger and thirst are under 0.45; x0.3 on progress; adds up to 0.15 to the goal | owner `ProjectStore`, saved |
| He goes back | suspended intention, agenda, line of thought | today |
| **Guard: urgent is urgent** | with a body need at 0.80 or more, goal and curiosity reasons count only on acts that also relieve it (desperation curiosity kept) | today's `URGENT_ENTER` |

**Open choice: impatience.** (A) per goal (recommended): the neglected one calls. (B) one global drive to dream: simpler, but nothing says which dream. (C) none: rely on the other six.

### 3.7 Decision

| Item | Value |
|---|---|
| State owner | `CurrentIntentionStore`; the run's decision counter |
| In | candidates with reasons, the mind's band weights |
| Out | one intention; a record that explains it |
| Data | unchanged |
| Cost | at most 64 candidates (today) |
| Save | unchanged |
| Code | `decision_core.gd` keeps both questions, rungs, floors and draw. `decision_rules.gd` gains the urgent guard. The frozen `decision_router.gd` is deleted as already planned |

### 3.8 Continuity: intention, goals, ambition

One goal model (needs design §4): `goal = meaning + requirements + [trial] + effects`. Platforms, traps and clothes lines are **works** in this model (operator decision), not free relations.

```json
{"id": "clothes_line", "name_pt": "varal", "meaning": "safety", "scale": "minor", "answers": "dry_cover",
 "requires": [{"id": "posts", "part": {"role": "support", "count": 2, "fits": {"capability": "structural_member"}}},
              {"id": "tie", "part": {"role": "line", "count": 1, "fits": {"capability": "binding_component"}}}],
 "structure": "lashing", "site": {"near": "camp"}, "undone_by": ["gust", "wear"],
 "idea_from": ["soaked_through", "binding_component"],
 "leaves": [{"serves": "dries"}],
 "trial": {"risks": [{"cause": "loose", "slot": "tie", "effect": "part_falls"}]}}
```

| Item | Value |
|---|---|
| State owner | `ProjectStore` (goals, ambition, impatience), `ThemeStore` (theme weights), `CurrentIntentionStore`, agenda |
| In | grounded commits, perception, importance |
| Out | wants |
| Cost | per goal, per decision; at most 1 active + 2 shelved with parts, 1 without, 1 ambition |
| Save | `projects` section + requirements met, impatience; new `themes` |
| Code | `project_instance.gd`, `project_store.gd`, `site_project_definition.gd` (requirement words), new `theme_store.gd`, one ambition service |

### 3.9 How something gets funny

Nothing is inserted as a joke. Comedy comes from three things the model already produces, made visible.

| Ingredient | Mechanism | Numbers |
|---|---|---|
| **Error with a visible cause** | a wrong belief or a rare result raised by something on screen; surprise from memory; amusement = odd x surprise (today's table) | rare 3% → 15% with its cause (rules design §6.2) |
| **Repetition** | a count of the same (result, partner) in the last 10 minutes, derived from episodes and the ledger | below |
| **Audience** | a being that perceives it reacts; if he sees it looking, that is one more beat | below |

**The third time.** Repetition changes the size and then the plan:

| Time | What he does | Intensity |
|---|---|---|
| 1st | surprise | x1.0 |
| 2nd | recognition: looks at the partner before anything else | x1.15 |
| 3rd | the big reaction: shout, throw down, laugh | x1.4 |
| 4th and on | resignation: a shrug, and the planner moves: avoid it, guard against it (`safe_from`), or a goal (a lid) | x0.7 |

Repetition arises from the world, not from a script: the gull remembers where it ate, round things keep rolling, his superstition keeps him trying.

**Audience.** An animal with `react` answers events it perceives with one of its acts (stare, call, imitate, claw tap). If Wilson perceives the watcher within 2 s: a short exchange of looks (an attention moment), and after a fall `embarrassment` grows with company (today's table). A witness changes no outcome.

**Presentation.** A gag is staged (gesture, sound, balloon, camera nudge) only when its cause was perceived (`cause_seen`, 2.8). An unseen cause shows as a plain mishap.

```json
{"recurrence": {"window_seconds": 600, "intensity": [1.0, 1.15, 1.4, 0.7]}}
{"id": "gerald_parrot", "react": [{"to": "thing_shattered", "act": "imitate_sound"}, {"to": "thrown_down", "act": "call"}]}
```

| Guard | Value |
|---|---|
| Costly rare results | 1 a game day |
| Same gag shown big | at most 2 in 10 minutes |
| Odd acts, of all acts | under 10% |
| Health lost to experiments | under 0.15 a day |

| Item | Value |
|---|---|
| State owner | none new: recurrence is derived from episodes and ledger |
| In | events with `cause_seen`, witnesses |
| Out | intensity multiplier, reaction acts, staging hints |
| Cost | a lookup by (result, partner) |
| Save | nothing |
| Code | `emotion_appraisal_service.gd` (recurrence), `actor_act_service.gd` (`react`), `attention_service.gd` (caught looking); presentation only maps |

## 4. Three stories, with numbers

The story events are chosen by hand. The worth and draw shares come from the formulas of 3.5 and 3.6, computed by a throwaway script that reuses the game's constants. **Nothing here ran in the game.** "Draw" is the share among the options listed.

### 4.1 The clothes line: a goal makes a small act interesting

| Day | What happens | Numbers |
|---|---|---|
| 1 | It rains. His husk cloth soaks; wearing it wets him. A vine hangs by the camp; he has no reason to touch it | tug the vine **0.115** (curiosity 0.35 x 0.60 x 0.55): under the floor of 0.12. Play with a shell 77%, idle 23% |
| 1, night | The cloth is still wet; he wakes chilled (`chill` on his body) | remembered shortage of dry cover |
| 2 | He sees the cloth on a branch drying: idea `clothes_line`. Stake 0.38. No line gives a tie, so the gap asks him to investigate what looks like binding (looks 0.7) | tug the vine: (0.12 + 0.16) x band 0.85 - effort 0.03 = **0.21, 62%**. Shell 25%, idle 12% |
| 2 | The vine is dry and brittle: it breaks and he lands on his back. The crab watched | lesson "dry vine breaks"; embarrassment; he looks at the crab, the crab taps a claw |
| 3 | A stormy night tide leaves rope from the wreck. A gull is near | fetch: goal 0.41 x 0.72 + window 0.20 x 0.72 - effort 0.15 = **about 0.28, 83%**; eat (hunger 0.52) 0.17, 17% |
| 4 | Posts in, rope tied. First rain is the trial: it dries | pride; impatience reset; line "tied cloth dries" |
| 6 | Gust: leaves rustle 8 s, one knot was tied while tired (loose). The cloth flies into the pool | one part, visible cause; repair is offered; he may blame the clouds, not the knot |

Without the goal, day 3's rope is one more object: curiosity alone, at or under the floor, and no fetch.

### 4.2 The raft: a discovery creates an ambition

| Day | What happens | Numbers |
|---|---|---|
| 2 | He drops a plank into the pool while kicking it about. It floats, with the crab on top | discovery "wood floats": importance = size 0.8 x zest 1.0 = **0.80** |
| 2, pause | Milestone rule (3.6 B): ambition `leave` is born. On screen: he looks at the sea; balloon with a raft. A sketch in the sand | ambition lends 0.15; raft stake **0.55** |
| 3 | Plans backwards: raft ← logs ← a felled palm ← a hatchet ← handle + knapped stone + tie | values with c = 0.5: log 0.55, chop 0.41, haft 0.36, knap 0.29. With c = 0, knap is 0.10: he would never start |
| 3 | Knocks two stones; learns which one flakes | line `strike stone + flint → gives:edge` |
| 4 | Thirst 0.40 (not yet asking). Handle and stone in hand | haft: 0.36 x 0.75 - effort 0.06 = **0.21**; stroll to the sea 0.07, under the floor |
| 5 | Chops the young palm. It falls; a coconut lands beside Gerald, who shrieks and imitates the thud for the rest of the day | repetition by Gerald; 3rd imitation: Wilson shouts |
| 6-7 | Drags one log, then another, to the shore. The high water lifts a loose one and drops it back | one window, one setback, both with the tide visible |
| 8 | The crab keeps getting into the knot of his rope. The fourth time in ten minutes, he does not shout; he sighs and waits | 4th recurrence: x0.7 |
| about 10 | Departure attempt (needs design): the sea returns him and some logs | the ambition closes as reached; a story, not an ending |

### 4.3 Never hungry again: the long term against hunger

| Day | What happens | Numbers |
|---|---|---|
| 1 | A storm strips the palms; he goes hungry (0.86) | shortage of level 3: theme `plenty` +0.28 = **0.28** |
| 2 | Hungry again, and the gull takes a half coconut | 0.28 x 0.79 (half-life 3 days) + 0.28 = **0.50** |
| 3 | Third shortage | 0.50 x 0.79 + 0.28 = **0.68 ≥ 0.6**: ambition "never go hungry again"; pantry stake 0.69 |
| 3, hunger 0.55 | | set a pantry part **0.42, 72%**; fetch coconuts, eat one and keep one 0.30, 28%; only eat 0.20, 0% |
| 4, hunger 0.60, impatience 0.6 | | part 0.43, 56%; eat and keep 0.35, 32%; eat 0.26, 12% |
| 4, hunger 0.72 | | part 0.35, 19%; **eat and keep 0.48, 51%**; eat 0.40, 30% |
| 4, hunger 0.85, impatience 1.0 | urgent: the guard closes pure goal work | **eat and keep 0.64, 58%**; eat 0.58, 42%; part 0.25, 0% |
| 5 | The crab takes from the open pantry, three times | 1st surprise; 2nd he stares at the crab; 3rd he throws his hat at it. Then: `safe_from:crab`, a lid |
| 6 | Lid on. The crab sits on the lid. Gerald watches | he looks at Gerald, Gerald at him |

### 4.4 A check over many days

The same formulas, 200 seeds of 5 days each, choosing between eating, drinking, a goal step, play and idling. The goal step is offered 6 times in 10 (a part is not always at hand).

| Food at | Model | Goal steps a day | Time on the goal | Time on body | Time with a need at 0.80 or more |
|---|---|---|---|---|---|
| 25 m | today-like | 6.8 | 39% | 43% | 0.0% |
| 25 m | proposed | 9.1 | 52% | 39% | 0.8% |
| 45 m | today-like | 6.0 | 35% | 50% | 0.2% |
| 45 m | proposed | 9.0 | 52% | 39% | 0.7% |

Read it only as a direction. The toy has no sleep, reactions, walking for play or waiting, so its shares are far above the needs design's target of 8 to 18% for dreams. What it shows: the goal advances more, the body is still served, and urgency stays under 1% of the time. The impatience and ambition weights must be calibrated in the game.

## 5. Paper test against the 160 situations

**Criterion, as in the gap analysis:** the class judges the link from cause to effect in the world, plus Wilson only where the situation is mostly his behaviour. **yes** means the model can express it with data once the parts are built; it does not mean the content exists or that it happens. The thought a line puts in his head ("as if it had betrayed him") is shown only as gesture and balloon. **partly** means the core link fits and a part of the line does not. One reader, one pass, nothing run.

Letters in **Uses**: R rules with more participants, L relations, O occurrences, S states that reach others, N created things, B bodies, C state and counting axes, A animal minds, G goals and works, W wants and planner, M memory lines, F comedy (reaction, audience), K stock.

**Totals:** yes **132**, partly **21**, no **7** (today: 12 happen, 17 fit the format, 131 do not).

### A. Wilson and things

| # | Fit | Uses | What does not fit, or a remark |
|---|---|---|---|
| A1 | yes | R M F |  |
| A2 | yes | R S | matches are content; fire starts by spark |
| A3 | yes | A L F | the gull's "present" is not an intention he states |
| A4 | yes | C L M |  |
| A5 | yes | L O G A |  |
| A6 | partly | O G L | water covers the path, but a raft built on the spot does not fit: a dream takes days; he waits or wades |
| A7 | yes | O L F |  |
| A8 | yes | O L M |  |
| A9 | partly | A M F | a bowl cannot go inside itself |
| A10 | yes | O G W |  |
| A11 | yes | N R F |  |
| A12 | no | S | needs spread (2.5, option B) |
| A13 | yes | R |  |
| A14 | yes | S R K |  |
| A15 | yes | A M |  |
| A16 | yes | R B G |  |
| A17 | partly | L R | he can always lift what he lifted |
| A18 | yes | O N S G | the boat is a new occurrence |
| A19 | yes | R C K |  |
| A20 | yes | C K M G |  |
| A21 | partly | A R F | feigning not to see is not modelled |
| A22 | yes | O G | the platform is a work |
| A23 | yes | A F | needs an imitate act |
| A24 | yes | S N L |  |
| A25 | yes | L R |  |
| A26 | yes | C R M | the mark is his memory, not a sign |
| A27 | yes | G C L |  |
| A28 | yes | M |  |
| A29 | yes | R A F |  |
| A30 | yes | B S R |  |
| A31 | yes | G L F |  |
| A32 | partly | K M W | he saves when stocks look low; no rationing rule and no tally on the stone |
| A33 | yes | O G M |  |
| A34 | yes | O M W |  |
| A35 | yes | R F |  |
| A36 | yes | A L |  |
| A37 | yes | O L S F |  |
| A38 | yes | R S |  |
| A39 | yes | A L F |  |
| A40 | partly | R G | no inventory or counting of goods; compost does fit |
| A41 | yes | G M |  |
| A42 | yes | R M | writing it down does not fit |
| A43 | yes | S R F |  |
| A44 | yes | O A S |  |
| A45 | yes | O L G |  |
| A46 | yes | B O S |  |
| A47 | yes | G C L |  |
| A48 | yes | O C N |  |
| A49 | yes | A F |  |
| A50 | yes | A L G |  |
| A51 | yes | R |  |
| A52 | yes | W K |  |
| A53 | yes | S R B |  |
| A54 | partly | G | collects and builds from the wreck; sorting into piles as such does not |
| A55 | yes | O L F |  |
| A56 | partly | O S G | smoke follows the wind; moving a built fireplace is take apart and build again |
| A57 | yes | N A G |  |
| A58 | yes | O W |  |
| A59 | yes | G A L |  |
| A60 | yes | O L A W | release is a care want |
| A61 | yes | A F |  |
| A62 | partly | G | the line dries; guiding him in a storm needs getting lost, which is not modelled |
| A63 | yes | R F |  |
| A64 | no |  | a table is not level or unlevel |
| A65 | yes | R A F |  |
| A66 | yes | S R |  |
| A67 | yes | O L F |  |
| A68 | yes | S R C |  |
| A69 | yes | R K |  |
| A70 | yes | O C G |  |
| A71 | yes | G C L F |  |
| A72 | partly | L M | he keeps the bottle; reading and writing do not fit |
| A73 | yes | S R M |  |
| A74 | yes | B G N | salt is a new need in data |
| A75 | yes | A L F |  |
| A76 | yes | N S W |  |
| A77 | partly | R L A | the fall and the fish fit; offering as an apology is only a care want |
| A78 | partly | G M | he plans and retries; making a list does not fit |
| A79 | no |  | naming stones and holding a funeral: no names, no rites |
| A80 | no |  | writing a tally: no marks that mean something |

### B. The living island

| # | Fit | Uses | What does not fit, or a remark |
|---|---|---|---|
| B1 | yes | R | a moving thing now hits others |
| B2 | yes | C |  |
| B3 | yes | O L |  |
| B4 | yes | A L F |  |
| B5 | yes | A M |  |
| B6 | yes | O L |  |
| B7 | partly | O M | he can suspect an agent only through the presence work, not designed here |
| B8 | yes | L A F |  |
| B9 | yes | O B A |  |
| B10 | yes | C |  |
| B11 | yes | A C |  |
| B12 | yes | A F |  |
| B13 | partly | O S | the spring fouls; digging a new one does not fit |
| B14 | no | S | needs spread |
| B15 | yes | A L F |  |
| B16 | yes | A |  |
| B17 | yes | O S |  |
| B18 | yes | O R |  |
| B19 | yes | A |  |
| B20 | partly | O A | animals go to light; danger to him from them is not modelled |
| B21 | yes | O C |  |
| B22 | yes | C L A |  |
| B23 | yes | A L F |  |
| B24 | yes | S R |  |
| B25 | yes | O B R |  |
| B26 | partly | A | needs a territory habit; blocking him from a side of the beach is only his fear |
| B27 | yes | A C | the shelter tilts; there is no door to jam |
| B28 | yes | O A F |  |
| B29 | yes | R B |  |
| B30 | yes | O L M G |  |
| B31 | yes | A L M |  |
| B32 | yes | O L S |  |
| B33 | yes | R M |  |
| B34 | yes | A L F |  |
| B35 | yes | S K B |  |
| B36 | yes | O | a sight that moves away as he goes to it |
| B37 | yes | C O |  |
| B38 | yes | A L |  |
| B39 | no | S | needs spread |
| B40 | yes | S R N |  |
| B41 | yes | A M F |  |
| B42 | yes | A |  |
| B43 | yes | C |  |
| B44 | partly | M O | learning the gull as a rain sign fits; missing its absence does not |
| B45 | yes | C R |  |
| B46 | partly | A | the crab keeps the shell; offering a trade does not fit |
| B47 | yes | O A |  |
| B48 | partly | A M | no debts or favours between beings |
| B49 | yes | S |  |
| B50 | yes | A L |  |
| B51 | yes | O A M |  |
| B52 | yes | C O B |  |
| B53 | yes | C R G |  |
| B54 | yes | A L F |  |
| B55 | yes | O K |  |
| B56 | partly | O L | the tide wipes the marks; counting days does not fit |
| B57 | yes | A |  |
| B58 | yes | A S |  |
| B59 | yes | O A |  |
| B60 | yes | S B |  |
| B61 | yes | O L C |  |
| B62 | yes | A L F |  |
| B63 | yes | S B |  |
| B64 | yes | A L |  |
| B65 | yes | S C |  |
| B66 | yes | A L |  |
| B67 | yes | O A |  |
| B68 | yes | S B K |  |
| B69 | no |  | a written reply needs another author |
| B70 | yes | A L B F |  |
| B71 | yes | O L |  |
| B72 | yes | S C M |  |
| B73 | yes | C |  |
| B74 | yes | A L C |  |
| B75 | yes | O A F |  |
| B76 | yes | O C A |  |
| B77 | yes | O L |  |
| B78 | yes | A L |  |
| B79 | partly | O G | by the operator's decision a cyclone takes one part at a time, not the whole shelter |
| B80 | yes | A |  |

### What does not fit yet

| Missing | Situations | Would take |
|---|---|---|
| Marks that mean something: writing, tallying, inventory, naming, rites, letters | no: A79, A80, B69; partly: A40, A72, A78, B56 | a representation system; nothing here leads to it |
| Fire spreading | no: A12, B14, B39 | option B of 2.5, one rule |
| Exchange, debt and apology between beings | partly: A77, B46, B48 | a social ledger per relationship |
| Feigning; suspecting an unseen agent | partly: A21, B7 | expression choices; the presence work |
| Acting on the spot what is a days-long work; moving a built thing | partly: A6, A56 | small "improvised" works; relocation |
| Getting lost; a level or unlevel table | partly: A62; no: A64 | disorientation; surface levelness. Neither seems worth a system |
| Animals dangerous to him; territory; reading an absence | partly: B20, B26, B44 | animal attack acts; a territory habit; memory of what stopped happening |
| Digging a new spring; rationing | partly: B13, A32 | terrain water sources; a "spend less" preference |
| Literal limits | partly: A9, A17 | none: physics says no |
| By decision | partly: B79 | a cyclone takes one part at a time |

## 6. Judging the fun

The gate is defined in [experience-gate/](experience-gate/README.md): three independent evaluators (spectator, critic who argues against, repetition and long run), evidence that separates what is seen from why, sequences rather than lone events, two versions compared, 20 comparisons judged by the operator to calibrate the evaluators, and numbers only as alarms. It comes with a template, the three instructions and a filled example.

Each step of section 7 that changes what is on screen passes it once: paper sequences before building, recorded ones after.

## 7. Migration, with the game always running

Each row is one or a few PRs from `main`. A step that adds saved state bumps the snapshot version (32 today), and older saves are refused as they are now. "Golden" means: the same seed gives the same events as before the step.

| # | Step | Why the game keeps running | Check | What the operator sees |
|---|---|---|---|---|
| 0 | Record the baseline: golden events and step cost | nothing changes | measurement tools that exist | nothing |
| 1 | Rules: `with`, `on`, `body`; `relate`, `unrelate`, `create`; `tied_to` | every key is optional; 57 rules untouched | golden; one test per clause | then, by data: stacks fall, weights hold lids |
| 2 | Queue: origin, depth, delay, cycle limit | same behaviour while nothing chains deeper | golden; a rule pair that would loop stops | nothing |
| 3 | Bodies for beings; lasting states | no rule reaches a body until content says so | a blow reaches a crab | wounds, chill, animals that flinch |
| 4 | Occurrences: gust first, then high water, then harm to works | each is one data entry; remove it to switch off | guards: one part, one costly loss a day, warning first | wind and tide with signs |
| 5 | Animal minds, one species at a time: crab, gull, Gerald | `every` stays as one trigger | each species alone on the island | animals that answer, take, return |
| 6 | Wants and planner, first in shadow | it computes beside today's sources and only logs; switch source by source: needs, goals, curiosity | shadow and live agree on need-only cases | then: small acts that serve a goal |
| 7 | Memory v2 (M1, then M2) | the planner reads lines through one interface | memory v2's own tests | the blamed cue on screen |
| 8 | Goals: requirement words; clothes line, platform, trap; impatience | goals are new sheets | pull table; a neglected goal returns | works that call him back |
| 9 | Themes, ambition, milestone birth, mood | no sheet, no ambition | birth days over many seeds | dreams, hinted in pauses |
| 10 | States that reach others; fire | new axes and rules | nothing spreads | smoke, warmth, foul water |
| 11 | Recurrence, audience, cause seen; contemplation | presentation hints and intensity only | same gag cap; golden for World | running gags |

- **Cost first.** The needs design measured 216 ms a step with about 390 things, against 125 ms at 4x. Its performance block should land before steps 4 and 5, which add moving parts.
- **Order choice.** Steps 6 and 7 can swap. Planner first (recommended): it proves the currency on today's ledger. Memory first: the planner is born with better operators, but two large changes wait on each other.
- **No mod work.** Nothing here prepares for mods beyond what good data already gives: stable ids, typed and validated records, no behaviour keyed to a name.
- **Canon to update as each step lands:** `DOMAIN_MODEL.md`, `DOMAIN_OPERATIONS.md` §13 to §15, `DOMAIN_CATALOGS.md` §18, `MUTATION_AUTHORITY.md` (occurrences, themes), `GUARDS_AND_CALIBRATION.md`, `STATE_REQUIREMENTS.md`.

## 8. Choices for the operator

| # | Choice | Options | Recommended | Section |
|---|---|---|---|---|
| 1 | Does fire spread? | no; only to touching tinder; freely | no, for now | 2.5 |
| 2 | Rule format | `with` clauses; second rule kind; full blueprint roles | `with` | 2.2 |
| 3 | What animals remember | nothing; small lines; everything | small lines | 3.1 |
| 4 | Commitment to an adopted goal | 0; 0.5; 1 | 0.5 | 3.5 |
| 5 | Can one great discovery found a dream? | no; yes | yes | 3.6 |
| 6 | Impatience | per goal; one global; none | per goal | 3.6 |
| 7 | Planner or memory v2 first | planner; memory | planner | 7 |
| 8 | Wind direction | none; eight directions | eight, for smoke and drift only | 2.7 |
| 9 | Tide | two a day, raised by weather; only by weather | two a day, raised by weather | 2.7 |

## 9. Where this changes the 2026-12-27 designs

| Design | Change |
|---|---|
| Interaction rules | the receiver is no longer the only participant; `wilson` effects reach any body |
| Experience engine | stage 0 stays; its `hope` is now the planner's value |
| Memory v2 | §5 (value flowing back) becomes the planner of 3.5, with commitment; lines unchanged |
| Needs and works | impatience is a fifth input of the goal pull; the lack is paid through the goal that answers it; a milestone can found an ambition |
| Contemplation | unchanged; "on his mind" is one more want source |

## 10. Verified and assumed

**Verified by reading `main` at `b08973f`:** the rule, effect, stimulus and state formats; the reactor's delivery, grouping, chance and limits; the worth formula, merge, floors and draw; needs and their rates; actors and how they pick a target; occurrence-like weather and day data; the save version.

**Assumed or not checked:**
- Nothing ran. All numbers of section 4 are from a paper model.
- Ground points are assumed able to carry a height for the tide.
- That blocks A1, A2 and A2b of the needs design are built is read from the files present, not from a run.
- Costs are estimates, except the 216 ms figure, which the needs design measured.
- The blueprint was read model by model, except the performance, content pack, scenario, pre-engine strategy, validation, player interaction, presentation and agent workflow documents, which were not read for this document.
