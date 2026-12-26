Status: OPEN (draft)

# Brief: lote 3, caixote, garrafa e mapa (6 assets)

Você vai modelar em Blender, para um jogo, o caixote, a garrafa, o mapa e as peças que sobram quando caixote e garrafa quebram. Este documento basta para o que é específico deste lote. As **regras gerais de modelagem** (função antes da forma, origem, anchors e sockets, peças removíveis, faces que se encaixam, estados por shader, nomes, previews, plano antes de modelar, checklist) estão em [`docs/art/MODELING_CONVENTIONS.md`, seção 9](../MODELING_CONVENTIONS.md). Leia-a antes de começar. Este brief vale no que disser de forma explícita.

Onde algo não estiver dito e mudar o resultado, **pergunte antes**.

**Antes de modelar:** responda com um plano curto (o que entendeu de cada tipo, dúvidas, o que pretende mudar, e as decisões da seção 11) e **espere o OK do operador**.

## 1. O jogo e o estilo

Um náufrago, Wilson (adulto, 1,7 m), vive sozinho numa pequena ilha tropical, vista como um diorama em miniatura, de cima e de lado (câmera a 32–38° de elevação). Wilson pega, abre, enche, bebe e guarda o que encontra na praia; o caixote guarda coisas, a garrafa guarda água e mensagens, o mapa é um papel rasgado para ler.

- Low-poly agressivo, **não** voxel. Poucas formas grandes, facetas largas.
- Silhuetas legíveis de longe. Caixote: caixa com tampa, leitura imediata de "caixa de madeira". Garrafa: silhueta de frasco de 8 lados, com gargalo.
- **Flat shading.** Cores chapadas. **Sem textura, sem UV, sem vertex color.**
- Evitar: bevel e subdivisão; ferragens pequenas (pregos, cadeado) que sumem a 1/3 da escala; ornamento; desenho sobre o papel.

Referências de forma (sem copiar detalhes que a seção 3 proíbe): caixote da prancha 03 (cantoneiras, tábuas), recipientes da prancha 10 (abertura reconhecível, tampa grossa, estados aberto e fechado legíveis).

## 2. Escala, eixos e origem

Regras gerais: seção 9, itens 1 e 2. Valores deste lote:

- 1 unidade Blender = **1 m**. +Z para cima, **+Y é a frente**, +X é a direita.
- Origem no **centro do contato com o chão**, Z = 0 no ponto mais baixo.
  - `crate`: contato = os quatro pés de base (ou a face de base inteira, se for a base plana). Confira: vértices com Z ≤ 0,002 m, centro XY a até 0,005 m de (0, 0).
  - `bottle`: contato = fundo plano. Em pé, boca para cima.
  - `torn_map`: deitado sobre a face de baixo; contato = face inferior (Z = 0).
  - `plank` e `stake`: deitados sobre a face mais larga (plank) e sobre o comprimento (stake); contato = face de baixo.
  - `shard_of_glass_s`: pilha de cacos apoiada; contato = pontos mais baixos de todos os cacos.

## 3. Os modelos

Medidas em metros: **X × Y × Z** (largura × profundidade × altura). **Todas as medidas são propostas**, não estão no conteúdo do jogo, que não tem dimensões. Podem variar ±15%, exceto onde o encaixe da seção 8 exige o mesmo número, e exceto o limite de 0,8 m das tábuas e da vara, que vem da parede do caixote.

| Asset (id do jogo) | Medidas (propostas) | Triângulos | O que precisa ler |
|---|---|---|---|
| `crate` | 0,8 × 0,8 × 0,84 (com tampa); corpo 0,8 × 0,8 × 0,8 | 80–200 | caixa de madeira com tampa separada; interior visível quando a tampa sai |
| `bottle` | Ø 0,12 × 0,32, 8 lados | 60–150 | frasco de vidro verde transparente; gargalo com boca aberta; rolha separada |
| `torn_map` | corpo 0,32 × 0,24 × 0,003; `PART_ROLLED` Ø até 0,022 × comprimento até 0,18 | 20–80 | folha de papel com borda rasgada, sem desenho; versão enrolada para dentro da garrafa |
| `shard_of_glass_s` | pilha de 2 a 4 cacos, no conjunto até 0,25 × 0,2 × 0,04 | 60–200 | lascas de vidro, de pontas e arestas vivas, numa só malha |
| `plank` | comprimento **até 0,8** × 0,2 × 0,05 | 40–120 | tábua reta, pontas quadradas (é o que sobra de um caixote quebrado) |
| `stake` | comprimento **até 0,8** × Ø 0,07 | 40–120 | vara de madeira, uma ponta afiada, outra cortada reta (é o que sobra de um caixote quebrado) |

