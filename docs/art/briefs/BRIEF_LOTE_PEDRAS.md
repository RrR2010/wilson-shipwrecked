Status: OPEN (draft)

# Brief: lote 1, pedras (16 modelos)

Você vai modelar 16 pedras em Blender para um jogo. Este documento basta: não é preciso conhecer o projeto. Onde algo não estiver dito e mudar o resultado, **pergunte antes**.

**Antes de modelar:** responda com um plano curto (o que entendeu de cada tipo, dúvidas, o que pretende mudar) e **espere o OK do operador**.

## 1. O jogo e o estilo

Um náufrago, Wilson (adulto, 1,7 m), vive sozinho numa pequena ilha tropical, vista como um diorama em miniatura. As pedras servem para bater, arremessar, fazer ferramentas, trabalhar em cima, sentar, marcar lugares e ser admiradas.

- Low-poly agressivo, **não** voxel. Poucas formas grandes, planos largos, 6–20 planos dominantes por pedra.
- Massas convexas irregulares, silhueta assimétrica, **base um pouco achatada** (a pedra assenta no chão).
- **Flat shading.** Cores chapadas. **Sem textura, sem UV, sem vertex color.**
- Evitar: esfera ou icosfera lisa; bevel e subdivisão; pontas em agulha; ruído nos vértices como forma de variar; erosão em miniatura; montes de triângulos pequenos.
- Variantes `_a _b _c` devem ter **silhuetas diferentes**, não a mesma forma escalada ou girada.

## 2. Escala, eixos e origem

- 1 unidade Blender = **1 m**. +Z para cima, **+Y é a frente**, +X é a direita.
- Origem de cada asset no **centro do contato com o chão**; o ponto mais baixo em Z = 0.
- Transforms das malhas aplicados (escala 1, sem escala negativa). A raiz fica em posição (0,0,0), rotação zero.
- Cada pedra na pose natural de repouso.

## 3. Os modelos

Medidas em metros: **X × Y × Z** (largura × profundidade × altura); podem variar ±15% entre variantes.

| Asset | Medidas | Triângulos | O que precisa ler |
|---|---|---|---|
| `pebble_a`, `_b`, `_c` | 0,14 × 0,11 × 0,09 | 20–80 | seixo compacto que cabe na mão, com uma ponta romba de bater em +X; sem partes finas |
| `flint_flake_a`, `_b` | 0,18 × 0,09 × 0,04 | 20–60 | lasca de sílex: **um gume contínuo** no lado +Y, com faceta mais clara visível de cima; dorso rombo em −Y; base reta em −X (onde entra um cabo); ponta rumo a +X |
| `flat_stone_a`, `_b` | 0,55 × 0,45 × 0,14 | 60–200 | placa carregável com as duas mãos; **topo liso e plano** (bancada), base plana (empilha) |
| `flat_rock_a`, `_b` | 1,30 × 0,85 × 0,45 | 100–400 | pedra grande de **sentar**: topo plano (inclinação ≤ 8°) a 0,40–0,50 m, área livre de pelo menos 0,45 × 0,40 m; silhueta fácil de reconhecer |
| `boulder_a`, `_b` | 2,2 × 1,7 × 1,8 | 200–800 | matacão, marco da ilha; **nenhum topo plano baixo** (não pode parecer assento) |
| `boulder_c` | 1,8 × 1,6 × 3,0 | 200–800 | pico alto |
| `curious_stone_a` | 0,13 × 0,10 × 0,09 | 40–150 | **faixa clara larga** atravessando a pedra, lisa e brilhante |
| `curious_stone_b` | idem | 40–150 | **furo passante** grande o bastante para ver através; uma faceta lisa que brilha |
| `curious_stone_c` | idem | 40–150 | **face cristalina de cor viva**, brilhante (não transparente) |
| `mussel_rock_a` | 0,9 × 0,7 × 0,45 | 200–600 | pedra com **5 mexilhões** escuros, cada um um objeto separado que pode sumir sem deixar buraco |

As pedras curiosas têm de se distinguir das outras já a meia resolução.

## 4. Materiais

Principled BSDF, Metallic 0, uma cor chapada. Nomes exatos (o jogo troca os materiais pelo nome, para efeitos como molhado). No máximo 3 por asset.

