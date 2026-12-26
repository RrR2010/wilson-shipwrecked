Status: OPEN (draft)

# Brief: lote 2, família do coco e coqueiro (19 assets)

Você vai modelar em Blender, para um jogo, os cocos, o que sai deles e as palmeiras. Este documento basta: não é preciso conhecer o projeto. Onde algo não estiver dito e mudar o resultado, **pergunte antes**.

**Antes de modelar:** responda com um plano curto (o que entendeu de cada tipo, dúvidas, o que pretende mudar) e **espere o OK do operador**.

## 1. O jogo e o estilo

Um náufrago, Wilson (adulto, 1,7 m), vive sozinho numa pequena ilha tropical, vista como um diorama em miniatura, de cima e de lado (câmera a 32–38° de elevação). Cocos caem no nível dele para pegar, abrir, beber e comer; a palmeira é o marco vertical da ilha.

- Low-poly agressivo, **não** voxel. Poucas formas grandes, facetas largas.
- Silhuetas assimétricas e legíveis de longe. Folhas **grandes, poucas, com recortes grandes**.
- **Flat shading.** Cores chapadas. **Sem textura, sem UV, sem vertex color.**
- Evitar: esfera ou icosfera lisa; bevel e subdivisão; folíolos finos um a um; nervuras; ruído nos vértices como forma de variar; montes de triângulos pequenos.
- Variantes `_a _b _c` devem ter **silhuetas diferentes**, não a mesma forma escalada ou girada. Exceções ditas na seção 3 (coco seco).

## 2. Escala, eixos e origem

- 1 unidade Blender = **1 m**. +Z para cima, **+Y é a frente**, +X é a direita.
- Origem de cada asset no **centro do contato com o chão**; o ponto mais baixo em Z = 0. Cada peça na pose natural de repouso.
- **Verifique numericamente**, por asset: os vértices de contato são os com Z ≤ 0,002 m; o centro da caixa XY deles fica a no máximo 0,005 m de (0, 0). Isso vale para o **contato**, não para a caixa do asset inteiro (numa palmeira inclinada a origem é o centro da base do tronco, não o centro da copa).
- Transforms das malhas aplicados (escala 1, sem escala negativa). A raiz fica em posição (0,0,0), rotação zero.

## 3. Os modelos

Medidas em metros: **X × Y × Z** (largura × profundidade × altura); podem variar ±15% entre variantes, menos a altura das palmeiras adultas. O coco é **maior que o real** de propósito.

| Asset | Medidas | Triângulos | O que precisa ler |
|---|---|---|---|
| `green_coconut_a`, `_b` | Ø 0,28 | 60–160 | coco verde inteiro, cerca de 40 facetas como no R13; pedúnculo marrom (tampinha) no topo, parte do corpo, não sai |
| `dry_coconut_a`, `_b` | Ø 0,28 | 60–160 | o mesmo fruto envelhecido: **mesma malha** do verde de mesma letra, casca marrom |
| `coconut_half_a`, `_b` | 0,28 × 0,28 × 0,14 | 80–240 | tigela: casca verde, aro da casca bege, aro grosso de polpa branca, água azul-clara |
| `dry_coconut_half_a`, `_b` | idem | 80–240 | casca marrom, **polpa mais grossa** (aro branco ~1,5× o da verde), **sem água** |
| `husk_cup_a` | Ø 0,16 × 0,18 | 60–200 | copo alto de casca marrom; **não** pode parecer uma metade de coco |
| `coconut_palm_a`, `_b`, `_c` | altura **4,5**; copa Ø 3–3,5; tronco Ø 0,40 na base, 0,25 no topo | 600–2.000 | `_a` reta, `_b` inclinada, `_c` curva; tronco de 6 lados em anéis; 5–7 folhas largas |
| `frond_palm_a` | igual à palmeira | 600–2.000 | palmeira sem coco, **copa mais cheia** (7 folhas) e sem o vão da frente |
| `young_palm_a`, `_b` | altura 1,6 | 300–900 | muda: caule fino, 4–5 folhas, **miolo claro visível** (é o que se colhe a machado) |
| `palm_frond_a`, `_b` | 1,2 × 0,45 × 0,08 | 80–300 | folha caída, deitada, com talo e recortes grandes; comprimento em X |
| `palm_heart_a` | Ø 0,08 × 0,25 de comprimento, deitado | 40–150 | palmito marfim, camadas em 2 tons |
| `thatch_bundle_a` | 0,7 × 0,35 × 0,25 | 100–400 | feixe de folhas secas cor de palha, amarrado no meio |