`plank` e `stake` têm no máximo 0,8 m porque saem de um caixote de parede 0,8 m: uma tábua de 1,1 m não sai dele.

### Fatos do jogo que valem para a geometria

**`crate`** (`tools/decision_study/content/study_island.json`: `crate`, parte `body`, forma `box`, material `wood`, tamanho M, `closed: true`; `breaks: true`):
- é **caixa fechada** no estado de partida: a tampa é uma peça separada que sai e entra. Fechado = tampa no lugar; aberto = tampa fora.
- **não guarda água**: não modele `PART_FILL_WATER`. O desenho da prancha 15 mostra água no caixote; isso está errado para o jogo, e a derivação de vasilha do caixote também é um erro do conteúdo (`liquid_container`, não corrigido aqui).
- quando quebra, **não vira um asset de caixote quebrado**: vira `plank` e `stake` (transformação `break_crate`); o dano de madeira do próprio caixote é de cor e de rachadura, por shader.

**`bottle`** (`study_island.json`: `bottle`, parte `body`, forma `flask`, material `glass`, tamanho S; cor verde; `drinkable`; capacidade de chuva 2):
- o frasco é **transparente** (decidido pelo operador), para o nível da água aparecer.
- quando quebra, **não vira um asset de garrafa quebrada**: vira `shard_of_glass_s` (ver seção 4). Não há peça "3 pedaços" da garrafa no conteúdo.
- conteúdo do frasco: a água (três níveis, pois a capacidade é 2: níveis 0, 1 e 2) e o mapa enrolado dentro dele (ver seções 4 e 8).

**`torn_map`** (`study_island.json`: forma `sheet`, material `paper`, tamanho S; já vem rasgado, com a capacidade de absorver removida).

**`shard_of_glass_s`** é gerado pelo jogo quando a garrafa quebra (teste `tests/headless/breaking_test.gd`, de cacos de forma `shard` em vidro). Não está em `study_island.json`. É um asset próprio, diferente de `broken_mirror` (espelho com moldura, fora deste lote).

**`plank` e `stake`** (`study_island.json`: forma `plate` e forma `rod`, madeira, tamanho M). Saem do caixote quebrado. Atenção: no conteúdo, `stake` e `pole` são iguais (mesma forma e material); aqui `stake` tem uma ponta afiada, proposta da ficha de modelagem (ver seção 11, decisão 4).

## 4. Regras específicas por asset

Todos: função e encaixes conforme a seção 9 das convenções. Abaixo, o que é deste lote.

### `crate`
- **Corpo** (`body`): caixa **aberta no topo**, com paredes e fundo fechados, sem frestas. Paredes com espessura de 0,05 m (interior 0,7 × 0,7 m, fundo a Z = 0,05). Aro superior contínuo em volta. Sem ferragem.
- **Tampa** (`PART_LID`): placa de 0,8 × 0,8 × 0,04 em cima do aro (Z de 0,80 a 0,84), com **lábio** de 0,70 × 0,70 × 0,02 por baixo (Z de 0,78 a 0,80) que entra no interior do aro. Filha de `SOCKET_LID`, com `motion: "lift"`. Pose de repouso: tampa fechada, sobre o aro.
- `SOCKET_LID` na origem do aro: centro XY, Z = 0,80.
- **Interior**: `SOCKET_CONTENT_01..03` no fundo interno (Z = 0,05), espalhados, onde os itens se apoiam. Sem malha de item.
- `ANCHOR_OPEN`: na borda frontal da tampa (+Y), no nível de Z = 0,84, para Wilson puxar. Rotação: +Z para cima, +Y para fora.
- `ANCHOR_GRIP`: lateral, meia altura (Z = 0,4), face +X; +Y para a face de trabalho.
- `ANCHOR_HIT`: face +Y, meia altura, normal +Y (é onde o golpe pousa).
- **Não modelar**: cadeado, trava (`PART_LATCH`), cantoneiras e pregos (a prancha 15 mostra; o jogo não tem o estado "trancado"), tábuas soltas, caixote rachado ou molhado.

