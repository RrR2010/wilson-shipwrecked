Status: OPEN

# Ilha de estudo do espaço de decisão (passo 1 de 3)

Dados em `tools/decision_study/content/study_island.json` (conteúdo e cenário num só arquivo, separado do conteúdo do jogo). Teste: `tests/headless/decision_study_island_test.gd` (`-- --report` imprime o que foi feito). Passos seguintes: simulador (2) e análise por perfil (3).

Contagens: 6 fontes de comida, 4 de água, 5 recipientes, 12 materiais de construção, 11 curiosidades, 5 pontos de crescimento, 6 projetos com 6 montagens, gaivota e Gerald, 12 materiais, 31 ações, 47 objetos colocados. Nenhum código em `src/` ou `tools/` foi alterado; nenhuma extensão do carregador foi necessária (projetos, necessidades e emoções já são carregados de JSON).

## Como ler a tabela

Valem para **todo objeto**, por isso não se repetem nas linhas: `talk_to` (tédio), `chase`, `shout_at`, `dance_at` (só com emoção) e o que ele aprende de cor, textura e brilho. Todo objeto `graspable` também aceita `take`, `lick`, `balance_on_head` e pode ser levado pelo Gerald (inclusive peça instalada). `graspable` + `edible` pode ser levado pela gaivota.

Siglas: SM = `structural_member`, BC = `binding_component`, COV = `covering`, ABS = `absorbent`, IS = `impact_surface`, RI = `receives_impact`, CT = `container`, DR = `drinkable`, ED = `edible`.

### Comida e água

| Objeto | Material | Tags / propriedades | O que o Wilson faz | Renovação | Inerte hoje / por quê |
|---|---|---|---|---|---|
| berry_bush | — | ED, saciedade .2, estoque 6 | `eat` (gasta 1) | tempo; chuva acelera 2x; escassez acelera | — |
| mussel_rock | — | ED, .25, estoque 5 | `eat` | só tempo (maré) | não exige abrir: casca seria outro objeto |
| egg_nest | — | ED, .45, estoque 2 | `eat` | sorteio (35%) | pássaro não defende o ninho |
| root_patch | — | ED, .3, estoque 4 | `eat` | só na chuva | não precisa cavar (sem ação de ferramenta) |
| mushroom | plant_flesh | ED, graspable, uso único | `eat`, pegar | nasce no tronco podre (chuva favorece) | — |
| red_mushroom | plant_flesh | ED, toxicidade .8, cor vermelha | `eat`: passa mal e enfraquece (sorteio) | nasce no toco (chuva favorece) | medo depende do aprendizado |
| green_coconut | husk | RI, `breaks` | `strike` com pedra/metal na mão abre | nasce no coqueiro (sorteio) | **não** é comido nem bebido fechado |
| coconut_half | husk | CT, DR, .35, uso único | `drink`; vira drained_half | — (vem do coco) | — |
| drained_half | husk | CT, ED, .3, uso único | `eat` (destrói) | — | — |
| spring | — | CT, DR, .4, estoque 5 | `drink` | tempo; chuva 2x; **para** na seca | não perde água sozinha |
| rain_puddle | — | CT, DR, .25, estoque 3 | `drink` | só na chuva | não evapora |
| dew_leaf | — | DR, .12, estoque 2 | `drink` | sorteio, sem chuva | "orvalho" não depende de manhã/noite |

### Recipientes

| Objeto | Material | Tags | O que faz | Renovação | Inerte / por quê |
|---|---|---|---|---|---|
| shell_bowl | shell | CT, DR, brilha | `drink`, `look_into`, `set_out`, peça de coletor/enfeite | enche na chuva (1) | guardar coisas e despejar não existem |
| husk_cup | husk | CT, DR, ABS | `drink`, `set_out`, peça | enche na chuva (1) | idem |
| gourd | husk | CT, DR, chocalha | `drink`, `shake`, peça | enche na chuva (2) | idem |
| bottle | glass | CT, DR, RI, brilha, `breaks` | `drink`, `strike` (vira broken_mirror), `look_into` | enche na chuva (2) | mensagem na garrafa: sem conteúdo/leitura |
| crate | wood (sem SM) | CT, RI, `breaks` | `strike` vira plank + stake; `set_out`, `tap` | — | começa vazio; cenário não declara `inside` |

### Materiais de construção

