Status: OPEN (draft)

# Brief: lote da paisagem da primeira ilha (10 assets)

Você vai modelar em Blender o que mais faz falta na primeira ilha quando ela aparecer na tela: o destroço do navio, a nascente, a boca da gruta, a vegetação e algumas plantas de comida e amarra.

As regras gerais são as de [`MODELING_CONVENTIONS.md`](../MODELING_CONVENTIONS.md), **seção 9** (inclui plano antes de modelar, checklist e o item 12, do aspecto feito à mão). Nomes, anchors e sufixos proibidos: seções 1 a 3. Este brief só traz o que é do lote; onde diz "**exceção**", vale o brief. Onde algo não estiver dito e mudar o resultado, **pergunte antes**.

## 1. Contexto

Wilson (adulto, 1,7 m) vive numa ilha de cerca de 80 × 62 m, vista de cima e de lado (32–38° de elevação); uma tela mostra cerca de 21 × 20 m. Mapa e regiões: [`2026-12-25-island-and-composition.md`](../../design-reviews/2026-12-25-island-and-composition.md) e [`2026-12-25-island-map.svg`](../../design-reviews/2026-12-25-island-map.svg). O mapa é um esboço: não tire medidas exatas dele.

## 2. Ordem

Entregue os dez de uma vez (regra 10 da seção 9), sem esperar OK no meio. Comece pela `spring`, que testa de uma vez pedra, água, anchors e o aspecto feito à mão, e mande junto da lineup uma imagem de perto dela.

## 3. Os modelos

Medidas em metros, X × Y × Z. **Todas são propostas** (o conteúdo do jogo não tem dimensões) e podem variar ±15%. "Jogo" é entidade de `tools/decision_study/content/study_island.json`; "cenário" não é entidade do jogo hoje.

| Asset | O que é | Medidas | Triângulos | Onde |
|---|---|---|---|---|
| `spring` | jogo (id `spring`) | anel Ø 1,2; pedra de fundo até 0,7 de altura | 200–600 | Mata da Nascente |
| `shipwreck_structural_section` | cenário (id do catálogo de assets) | 7,5 × 3,5 × 2,8 | 800–2.000 | Praia da Chegada |
| `cave_mouth` | cenário (nome proposto; sem linha no catálogo) | 6,0 × 3,5 × 3,5; vão de 2,2 × 2,2 | 300–900 | Gruta |
| `ground_cluster_a` | cenário: samambaia (catálogo `plant.ground_cluster`) | Ø 0,9 × 0,6 | **até 200** | mata, coqueiral |
| `ground_cluster_b` | cenário: folhas largas | Ø 1,0 × 0,8 | **até 250** | mata, coqueiral |
| `ground_cluster_c` | cenário: tufo de capim | Ø 0,5 × 0,35 | **até 100** | bordas da areia |
| `berry_bush` | jogo (id `berry_bush`, 6 unidades) | Ø 1,0 × 0,8 | 300–900 | onde o jogo puser |
| `mushroom` | jogo (id `mushroom`) | Ø 0,11 × 0,14 | 30–150 | no tronco podre (`rotten_log`) |
| `red_mushroom` | jogo (id `red_mushroom`) | Ø 0,10 × 0,14 | 30–150 | no toco (`old_stump`) |
| `fiber_vine` | jogo (id `fiber_vine`) | rolo Ø 0,45 × 0,12 | 150–500 | Mata da Nascente |

### `spring`
- Poça redonda com anel de pedras irregulares. A frente (+Y) é **baixa** (pedras até 0,2) para a água aparecer na câmera e a mão alcançar; o fundo (−Y) tem uma pedra maior de onde a água parece brotar.
- `body`: pedras e leito **fechado**. `PART_FILL_WATER`: a água, nó separado; escondida, a poça fica seca e sem buraco. O jogo conta até 5 goles, mas modele um nível só.
- A água é azul e não pode se confundir com a futura poça de chuva (`rain_puddle`, barrenta).
- Anchors: `SOCKET_CONTENT` (leito), `SOCKET_CONTENT_FULL` (superfície da água), `ANCHOR_REACH` (na água, junto à borda +Y), `ANCHOR_APPROACH`.

### `shipwreck_structural_section`
- Um **pedaço de casco** de madeira, quebrado e encalhado, meio tombado: quilha, 5 a 7 cavernas (costelas), tábuas de casco faltando e quebradas, um toco de mastro, um pano rasgado, alguns pregos ou cintas de metal grossos. Deve ler como navio, não como pilha de lenha.
- Uma parte das costelas fica exposta para a câmera ver dentro (lado +Y).
- Peça única de cenário: sem partes removíveis, sem salvamento. Não inclua caixote, garrafa, sino, tábua ou corda soltos (são outros assets).
- Encostado no chão em vários pontos, nada abaixo de Z = 0. Origem no centro XY do contato, conferida por número como na seção 9.
- Anchor: `ANCHOR_APPROACH`.