### `bottle`
- **Corpo** (`body`): frasco de 8 lados, base plana, corpo de Ø 0,12 até Z = 0,25, gargalo de Ø 0,04 externo e 0,025 interno de Z = 0,25 até 0,32. Parede de vidro com espessura (0,004 m), fundo fechado. **Boca aberta** no topo do gargalo: é uma abertura normal, não um furo na parede. Com a rolha fora, o frasco continua fechado nas paredes e no fundo.
- **Rolha** (`PART_LID`): cabeça de Ø 0,03 e altura 0,03 (Z de 0,32 a 0,35), com haste de Ø 0,025 que desce até Z = 0,29 dentro do gargalo, filha de `SOCKET_LID` na boca (Z = 0,32). `motion: "lift"`. Pose de repouso: rolha na boca. **O Ø da haste da rolha e o Ø interno do gargalo são o mesmo número**, ver seção 8.
- **Nível da água** (`SOCKET_CONTENT` e `SOCKET_CONTENT_FULL`). A capacidade do jogo é 2, o que dá três níveis: 0 (vazio), 1 (meio), 2 (cheio):
  - `SOCKET_CONTENT` no fundo interno, Z = 0,02;
  - `SOCKET_CONTENT_FULL` no nível cheio, Z = 0,20 (início do ombro);
  - `PART_FILL_WATER_HALF`: água do fundo até Z = 0,11 (nível 1);
  - `PART_FILL_WATER`: água do fundo até Z = 0,20 (nível 2).
  - Nível 0: as duas partes escondidas.
  - Água em `mat_water`, nunca branca.
- **Mapa dentro do frasco**: o mapa entra pela boca **enrolado**. A versão enrolada é `PART_ROLLED` de `torn_map` (seção 4 de `torn_map`), que assenta em `SOCKET_CONTENT`, no fundo. Ele fica entre Z = 0,02 e Z = 0,20, abaixo do gargalo (Z = 0,25) e da haste da rolha (Z = 0,29). Ver seção 8.
- `ANCHOR_GRIP`: meia altura do corpo (Z = 0,12), face +Y; +Z para cima, na direção do gargalo.
- **Não modelar**: a garrafa marrom opaca da prancha 15 (o jogo tem só a verde), os três pedaços de garrafa quebrada (vira `shard_of_glass_s`), rachadura e desgaste (shader).

### `torn_map`
- **Duas malhas**, no mesmo asset:
  - `body`: placa plana de contorno irregular (0,32 × 0,24 × 0,003), com bordas rasgadas **no próprio contorno**. Sempre visível fora da garrafa.
  - `PART_ROLLED`: a mesma folha enrolada num cilindro de Ø até 0,022 m e comprimento até 0,18 m, filha da raiz. Escondida fora da garrafa; mostrada só quando o mapa está dentro dela.
- Sem `PART_TORN`: o jogo só tem o mapa já rasgado.
- **Sem desenho**: nem decalque, nem textura, nem UV. A cor é só `mat_paper`, nas duas malhas. (A ficha de modelagem propôs um decalque; ver seção 11, decisão 5.)
- `ANCHOR_GRIP`: centro da face de cima do `body`, +Z para cima (normal).

### `shard_of_glass_s`
- Pilha de **2 a 4 cacos** (o jogo quebra em 2–4 peças), cada caco uma malha de faces planas e arestas vivas, com faces de quebra diferentes. Tudo numa malha só, num único asset. Cor verde, como o frasco.
- Os cacos **não precisam refazer a garrafa**: é um punhado, como na prancha 15 ("Shards"). Não tente montar o frasco.
- Nenhum caco maior que 0,14 × 0,09 m.
- `ANCHOR_GRIP`: face plana do maior caco, +Z para cima (normal).
- Sem `PART_*`: a pilha é um asset único.

### `plank`
- Tábua de comprimento **até 0,8 m** (proposta 0,8), largura 0,2 e espessura 0,05 m, pontas **quadradas** (o `_b` da ficha, com ponta quebrada, não existe no jogo como id).
- `SOCKET_ATTACHMENT_01` e `_02` nas pontas, sobre a face de cima, +Z = normal (sobre a tábua).
- `ANCHOR_GRIP`: centro da face de cima, +Z ao longo do comprimento, até a ponta `_02`.

### `stake`
- Vara de **até 0,8 m** (proposta 0,8), Ø 0,07, uma ponta afiada em pirâmide de 4 faces (a outra cortada reta).
- `ANCHOR_GRIP`: um terço a partir da ponta cortada, +Z na direção da ponta afiada.
- `SOCKET_ATTACHMENT_01`: na ponta cortada, +Z para fora.

