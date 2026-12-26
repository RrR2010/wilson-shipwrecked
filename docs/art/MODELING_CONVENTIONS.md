Status: OPEN (draft)

# Fichas de modelagem: convenções (rascunho, 2026-12-26)

Complementa `ASSET_SPEC.md`, `ASSET_PIPELINE.md` e `FUNCTIONAL_ASSET_FACTORY.md`. Em conflito, eles valem. A consulta ao operador antes de modelar continua obrigatória: a ficha é o "brief" proposto, consultado **por lote**.

## 1. Nomes

- **Tipo** = o que a coisa é, em `snake_case` inglês: `pebble`, `flint_flake`, `flat_rock`.
- **Tipo novo só quando muda o que Wilson pode fazer.** Só aparência = **variante** com sufixo `_a`, `_b`, `_c`.
- **Estado nunca no nome** (`wet_`, `drained_`, `old_`, `green_`). Exceções: peça de geometria trocada dentro do mesmo asset (seção 5) e o par `green_coconut` / `dry_coconut`, que são tipos diferentes por decisão do operador (o que Wilson pode fazer muda).
- Ids existentes são mantidos. Renomes são só **propostas** (fim de `MODELING_SHEETS.md`).
- Arquivo: `<tipo>_<variante>.blend` e `.glb`; coleção `ASSET_<tipo>_<variante>`; raiz = Empty com o mesmo nome do asset.
- Um `.blend` por asset. Nomes de objeto são únicos por `.blend`: dois assets no mesmo arquivo geram `ANCHOR_GRIP.001`. Gerador procedural deve criar/renomear uma cena por exportação.

### Armadilha de sufixos no Godot (verificado)
O Godot trata sufixos de nome na importação, **também com `_`**. Nunca termine nome de objeto, malha ou material com:
`col, convcol, colonly, convcolonly, rigid, navmesh, occ, occonly, vehicle, wheel, noimp, loop, cycle, alpha, vcol` (precedidos de `-`, `_` ou `$`; `loop`/`cycle` sem separador nenhum).
Ex.: `plain_rigid` virou um `RigidBody3D` no teste; `body-col` ganhou um `StaticBody3D`.

## 2. Vocabulário de anchors

Dois prefixos, já estabelecidos no repositório (`SEMANTIC_PREFIXES` em `tools/blender/_workflow_common.py`):

- `SOCKET_*`: onde **outra coisa ou peça** se prende, ou o eixo de uma peça móvel. O carregador de conteúdo **exige** `SOCKET_` nos encaixes de montagem.
- `ANCHOR_*`: onde **um ator** (Wilson, ave) interage, ou um ponto de efeito.

Todos são Empties (Plain Axes), escala 1, filhos da raiz ou da peça que os carrega.

| Nome | Uso | Origem | Orientação (local, no Blender) |
|---|---|---|---|
| `ANCHOR_GRIP` (`_02` p/ 2ª mão) | centro da pegada | já existe | +Z = ao longo do cabo, rumo à ponta útil; +Y = face de trabalho |
| `ANCHOR_APPROACH` | onde Wilson para | já existe | posição basta; ele olha para a raiz |
| `ANCHOR_REACH` | ponto que a mão alcança (conteúdo, fruto) | já existe | livre |
| `ANCHOR_OPEN` | borda que se puxa para abrir | já existe | filho da raiz (`salvage_chest`) |
| `ANCHOR_SIT` | ponto do quadril sobre o assento | já no vocabulário | +Y = para onde Wilson olha; +Z = para cima |
| `ANCHOR_WORK` / `ANCHOR_HIT` | superfície de trabalho / ponto de golpe | já no vocabulário | +Z = normal da superfície |
| `ANCHOR_FRUIT_01..` | onde nasce fruto/coco | já no vocabulário | +Z = para fora do pedúnculo |
| `ANCHOR_GROW_01..` | onde nasce cogumelo etc. sobre o hospedeiro | **novo** | +Z = normal |
| `ANCHOR_DROP_01..` | onde produto caído/trazido aparece no chão (folha, madeira) | **novo** | +Z = cima |
| `ANCHOR_CARRY` | ponto preso no bico de uma ave | já no vocabulário | livre |
| `SOCKET_LID` | **nó da tampa** (eixo de dobradiça ou assento de tampa solta); a tampa é filha dele | já existe (`salvage_chest`) | dobradiça: +X = eixo, rotação positiva abre; solta: sobe em +Z |
| `SOCKET_CONTENT` (`_01..`) | fundo da cavidade / lugar de itens | já existe | +Z = cima |
| `SOCKET_CONTENT_FULL` | nível cheio | **novo** | +Z = cima |
| `SOCKET_HANDLE`, `SOCKET_TOOL_HEAD`, `SOCKET_BINDING` | montagem de ferramenta | já em conteúdo | +Z = eixo do cabo |
| `SOCKET_SUPPORT_01/02`, `SOCKET_COVER_01/02`, `SOCKET_VESSEL_01`, `SOCKET_DECOR_01` | encaixes de projeto | já em conteúdo | +Z = cima; +Y = frente |
| `SOCKET_ATTACHMENT_01..` | amarração genérica | já no vocabulário | +Z = normal |