Regras por família:

**Cocos e metades**
- Abrir um coco (verde ou seco) dá **duas metades**. O plano de corte passa no equador, levemente inclinado. O contorno do corte é **o mesmo** nas variantes `_a` e `_b`, para que duas metades quaisquer da mesma cor se encaixem e refaçam o coco.
- A metade assenta com a boca para cima, base um pouco achatada. As metades não têm o pedúnculo.
- `coconut_half`: a polpa é um nó separado, `PART_PULP`, e a água outro, `PART_FILL_WATER` (disco azul-claro, logo abaixo do aro). O jogo tem só **com água** e **sem água** (beber esconde o disco); não há meio cheio.
- Escondendo `PART_PULP` e `PART_FILL_WATER`, o `body` continua sendo uma tigela fechada, **sem buraco**: modele a parede interna da casca sob a polpa.
- Coco verde → seco é uma troca de cor feita pelo jogo e, no fim, a troca pelo asset `dry_coconut`. Não modele estágios intermediários.

**Palmeiras**
- **Não modele cocos na árvore.** O jogo pendura o asset do coco nos anchors (até 3).
- Cada folha é um nó separado, `PART_FROND_01..n`, com pivô na base (seção 5). Escondendo qualquer folha, ou todas, o topo do tronco continua fechado: sem buraco.
- A folha da copa e a `palm_frond` caída têm o **mesmo desenho**; a da copa é maior (o que a copa de Ø 3–3,5 pedir).
- Cocos visíveis: anchors 0,4–0,6 m **abaixo** da inserção das folhas, fora do tronco, no lado +Y e nas laterais, e um **vão na copa em +Y** (nenhuma folha descendo ali). Teste com cocos provisórios: na câmera ortográfica a 32° e a 38° de elevação, olhando de +Y, pelo menos 2 dos 3 cocos aparecem **mais da metade**. Meça (por exemplo com raycast dos vértices do coco até a câmera), não só olhe.
- A muda não solta folhas no jogo (a colheita troca a muda inteira pelo palmito; não há toco), mas as folhas dela seguem a mesma estrutura de nós.

## 4. Materiais

Principled BSDF, Metallic 0, uma cor chapada. Nomes exatos (o jogo troca os materiais pelo nome, para efeitos como molhado, podre e maturação). No máximo 3 por asset; **exceção:** `coconut_half` usa 4.

Os valores são **propostas**, tirados das pranchas; o projeto ainda não tem paleta numérica oficial. O Base Color do Blender via `bpy` é **linear**: use a coluna linear.