## 5. Materiais

Principled BSDF, Metallic 0, uma cor chapada, roughness conforme a tabela. Nomes exatos (o jogo troca os materiais pelo nome, para estados por shader). No máximo 3 por asset.

Os valores são **propostas**; o Base Color do Blender via `bpy` é **linear**: use a coluna linear.

| Slot | Uso | sRGB | Linear (R, G, B) | Roughness |
|---|---|---|---|---|
| `mat_wood` | caixote (corpo e tampa), `plank`, `stake` | `#B08048` | 0.434, 0.216, 0.065 | 0,85 |
| `mat_glass` | `bottle` (corpo e gargalo), `shard_of_glass_s` | `#5E9E56` | 0.112, 0.342, 0.093 | 0,10 |
| `mat_cork` | rolha da `bottle` | `#C49A6C` | 0.552, 0.323, 0.150 | 0,85 |
| `mat_water` | água da `bottle` | `#8FCBE0` | 0.275, 0.597, 0.745 | 0,15 |
| `mat_paper` | `torn_map` (corpo e `PART_ROLLED`) | `#E8D8A8` | 0.807, 0.687, 0.392 | 0,90 |

- `mat_wood` é o mesmo slot da família de madeira já proposta no lote de coco (mesma cor), para o caixote e as tábuas combinarem.
- `mat_glass` é **transparente** só na `bottle`: alfa 0,45 no material (proposta). Em `shard_of_glass_s` ele é opaco (alfa 1). O alfa é do material daquele asset, não do slot.
- Cor da rolha e da madeira não devem ser iguais na lineup: a rolha é mais clara.
- O mesmo nome com duas cores (`mat_glass`, nos dois assets) é intencional; cada GLB leva a sua cor. No script, não deixe o Blender criar `mat_glass.001`.

## 6. Nomes e hierarquia

Um `.blend` por asset. Dentro dele:

```text
coleção ASSET_crate
└─ crate                   Empty (raiz), mesmo nome do asset
   ├─ body                 malha (caixa aberta no topo)
   ├─ SOCKET_LID           Empty, origem no aro superior
   │  └─ PART_LID          malha (tampa com lábio)
   ├─ SOCKET_CONTENT_01..03  Empties
   ├─ ANCHOR_GRIP          Empty
   ├─ ANCHOR_HIT           Empty
   └─ ANCHOR_OPEN          Empty

coleção ASSET_bottle
└─ bottle                  Empty (raiz)
   ├─ body                 malha (frasco de vidro)
   ├─ SOCKET_LID           Empty, boca do gargalo
   │  └─ PART_LID          malha (rolha)
   ├─ SOCKET_CONTENT       Empty
   ├─ SOCKET_CONTENT_FULL  Empty
   ├─ PART_FILL_WATER_HALF malha
   ├─ PART_FILL_WATER      malha
   └─ ANCHOR_GRIP          Empty

coleção ASSET_torn_map
└─ torn_map                Empty (raiz)
   ├─ body                 malha (folha plana)
   ├─ PART_ROLLED          malha (folha enrolada; escondida fora da garrafa)
   └─ ANCHOR_GRIP          Empty
```

Os demais assets têm uma malha (`shard_of_glass_s`), ou um corpo com sockets de fixação (`plank`, `stake`). Nomes em `snake_case` inglês; o nome nunca diz estado. Os nomes do jogo são os ids acima, não os do catálogo (`ship_crate`, `bottle_jar`, `plank_wood`), que não são usados aqui.

## 7. Anchors e sockets (resumo)

| Asset | Obrigatórios |
|---|---|
| `crate` | `SOCKET_LID` > `PART_LID`; `SOCKET_CONTENT_01..03`; `ANCHOR_GRIP`, `ANCHOR_HIT`, `ANCHOR_OPEN` |
| `bottle` | `SOCKET_LID` > `PART_LID`; `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`; `PART_FILL_WATER_HALF`, `PART_FILL_WATER`; `ANCHOR_GRIP` |
| `torn_map` | `PART_ROLLED`; `ANCHOR_GRIP` |
| `shard_of_glass_s` | `ANCHOR_GRIP` |
| `plank` | `SOCKET_ATTACHMENT_01`, `SOCKET_ATTACHMENT_02`, `ANCHOR_GRIP` |
| `stake` | `SOCKET_ATTACHMENT_01`, `ANCHOR_GRIP` |