Os valores são **propostas**, tirados das pranchas; o projeto ainda não tem paleta numérica oficial. O Base Color do Blender via `bpy` é **linear**: use a coluna linear.

| Slot | Uso | sRGB | Linear (R, G, B) | Roughness |
|---|---|---|---|---|
| `mat_stone` | todas as pedras, menos o sílex | `#8F877A` | 0.275, 0.242, 0.195 | 0,85 |
| `mat_flint` | corpo do sílex (cinza-azulado, bem mais escuro) | `#4F575F` | 0.078, 0.095, 0.114 | 0,60 |
| `mat_flint_edge` | faceta do gume | `#93A0A8` | 0.292, 0.352, 0.392 | 0,35 |
| `mat_stone_band` | faixa e facetas brilhantes das pedras curiosas | `#D9CDB4` | 0.694, 0.610, 0.456 | 0,25 |
| `mat_crystal` | face cristalina de `curious_stone_c` | `#3FA7A0` | 0.050, 0.386, 0.352 | 0,15 |
| `mat_shell` | mexilhões | `#24262E` | 0.018, 0.019, 0.027 | 0,40 |

Referência de fundo para contraste: areia `#D1BFA3` (0.638, 0.521, 0.366).

## 5. Nomes e hierarquia

Um `.blend` por asset. Dentro dele:

```text
coleção ASSET_pebble_a
└─ pebble_a            Empty (raiz), mesmo nome do asset
   ├─ body             malha
   ├─ ANCHOR_GRIP      Empty
   └─ ANCHOR_HIT       Empty
```

- Nomes em `snake_case` inglês. O nome nunca diz estado (nada de `wet_`, `broken_`).
- Mexilhões: `PART_UNIT_01` a `PART_UNIT_05`, malhas filhas da raiz.
- **Proibido** terminar qualquer nome (objeto, malha, material) com `-`, `_` ou `$` seguido de: `col, convcol, colonly, convcolonly, rigid, navmesh, occ, occonly, vehicle, wheel, noimp, alpha, vcol, loop, cycle` (`loop` e `cycle` nem sem separador). A engine interpreta esses sufixos e muda o objeto.
- Nenhum nome com `.001`. Sem câmeras, luzes, chão ou boneco de escala dentro da coleção do asset.

## 6. Anchors (pontos de ancoragem)

São Empties (Plain Axes), escala 1, filhos da raiz. O código do jogo os usa para saber onde Wilson segura, bate, senta etc. A orientação importa. "Rotação 0" = +Z para cima, +Y para a frente. "Y +90°" = o +Z do Empty aponta para +X do mundo e o +Y continua +Y.

| Nome | Onde | Rotação |
|---|---|---|
| `ANCHOR_GRIP` | centro da pegada da mão. +Z do Empty aponta para a ponta útil, +Y para a face de trabalho | Y +90° |
| `ANCHOR_GRIP_02` | segunda mão | espelho coerente com a primeira |
| `ANCHOR_HIT` | superfície onde o golpe acontece; +Z = normal dela | conforme a normal |
| `SOCKET_HANDLE` | centro da base reta da lasca (onde entra o cabo); +Z = eixo do cabo, apontando para dentro da lasca | Y +90° |
| `ANCHOR_SIT` | sobre o topo plano, onde fica o quadril, perto da borda +Y; Wilson olha para +Y | 0 |
| `ANCHOR_WORK` | centro da área de trabalho no topo | 0 |
| `ANCHOR_APPROACH` | no chão (Z = 0), onde Wilson para, ~0,5 m à frente (+Y) da malha | 0 |
| `ANCHOR_REACH` | ponto que a mão alcança entre os mexilhões | 0 |

| Asset | Anchors obrigatórios |
|---|---|
| `pebble_*` | `ANCHOR_GRIP`, `ANCHOR_HIT` (ponta +X) |
| `flint_flake_*` | `ANCHOR_GRIP` (no dorso, do lado oposto ao gume), `ANCHOR_HIT` (ponta +X), `SOCKET_HANDLE` |
| `flat_stone_*` | `ANCHOR_GRIP` (lado +X), `ANCHOR_GRIP_02` (lado −X), `ANCHOR_WORK`, `ANCHOR_HIT` (borda da frente, +Z apontando para +Y). Para os dois GRIP, +Z aponta para cima e +Y para a frente |
| `flat_rock_*` | `ANCHOR_SIT`, `ANCHOR_SIT_02` se couber um segundo lugar, `ANCHOR_WORK` (sem sobrepor o assento), `ANCHOR_APPROACH` |
| `boulder_*` | `ANCHOR_APPROACH` |
| `curious_stone_*` | `ANCHOR_GRIP` |
| `mussel_rock_a` | `ANCHOR_APPROACH`, `ANCHOR_REACH` |

