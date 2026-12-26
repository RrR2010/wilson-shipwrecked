Status: OPEN (draft)

# Visual state spec (rascunho para `docs/art/VISUAL_STATES.md`, 2026-12-26)

Escrito em português para revisão; traduzir para inglês ao entrar em `docs/` (AGENTS.md, regra 9). Só apresentação: o domínio entrega **faixas**; nada aqui altera regras de jogo. Pranchas em `docs/art/reference/13..16/`: ver `MODELING_CONVENTIONS.md`, seção 8.

## 1. Princípios

1. Manchas **grandes e macias** (1/4 a 1/2 do objeto), poucas, sobre cores chapadas.
2. **Sem arquivos de textura e sem UV**: ruído procedural em espaço do objeto.
3. A cor muda **por faixa**, não continuamente com o número. Transição de ~0,5 s no código.
4. Faixa que muda uma escolha precisa ler **em tons de cinza** (luminância ≥ 15% de diferença, ou padrão/forma próprios).
5. Se muda a silhueta, é geometria.

## 2. Tratamento por estado e faixa

Valores iniciais, a calibrar. "Valor" multiplica a cor base.

| Estado · faixa | Valor / matiz | Roughness | Padrão |
|---|---|---|---|
| seco | 1,0 | 0,85 | — |
| úmido (≥0,3) | ×0,55 nas manchas (~90% de força), +25% saturação (mais forte que a coluna "Damp" do R16, que não se distingue) | 0,35 | manchas grandes de borda difusa |
| encharcado (≥0,8) | ×0,32 uniforme | 0,12 (reflexo visível) | nenhum; pingos opcionais |
| passado | recolore para amarelo-ocre (R16, R13) | 0,85 | manchas escuras com aro amarelado em ≥50% |
| podre | recolore para marrom escuro (R16, R13) | 0,85 | manchas maiores, ~60%; moscas opcionais |
| sujo | marrom terra, 80% | 0,9 | manchas sem aro |
| ferrugem | laranja-ferrugem | 0,95, sem metálico | manchas sem aro |
| gasto | ×0,9, menos saturação | igual | nenhum |
| fosco (metal) | ×0,85 | 0,7 | — |
| rachado | linhas quase pretas | — | 2–3 linhas tortas, ≥ 2 px na tela |
| maturação do coco | verde → marrom (cor B) | 0,85 | mistura uniforme; meio do caminho manchado; ao fim a entidade é `dry_coconut` (asset próprio, sem água, mais polpa) |
| queimado (futuro) | carvão: valor ×0,25, sem saturação | 0,95 | sobrepõe tudo |

"Secando" não tem visual próprio: volta pelas faixas.

### Quem tem cada estado
- Umidade só em material com `absorbency ≥ 0,05` (`core_composition.json`): **sílex, vidro, ferro, latão e concha não têm** (o R16 desenha neles; ignorar). Pedra e cerâmica têm, mas quase não absorvem.
- Decomposição só em comida e planta. Ferrugem só em ferro.
- Desgaste, decomposição e fechamento ainda não existem no conteúdo (bloco 3 do desenho). Maturação do coco e o tipo `dry_coconut` (decidido) ainda não existem no conteúdo nem em eixo planejado.

### O que aproveitar das pranchas novas
- **R16:** cor por material e faixa. Não a forma: "worn", "cracked" e "broken" se confundem. Regra: **gasto** = só cor, mesma silhueta; **rachado** = linhas, peça inteira; **quebrado** = peças separadas.
- **R16 "Food":** maçã vermelha → amarela → marrom; em cinza, fresca e podre ficam parecidas: manchas são o segundo sinal.
- **R13:** encharcado lê; "gasto" não se distingue do intacto, então não deve mudar escolhas nem ter ícone. Podre escurece a polpa: aplicar em `mat_flesh` e `mat_husk`.
- **R15:** caixote encharcado lê; a rachadura fina quase some (linhas mais grossas).

## 3. Combinação e precedência

```text
1. geometria (quebrado/aberto troca as peças)
2. cor base (maturação, frescor)
3. UMA sobreposição em manchas: queimado > podre/passado > ferrugem > sujo
4. umidade (escurece e dá brilho sobre 2 e 3)
5. rachaduras (por último, para continuarem visíveis)
```
Duas sobreposições em manchas viram ruído, por isso só uma. Encharcado esconde quase tudo em valor; reflexo e linhas continuam. Se "podre + encharcado" precisar ser lido, fica para o balão de ícones (não testado).

## 4. Leitura à distância e em cinza

Sonda (renderer Compatibility; esferas low-poly de pedra, madeira, folha e pano; luminância média):

| Transição | Diferença medida | Leitura |
|---|---|---|
| seco → úmido | 15–19% | lê, no limite |
| seco → encharcado | 65–70% | lê com folga |
| seco → passado (35% de força, sem recolorir) | 1–8% | **não lê**: por isso a regra de recolorir |
| podre (85%) | 7–49% conforme o material | lê pelo padrão; em pedra e pano confunde com sujo |
| rachado | média quase igual | lê de perto; a 1/3 da escala fica fraco |

