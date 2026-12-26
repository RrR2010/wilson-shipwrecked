# Brief: lote de estados e montagem

Vale a seção 9 de [`MODELING_CONVENTIONS.md`](../MODELING_CONVENTIONS.md), o lote inteiro de uma vez. Branch `art/lote-montagem`, pasta `assets/_inbox/assembly/`.

## Ideia
As construções do jogo são montadas com peças reais (tábua, estaca, vara, corda, cipó, folha de palmeira, lona, cobertor), que já existem em `assets/_inbox/`. Falta o que mostra uma peça **colocada, presa ou mudada de estado**. Cada modelo serve para qualquer construção, não para uma só. Meça as peças existentes antes: o que envolve ou apoia uma peça precisa casar com o tamanho dela.

## Montagem
| Asset | O que é | Observações |
|---|---|---|
| `knot_wrap_a`, `knot_wrap_b` | amarração: voltas de corda (a) e de cipó (b) com nó e pontas soltas | casa com o diâmetro de `stake` e `pole`; origem no centro do anel, eixo Y ao longo da vara |
| `post_mound_a` | terra e pedrinhas revolvidas no pé de uma vara fincada | furo central do diâmetro da vara |
| `thatch_panel_a`, `thatch_panel_b` | folhas de palmeira já deitadas sobrepostas, um pedaço de telhado ou colchão | 1,0 x 0,7; encaixam lado a lado |
| `cloth_draped_a` | lona posta sobre duas varas, caindo dos lados | 1,4 x 1,0, barriga no meio |
| `cloth_rolled_a` | pano enrolado, serve de travesseiro | 0,5 x 0,2 |
| `site_marker_a` | lugar escolhido para construir: contorno riscado, três pedrinhas e um graveto em pé | 0,9 x 0,9, bem baixo |

## Estados
| Asset | O que é | Observações |
|---|---|---|
| `drained_half_a`, `drained_half_b` | metade de coco sem água, polpa raspada | mesmo tamanho e casca de `coconut_half` |
| `crate_cracked_a`, `crate_cracked_b` | o caixote depois de apanhar: rachado, e quase quebrando | parte de `crate`, mesmas medidas |
| `rain_puddle_a`, `rain_puddle_b` | poça rasa de chuva, borda irregular | 0,5 e 0,8 de largura; água como `PART_FILL_WATER` |
| `round_stone_a`, `round_stone_b` | pedra redonda que rola | 0,2 a 0,3 |

## Acertos em modelos existentes
Ajustar no gerador de cada um e entregar de novo na pasta original: `leather_ball` (costuras), `conch` (a forma não lê como concha), `blanket_scrap` (está plano, falta dobra), `egg_nest` (7 mm abaixo do chão), `driftwood` (faltam rachaduras).

## Anchors
`thatch_panel_*` e `cloth_draped_a`: `ANCHOR_SIT` onde faz sentido sentar ou deitar. `knot_wrap_*`, `post_mound_a`: nenhum.

## Entregas
GLB e `.blend` por asset, o script, lineup colorida e em cinza, e uma imagem de teste com um abrigo montado com as peças existentes mais estas.
