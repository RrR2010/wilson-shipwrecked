# Work outcomes: more than one ending

Status: OPEN

Design only. Extends `2026-12-27-needs-ambition-and-works-design.md` (sections 3.3, 4 and 10.2).

## 0. Para o operador

A ideia: terminar uma obra não é o fim da história. Depois de pronta vem a **prova**: a primeira noite na rede, a primeira chuva no telhado, o primeiro bicho na despensa. O resultado sai do que está montado ali, não de um sorteio de "tom".

| Final | O que aconteceu |
|---|---|
| Bom | Aguentou, como ele esperava. |
| Bom e engraçado | Aguentou, e algo que estava ali se meteu (o Gerald senta primeiro). |
| Frustrante | Falhou e ele perdeu algo que importava. |
| Ruim e engraçado | Falhou sem estrago de verdade, e ele estava muito confiante. |

Cada final tem **condições** (o que precisa estar presente), **reforços** (o que ajuda a dar certo ou deixa a vitória maior) e **agravantes** (o que puxa para o erro ou piora o tombo). São nove fatores, os mesmos para todas as obras (seção 2).

Duas regras protegem quem torce:

- **Sem causa visível, não há falha.** Estaca torta, pano molhado, céu fechando, Gerald rondando: o sinal aparece antes.
- **Obra bem feita e bem cuidada aguenta.** Se ele aprendeu com o erro anterior, confere e conserta antes da prova.

### Decisões para você

| # | Pergunta | Minha recomendação |
|---|---|---|
| 1 | O Diretor pode escolher o final? | **Não.** Ele só escolhe *quando* uma oportunidade aparece (uma frente de chuva, uma visita). Nunca mexe na prova. |
| 2 | Quantas primeiras provas devem dar certo? | **Cerca de 3 em 4**, medido em várias vidas. Ajusta-se a frequência das causas, nunca o resultado. |
| 3 | Uma obra de sonho pode cair inteira? | **Não.** Perde no máximo uma peça por prova. |
| 4 | Entra quando? | Regra e sinais junto de "tentar e errar" (onda B, primeira entrega). Diretor fica para depois; o desenho funciona sem ele. |
| 5 | Precisa escrever isso em cada obra? | **Não.** Toda obra já ganha uma prova pela função dela. A ficha só acrescenta até três riscos e uma graça, quando valer a pena. |

## 1. Rule

A finished work has a **trial**: the first real use of its function. It is an ordinary attempt (3.3): the World decides at commit from the real state, with Wilson's believed chance kept for surprise. No new owner and no new event bus.

| Function | Its trial |
|---|---|
| `rests`, `seats` | first sleep, first sit |
| `covers`, `collects`, `dries` | first rain |
| `keeps`, `fences` | first time an animal comes for what is inside |
| `burns` | first lighting, first rain on it |
| `marks`, `attracts` | first admiring, first visit |
| `eases`, `grows` | first act beside it, first cycle |
| `floats` | the departure attempt |

## 2. Factors

A closed set. A sheet names them; it never adds one. "Exists" means the value is in the code or content today, not that a work already reads it.

| Factor | Value comes from | State | Acts on |
|---|---|---|---|
| `workmanship` (sound / loose, per installed part) | how the install attempt went; 4.8 plans it as a World property | **needed** | odds |
| `wear` | `integrity` of the part (`worn_part_gives_way` already detaches at 0.5 or below) | exists | odds |
| `fitness` | a derived trait of the thing in the slot (rolls, brittle, tears, leaks) | traits exist; reading them per slot **needed** | odds |
| `wet` | moisture state of the part | exists | odds |
| `weather` | current weather | exists; a visible warning before it arrives is **needed** | odds |
| `exposed` | food smell (`smell`) with no closed container or latch | smell exists; the combined check **needed** | odds, amount lost |
| `animal` | actors and what each one wants | actors exist; "near this site" **needed** | odds, side scene |
| `extras` | `improves` slots that are filled | exists | odds (up), size of the joy |
| `practice` | ledger of earlier tries; later the skill of C7 | ledger exists; skill **needed** | install odds, chance he checks first |

