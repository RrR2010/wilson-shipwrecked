Status: OPEN (draft)

# Fichas de modelagem: ilha de estudo (rascunho, 2026-12-26)

Convenções, affordances e estados: `MODELING_CONVENTIONS.md`. Medidas são propostas (C × L × A em metros; Ø = diâmetro). Base: `study_island.json` (57 entidades) e `core_composition.json` lidos na árvore principal; outro agente está alterando conteúdo, então reconfira antes de modelar.

Referências: R02 natureza, R03 acampamento, R05 ferramentas, R06 abrigo, R07 salvados, R08 clima, R09 escala, R10 recipientes, R11 bancadas (`docs/art/reference/NN/`). R13–R16: pranchas novas, em `docs/art/reference/13..16/` (seção 8 das convenções).

Ordem sugerida: L1 → L2 → L5 → L3 → L4 → L7 → L6 → L8 → L9.

---

## L1. Rochas (material `mat_stone`, sílex `mat_flint`; facetas largas, base achatada)

### pebble  _a _b _c   id atual: `round_stone` (catálogo: `stone_small`)
Partes: pedaço (chunk) · pedra · S — 0,14 × 0,11 × 0,09
Affordances: graspable, impact_surface, throw
Anchors: `ANCHOR_GRIP`, `ANCHOR_HIT` — Estados: úmido
Ref: R02 "Small Stone". Falta: nada essencial.

### flint_flake  _a _b   id atual: `sharp_flint`
Partes: lasca (shard) · sílex · S — 0,18 × 0,09 × 0,04. Cinza-azulado mais escuro que `pebble`.
Affordances: graspable, cutting_edge, impact_surface; cabeça de machado (`knapped`)
Específico: um gume contínuo com faceta clara; base reta para encaixar no cabo. Não absorve água.
Anchors: `ANCHOR_GRIP`, `ANCHOR_HIT`, `SOCKET_HANDLE`
Ref: R05 "Sharp stone" (forma), R16 linha Flint (cor). FALTA: lasca na mão, escala 0,18 m.

### flat_stone  _a _b   id atual: `flat_stone` (mantido; decidido: separado de `flat_rock`, é a superfície de trabalho carregável)
Partes: placa (plate) · pedra · M — 0,55 × 0,45 × 0,14, topo liso
Affordances: graspable (duas mãos), impact_surface, work_surface, stackable
Anchors: `ANCHOR_GRIP`, `ANCHOR_GRIP_02`, `ANCHOR_WORK`, `ANCHOR_HIT`
Ref: R11 "Flat rock surface" (forma).

### flat_rock  _a _b   novo na ilha de estudo (catálogo já tem `flat_rock`)
Partes: placa · pedra · **L** — 1,3 × 0,85 × 0,45; topo plano a 0,45
Affordances: sittable, work_surface. Não é carregável.
Anchors: `ANCHOR_SIT` (+ `_02` se couber), `ANCHOR_APPROACH`, `ANCHOR_WORK`
Específico: silhueta reconhecível por variante ("a pedra dele").
Ref: R02 "Flat Sitting Rock", R09 "Sit on flat rock". Suficiente.

### boulder  _a _b _c   novo (`rock_medium` do catálogo não cobre)
Partes: pedaço · pedra · L — 2,2 × 1,7 × 1,8 (`_c` pico alto, até 3 m)
Affordances: marco. **Sem** topo plano baixo (não pode parecer assento).
Anchors: `ANCHOR_APPROACH`
Ref: R02 "Large Landmark Rock". Suficiente.

### curious_stone  _a _b _c   novo
Partes: pedaço · pedra · S — 0,13 × 0,10 × 0,09
Affordances: graspable, shine: brilha e é contemplada com a ação existente `look_into`. Colecionar fica para depois
Específico: uma marca por variante: `_a` faixa clara larga; `_b` furo passante; `_c` face cristalina de cor viva (slot `mat_crystal`, opaco). Toda variante tem ao menos uma faceta lisa que brilha.
Anchors: `ANCHOR_GRIP`
Ref: FALTA: prancha com 3–6 pedras curiosas.

### mussel_rock   id atual
Partes: pedaço · pedra · M — 0,9 × 0,7 × 0,45; 5 mexilhões `PART_UNIT_01..05` (preto, `mat_shell`)
Affordances: edible (unidades somem)
Anchors: `ANCHOR_APPROACH`, `ANCHOR_REACH`
Ref: FALTA.

---

## L2. Palmeiras e coco