### `cave_mouth`
- Maciço de rocha com um vão escuro na frente (+Y), por onde Wilson (1,7 m) caberia. O interior ainda não existe: um recuo de 1,0 a 1,5 m com **parede de fundo fechada**, em tom escuro. Atrás e nos lados, rocha fechada (a câmera pode passar).
- É um marco visto de longe: o contorno e o vão têm de ler numa imagem a um quarto do tamanho. Um pouco de folhagem caindo sobre a entrada é bem-vindo, sem tapar o vão.
- Mesma família de pedra dos `boulder_*` já entregues, mas com mais detalhe (item 12).
- Anchor: `ANCHOR_APPROACH`.

### `ground_cluster_a/_b/_c`
- Cenário repetido muitas vezes. **Exceção aos itens 3 e 12:** os triângulos da tabela são **teto**, no máximo **2 materiais** por asset, **sem anchors** e sem partes.
- Poucas folhas grandes, facetadas e dobradas, com tamanhos e inclinações diferentes; silhuetas claramente diferentes entre os três; precisam ficar boas giradas em qualquer ângulo e repetidas lado a lado. Folhas com espessura mínima ou dupla face fechada (a folha não pode sumir vista por trás).
- Nada de fruto, flor ou forma que pareça coisa de pegar.

### `berry_bush`
- Arbusto arredondado e baixo, diferente dos três tufos, com 6 cachos roxos `PART_UNIT_01..06` visíveis na câmera de jogo (frente e topo). Esconder os seis deixa um arbusto inteiro, sem buraco.
- Os cachos ficam à altura da mão (0,3 a 0,8).
- Anchors: `ANCHOR_APPROACH`, `ANCHOR_REACH`.

### `mushroom` e `red_mushroom`
- Uma unidade cada, maior que o real. Origem na **base do pé** (o jogo a põe sobre o hospedeiro; tronco e toco são de outro modelador, não os faça).
- **Silhuetas diferentes**, não só cor: `mushroom` com chapéu largo creme e pé grosso; `red_mushroom` mais alto, chapéu em cone, vermelho, com poucas pintas claras em geometria. Têm de se distinguir na lineup em cinza. Nenhum dos dois deve parecer "obviamente seguro" ou "obviamente veneno" além disso: o catálogo pede que a aparência não entregue a toxicidade.
- Anchor: `ANCHOR_GRIP`.

### `fiber_vine`
- Cipó verde, grosso e torcido, enrolado solto no chão, com 2 ou 3 folhas e uma ponta saindo do rolo. Deve se distinguir de uma corda (`rope`, ainda não modelada): irregular, verde, vivo. Nada de fibras finas.
- Anchor: `ANCHOR_GRIP`.

## 4. Materiais

Principled BSDF, Metallic 0, cor chapada. O Base Color via `bpy` é **linear**. Cores sem origem em um lote anterior são **propostas novas**.

| Slot | Uso | sRGB | Linear | Roughness | Origem |
|---|---|---|---|---|---|
| `mat_stone` | rochas da nascente e da gruta | `#8F877A` | 0.275, 0.242, 0.195 | 0,85 | lote de pedras |
| `mat_stone_dark` | interior da gruta | `#3A3630` | 0.042, 0.037, 0.030 | 0,90 | nova |
| `mat_water` | nascente | `#8FCBE0` | 0.275, 0.597, 0.745 | 0,15 | lotes de coco e caixote |
| `mat_wood` | casco | `#B08048` | 0.434, 0.216, 0.065 | 0,85 | idem |
| `mat_wood_dark` | casco, segundo tom | — | 0.155, 0.069, 0.023 | 0,85 | `generate_crate.py` |
| `mat_metal` | pregos e cintas do casco | — | 0.090, 0.090, 0.100 | 0,60 | `generate_crate.py` |
| `mat_cloth` | pano rasgado do casco | `#CFC3A6` | 0.624, 0.546, 0.381 | 0,90 | nova |
| `mat_leaf` | folhagem | `#5E8A2A` | 0.112, 0.254, 0.023 | 0,80 | lote de coco |
| `mat_leaf_light` | segundo tom | `#80A238` | 0.216, 0.361, 0.040 | 0,80 | lote de coco |
| `mat_fiber` (verde) | cipó | `#5F8F3A` | 0.114, 0.275, 0.042 | 0,85 | nova |
| `mat_flesh` (roxo) | cachos | `#6E3A8C` | 0.156, 0.042, 0.262 | 0,60 | nova |
| `mat_fungus` | chapéu do `mushroom` | `#E6D3A8` | 0.791, 0.651, 0.392 | 0,80 | nova |
| `mat_fungus` | chapéu do `red_mushroom` | `#B8382E` | 0.479, 0.040, 0.027 | 0,80 | nova |
| `mat_fungus_stem` | pés e pintas | `#EFE6CF` | 0.863, 0.791, 0.624 | 0,80 | nova |

