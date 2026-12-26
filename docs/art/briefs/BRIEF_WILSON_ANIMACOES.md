# Brief: animações do Wilson, primeiro lote

Modelo: `assets/_inbox/wilson_duet/` (mesmo esqueleto, nomes de ossos inalterados). Branch `art/wilson-anim`, pasta `assets/_inbox/wilson_duet/anim/`. O lote inteiro de uma vez.

## O que é clipe e o que não é
Os clipes dão o ritmo do corpo. O contato com coisas do mundo (mão no objeto certo, olhar, pés no terreno, coisa na cabeça) será feito por IK na engine, e o rosto é uma camada da engine por cima. Então:

- **Sem chaves nos ossos do rosto** nem nas shape keys.
- **Sem objetos** no clipe. Para pegar, bater ou beber, a mão vai a um ponto confortável à frente, que a engine corrige.
- **No lugar** (sem root motion): o quadril não anda para frente.
- Nada de gameplay depende do clipe. A duração abaixo é a do jogo.

## Jeito de mover
Desengonçado e de desenho animado: antecipação, exagero e acomodação. A engine mistura variações pelo humor, então as três variações de parado e de andar (`neutral`, `happy` saltitante e solto, `low` meio corcunda e cabisbaixo) têm **a mesma duração e os mesmos instantes de pisada**.

## Clipes
| Clipe | Duração | Momento do contato | Repete |
|---|---|---|---|
| `idle_neutral`, `idle_happy`, `idle_low` | 4,0 s | | sim |
| `walk_neutral`, `walk_happy`, `walk_low` | igual nas três | pisadas nos mesmos instantes | sim |
| `walk_carry` (duas mãos à frente) | a do andar | | sim |
| `run` | livre | | sim |
| `take`, `put_down` | 1,0 s e 0,5 s | 50% | não |
| `strike` (com coisa na mão) | 2,0 s | 50% | não |
| `kick`, `shake` (segura e chacoalha um tronco) | 1,5 s | 50% | não |
| `drink`, `eat` | 2,0 s | 50% | não |
| `look_closer` (inclina e observa) | 2,0 s | | não |
| `balance_on_head` (braços abertos, bambeando) | 2,0 s | | sim |
| `sit_down`, `sit_idle`, `lie_down`, `sleep` | 1,5 s, 4 s, 2 s, 4 s | | os de `idle` e `sleep` |
| `cheer`, `frustrated`, `startled`, `dizzy`, `nauseous` | 2 a 3 s | | não |

## Andar sem patinar
Velocidades: andar 1,5 m/s, correr 3,0 m/s. Cada passada precisa cobrir a distância dessa velocidade: com o corpo movido a ela, o pé apoiado fica parado no chão. **Teste no Godot** (ou no Blender, movendo o objeto a essa velocidade), meça o deslizamento do pé apoiado em cada clipe de andar e correr e informe. Se a passada natural das pernas dele pedir outra velocidade, diga qual.

## Entregas
Um GLB com o personagem e todos os clipes, o `.blend`, o script, uma folha com quadros-chave de cada clipe e um relatório: duração de cada um, instantes de pisada, deslizamento medido, importação no Godot (testada ou não) e o que não foi verificado.