### coconut_palm  _a reta _b inclinada _c curva   id atual
Partes: tronco em anéis (log, madeira, L, 6 lados) + copa de 5–7 folhas largas. **Altura total 4,5 m** (decidido; variantes mudam a inclinação, não a altura). Ø base 0,40, topo 0,25; copa Ø 3–3,5.
Affordances: growth_substrate (até 3 cocos)
Anchors: `ANCHOR_FRUIT_01..03`, `ANCHOR_APPROACH`
**Visibilidade dos cocos (correção sobre R14):** anchors 0,4–0,6 m abaixo da inserção das folhas, fora do tronco, concentrados no lado +Y e laterais; abrir um vão na copa em +Y (nenhuma folha descendo ali). Aceite: na câmera de jogo (32–38°), com o +Y voltado a ela, pelo menos 2 dos 3 cocos aparecem mais da metade. Renderizar com cocos provisórios.
Específico: **não** modelar cocos na árvore. Folhas como `PART_FROND_01..n`, pivô na base.
Ref: R14 (1, 3, 6, 7), R02, R09. Suficiente; ignorar alturas escritas nas pranchas (R01 diz 6–7 m). Os estados "felled/stump/damaged" do R14 ficam para depois: nada no conteúdo os usa.

### frond_palm (variante visual)   id atual
Igual a `coconut_palm`, sem `ANCHOR_FRUIT_`, copa cheia; `ANCHOR_DROP_01..03` no chão, raio 1–1,5.
Ref: R14, R02.

### young_palm  _a _b   id atual (renome: `palm_sapling`)
Partes: vara · madeira · L — altura 1,6; 4–5 folhas; miolo claro visível
Affordances: harvestable (machado) → `palm_heart`
Anchors: `ANCHOR_APPROACH`, `ANCHOR_HIT` a ~0,6
Ref: R02 "Palm Sapling". Suficiente.

### palm_frond  _a _b   id atual
Partes: folha · folha · M — 1,2 × 0,45 × 0,08, com talo, recortes grandes, deitada
Affordances: graspable, covering
Anchors: `ANCHOR_GRIP` no talo, `SOCKET_ATTACHMENT_01/02`
Estados: úmido; seco-marrom (cor, mesma malha); quebrada = 3–4 peças (R14)
Ref: R14 (2). Suficiente.

### thatch_bundle   id atual
Partes: folha (cor palha) · M — 0,7 × 0,35 × 0,25, amarrado no meio
Affordances: graspable, covering, binding_component
Anchors: `ANCHOR_GRIP`, `SOCKET_ATTACHMENT_01`
Ref: R16 "Plant Husk" (feixe de palha, cor), R06.

### green_coconut  _a _b   id atual (mantido)
Partes: frasco fechado · casca (`mat_husk`) · S — Ø 0,28; pedúnculo (tampinha) no topo, ~40 facetas como no R13
Affordances: graspable, receives_impact, split (2 metades)
Específico: plano de corte no equador, levemente inclinado. Tem água e polpa.
Anchors: `ANCHOR_GRIP`, `ANCHOR_HIT`, `ANCHOR_CARRY`
Estados: maturação (cor), úmido (R13 6), rachado (linhas).
Ref: R13 (1, 6, 7, 8). Suficiente.

### dry_coconut  _a _b   novo (tipo próprio, decidido)
**Mesma malha** do `green_coconut`, casca marrom (R13 8), asset separado. **Sem água, mais polpa.** Mesmas affordances e anchors. A transformação verde → seco ainda não existe no conteúdo.

### coconut_half  _a _b   ids atuais: `coconut_half`, `drained_half`
Partes: tigela · casca `mat_husk` + aro claro + polpa `mat_flesh` branca · S — Ø 0,28 × 0,14
Affordances: graspable, liquid_container, drinkable, edible, container
Nós: `PART_FILL_WATER` (disco azul-claro), `PART_PULP`
Anchors: `ANCHOR_GRIP`, `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`
Específico: `_a` e `_b` juntas refazem o coco. **Só dois níveis: com água e sem água** (o conteúdo não tem meio cheio). No R13 a água quase branca não se distingue da polpa: usar azul-claro e nível logo abaixo do aro.
"Casca vazia sem polpa" (R13 3) não tem estado no conteúdo: não modelar agora.
Ref: R13 (2, 3, 5, 8). Suficiente.