- Não crie nome específico de objeto quando um papel acima serve.
- "Frente" do asset continua +Y. Não gire a raiz.

## 3. Integração Blender ↔ Godot

**Verificado** em sonda própria (Blender 5.2.1 LTS → GLB com `export_yup` e `export_extras` → Godot 4.7.2 headless):

| Fato | Resultado |
|---|---|
| Empty | vira `Node3D` com o mesmo nome e hierarquia |
| Posição | Blender `(x, y, z)` → Godot `(x, z, -y)`. Frente +Y vira **-Z** (a `forward` do `Node3D`); confere com o `salvage_chest.glb` versionado |
| Rotação do Empty | preservada na conversão (X 90° → X 90°) |
| Custom properties do objeto | `node.get_meta("extras")`, um `Dictionary`; inteiros chegam como float (`3.0`) |
| Filho de malha | hierarquia preservada |
| Sufixos `-col`, `_rigid`, `-noimp` | aplicados pelo importador glTF |

**Não verificado:** manual do Blender (a página respondeu 403); os demais sufixos da lista (vêm da documentação "Node type customization" do Godot, que não afirma explicitamente que valem para glTF); como `.` em nomes é saneado; `export_asset.py` do repositório não foi executado (a sonda usou as mesmas duas flags).

### Peças móveis (sem animação assada)
```text
<raiz>
├─ body
└─ SOCKET_LID           extras: {"motion":"hinge","axis":"x","min_deg":0,"max_deg":105}  |  {"motion":"lift"}
   └─ PART_LID          malha; pivô = o próprio SOCKET
      └─ ANCHOR_GRIP
```
- O Empty do eixo **não é girado**: o eixo é sempre o X local (igual no Blender e no Godot). Para outra direção de dobradiça, gire a peça na modelagem, não os eixos.
- **Extras não são convertidos de eixo.** Grave só `"axis":"x"`; nunca vetores em coordenadas do Blender.
- Peça que o código procura: `PART_<NOME>` (malha). Conteúdo: `PART_FILL_WATER`, `PART_PULP`, `PART_ITEMS`. O código busca por nome (`find_child`, como hoje).
- Custom properties são dicas para a apresentação, nunca regra de jogo.

### Materiais
Slots nomeados por família, `mat_<família>` ou `mat_<família>_<detalhe>` (`mat_flint_edge`, `mat_stone_band`) (`mat_stone`, `mat_flint`, `mat_crystal`, `mat_wood`, `mat_husk`, `mat_flesh`, `mat_leaf`, `mat_fiber`, `mat_cloth`, `mat_leather`, `mat_shell`, `mat_glass`, `mat_brass`, `mat_iron`, `mat_rubber`, `mat_paper`, `mat_water`, `mat_bone`, `mat_feather`, `mat_fungus`, `mat_sand`). O shader de estado troca por esse nome. Ver `VISUAL_STATES.md`.

## 4. Affordance → exigência visual (declarada uma única vez)

As fichas só citam a affordance; o que vale é esta tabela.