| Slot | Uso | sRGB | Linear (R, G, B) | Roughness |
|---|---|---|---|---|
| `mat_husk` (verde) | casca do `green_coconut` e da `coconut_half` | `#8FA52F` | 0.275, 0.376, 0.028 | 0,85 |
| `mat_husk` (marrom) | casca de `dry_coconut`, `dry_coconut_half`, `husk_cup`; pedúnculo (ver abaixo) | `#96663A` | 0.305, 0.133, 0.042 | 0,85 |
| `mat_husk_rim` | aro da casca cortada; interior do `husk_cup` | `#C69A5C` | 0.565, 0.323, 0.107 | 0,85 |
| `mat_flesh` | polpa do coco | `#F2EADF` | 0.888, 0.823, 0.738 | 0,60 |
| `mat_flesh` (palmito) | `palm_heart`, miolo da muda | `#EFE3C2` | 0.863, 0.768, 0.539 | 0,60 |
| `mat_flesh_shade` | segundo tom do palmito | `#CFA255` | 0.624, 0.361, 0.091 | 0,60 |
| `mat_water` | água | `#8FCBE0` | 0.275, 0.597, 0.745 | 0,15 |
| `mat_wood` | tronco das palmeiras | `#B08048` | 0.434, 0.216, 0.065 | 0,85 |
| `mat_leaf` | folhas | `#5E8A2A` | 0.112, 0.254, 0.023 | 0,80 |
| `mat_leaf_light` | talo e segundo tom das folhas | `#80A238` | 0.216, 0.361, 0.040 | 0,80 |
| `mat_leaf_straw` | feixe de palha | `#CFA255` | 0.624, 0.361, 0.091 | 0,85 |
| `mat_fiber` | amarra do feixe | `#9C7A45` | 0.332, 0.195, 0.060 | 0,85 |

- O mesmo nome com duas cores (`mat_husk`, `mat_flesh`) é intencional: cada GLB leva a sua cor. No script, cuide para o Blender não criar `mat_husk.001`.
- Pedúnculo do coco: marrom `#B58543` (linear 0.462, 0.235, 0.056) no slot `mat_husk_rim`, nos dois cocos.

Referência de fundo para contraste: areia `#D1BFA3` (0.638, 0.521, 0.366).

## 5. Nomes e hierarquia

Um `.blend` por asset. Dentro dele:

```text
coleção ASSET_coconut_half_a
└─ coconut_half_a          Empty (raiz), mesmo nome do asset
   ├─ body                 malha (casca)
   ├─ PART_PULP            malha
   ├─ PART_FILL_WATER      malha
   ├─ ANCHOR_GRIP          Empty
   ├─ SOCKET_CONTENT       Empty
   └─ SOCKET_CONTENT_FULL  Empty

coleção ASSET_coconut_palm_a
└─ coconut_palm_a              Empty (raiz)
   ├─ body                     malha (tronco, fechado no topo)
   ├─ SOCKET_ATTACHMENT_01     Empty na base da folha 1
   │  └─ PART_FROND_01         malha; origem = o socket
   ├─ …                        um socket e uma folha por folha
   ├─ ANCHOR_FRUIT_01..03      Empties
   └─ ANCHOR_APPROACH          Empty
```

- Folhas: o `SOCKET_ATTACHMENT_NN` é girado **só em Z**, com o +Y apontando ao longo da folha, para fora; a `PART_FROND_NN` é filha dele, com transform local zero. Assim o X local é o eixo em que a folha dobra. Sem animação.
- Nomes em `snake_case` inglês. O nome nunca diz estado (nada de `wet_`, `broken_`).
- **Proibido** terminar qualquer nome (objeto, malha, material) com `-`, `_` ou `$` seguido de: `col, convcol, colonly, convcolonly, rigid, navmesh, occ, occonly, vehicle, wheel, noimp, alpha, vcol, loop, cycle` (`loop` e `cycle` nem sem separador). A engine interpreta esses sufixos e muda o objeto.
- Nenhum nome com `.001`. Sem câmeras, luzes, chão, cocos provisórios ou boneco de escala dentro da coleção do asset.

## 6. Anchors (pontos de ancoragem)

São Empties (Plain Axes), escala 1, filhos da raiz (ou da peça que os carrega). O código do jogo os usa para saber onde Wilson segura, bate, para etc. A orientação importa. "Rotação 0" = +Z para cima, +Y para a frente.