### dry_coconut_half  _a _b   novo (id proposto)
Como `coconut_half`, casca marrom, **polpa mais grossa** (aro branco ~1,5× o da verde) e **sem** `PART_FILL_WATER` nem affordance `drinkable`.
Ref: R13 (8, "Half A/B").

---

### palm_heart   id atual
Partes: pedaço · polpa · S — Ø 0,08 × 0,25, marfim, camadas em 2 tons
Affordances: graspable, edible — Anchors: `ANCHOR_GRIP`
Ref: FALTA.

---

## L3. Madeira e ferramenta

| Tipo (id) | Forma · material · tam | Medidas | Affordances | Anchors / específico | Referência |
|---|---|---|---|---|---|
| `driftwood` _a _b | tora · madeira · M (clareada) | 1,1 × 0,22 × 0,2 | graspable, structural_member | `ANCHOR_GRIP`(+02), `SOCKET_ATTACHMENT_01/02` | R16 "Wood", R08; FALTA peça à deriva |
| `plank` _a _b | placa · madeira · M | 1,1 × 0,2 × 0,05 | graspable, structural_member, work_surface, stackable | idem; `_b` ponta quebrada; é também o resultado do caixote | R15 (4), R07 |
| `pole` _a _b | vara · madeira · M | 1,2 × 0,07 × 0,07 | graspable, structural_member; cabo | `SOCKET_TOOL_HEAD`, `SOCKET_BINDING`, `ANCHOR_GRIP` | R05 "Handles", R06 "Posts" |
| `stake` | **variante de `pole`**; uma ponta afiada; também sai do caixote | 1,0 | idem | idem | R15 (4) |
| `rotten_log` (renome `mushroom_log`) | tora · madeira · L | 1,6 × 0,45 × 0,4 | growth_substrate | `ANCHOR_GROW_01..02`, `ANCHOR_APPROACH`; musgo | R03 "Log seat" (forma); FALTA tronco podre |
| `old_stump` (renome `stump`) | toco · madeira · M | Ø 0,6 × 0,45 | growth_substrate | `ANCHOR_GROW_01..02` | R03, R11 |
| `crate` _a _b | caixa · madeira · M | 0,8 × 0,8 × 0,8 | graspable, container, receives_impact, open, break → `plank` + `stake` | `SOCKET_LID` (`motion:"lift"`) > `PART_LID`; `ANCHOR_OPEN`, `SOCKET_CONTENT`, `ANCHOR_HIT`; `PART_ITEMS` (itens, **nunca água**); `PART_LATCH` cadeado (trancado) | R15 (2), R10. Ignorar água e vista explodida do R15. `wreck_crate.glb` já existe |
| `hatchet` | montagem: cabo (0,6) + `flint_flake` + amarra | 0,6 | cutting_edge, impact_surface, graspable | `PART_HANDLE`, `PART_HEAD`, `PART_BINDING`; `ANCHOR_GRIP`, `SOCKET_HANDLE`, `SOCKET_TOOL_HEAD`, `SOCKET_BINDING` | R05 "Hatchet". Suficiente |

`salvage_chest.glb` é o modelo de referência para peças móveis.

---

## L4. Fibra, pano, couro

| Tipo (id) | Forma · material · tam | Medidas | Affordances | Anchors / específico | Referência |
|---|---|---|---|---|---|
| `fiber_vine` | cordão · fibra · M, verde, 2–3 folhas | rolo Ø 0,45 | graspable, binding_component | `ANCHOR_GRIP` | R16 "Plant Fiber" (trançado); FALTA cipó vivo |
| `rope` _a _b | cordão · fibra · M | rolo Ø 0,4 | idem | idem | R07 "Rope coil", R16 |
| `sailcloth` | folha · tecido · L, branca | 1,8 × 1,4 | covering, absorbent | `SOCKET_ATTACHMENT_01..04`, `ANCHOR_GRIP`; `PART_TORN` | R07, R16 "Cloth" (cor) |
| `blanket_scrap` | folha · tecido · M, azul | 1,0 × 0,7 | covering, absorbent | idem | FALTA |
| `torn_map` (renome `map`) | folha · papel · S | 0,32 × 0,24 | graspable | `ANCHOR_GRIP`; borda rasgada; desenho: decalque (exceção a decidir) | R16 "Paper" (cor); FALTA |
| `old_hat` (renome `hat`) | tigela · tecido palha · S | Ø 0,36 × 0,14 | covering, wearable | `ANCHOR_GRIP` na aba; oco real | FALTA |
| `old_boot` (renome `boot`) | tigela · couro · S | 0,3 × 0,12 × 0,28 | graspable | `ANCHOR_GRIP`; boca aberta | R16 "Leather" (cor); FALTA |
| `feather` _a _b | folha · pena · S | 0,3 × 0,07 | graspable | `ANCHOR_GRIP`; espessura mínima visível | FALTA |