| Affordance | Exigência | Anchor / nó |
|---|---|---|
| `graspable` | ponto de pegada claro; M pode exigir duas mãos | `ANCHOR_GRIP` (+`_02`) |
| `throw` (proposta; não há ação no conteúdo) | compacto, legível em voo; sem partes finas | `ANCHOR_GRIP` |
| `impact_surface` | massa romba e reconhecível; cabeça distinta do cabo | `ANCHOR_HIT` na face de golpe |
| `receives_impact` | face superior/frontal onde o golpe pousa | `ANCHOR_HIT` |
| `break` / `split` | peças **já modeladas** (2 a 4), que juntas refazem o contorno; faces internas com material próprio | `PART_PIECE_01..` ou assets resultantes |
| `cutting_edge` | gume fino contínuo, mais claro que o corpo, visível de cima | `ANCHOR_GRIP` oposto ao gume |
| `piercing_tip` | ponta afilada única | — |
| `open` | tampa separada, eixo, curso que não atravessa o corpo | `SOCKET_LID`, `ANCHOR_OPEN` |
| `container` | interior visível da câmera (parede com espessura, fundo) | `SOCKET_CONTENT` |
| `liquid_container` / `drinkable` | nível de conteúdo legível; boca sem furos | `SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`, `PART_FILL_WATER` |
| `edible` | parte comível com cor própria; some ou diminui ao comer | `PART_PULP` / unidades `PART_UNIT_01..` |
| `covering` | chapa larga, borda irregular, cantos amarráveis | `SOCKET_ATTACHMENT_01..04` |
| `structural_member` | longo/plano, grosso o bastante, extremidades claras | `SOCKET_ATTACHMENT_01/02` nas pontas |
| `binding_component` | rolo/feixe; grosso (não são fibras finas) | `ANCHOR_GRIP` |
| `absorbent` | aspecto macio/fibroso; estado por shader | — |
| `sittable` | topo plano (inclinação ≤ 8°), área ≥ 0,45 × 0,40 m, altura 0,40–0,50 m, sem gume | `ANCHOR_SIT`, `ANCHOR_APPROACH` |
| `work_surface` | topo plano horizontal | `ANCHOR_WORK` |
| `stackable` | faces paralelas em cima e embaixo | — |
| `rolls` / `floats` | contorno redondo / linha d'água crível | — |
| `wearable` | cavidade do tamanho da cabeça | `ANCHOR_GRIP` na aba |
| `harvestable` / `growth_substrate` | pontos fixos onde o produto nasce/cai | `ANCHOR_FRUIT_`/`GROW_`/`DROP_` |
| `collect` / gosto (proposta) | marca única e legível de perto e de longe (faixa, furo, brilho) | — |
| `rattles` / `shine` | sem exigência geométrica; brilho = material | — |

## 5. Estado → shader ou geometria

| Estado | Como | Detalhe |
|---|---|---|
| úmido, encharcado | shader | `VISUAL_STATES.md` |
| passado, podre | shader (manchas); partículas opcionais | idem |
| sujo/marcado, ferrugem | shader | idem |
| maturação do coco (verde → seco) | shader (cor) na transição; ao fim vira o tipo `dry_coconut` | mesma malha, asset próprio |
| rachado | shader (linhas) | ver conflito na spec |
| quebrado | **geometria** (pedaços) | |
| aberto / fechado | **geometria** (peça + pivô) | |
| trancado | geometria pequena (`PART_LATCH`) | |
| com água / sem água | **geometria** (`PART_FILL_*`) | água sempre azulada, nunca branca; só mais níveis se o jogo distinguir |
| colhido / comido | **geometria** (esconder `PART_UNIT_n`) | |
| rasgado | **geometria** (`PART_TORN`, alternativa a `PART_BODY`) | silhueta muda |

## 6. Tamanhos e orçamento

O conteúdo define P/M/G (`S/M/L`, volumes 1:4:16) sem metros. Proposta: **S** maior dimensão ≤ 0,35 m; **M** 0,35–1,2 m; **L** > 1,2 m. Wilson = 1,7 m (prancha REFERENCE_09; `SCALE_CAMERA_AND_READABILITY` diz 1,65–1,80). Triângulos: faixas do `VISUAL_GUIDE` (pequeno 20–300; comum 100–1.000; vegetação 300–2.000).

## 7. Modelo de ficha

```text
### <tipo>  [variantes _a _b]   lote: Ln   id atual: <id> (renome proposto: <x>)
Partes: <forma> · <material> · <S/M/L>
Medidas (m): C × L × A
Affordances: <lista; exigências na seção 4>
Específico: <só o que foge da tabela>
Anchors: <lista>
Estados: <shader | geometria>
Referência: <disponível> | FALTA: <o que pedir>
```

## 8. Referências novas (em `docs/art/reference/13..16/`, na `main`)

Cada pasta tem o `.png` e um `.md` com as correções; "written contracts win" e os tamanhos escritos nas pranchas não valem.