Até 4 materiais por asset (item 12); 2 nos `ground_cluster`.

## 5. Entregas e Git

- Branch `art/lote-paisagem`, criada da `main`. Commit e push **só** de `assets/_inbox/landscape/`. **Sem PR**, sem merge, sem mudar código, conteúdo ou documentos.
- Conteúdo da pasta: `generate_landscape.py`, `blend/`, `glb/`, `previews/`, `NOTES.md`. Um `.blend` e um `.glb` por asset. Mantenha `assets/_inbox/.gdignore`.
- Script determinístico, export e câmera de preview: iguais à seção 9 do [brief do caixote](BRIEF_LOTE_CAIXOTE.md) (Blender 5.2.1 LTS; se usar outra versão, diga).
- Previews: `lineup_color` e `lineup_gray` (os 10, mesma escala, com boneco de 1,7 m) e `lineup_small_color` e `_gray` (cogumelos, cipó, capim e arbusto). Na entrega da primeira peça, a lineup é só da nascente com o boneco.
- Não baixe modelos ou texturas de terceiros. Se não puder rodar o Blender, entregue o script e diga que não foi executado.

## 6. Checklist do lote (além da seção 9)

- [ ] `spring`: água visível a 32° e 38° de frente; esconder `PART_FILL_WATER` não abre buraco.
- [ ] Destroço e gruta legíveis a um quarto do tamanho; o vão da gruta comporta o boneco de 1,7 m.
- [ ] Tufos dentro do teto de triângulos, com no máximo 2 materiais; três silhuetas diferentes.
- [ ] `berry_bush`: os cachos aparecem na câmera; sem eles o arbusto segue inteiro.
- [ ] Os dois cogumelos se distinguem em cinza.

## 7. Imagens para anexar ou ler

Intenção de forma e de cor; **o texto vale mais**, e tamanhos escritos nas pranchas não valem.

| Arquivo | Olhar | Ignorar |
|---|---|---|
| `docs/art/reference/02/REFERENCE_02_NATURAL_ISLAND_VOCABULARY.png` | quadro 4 (arbustos e vegetação), quadro 7 (composições), "Rock Pool Edge" no quadro 5, "Cliff Chunk" no quadro 2 para a gruta | tapete de capim |
| `docs/art/reference/07/REFERENCE_07_SALVAGE_REPURPOSING.png` | quadro 4, "Intact Wreck Section" | barco quase inteiro (aqui é um pedaço); estágios seguintes |
| `docs/art/reference/09/REFERENCE_09_WILSON_SCALE_INTERACTION.png` | escala de Wilson | altura das palmeiras |
| `docs/art/reference/16/REFERENCE_16_MATERIALS_AND_STATES.png` | cor "Dry" de Wood, Leaf, Plant Fiber, Stone; forma de Mushroom | colunas de estado |
| `assets/_inbox/rocks/previews/lineup_color.png` | família de pedra já entregue | o acabamento liso (anterior ao item 12) |
| `assets/_inbox/coconut/previews/lineup_color.png` | verde e desenho das folhas | |

Não há prancha de nascente vista de perto, boca de gruta, arbusto com frutos, cogumelo vermelho nem cipó vivo.

## 8. Decisões do operador (padrão em uso)

1. **Nascente como primeira peça.** Padrão: sim.
2. **Tamanho da nascente.** A ficha diz Ø 1,2; o desenho do mapa sugere uma mancha bem maior (cerca de 4 m, sem escala confiável). Padrão: 1,2.
3. **Tamanho do destroço e da gruta** (tabela da seção 3). Grandes: cada um ocupa perto de um terço da largura da tela.
4. **Gruta sem linha no catálogo de assets.** Padrão: modelar como `cave_mouth` e criar a linha depois.
5. **Frutas:** um arbusto só (`berry_bush`, sem variante `_b`). Padrão: sim.
6. **Fora deste lote:** pedra de sentar e mariscos (já entregues: `flat_rock_a/b`, `mussel_rock_a`); `driftwood`, `pole`, `old_stump`, `rotten_log` e `hatchet` (outro modelador); `rain_puddle`, `dew_leaf`, `egg_nest`, `root_patch`, `tideline` e a poça de maré ficam para um próximo lote.