| Objeto | Material | Tags | Vaga de projeto que aceita | Renovação | Inerte / por quê |
|---|---|---|---|---|---|
| driftwood | wood | SM | suporte | chega na linha da maré (tempestade favorece) | — |
| plank | wood | SM | suporte | da caixa | — |
| stake | wood | SM | suporte | da caixa | — |
| pole (2) | wood | SM | suporte | não | — |
| fiber_vine | fiber | BC | amarra | não | — |
| rope | fiber | BC | amarra | não | não difere do cipó em nada que se use |
| palm_frond | leaf | COV, integridade | cobertura/forro | cai da palmeira (sorteio) | — |
| thatch_bundle | leaf | COV, BC | cobertura ou amarra | não | — |
| sailcloth | cloth | COV, ABS | cobertura, forro, forma do espantalho | **não** | gasta na chuva e nunca se recupera |
| blanket_scrap | cloth | COV, ABS | idem | não | idem |
| flat_stone | stone | IS, dureza .7 | ferramenta de `strike` | não | não há vaga de pedra em nenhum projeto |
| round_stone | stone | IS, dureza .9 | ferramenta de `strike` | não | idem; atirar não existe |

### Curiosidades

| Objeto | Material | Tags | O que faz hoje | Inerte / por quê |
|---|---|---|---|---|
| buoy | rubber | RI, som | `tap`, `strike` (nada quebra) | flutuar não existe |
| ship_bell | metal | IS, RI, brilha, chocalha | `shake`, `tap`, `look_into`, ferramenta, enfeite | o som não atrai nem assusta ninguém |
| broken_mirror | glass | brilha | `look_into`, enfeite/amuleto | reflexo sem efeito; não corta (`cutting_edge` reservada) |
| old_boot | rubber | ABS | `take`, forro da cama | vestir não existe |
| torn_map | paper | ABS | `take`, forro | ler não existe: nenhum conhecimento vem de objeto |
| old_hat | cloth | COV, ABS | `drape_on_head`, cobertura | vestir persistente não existe |
| pipe_salvage | metal | IS, brilha | `look_into`, ferramenta, enfeite | soprar/conduzir água não existem |
| old_coin | metal | IS, brilha | `look_into`, ferramenta, enfeite | apego a objeto favorito não é alimentado por dado |
| leather_ball | rubber | chocalha | `shake`, `balance_on_head` | rolar/chutar não existem; o amigo "bola" é sistema à parte |
| conch | shell | brilha, chocalha, som | `shake`, `look_into`, enfeite | ouvir o mar não tem efeito próprio |
| feather | plant_flesh | graspable | `take`, `lick`, equilibrar | quase inerte: nenhuma tag própria |

`cutting_edge`, `sittable`, `sleepable`, `work_surface`, `climbable`, `habitat` estão reservadas no catálogo (§17) e por isso não são exigidas por nenhuma ação daqui.

### Hospedeiros e atores

| Objeto | Para quê | Inerte |
|---|---|---|
| coconut_palm, frond_palm, rotten_log, old_stump, tideline | `growth_substrate`; geram coco, folha, cogumelos, madeira | subir, sacudir, cavar não existem |
| gull | pega comida solta que se possa segurar, a cada 45 s | não come, não faz ninho |
| gerald | pega qualquer coisa segurável, inclusive peça instalada, a cada 150 s | relação/apego com o Gerald não é declarável em dados |

### Projetos

| Projeto | Montagem (vagas) | Motivo | Interações exigidas (ou ideia) | Retorno real hoje |
|---|---|---|---|---|
| rain_shelter | 2 suportes, cobertura, amarra opcional | conforto | drive_in, spread, lash | **sim**: a cobertura protege da chuva |
| rain_catch | suporte, funil, vasilha | sede | set_out, spread | **nenhum**: o local montado não tem quantidade |
| sleeping_place | estrado, esteira, almofada | energia | spread | nenhum: não há ação de deitar |
| food_rack | 2 pernas, varal | fome | lash, drive_in | nenhum: nada seca nem se guarda |
| beach_guardian | estaca, veste, amuleto brilhante | curiosidade (ideia) | drive_in, drape_on_head | nenhum: não afugenta atores |
| shiny_ornament | haste, brilho, amarra opcional | curiosidade (ideia) | look_into | só o de ter feito (alegria) |

## Exercitado x apenas carregado

**No teste automatizado** (rápido): o pacote carrega; uma corrida é composta para cada um dos três perfis; uma corrida de 24 passos (12 s de jogo, explorer) come e bebe de mais de uma fonte. Nada além disso é garantido por teste.

**Em corridas exploratórias** (uma semente, três perfis, cerca de 10 a 12 min de jogo cada, mundo avançado à mão; não são testes e não servem como análise de perfil):