| Código | Arquivo | Confiar em | Não confiar em |
|---|---|---|---|
| R13 | `13/REFERENCE_13_COCONUT_FAMILY.png` | formas, borda da metade, coco seco marrom, escala | cheio × parcial × vazio com polpa quando pequeno; "gasto"; quebra em 3 |
| R14 | `14/REFERENCE_14_COCONUT_PALM_KIT.png` | troncos, folhas, 5–7 folhas | alturas escritas (a decidida é 4,5 m); 5 cocos por palmeira (o conteúdo admite 3); cocos quase escondidos pela copa |
| R15 | `15/REFERENCE_15_BOTTLE_AND_CRATE.png` | garrafa, tampa solta do caixote, cadeado | água no caixote; vista explodida (lista de peças inconsistente) |
| R16 | `16/REFERENCE_16_MATERIALS_AND_STATES.png` | cor | formas de gasto/rachado/quebrado (confundem-se); úmido ≈ seco; água em material que não absorve |

## 9. Regras gerais de modelagem (todo asset, todo lote)

Valem para qualquer asset funcional, com ou sem brief de lote. Um brief só acrescenta o que é específico do lote; em conflito, **o brief vale** no que ele diz de forma explícita.

1. **Função antes da forma.** Antes de modelar, pense no que o objeto faz no jogo: onde Wilson o pega, abre, enche, bebe, quebra, guarda e em que se encaixa. Essas funções definem partes, pivôs, anchors e sockets. Se a função não estiver clara, pergunte antes.
2. **Origem** no centro do contato com o chão, com o ponto mais baixo em Z = 0. Confira por número (seção 2 do brief do coco é o modelo: contato com Z ≤ 0,002 m e centro XY a no máximo 0,005 m da origem). Transforms aplicados, escala 1, rotação zero na raiz.
3. **Anchors e sockets** para: como é segurado (`ANCHOR_GRIP`, com `_02` só se houver pegada de duas mãos, simétrica em torno do centro de contato, conferida por número), onde se bate (`ANCHOR_HIT`), onde se apoia ou para (`ANCHOR_APPROACH`, `ANCHOR_SIT`), o que vai dentro (`SOCKET_CONTENT`, `SOCKET_CONTENT_FULL`) e onde se prende (`SOCKET_ATTACHMENT_NN`).
4. **Peças móveis e removíveis** (tampa, rolha, folha, dobradiça) são **nós separados**, com pivô no socket, sem animação assada. Esconder ou remover a peça **não deixa buraco**: o corpo continua fechado onde deveria ser fechado, sem frestas nas paredes ou no fundo.
5. **Faces que se encaixam** (tampa e caixa, rolha e gargalo, metades de um todo, peças de algo quebrado): a face de encaixe é **idêntica** nos dois lados e comparada **numericamente entre os dois assets diferentes** (ou entre os dois nós, quando forem do mesmo asset, lendo a geometria de cada um). Nunca medir uma peça contra ela mesma.
6. **Estados feitos por shader não são modelados**: úmido, encharcado, podre, passado, sujo, ferrugem, gasto, rachado (seção 2 de `VISUAL_STATES.md`). Modela-se só o que muda a silhueta ou a função: quebrado, aberto/fechado, com/sem conteúdo, colhido, rasgado (seção 5 de `VISUAL_STATES.md`).
7. **Interior visível** quando o objeto é recipiente: parede com espessura e fundo, como a câmera de jogo (32–38°) o veria.
8. **Nomes**: `snake_case` inglês; nome nunca diz estado; nada de `.001`; nenhum sufixo proibido (seção 1 deste documento). Um `.blend` e um `.glb` por asset, só com o asset.
9. **Previews**: só imagens de lineup (a lineup do lote, em cor e em cinza), renderizadas de verdade e olhadas antes de entregar. Não entregar preview por asset.
10. **Plano antes de modelar.** Envie um plano curto (o que entendeu de cada tipo, dúvidas, o que pretende mudar) e **espere o OK do operador**.
11. **Checklist no relatório**: cada item do checklist do lote tem resultado e **como** foi verificado (script, medida, olho na imagem). Item não verificado fica marcado como não verificado.

Estas regras são o padrão para qualquer modelador; o brief de cada lote só traz o que é específico dele.
12. **Vida e imperfeição.** O alvo é o nível das imagens de referência: cada peça parece feita à mão, usada e trazida pelo mar. Um sólido liso (caixa, cilindro, esfera) é reprovado. O detalhe vem da geometria: facetas de tamanhos diferentes, leve empeno e afinamento, chanfro de uma face nas arestas, lascas, rachas, tábuas desiguais, amarras e pregos grossos o bastante para se ler de longe, um segundo tom do material em cortes e peças recuadas (até 4 materiais por asset). A imperfeição não altera faces que se encaixam, medidas, anchors nem sockets. Os triângulos de um brief são referência, não teto. Em lote novo, entregue **primeiro uma peça** e espere o OK do operador antes das demais.