---

## L5. Recipientes

Todos: `ANCHOR_GRIP`, `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`, `PART_FILL_WATER` quando bebível.

### bottle  _a verde _b marrom opaca   id atual
Partes: frasco · vidro · S — Ø 0,12 × 0,32, 8 lados, como no R15
Affordances: graspable, liquid_container, drinkable, break
Específico: rolha `PART_LID` em `SOCKET_LID` (`motion:"lift"`). Vidro `_a` **transparente** (decidido), para o nível aparecer; `_b` opaca só mostra conteúdo ao abrir. Níveis: vazia, meia, cheia (capacidade 2 no conteúdo). Gasta = só cor. Quebrada = 3 peças (`PART_PIECE_01..03`); resultado = `glass_shard`.
Ref: R15 (1). Suficiente.

| Tipo (id) | Forma · material · tam | Medidas | Affordances | Específico | Referência |
|---|---|---|---|---|---|
| `shell_bowl` | tigela · concha · S | Ø 0,24 × 0,1 | liquid_container, drinkable | recorte ondulado | R16 "Shell" (cor); FALTA |
| `husk_cup` | tigela · casca · S | Ø 0,16 × 0,18 | idem | copo alto; **não** confundir com `coconut_half` | R03 "Cup" |
| `gourd` | frasco · casca · S, ocre | Ø 0,2 × 0,3 | drinkable, rattles | boca estreita | FALTA |
| `broken_mirror` (como resultado da garrafa: renome `glass_shard`) | lasca · vidro · S | 0,14 × 0,09 | graspable, shine | `_shard`: punhado de cacos num só asset; o espelho (`_mirror`) é outra variante, com moldura | R15 "Shards"; FALTA espelho |
| `conch` | tigela · concha · S, rosa | 0,26 × 0,16 × 0,14 | graspable, rattles, som | espiral facetada | FALTA |

---

## L6. Curiosidades de naufrágio

| Tipo (id) | Forma · material · tam | Medidas | Affordances | Anchors / específico | Referência |
|---|---|---|---|---|---|
| `buoy` | esfera · borracha · M, laranja | Ø 0,45 | receives_impact, floats, rolls | `ANCHOR_HIT`, `ANCHOR_GRIP`, `SOCKET_ATTACHMENT_01` | R07 mostra cônica e anel; a forma do conteúdo é esfera |
| `leather_ball` | esfera · couro · M | Ø 0,36 | rolls, rattles | `ANCHOR_GRIP` | FALTA |
| `ship_bell` | tigela invertida · latão · M | Ø 0,35 × 0,4 | impact_surface, rattles, som | badalo `PART_CLAPPER` com pivô; `ANCHOR_HIT` | FALTA |
| `old_coin` (renome `coin`) | placa · latão · S | Ø 0,09 × 0,015 (exagerada) | shine | `ANCHOR_GRIP` | R16 "Brass" (cor); FALTA |
| `pipe_salvage` | tubo · ferro · M | 0,9 × 0,09 | graspable, structural_member, som | pontas ocas; `SOCKET_ATTACHMENT_01/02` | R16 "Iron" (cor); FALTA |

---

## L7. Comida, água e hospedeiros

| Tipo (id) | Medidas | Visual e nós | Anchors | Referência |
|---|---|---|---|---|
| `berry_bush` _a _b | Ø 1,0 × 0,8 | 6 cachos roxos `PART_UNIT_01..06` | `ANCHOR_APPROACH`, `ANCHOR_REACH` | R02 (sem frutos); FALTA |
| `egg_nest` | Ø 0,4 | ninho de tufos; 2 ovos pintados `PART_UNIT_01..02` | idem | FALTA |
| `root_patch` | Ø 0,7 | folhas baixas + 4 raízes claras `PART_UNIT_01..04` | idem | FALTA |
| `mushroom` | 0,14 alto | chapéu creme, pé grosso | `ANCHOR_GRIP` | R16 "Mushroom" (forma e cor) |
| `red_mushroom` | 0,14 | **silhueta diferente** e vermelho (lê em cinza) | idem | FALTA |
| `spring` | Ø 1,2 | anel de pedras, `PART_FILL_WATER` | `ANCHOR_APPROACH`, `ANCHOR_REACH`, `SOCKET_CONTENT(_FULL)` | R02 "Tide pool" |
| `rain_puddle` | Ø 1,0 | água barrenta; some quando vazia | idem | R08 "Puddle" |
| `dew_leaf` | 0,6 | folha em concha com 2 gotas `PART_UNIT_01..02` | idem | FALTA |
| `tideline` | 3 × 0,6 | faixa baixa de algas/espuma, sem esconder itens | `ANCHOR_DROP_01..04` | R02 "Shoreline" |

