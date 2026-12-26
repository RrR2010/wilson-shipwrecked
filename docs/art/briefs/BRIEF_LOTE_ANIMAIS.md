# Brief: lote dos animais (3 assets)

Vale a seção 9 de [`MODELING_CONVENTIONS.md`](../MODELING_CONVENTIONS.md), o lote inteiro de uma vez. Branch `art/lote-animais`, pasta `assets/_inbox/animals/`. Decisões: [`2026-12-26-animals-and-constructions.md`](../../design-reviews/2026-12-26-animals-and-constructions.md).

## Como serão animados
Sem esqueleto e sem animação assada. Cada parte que se mexe é um **nó separado com a origem no ponto onde gira**, filho da parte de que depende (olho na cabeça, mandíbula na cabeça, garra no braço). Girar qualquer parte dentro do limite natural não pode abrir buraco.

## Expressão
Os três têm expressão, no mesmo estilo low-poly: olhos grandes (branco e pupila), pálpebras como nós separados (abrir, semicerrar, fechar) e um traço que mostre o humor (crista, mandíbula, garras). Nada realista demais.

## Os modelos
Medidas propostas, maiores que na vida real para ler de longe.

| Asset | O que é | Medidas | Partes |
|---|---|---|---|
| `gerald` | papagaio, trapaceiro simpático: desengonçado, cabeça e bico grandes, cara de quem sabe que está aprontando. Corpo vermelho-coral, asas azuis, detalhe amarelo | 0,55 do bico à cauda; 0,40 de altura em pé | cabeça, bico de cima, bico de baixo, olhos, pálpebras, crista, cauda, duas pernas, asas fechadas e asas abertas |
| `gull` | gaivota branca e cinza, bico amarelo, ar de fominha | 0,55 x 0,35 | cabeça, bicos, olhos, pálpebras, cauda, duas pernas, asas fechadas e asas abertas |
| `crab` | caranguejo laranja-avermelhado, olhos em hastes, uma garra um pouco maior | 0,40 x 0,30 x 0,18 | duas hastes com olhos, pálpebras, duas garras (com pinça que abre), seis pernas em dois grupos ou uma a uma |

Asas: entregar os dois pares, `PART_WING_L` / `PART_WING_R` (fechadas) e `PART_WING_OPEN_L` / `PART_WING_OPEN_R`, todos com origem no ombro. A engine mostra um par de cada vez.

## Anchors e sockets
- `gerald`, `gull`: `SOCKET_ATTACHMENT_01` dentro do bico (o que ele carrega), `ANCHOR_SIT` sob os pés (onde pousa).
- `crab`: `SOCKET_ATTACHMENT_01` na garra maior.

## Entregas
GLB e `.blend` por animal, o script, a lineup (em pé, asas fechadas) e uma segunda imagem com poses de teste, feitas girando as partes: asas abertas, bico aberto, olhos semicerrados, garras erguidas. Ela prova que os pivôs estão certos.