His hurry, hunger and tiredness are not trial factors. They act earlier, on `workmanship`, through the install attempt (needs exist).

### Odds

Data for one trial, in the shape `ActionOdds` already has (bias plus weighted values, clamped to 0..1):

```text
chance to hold = 1 - (weights of the causes present) + (weights of the boosters present)
```

- Causes: `loose`, `wear`, unfit, `wet`, `weather`, `exposed`, `animal`. With none present the chance is 1. Boosters only offset causes.
- The existing keyed draw on that chance decides hold or fail. Nothing draws a tone, and Luck only acts inside plausible odds (`PRODUCT.md`).
- Weights are content tunables, a few per trial function, not per work.
- A cause must have been on screen for a minimum lead (tunable, about a minute of game time) before it can sink a trial. Presentation shows the sign; it decides nothing.
- `ActionOdds` gives no chance when a participant lacks a named property, so an absent factor must read as 0.

### Making the ending bigger

No new number. Importance (3.1) already does it: effort invested and value gained size the joy; surprise (a low believed chance that holds, a high one that fails) and freshness raise it; `extras` add value gained.

### Effects (closed list)

`part_falls`, `part_breaks`, `throws_him`, `contents_lost` (amounts of decision 5 of the design), `goes_out`. Each is an ordinary World commit.

### Care and learning

A loose or worn part he perceives can be redone before the trial (the existing `maintain`). Whether he bothers depends on urgency and on what he has learned. A failure teaches its cause through the ordinary ledger, so next time he is likelier to check. This is the payoff for rooting.

## 3. Tone is derived, never stored

| Trial | Also true | Reads as |
|---|---|---|
| holds | nothing else | good |
| holds | an actor or other side cause is present and costs nothing | good, funny |
| fails | something he valued is lost or must be rebuilt | frustrating (anger with a culprit, sadness without) |
| fails | little harm, he was confident | funny |

A bad ending leaves something: the fallen part stays at the site as a real thing; the loss enters the work's history (4.6) and, at level 3 or above, leaves a mood mark; repair is offered, with a repair ambition if the work mattered; and the lesson changes the second try.

## 4. Director

The Director owns only opportunity, rarity and cooldown (`MUTATION_AUTHORITY.md` section 9; `SIMULATION_CONTRACTS.md` section 11). For trials it may time an ordinary opportunity that is already eligible (a rain front shown in advance, an animal visit, a drift arrival that happens to fix a weak part) and hold a second setback back after a recent one.

It may not pick a result, change a factor or a weight, loosen a part, add a cause without its sign, or touch Wilson's beliefs or choices. Director classes exist in `src/domain/director/`; whether the island runtime uses them was not checked. Nothing here depends on them.

## 5. Sheet

One optional field on the work sheet (10.2). Without it, the trial, its factors and effects come from the function and the template.

```json
"trial": {
  "risks": [{"cause": "loose", "slot": "ties", "effect": "throws_him", "line_pt": "..."}],
  "boosts": [{"factor": "extras", "slot": "charm"}],
  "side": {"cause": "animal", "line_pt": "..."}
}
```

- At most three `risks`, two `boosts` and one `side`; words from section 2; `slot` from the work.
- A risk only names what happens **when its cause is really there**. No probability field.
- Validator refuses: unknown word or slot; `unfit` on a slot where no filler has a trait that can fail; an effect on a `dream` work that removes more than one part; a slot where every possible filler is unfit.

## 6. Three catalogue works

### `hammock` (rede de dormir): trial on first sleep

| Ending | Conditions | Boosters | Aggravators |
|---|---|---|---|
| good: he sleeps and wakes well | posts and ties sound, cloth on | practice; dry night | none |
| good, funny: Gerald sleeps in it first, then shares | holds; Gerald near | practice | none needed: the animal costs nothing |
| frustrating: cloth blows off and tears, he sleeps in the rain | `weather` storm and `loose` or `wear` on ties | none | wet cloth; tied while tired or hungry |
| funny: it flips, he wakes face down looking at a crab | `loose` ties, fair weather | checking first removes it | high confidence; tied in a hurry |