---

## L8. Locais de projeto (hospedeiros)

Cada um: marcação no chão + sockets; as peças instaladas são os objetos reais nos sockets. Todos com `ANCHOR_APPROACH`.

| Id | Sockets | Área | Referência |
|---|---|---|---|
| `shelter_site` | `SOCKET_SUPPORT_01/02`, `SOCKET_COVER_01`, `SOCKET_BINDING` | 2 × 2; topo a 1,9 | R06. `diorama_shelter.glb` é peça pronta, sem sockets |
| `collector_site` | `SOCKET_SUPPORT_01`, `SOCKET_COVER_01`, `SOCKET_VESSEL_01` | 1 × 1 | R11 "Rain-catch" |
| `bed_site` | `SOCKET_SUPPORT_01`, `SOCKET_COVER_01/02`, `ANCHOR_SIT` | 2 × 0,9 | R09 |
| `rack_site` | `SOCKET_SUPPORT_01/02`, `SOCKET_BINDING` | 1,5 × 0,6 | R11 "Drying rack" |
| `scarecrow_site` | `SOCKET_SUPPORT_01`, `SOCKET_COVER_01`, `SOCKET_DECOR_01` | 0,6 × 0,6; altura 1,6 | FALTA |
| `ornament_site` | `SOCKET_SUPPORT_01`, `SOCKET_DECOR_01`, `SOCKET_BINDING` | 0,5 × 0,5 | FALTA |

## L9. Animais (fora desta rodada: personagens, perfil rigged)
`gull`, `gerald`: só registrar `ANCHOR_CARRY` no bico. FALTA prancha própria.

---

## Renomes propostos (não aplicados)

| Atual | Proposto | Motivo |
|---|---|---|
| `round_stone` / `stone_small` | `pebble` | decisão do operador |
| `sharp_flint` / `tool_head_sharp_stone` | `flint_flake` | idem |
| `rock_medium` | fundir em `flat_stone`/`boulder` | sem ação própria |
| `coconut_whole` (catálogo) | `green_coconut` | usar o id de conteúdo; par com `dry_coconut` |
| `drained_half` / `coconut_shell_half` | `coconut_half` | estado no nome |
| `old_stump`, `old_hat`, `old_boot`, `old_coin`, `torn_map`, `rotten_log` | `stump`, `hat`, `boot`, `coin`, `map`, `mushroom_log` | estado no nome |
| `young_palm` | `palm_sapling` | idade no nome |
| `broken_mirror` (da garrafa) | `glass_shard` | garrafa não vira espelho |
| `stake` | variante de `pole` | mesma composição |

## Erros e lacunas no catálogo

1. Quebrar `bottle` produz `broken_mirror`.
2. `split_coconut` gera só `coconut_half`, sem subproduto: a segunda metade (decidida em 2026-12-24) não aparece nas transformações lidas.
3. `dry_coconut` (decidido) e a maturação ainda não existem; não há coco seco nem maturação no conteúdo; os eixos planejados não a cobrem (há decomposição e vida).
4. Cocos ficam `on_top_of` a palmeira (o catálogo diz `attached_to`) e `take` não considera altura: Wilson pegaria um coco a 5 m.
5. `crate` deriva `liquid_container` (madeira estanque 0,7, sem `gaps`) e pode ser "posta para fora" como vasilha. O R15 reproduz o erro.
6. `pole` e `stake` são idênticos; `fiber_vine` e `rope` também (diferem em vivo × morto, sem efeito hoje).
7. Cogumelos usam a forma `sheet`: o modelo segue o objeto, não a forma.
8. Material do coco diverge: `ENTITIES.md` diz `shell`, a composição diz `husk`.
9. `ENTITIES.md` dá `receives_impact` a `stone_small`; a derivação não (tenacidade 0,8).
10. Nada lasca um bloco em `flint_flake`; não há ação de arremesso.
11. Não há dimensões no conteúdo: as medidas acima são propostas.