Orientação de cada Empty: seção 2 das convenções (`ANCHOR_*` e `SOCKET_*`). O eixo das peças móveis é sempre o X local do socket; não gire o socket para mudar o eixo, gire a peça.

## 8. Faces que se encaixam (verificação numérica)

Regra geral: seção 9, item 5 das convenções. Pares deste lote:

| Par | Face que casa | Valor comum | Como verificar |
|---|---|---|---|
| `crate` `PART_LID` (lábio) ↔ `crate` `body` (aro interno) | lábio 0,70 × 0,70 ↔ interior do aro 0,70 × 0,70 | 0,70 m | compare os dois nós, lendo a geometria de cada um; mesmo asset, dois objetos |
| `bottle` `PART_LID` (haste) ↔ `bottle` `body` (interior do gargalo) | haste Ø 0,025 ↔ Ø interno 0,025 | 0,025 m | compare os dois nós numericamente, no plano de contato |
| `torn_map` `PART_ROLLED` ↔ `bottle` `body` (gargalo) | Ø do enrolado ≤ 0,022 < Ø interno 0,025; topo do enrolado ≤ Z 0,25 (base do gargalo), abaixo da haste (Z 0,29) | 0,022 m / 0,25 m | leia o `PART_ROLLED` do `torn_map` e o `body` da `bottle` no arquivo gerado; compare o Ø máximo e a altura máxima com a garrafa |

Os números comuns estão escritos uma vez no script (uma constante por par, usada nos dois objetos). A checagem lê os dois objetos do arquivo gerado, não mede um contra ele mesmo.

Sem encaixe a verificar: `shard_of_glass_s` (pilha, não remonta), `plank` ↔ `stake` (não casam; são peças separadas do caixote).

## 9. Entregas

Pasta, dentro do repositório: `assets/_inbox/crate/` (o arquivo `assets/_inbox/.gdignore` já existe; mantenha-o).

```text
assets/_inbox/crate/
├─ generate_crate.py       script bpy que gera tudo do zero
├─ blend/<asset>.blend     6 arquivos
├─ glb/<asset>.glb         6 arquivos
├─ previews/lineup_color.png
├─ previews/lineup_gray.png
├─ previews/lineup_small_color.png
├─ previews/lineup_small_gray.png
└─ NOTES.md                versão do Blender; triângulos, medidas, materiais e anchors por asset; checklist verificado; o que ficou pendente
```

**Só imagens de lineup**: não entregue um preview por asset.

**Script** (Blender 5.2.1 LTS; se usar outra versão, diga):
- Determinístico: mesma entrada, mesma geometria. Semente fixa por asset com `random.Random("crate")` etc.; não use `hash()` nem hora do sistema.
- Roda em modo background (`blender --background --python generate_crate.py`), começa cada asset de uma cena vazia e não depende de seleção prévia.
- Só apaga o que ele mesmo criou.

**Export GLB** (um por asset, só a coleção do asset):

```python
bpy.ops.export_scene.gltf(
    filepath=path, export_format="GLB", use_selection=True,
    export_yup=True, export_extras=True, export_apply=True,
    export_animations=False, export_cameras=False, export_lights=False,
)
```

**Previews** (renderizados de verdade, e olhados antes de entregar):
- Câmera **ortográfica** 3/4: azimute 45° (vendo a frente +Y e o lado +X), elevação 35°. Direção do alvo até a câmera: `(sin45·cos35, cos45·cos35, sin35)`.
- 1280 × 720, chão cor de areia (`#D1BFA3`), um sol e uma luz de preenchimento suave, a mesma iluminação em todos.
- `lineup_*`: os 6 juntos, **na mesma escala**, com um boneco cinza de 1,7 m ao lado.
- `lineup_small_*`: `bottle` com a rolha fora e a água cheia, `shard_of_glass_s`, `torn_map` (corpo e enrolado) e uma `plank` ao lado de uma `stake`, mais de perto e na mesma escala entre si; inclua uma `bottle` com a rolha no lugar e uma com a rolha fora.
- `_gray` = tons de cinza (luminância) da imagem colorida.

## 10. Checklist de aceite

Regras gerais, item 11: no `NOTES.md`, para **cada item**, diga se foi verificado, **como** e o resultado. Item não verificado fica marcado como não verificado.