- Comida e água: todas as 6 fontes de comida e as 4 de água foram usadas; o coco foi aberto, bebido e comido; o cogumelo vermelho fez mal.
- Recipientes: cabaça e copo de casca deram água depois da chuva; tigela e garrafa só apareceram vazias (`found_nothing`); garrafa e caixa foram quebradas com pedra ou metal.
- Projetos: abrigo, coletor, cama e varal foram iniciados e receberam peças; **espantalho e enfeite nunca foram iniciados**. Não verifiquei quais foram concluídos.
- Curiosidades: todas receberam alguma ação (olhar, sacudir, bater, pegar).
- Apenas carregado, sem verificação: furto de peça instalada pelo Gerald, desgaste derrubando peça, emoção de medo mudando escolha, nascimento de folha e madeira ao longo de tempestades.
- Muitas ações vazias: beber de vasilha seca, comer de ninho vazio, e raiva dirigida a objetos (`chase`/`shout_at` na tigela), porque o dado de raiva inclui "não achei nada". A análise deve levar isso em conta; é ajustável só nos dados.

## Lacunas do sistema, por impacto no estudo

1. **O rig não avança o mundo.** *Resolvida:* `experience_rig.gd` usa o `runtime.world_advance` composto sempre que o pacote declara ambiente, então clima, renovação, crescimento e desgaste correm junto com os atos dos atores (sem ambiente, o mundo continua parado).
2. **Custo por passo.** *Reduzida, não resolvida:* a medida real antes era de cerca de 0,5 s de CPU por passo (média de 300 passos, um processo), não 0,17 s. Depois de índices e memos sem mudança de comportamento (mesmas decisões nas corridas comparadas), caiu para cerca de 0,11 s com o mundo parado e 0,17 s com o mundo andando (contra 0,87 s antes com o mundo andando). Ainda é pouco para centenas de corridas longas; o que sobra cresce com o número de coisas e crenças (percepção e candidatos refeitos a cada passo).
3. **Só um de seis projetos tem retorno** (tabela acima). O perfil não tem como "aprender que valeu a pena", e a análise veria os projetos como equivalentes.
4. **Um lugar só.** Tudo está em `beach`: pela leitura do código, ele só percebe o que está onde ele está e nada no rig o leva a explorar um lugar desconhecido (não verificado em execução). Sem lugares não há distância, trajeto nem descoberta, e os limites de candidatos (12 sujeitos, 4 por vaga) passam a decidir o que ele considera.
5. **Quantidade não é percebida** pelo `CoarseSightPerceptionSource`: ele tenta beber de vasilha vazia e só aprende pelo resultado. Não dá para exigir `quantity_at_least` numa ação sem que ela deixe de ser oferecida.
6. **Sem transferir líquido, encher, despejar ou guardar**, e o cenário não declara relações iniciais (`inside`). Os recipientes viram só "fontes pequenas".
7. **Local montado não tem estoque.** A montagem cria o hospedeiro sem quantidade, então coletor ou varal não acumulam água ou comida.
8. **Capacidades reservadas sem consumidor** (`sleepable`, `work_surface`, `cutting_edge`, `harvestable`, `fuel`, `cookable`): sem cama, bancada, corte, fogo ou cozimento.
9. **Sem hora do dia** nem temperatura: orvalho, noite, sono e frio não existem.
10. **Estoque não diminui com o tempo** (nascente secando, poça evaporando, comida estragando). "Secar" hoje é só parar de renovar.
11. **Atores só têm `snatch`.** Sem comer, fugir, brincar ou relação declarável (Gerald).
12. **Cobertura solta gasta para sempre**; nada restaura integridade (folhas renascem, tecido não).
13. **Renovação reivindica a entidade pela propriedade de capacidade antes de olhar `requirement`.** Duas regras com a mesma propriedade: só a primeira vale, com diagnóstico. Contornado com uma propriedade de capacidade por gatilho.
14. **Transformações exigem política para toda propriedade e relação que qualquer regra possa escrever**: cada renovação ou projeto novo obriga a editar as quatro transformações. Contraria "objeto novo sem código", embora seja só dado.
15. **Clima inicial fixo** (`clear`, mínimo 180 s) e não declarável no cenário.

## O que o passo 2 precisa e ainda não existe

- Host headless que avance mundo, atores e Wilson juntos: o rig já faz isso (lacuna 1); falta o host do estudo (parâmetros e registro).
- Desempenho suficiente para populações de corridas (lacuna 2).
- Variação de necessidades e emoções iniciais por parâmetro: o rig aceita necessidades; emoções iniciais não.
- Registro estruturado por corrida (escolhas, resultados, projetos, emoções, vitalidade) em vez de texto, e agregação por perfil e semente.
- Medidas de "diferente e não entediante" (entropia de escolhas, repetição, tempo sem nada novo), a definir.
- Decidir se o estudo roda antes ou depois de dar retorno aos projetos (lacuna 3).
