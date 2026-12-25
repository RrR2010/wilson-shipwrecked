Status: OPEN

# A primeira ilha e a montagem única: proposta

- **Data:** 2026-12-25. **Base:** `origin/main` em `47d8cac`.
- **Natureza:** proposta para decidir. Nenhum código mudou. Não é contrato.
- **Mapa:** [2026-12-25-island-map.svg](2026-12-25-island-map.svg)

![Mapa da ilha inicial](2026-12-25-island-map.svg)

## Resumo

- A ilha é feita de **regiões** (dados), cada uma com pontos onde as coisas ficam.
- Wilson só vê o que está perto, mais alguns **marcos** grandes de longe. São eles que o chamam para explorar.
- O mundo inteiro continua rodando; as coisas lentas rodam **menos vezes**, com as mesmas regras.
- Antes da ilha vêm a montagem única e um corte no custo por passo. **Hoje uma ilha com 48 coisas não aguenta 4x.**
- Primeira ilha: cerca de 80 × 62 m, 5 regiões, fixa, cerca de 60 coisas (meta, não provada).

## 1. Regiões como dados

Uma região é o "lugar" que o jogo já conhece. Ganha, no arquivo de conteúdo:

| Campo | Exemplo |
|---|---|
| nome e posição | Praia da Chegada, sempre ao sul |
| contorno e vizinhas | praia ↔ coqueiral, praia ↔ costão |
| pontos fixos | destroços, nascente, coqueiro grande, boca da gruta |
| sorteios | "3 a 5 madeiras, 1 a 2 achados curiosos", em pontos da região |
| marcos | o que se vê de longe, das vizinhas |

Na primeira ilha, todos os sorteios têm posição fixa. Depois, a semente da partida escolhe os pontos. Caverna interior e novas regiões são só mais dados (mais as ações que só existam lá dentro, se houver).

**Uma mudança de contrato.** Hoje o jogo só sabe "está na praia". Para haver distância é preciso guardar também o **ponto** (x, y) de cada coisa nos dados do mundo, e salvá-lo. A região continua sendo a verdade do lugar; o ponto só serve para distância e visão. A posição 3D do Godot continua sem mandar em nada.

## 2. Espaço, visão e ritmo

### O que ele percebe

- **Perto** (raio inicial de 15 m, palpite): tipo e aparência das coisas, como hoje.
- **Longe:** só marcos, como "há um coqueiro enorme lá" ou "há um buraco escuro na rocha".
- **Lembrança:** o que não está à vista fica como foi visto pela última vez (já existe).
- O raio é um número do Wilson. Um perfil pode mudá-lo depois (o policial enxerga mais longe).

### O que roda, quando

| Sistema | Quando roda | Gatilho | Longe dele |
|---|---|---|---|
| Visão | ao mudar | ele andou alguns metros, ou algo mudou por perto | não se aplica |
| Necessidades | todo passo (0,5 s) | tempo; aviso ao ficar urgente | não se aplica |
| Decisão | por gatilho | fim de ato, novidade, urgência, revisão a cada 5 s | não se aplica |
| Ação e caminhada | todo passo | enquanto age | não se aplica |
| Ameaça imediata | na hora | percepção do perigo | só o que ele percebe |
| Gerald e gaivota | todo passo | tempo de cada ato | igual: são poucos e baratos |
| Clima | todo passo | tempo | igual (é global) |
| Renovação e crescimento | **a cada 5 s** (palpite) | tempo | mesmas regras, tempo maior |
| Desgaste | **a cada 5 s** (palpite) | tempo e chuva | idem |

**O longe continua vivo.** Recomendo não separar "perto" de "longe" nesses sistemas lentos: rodá-los todos menos vezes é mais simples e basta.

**Cuidado com o sorteio em intervalos longos.** Por leitura do código, renovação e crescimento dividem o tempo em tentativas, então 5 s de uma vez fazem os mesmos sorteios que dez passos de 0,5 s. Falta provar:

- um teste "muitos passos curtos = um passo longo" (arredondamentos podem deslocar o instante);
- as mudanças de clima no meio do intervalo precisam ser respeitadas;
- o tempo acumulado precisa entrar no salvamento, ou carregar muda o resultado;
- o Gerald **não** pode receber tempo longo: hoje faria no máximo um ato por chamada.

### Explorar lugares desconhecidos

Não precisa de um segundo cérebro. É **mais um tipo de opção** ("ir ver") no sorteio de decisão atual, com quatro motivos:

1. **Precisa de algo e não sabe onde há:** sede sem conhecer água. É o motivo mais forte.
2. **Viu um marco de longe:** curiosidade, maior no perfil explorador.
3. **Há uma trilha que ele nunca seguiu**, e ele está entediado.
4. **Sumiu uma coisa que ele quer:** procurar. A regra já existe e não está ligada à montagem.

Ele não nasce com o mapa. Sabe o que vê e o que já sabe de nascença (água se bebe, comida se come).

Dois ajustes obrigatórios: hoje o esforço de uma opção conta distância **zero**, e o esforço máximo chega aos 30 m (a ilha tem 80).

### Raridade

Alguns acontecimentos podem nunca aparecer numa partida. Para isso não virar "impossível": rodar centenas de partidas sem imagem, contar em quantas cada acontecimento ocorre e falhar o teste se algum ficar em 0%. Os atalhos para o jogador "ajudar" ficam para depois.

## 3. Quais coisas entram na decisão

Hoje entram 12 por vez, **em rodízio**, sem olhar fome ou distância. No mapa de decisão, com fome alta, comer caiu a 0,63 (0,89 com 48 vagas; amostra pequena).

Proposta: continuar com 12, mas com vagas reservadas (números são palpite, a calibrar no mapa):

| Vagas | Quem entra |
|---|---|
| 4 | o que ele acredita atender a necessidade urgente, do mais perto |
| 2 | alvo de emoção, vontade pendente ou obra |
| 3 | as mais próximas |
| 2 | as novas |
| 1 | rodízio, para nada ficar esquecido para sempre |

Vagas que sobram passam para as mais próximas. Mesma semente, mesmo resultado.

Também: ele lembra o lugar de no máximo 64 coisas. Basta para a primeira ilha, não para a grande.

## 4. Montagem única e necessidades no ciclo

Hoje a montagem completa do jogo novo vive numa ferramenta de teste. Um PR por linha, cada um saindo da `main` depois do anterior, com a suíte completa passando. A cena antiga e a decisão antiga ficam congeladas.

| PR | O que muda | Pronto quando | Muda comportamento? |
|---|---|---|---|
| 1 | Marcar o caminho antigo; corrigir documentos atrasados | um agente sabe qual caminho vale | não |
| 2 | Gravar trilhas de referência (várias sementes e perfis) | o teste falha se algo mudar | não |
| 3 | Montagem única em `src/application/`, peças com nome; ferramenta e mapa usam | trilhas idênticas | não |
| 4 | Necessidades avançam dentro do ciclo, com aviso de urgência | ele reage na hora | **sim** |
| 5 | Escolha das 12 por relevância | medido no mapa | **sim** |
| 6 | Regiões, pontos e distância nos dados (sem imagem) | ele anda, e o esforço conta | **sim** |
| 7 | Reexaminar só o que mudou | meta de custo da seção 5 | não (trilhas idênticas) |
| 8 | Explorar ("ir ver") e procurar | ele acha a nascente sem saber dela | **sim** |
| 9 | Sistemas lentos a cada 5 s | testes da seção 2 | pouco |
| 10 | Cena nova com formas simples: andar, visão bloqueada, ameaça imediata (2 ou 3 PRs) | 10 min sem travar | cena nova |
| 11 | Ilha, painel de motivos, perfis e calibração (passo 19, issue 156) | critérios de `SCENE_VALIDATION.md` §13 e seu teste | **sim** |

Depois do 11: apagar a cena antiga. O "registro de donos" da auditoria (cada sistema salvar a própria parte) pode esperar.

**Habilidades por perfil** (médico cura mais rápido, bombeiro não pega fogo): devem ser dados que alteram propriedades do Wilson. Hoje não existe e não está nesta lista.

## 5. A primeira ilha e o que o 4x aguenta

### Medido (PR 193; sem imagem, um processo)

| Cenário | Custo por passo de 0,5 s |
|---|---|
| 4 coisas, um lugar | cerca de 8 ms |
| 48 coisas, um lugar, cerca de 300 crenças, parado | 107 ms |
| o mesmo, com o mundo andando | 165 ms |

Em 4x há um passo a cada **125 ms** reais, que também precisam desenhar a tela. Com 165 ms, não acompanha. Mesmo em 1x, um cálculo de 165 ms deve causar **engasgos visíveis** (inferência: hoje a simulação roda junto com o desenho).

### Palpites, a confirmar

- Meta: passo de **até 30 ms** na máquina de referência, com a ilha inteira.
- Para isso: reexaminar só o que mudou (PR 7), sistemas lentos espaçados (PR 9) e regiões pequenas.
- Tamanho: cerca de **60 coisas**, no máximo 25 por região. Dividir em regiões alivia a visão, mas não as crenças acumuladas.
- **Plano B:** se o PR 7 não chegar perto, a primeira ilha sai com cerca de 35 coisas.
- Medir de novo após os PRs 3, 7 e 10. A cena com desenho e navegação nunca foi medida.