```json
"trial": {"risks": [{"cause": "loose", "slot": "ties", "effect": "throws_him", "line_pt": "A rede vira e ele acorda de bruços olhando o caranguejo."},
                    {"cause": "weather", "slot": "bed", "effect": "part_falls", "line_pt": "O vento leva a cama e ele fica olhando para onde ela foi."}],
          "side": {"cause": "animal", "line_pt": "Alguém chegou primeiro e não pretende sair."}}
```

### `pantry` (despensa de salvados): trial on the first animal that comes

| Ending | Conditions | Boosters | Aggravators |
|---|---|---|---|
| good: the gull pecks, gives up, leaves | latch and walls sound | `sign` filled (`extras`); food in closed containers | none |
| good, funny: Gerald tries every side, then sits on top as if guarding it | holds; Gerald near | as above | none |
| frustrating: a large loss after animals circled for a while | `exposed` food and `loose` or `wear` latch | a second visit he sees lets him fix it | several animals near; strong smell; storm |
| funny: a wall rolls away, nothing taken, he chases it | `fitness` fails on a wall (round thing) | picking a flat part removes it | high confidence |

```json
"trial": {"risks": [{"cause": "exposed", "slot": "bin", "effect": "contents_lost", "line_pt": "Sobrou a tampa e uma pena."},
                    {"cause": "unfit", "slot": "walls", "effect": "part_falls", "line_pt": "A parede sai rolando e ele vai atrás da própria parede."}],
          "boosts": [{"factor": "extras", "slot": "sign"}],
          "side": {"cause": "animal", "line_pt": "Gerald vira o vigia e cobra pelo serviço."}}
```

### `raft` (jangada): trial on departure

| Ending | Conditions | Boosters | Aggravators |
|---|---|---|---|
| good: out of sight, brought back with a story (decision 3 of the design) | all essential parts sound and dry, calm sea | `figurehead` filled; practice; long build | none |
| good, funny: Gerald takes the figurehead's place and gives orders | holds; Gerald near | as above | none |
| frustrating: opens in the surf, one part washes up broken | `loose` or `wear` lashing and `weather` | a last check before launching | built while hungry or tired |
| funny: after a long farewell it settles in knee-deep water | `fitness` fails on a float (leaks or cracked) | watching it float empty first removes it | high confidence; long speech |

```json
"trial": {"risks": [{"cause": "loose", "slot": "lashing", "effect": "part_breaks", "line_pt": "A jangada se abre na primeira onda."},
                    {"cause": "unfit", "slot": "floats", "effect": "part_falls", "line_pt": "Depois do discurso, ela senta na água rasa."}],
          "boosts": [{"factor": "extras", "slot": "figurehead"}],
          "side": {"cause": "animal", "line_pt": "Gerald assume o comando."}}
```

The raft never ends a life, and a storm on the horizon is visible before he launches.

## 7. Delivery

| Wave | What |
|---|---|
| B4 | loss in history, mood mark |
| B4b | trial as an attempt; `workmanship`, `wear`, `fitness`, `wet`, `weather`, `extras`; `throws_him`, `part_falls`, `part_breaks`; signs on screen |
| B5 | `exposed`, `animal`, `contents_lost` |
| B-fire | `goes_out` |
| C7 | skill changes install odds; `attracts` trials |
| C8 | departure trial |
| Later, own block | Director timing |

Focused tests: a sound work with no cause always holds; a failure always names a cause that existed before it; same seed, same result; restore between completion and trial; the Director changes timing and nothing else.

## 8. Risks

- "About 3 in 4" is a target, not a clamp: no hidden correction toward it. If lives miss it, tune how often parts come out loose and how often causes appear.
- Signs that are too subtle make a fair failure look random. Judge on screen in B4b before adding causes.
- Works finished before B4b count as sound.