- [ ] 6 `.blend` e 6 `.glb`, com os nomes exatos, e o script que os recria.
- [ ] Rodar o script duas vezes dá as mesmas medidas e contagens.
- [ ] Medidas (±15%) e triângulos dentro da faixa; `plank` e `stake` com no máximo 0,8 m.
- [ ] Origem no centro do contato com o chão, conferida por número (seção 2).
- [ ] Flat shading, normais para fora, sem faces soltas, sem textura ou UV.
- [ ] Só os materiais da seção 5; no máximo 3 por asset (`bottle` usa 3).
- [ ] Todos os anchors e sockets da seção 7, com nome, posição e rotação certos.
- [ ] Esconder `PART_LID`, `PART_FILL_*` ou `PART_ROLLED` não deixa buraco nas paredes nem no fundo.
- [ ] Encaixes da seção 8 conferidos numericamente, entre os nós indicados, incluindo o enrolado do mapa contra o gargalo e a haste da rolha.
- [ ] Interior do `crate` e da `bottle` visível na câmera de jogo.
- [ ] Nenhum sufixo proibido nem `.001`; nada além do asset no GLB.
- [ ] Na lineup em cinza: `crate` e `bottle` lêem-se como recipientes; `shard_of_glass_s` não se confunde com `plank`.

## 11. Decisões a confirmar pelo operador

Antes de modelar, responda ao plano. Minhas escolhas, com o padrão que estou usando:

1. **Variantes**: o jogo tem um id para cada asset. Não modelo `_a`/`_b` aqui. Confirme.
2. **Cacos da garrafa**: o asset é `shard_of_glass_s`, gerado pelo jogo na quebra da garrafa (`tests/headless/breaking_test.gd`), verde, como o frasco. `broken_mirror` **fica fora deste lote**: é espelho, outro objeto. Confirme.
3. **Mapa dentro da garrafa**: a folha plana (0,32 × 0,24) não passa pela boca de Ø 0,025. Acrescentei a versão enrolada `PART_ROLLED` (Ø até 0,022, comprimento até 0,18) no próprio `torn_map`, mostrada só dentro da garrafa. Confirme que o jogo precisa dela, e de que tamanho.
4. **`stake`**: no conteúdo é igual a `pole` (mesma forma e material). Estou modelando uma ponta afiada, da ficha. Confirme se `stake` deve ser igual a `pole` (então a ponta afiada sai).
5. **Desenho do mapa**: sem desenho (padrão). A ficha propôs decalque, que conflita com "sem textura". Confirme.
6. **Crate sem cadeado e sem cantoneira**: o jogo não tem estado "trancado" nem ferragem. Padrão: não modelar.
7. **Tampa do caixote e rolha da garrafa** como peças separadas, com a tampa levantando (não girando). Padrão: sim, conforme a ficha.
8. **Garrafa sem estado "fechado" no conteúdo**: o frasco não tem flag de fechado no jogo; a rolha é mantida por causa da ficha e da prancha 15. Confirme.

## 12. Limites

- **Git:** crie a branch `art/lote-caixote` a partir do `main`, faça commit e push só de `assets/_inbox/`. **Não** abra PR, não faça merge e não altere código, conteúdo ou documentos.
- Sem animações, rig ou formas de colisão.
- Sem caixote quebrado, tábua ou garrafa quebrada além dos cacos e das tábuas deste brief; sem cadeado; sem caixote molhado ou rachado (shader).
- Não baixe modelos ou texturas de terceiros.
- Se você não puder rodar o Blender, entregue o script na mesma branch e diga claramente que não foi executado.

## 13. Imagens para olhar (`docs/art/reference/`)

Mostram a intenção de forma; **este texto vale mais** que a imagem, e tamanhos e quantidades escritos nelas não valem.

| Arquivo | Olhar | Ignorar |
|---|---|---|
| `15/REFERENCE_15_BOTTLE_AND_CRATE.png` | garrafa verde e forma, boca aberta, rolha; caixote com tampa separada, aro e interior; cacos pequenos | água no caixote; cadeado e estado "trancado"; garrafa marrom; "3 pedaços"; vista explodida; "cracked", "soaked" |
| `16/REFERENCE_16_MATERIALS_AND_STATES.png` | cor de `Wood`, `Paper` e `Glass` na coluna "Dry" | azul do vidro (a garrafa é verde); colunas de estado |
| `03/INDIVIDUAL_03_CRATE.png` | proporção e tábuas do caixote | cantoneiras, pregos, diagonal |
| `10/REFERENCE_10_STORAGE_CONTAINERS.png` | recipiente com abertura reconhecível e tampa grossa | alças e enfeite |