A sonda não usou câmera ortográfica final, zoom, luz do jogo nem modelos reais, e os valores de "passado/podre" acima (recolorir) **não** foram sondados. Numa altura de visão de ~15 m em 1080p (hipótese), um coco tem ~22 px: só valor e matiz leem.

- Podre × sujo: podre tem aro claro e partículas; sujo não.
- Nunca depender só de matiz (cogumelos, frutas).

## 5. O que continua geometria

Quebrado (`PART_PIECE_n`), aberto/fechado (peça + pivô), trancado (`PART_LATCH`), com/sem água (`PART_FILL_*`), colhido/comido (`PART_UNIT_n`), rasgado (`PART_TORN`), amassado, montagem.

Água sempre azulada (R15), nunca branca (R13): branca se confunde com a polpa. Nível binário onde o jogo é binário (metade do coco); três níveis só na garrafa.

**Transparência:** só a garrafa verde precisa, e é transparente por decisão do operador (slot `mat_glass` com alpha no material; `GeometryInstance3D.transparency` só funciona em Forward+). Alpha no export web não foi testado.

## 6. O que o modelo precisa entregar

- Slots nomeados `mat_<família>` com cor base chapada (o código lê a cor e troca pelo material de shader compartilhado). 1–3 slots.
- **Nenhum UV, textura ou vertex color obrigatório.** Vertex color fica reservado (ex.: máscara de onde suja), sem uso agora.
- Flat shading e normais corretas.
- Coco: `green_coconut` e `dry_coconut` usam a mesma malha e `mat_husk`; a cor seca vem da paleta.
- Várias peças: cada `MeshInstance3D` recebe os mesmos parâmetros.
- Faces internas expostas pela quebra com slot próprio (`mat_flesh`, `mat_wood`).

## 7. Abordagem no Godot

Um shader espacial de estado, um `ShaderMaterial` compartilhado por família (cor A, cor B) e **instance uniforms** por `MeshInstance3D`:

```gdshader
instance uniform float moisture; // faixa: 0, 0.5, 1
instance uniform float rot;
instance uniform float dirt;
instance uniform float rust;
instance uniform float crack;
instance uniform float age;      // verde -> seco
instance uniform float seed_offset;
```
Código: `mesh.set_instance_shader_parameter("moisture", 0.5)`; na importação, `set_surface_override_material` pelo nome do slot. Ruído de valor 3D (8 hashes por amostra, 3–5 amostras por pixel); rachadura = isolinha de ruído. Umidade mexe em `ALBEDO` e `ROUGHNESS`.

### Documentado (Godot: "shading language", "renderers", `GeometryInstance3D`)
- Instance uniforms: máximo prático de **16 por shader**; sem texturas nem arrays; em malha com vários materiais, o primeiro índice vence (um shader só; fixar `instance_index` se houver um segundo).
- Web usa só o renderer **Compatibility**; mobile usa **Mobile** por padrão, Compatibility em aparelho fraco.
- Decals existem nos três (8 por superfície em Compatibility/Mobile): não usar para estado.

### Verificado em sonda (Godot 4.7.2, Compatibility/OpenGL, GPU Intel integrada, desktop Windows)
Instance uniforms funcionam e produzem umidade, manchas e rachaduras. A sonda é um protótipo; o shader não é código de produção.

### Não verificado
Export web (WebGL2) e aparelho móvel; custo por pixel em GPU fraca; renderers Mobile/Forward+; efeito no agrupamento de draw calls; limite de instâncias com instance uniforms; partículas em Compatibility; alpha no web. Antes de aprovar: protótipo exportado para web com ~100 objetos.

Alternativa se o custo pesar: materiais pré-feitos por combinação de faixas, ou ruído gravado em vertex color.

## 8. Conflitos com specs atuais e texto proposto

| Onde | Hoje | Situação | Texto proposto |
|---|---|---|---|
| `PALETTE_AND_MATERIALS`, "Texture policy" | ruído de baixa frequência permitido | compatível | apontar para este doc |
| Idem, "Damaged" | "Damage should not rely on color alone. Prefer geometry/silhouette change plus optional material variation." | **conflita** com rachado por linhas | "Broken damage changes geometry. The intermediate *cracked* band may be shown by shared procedural crack lines, provided the lines read at gameplay distance." |
| Idem, "Suggested shared material concepts" | `mat_stone_wet`, `mat_sand_wet` | **conflita** (um material por estado) | "State variants are shader parameters, not separate materials." |
| `ASSET_SPEC` §8 | umidade é do Godot | compatível | — |
| `FUNCTIONAL_ASSET_FACTORY` §5.5–5.6 | reservar alpha a necessidade provada; "Avoid shader complexity... web-first" | um shader de estado é complexidade nova; a prioridade dita em 2026-12-26 é PC primeiro, web desejada | "One shared state shader is allowed; no per-asset shaders. Alpha is allowed for the glass bottle." |

## 9. Fontes
- https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html
- https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
- https://docs.godotengine.org/en/stable/classes/class_geometryinstance3d.html
- Sonda: `probe/render/` (`state.gdshader`, `states_color.png`, `states_gray_small.png`)