## 7. Entregas

Pasta, dentro do repositório: `assets/_inbox/rocks/` (crie se não existir, com um arquivo vazio `assets/_inbox/.gdignore` para a engine não importar os rascunhos).

```text
assets/_inbox/rocks/
├─ generate_rocks.py       script bpy que gera tudo do zero
├─ blend/<asset>.blend     16 arquivos
├─ glb/<asset>.glb         16 arquivos
├─ previews/<asset>_color.png
├─ previews/<asset>_gray.png
├─ previews/lineup_color.png
├─ previews/lineup_gray.png
└─ NOTES.md                versão do Blender, triângulos e medidas por asset, o que ficou pendente
```

**Script** (Blender 5.2.1 LTS; se usar outra versão, diga):
- Determinístico: mesma entrada, mesma geometria. Semente fixa por asset com `random.Random("pebble_a")`; não use `hash()` nem hora do sistema.
- Roda em modo background (`blender --background --python generate_rocks.py`), começa cada asset de uma cena vazia e não depende de seleção ou objeto ativo prévios.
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
- Um por asset em cor e em tons de cinza (luminância).
- `lineup_*`: os 16 juntos, **na mesma escala**, com um boneco cinza de 1,7 m ao lado.

## 8. Checklist de aceite

- [ ] 16 `.blend` e 16 `.glb`, com os nomes exatos, e o script que os recria.
- [ ] Rodar o script duas vezes dá as mesmas medidas e contagens.
- [ ] Medidas (±15%) e triângulos dentro da faixa; ponto mais baixo em Z = 0.
- [ ] Flat shading, normais para fora, sem faces soltas, sem textura ou UV necessários.
- [ ] Só os materiais da tabela; no máximo 3 por asset.
- [ ] Todos os anchors, com nome, posição e rotação certos.
- [ ] Nenhum sufixo proibido nem `.001`; nada além do asset no GLB.
- [ ] `flat_rock`: topo plano a 0,40–0,50 m que lê como assento. `boulder`: não lê como assento.
- [ ] `flint_flake`: o gume aparece na câmera de jogo.
- [ ] Na lineup em cinza e a meio tamanho, cada tipo se reconhece e as três pedras curiosas não se confundem com `pebble`.
- [ ] Silhuetas das variantes diferentes entre si.

## 9. Limites

- **Git:** crie a branch `art/lote-pedras` a partir do `main`, faça commit e push só de `assets/_inbox/`. **Não** abra PR, não faça merge e não altere código, conteúdo ou documentos.
- Sem animações, rig ou formas de colisão.
- Não baixe modelos ou texturas de terceiros.
- Se você não tiver acesso à pasta local ou não puder rodar o Blender, entregue o script na mesma branch (ou como arquivo) e diga claramente que não foi executado.

## 10. Imagens para anexar (`docs/art/reference/`)

Mostram a intenção de forma; **este texto vale mais** que a imagem, e tamanhos escritos nelas não valem.

| Arquivo | Olhar |
|---|---|
| `01/REFERENCE_01_SHAPE_GRAMMAR.png` | quadro 2 "Rocks": faça assim / evite |
| `02/REFERENCE_02_NATURAL_ISLAND_VOCABULARY.png` | quadro 2 "Rock families": Small Stone, Flat Sitting Rock, Large Landmark Rock (ignorar o penhasco) |
| `05/REFERENCE_05_TOOL_GRAMMAR.png` | só a pedra afiada de ferramenta |
| `09/REFERENCE_09_WILSON_SCALE_INTERACTION.png` | escala de Wilson e o sentar na pedra plana |
| `11/REFERENCE_11_WORKSTATIONS_UTILITIES.png` | superfície de pedra plana de trabalho |
| `16/REFERENCE_16_MATERIALS_AND_STATES.png` | só a **cor** das linhas "Stone" e "Flint", coluna "Dry" |

Não há prancha de pedras curiosas nem de pedra com mexilhões: proponha a partir da tabela da seção 3.