| Nome | Onde | Rotação |
|---|---|---|
| `ANCHOR_GRIP` | centro da pegada da mão. +Z do Empty aponta para a ponta útil, +Y para a face de trabalho; sem ponta útil, rotação 0 | ver tabela abaixo |
| `ANCHOR_HIT` | superfície onde o golpe acontece; +Z = normal dela | conforme a normal |
| `ANCHOR_CARRY` | ponto preso no bico de uma ave (o pedúnculo) | 0 |
| `SOCKET_CONTENT` | fundo da cavidade | 0 |
| `SOCKET_CONTENT_FULL` | centro do nível cheio de água | 0 |
| `ANCHOR_FRUIT_01..03` | ponto onde o pedúnculo do coco prende; +Z = do pedúnculo para o fruto, afastando do tronco. O centro do coco fica a 0,14 m desse ponto ao longo do +Z, sem atravessar o tronco | conforme o lado |
| `ANCHOR_DROP_01..03` | no chão (Z = 0), num raio de 1–1,5 m do tronco, onde a folha caída aparece | 0 |
| `ANCHOR_APPROACH` | no chão (Z = 0), onde Wilson para, ~0,5 m à frente (+Y) da malha baixa (nas palmeiras, do tronco, não da copa) | 0 |
| `SOCKET_ATTACHMENT_01..` | amarração ou base de folha | ver seção 5 (folhas); no feixe e na folha caída, +Z = normal |

| Asset | Anchors obrigatórios |
|---|---|
| `green_coconut_*`, `dry_coconut_*` | `ANCHOR_GRIP`, `ANCHOR_HIT` (no topo do lado, na linha do corte), `ANCHOR_CARRY` |
| `coconut_half_*`, `husk_cup_a` | `ANCHOR_GRIP`, `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`; o `husk_cup_a` também tem `PART_FILL_WATER` |
| `dry_coconut_half_*` | `ANCHOR_GRIP`, `SOCKET_CONTENT`, `PART_PULP` (sem água) |
| `coconut_palm_*` | `ANCHOR_FRUIT_01..03`, `ANCHOR_APPROACH`, sockets das folhas |
| `frond_palm_a` | `ANCHOR_DROP_01..03`, `ANCHOR_APPROACH`, sockets das folhas; **sem** `ANCHOR_FRUIT` |
| `young_palm_*` | `ANCHOR_APPROACH`, `ANCHOR_HIT` (no caule, a ~0,6 m de altura, +Z para +Y), sockets das folhas |
| `palm_frond_*` | `ANCHOR_GRIP` (no talo, +Z apontando para a ponta da folha), `SOCKET_ATTACHMENT_01`, `_02` (perto das duas pontas) |
| `palm_heart_a` | `ANCHOR_GRIP` |
| `thatch_bundle_a` | `ANCHOR_GRIP` (na amarra), `SOCKET_ATTACHMENT_01` |

Se algum asset ganhar uma pegada de duas mãos (`ANCHOR_GRIP` e `ANCHOR_GRIP_02`; nenhum exige, pergunte antes), os dois ficam **simétricos em torno do centro do contato** (origem), conferido por número.

## 7. Entregas

Pasta, dentro do repositório: `assets/_inbox/coconut/` (o arquivo `assets/_inbox/.gdignore` já existe; mantenha-o).

```text
assets/_inbox/coconut/
├─ generate_coconut.py     script bpy que gera tudo do zero
├─ blend/<asset>.blend     19 arquivos
├─ glb/<asset>.glb         19 arquivos
├─ previews/lineup_color.png
├─ previews/lineup_gray.png
├─ previews/lineup_small_color.png
├─ previews/lineup_small_gray.png
└─ NOTES.md                versão do Blender; triângulos, medidas, materiais e anchors por asset; checklist verificado; o que ficou pendente
```

**Só imagens de lineup**: não entregue um preview por asset (pesam no repositório).