### A ilha (ver mapa)

| Região | O que há | Para que serve na história |
|---|---|---|
| Praia da Chegada (sul) | destroços, madeira, achados | começo, curiosidade |
| Coqueiral (centro) | cocos, folhas, coqueiro grande | comida, abrigo, acampamento |
| Mata da Nascente (noroeste) | nascente, tronco podre, cogumelos, cipó | água; vale a caminhada |
| Costão das Pedras (leste) | pedras, mariscos, poça de maré | ferramentas, outra comida |
| Gruta (nordeste) | só a boca, como marco | promessa; interior no futuro |

Caminhar da praia à nascente leva cerca de 20 s de jogo (5 s em 4x). A sede enche em cerca de 170 s. A distância pesa, sem virar tortura.

Uma tela mostra cerca de 21 × 20 m, então a ilha tem várias telas. Precisa de câmera que o siga (a atual já segue) e uma vista geral.

Tudo com formas simples: cilindros, cubos, esferas e cores.

## 6. Fila de modelagem (trilha paralela do Blender)

**Nada aqui bloqueia o passo 19.** É só a lista; cada item pede sua consulta antes de modelar. Antes: decidir o PR 79 (14 objetos de acampamento, ainda aberto). Já existem baú, luneta, caixote e abrigo.

| Ordem | Item (nome no catálogo) | Por quê |
|---|---|---|
| 1 | coqueiro (`plant.palm_coconut`) | marco e silhueta da ilha |
| 2 | pedras (`stone_small`, `rock_medium`, `flat_rock`) | em todas as regiões |
| 3 | troncos e galhos (`log_short`, `log_long`, `branch_small`) | cenário e construção |
| 4 | coco inteiro e metade (`coconut_whole`, `coconut_shell_half`) | ato mais visto |
| 5 | folha de palmeira, cipó, corda (`palm_frond`, `fiber_vine`, `rope`) | abrigo |
| 6 | seção do naufrágio (`shipwreck_structural_section`) | identidade da chegada |
| 7 | tufos de vegetação (`plant.ground_cluster`) e arbusto de frutas (`plant.fruit_bush`) | preencher e comer |
| 8 | paus, tábua, poste e vela (`pole_wood`, `plank_wood`, `post_wood`, `cloth_sheet`) | obras |
| 9 | Gerald e ave (`animal.crab_recurring`, `animal.bird_simple`) | ver a pergunta 4; envolve animação |
| 10 | boca da gruta e nascente (sem linha no catálogo) | criar a linha primeiro |
| 11 | curiosidades: boia, garrafa, chapéu, bola, concha, cano | humor e descoberta |

Sino, espelho, bota, mapa, moeda e mexilhões também não têm linha própria clara no catálogo.

## 7. Perguntas para você

**1. Como medir distância?**
a) Região + ponto nos dados do mundo. b) Só "região vizinha" (mais barato, sem distância dentro dela).
**Recomendo a.** Sem ela, andar quase não custa nada.

**2. O que ele vê de longe?**
a) Só marcos grandes. b) Tudo da região vizinha. c) Nada.
**Recomendo a.** Dá vontade de ir sem entregar o conteúdo.

**3. A gruta entra no passo 19?**
a) Só a boca, visível; interior depois. b) Interior já, pequeno. c) Nem a boca.
**Recomendo a.**

**4. O Gerald é pássaro ou caranguejo?** A cena atual desenha um pássaro, o catálogo diz caranguejo, e a ilha de estudo tem Gerald e gaivota separados.
a) Gerald pássaro (como hoje). b) Gerald caranguejo, gaivota como o outro ladrão.
**Recomendo b** se o catálogo reflete sua intenção; senão a, e corrigimos o catálogo. Decidir antes de modelar.

**5. Se o custo não cair o bastante?**
a) Ilha menor (cerca de 35 coisas). b) Limitar a 1x por um tempo. c) Adiar o passo 19.
**Recomendo a.** Ver logo vale mais que ver grande.

**6. A primeira ilha é toda fixa?**
a) Toda fixa; sorteio depois da calibração. b) Sorteio já.
**Recomendo a.** Você já disse que aceita.

## Limites desta proposta

- Nada foi executado nem medido de novo; os custos são do PR 193.
- Raio de visão, vagas, intervalo de 5 s, meta de 30 ms e tamanho da ilha são palpites.
- O mapa é esboço: distâncias aproximadas, sem relevo nem rotas de navegação.