**Script** (Blender 5.2.1 LTS; se usar outra versão, diga):
- Determinístico: mesma entrada, mesma geometria. Semente fixa por asset com `random.Random("green_coconut_a")`; não use `hash()` nem hora do sistema.
- Roda em modo background (`blender --background --python generate_coconut.py`), começa cada asset de uma cena vazia e não depende de seleção ou objeto ativo prévios.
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
- 1280 × 720, chão cor de areia, um sol e uma luz de preenchimento suave, a mesma iluminação em todos.
- `lineup_*`: os 19 juntos, **na mesma escala**, com um boneco cinza de 1,7 m ao lado. As `coconut_palm` aparecem com cocos provisórios nos anchors.
- `lineup_small_*`: só as peças de mão e as folhas, mais de perto, na mesma escala entre si; inclua uma metade verde com água e outra sem.
- `_gray` = tons de cinza (luminância) da imagem colorida.

## 8. Checklist de aceite

No `NOTES.md`, para **cada item**, diga se foi verificado, **como** (script, medida, olho na imagem) e o resultado. Item não verificado fica marcado como não verificado.

- [ ] 19 `.blend` e 19 `.glb`, com os nomes exatos, e o script que os recria.
- [ ] Rodar o script duas vezes dá as mesmas medidas e contagens.
- [ ] Medidas (±15%) e triângulos dentro da faixa; palmeiras adultas com 4,5 m.
- [ ] Origem no centro do contato com o chão, conferida por número (seção 2).
- [ ] Flat shading, normais para fora, sem faces soltas, sem textura ou UV necessários.
- [ ] Só os materiais da tabela; no máximo 3 por asset (4 em `coconut_half`).
- [ ] Todos os anchors e sockets, com nome, posição e rotação certos.
- [ ] Esconder qualquer `PART_*` não deixa buraco.
- [ ] Nenhum sufixo proibido nem `.001`; nada além do asset no GLB.
- [ ] Duas metades da mesma cor refazem o contorno do coco (conferido juntando-as).
- [ ] 2 dos 3 cocos mais da metade visíveis a 32° e a 38°, nas três `coconut_palm`.
- [ ] Na lineup em cinza e a meio tamanho: coco verde e coco seco se distinguem (se não, diga), metade com e sem água, `husk_cup` e metade de coco não se confundem.
- [ ] Silhuetas das variantes diferentes entre si (menos verde × seco, que são iguais de propósito).

## 9. Limites

- **Git:** crie a branch `art/lote-coco` a partir do `main`, faça commit e push só de `assets/_inbox/`. **Não** abra PR, não faça merge e não altere código, conteúdo ou documentos.
- Sem animações, rig ou formas de colisão.
- Sem pedaços quebrados, folha quebrada, toco, palmeira derrubada ou coco rachado. Molhado, podre, seco, rachado e maturação são feitos pelo jogo.
- Não baixe modelos ou texturas de terceiros.
- Se você não puder rodar o Blender, entregue o script na mesma branch (ou como arquivo) e diga claramente que não foi executado.

## 10. Imagens para olhar (`docs/art/reference/`)

Mostram a intenção de forma; **este texto vale mais** que a imagem, e tamanhos e quantidades escritos nelas não valem.

| Arquivo | Olhar | Ignorar |
|---|---|---|
| `13/REFERENCE_13_COCONUT_FAMILY.png` | quadros 1, 2, 6, 7 (escala), 8 e a borda da metade | água quase branca (use azul); "partly full", "empty shell", "worn" e a quebra em 3 |
| `14/REFERENCE_14_COCONUT_PALM_KIT.png` | quadros 1 (tronco), 2 (folha), 3 e 6 (copa) | alturas 6,5 m; 5 cocos; cocos escondidos pela copa; quadro 5 (derrubada, toco) |
| `16/REFERENCE_16_MATERIALS_AND_STATES.png` | só a **cor** das linhas "Leaf" e "Plant Husk", coluna "Dry" | o resto |
| `02/REFERENCE_02_NATURAL_ISLAND_VOCABULARY.png` | "Palm Sapling" | alturas |
| `09/REFERENCE_09_WILSON_SCALE_INTERACTION.png` | escala de Wilson | |

Não há prancha de palmito: proponha a partir da tabela da seção 3.
