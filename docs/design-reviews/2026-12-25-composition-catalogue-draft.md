Status: OPEN

> Rascunho: o catálogo revisado está no [desenho](2026-12-25-composition-and-effects-design.md), que prevalece.

# Composição: forma × material × estado (catálogo proposto)

Base: 4 brainstorms (191 linhas, 382 interações), o relatório de 2026-12-25 e `study_island.json`. Mapa completo em `2026-12-25-composition-interaction-map.md`. Contagens feitas por script sobre uma codificação manual minha, feita em uma passada: servem para comparar, não como medida exata.

## 1. Resultado em uma página

| Como a interação se produz | Total | % | Só as inusitadas (191) |
|---|---|---|---|
| Só composição (forma, material, estado, regra, ação) | 90 | 24% | 14 (7%) |
| Composição dá a parte física; um sistema dá o resto | 237 | 62% | 147 (77%) |
| Só sistema (nada a compor) | 50 | 13% | 29 (15%) |
| Precisa de FUNÇÃO | 5 | 1% | 1 (1%) |

- **A composição é o palco, não a piada.** 86% usam composição, mas só 14 das 191 interações inusitadas saem só dela. A graça pede sistemas (bicho, crença, hábito, lugar).
- **Função é rara:** 2 funções, 5 interações. O catálogo de forma, material e estado resolve o resto do que é físico.
- **Catálogo rico é o alvo** (16 formas, 28 materiais, 15 eixos de estado, 51 regras); a primeira implementação é um recorte (seção 8).
- **Percentuais abaixo de "cobertura" contam a parte física**; as interações mistas continuam esperando o sistema delas.

## 2. Modelo

- **Objeto** = uma ou mais **partes** (forma + material + tamanho P/M/G), ligadas pelas relações que já existem, mais **estados** em faixas.
- **Capacidades são derivadas**, não escritas por objeto: `container` vem de vaso, `cutting_edge` de gume, `absorbent` do material, `drinkable` do conteúdo, `graspable` do tamanho, `covering` de folha/placa. As capacidades atuais continuam como nomes.
- **Peso, boiar e frágil** saem de material + tamanho (+ fechado, para boiar). Não são estados nem funções.
- **Estado:** o mundo guarda o número; Wilson percebe a faixa, e a faixa nova substitui a anterior (evita o estouro de crenças da seção 6 do relatório).
- **Regra:** `estímulo + condição → mudança [+ novo estímulo]`, em dados, sem citar objeto.
- **Função:** campo de dados reutilizável, com as mesmas regras de leitura para qualquer objeto. Entra só depois de falhar forma, material e estado.

## 3. Formas

"Usos" = interações com composição em que um objeto participante tem a forma ou o material. Uso baixo é informação, não corte.

| Forma | Concede | Usos |
|---|---|---|
| bloco | massa compacta: golpeia, pesa, ancora, apoia; G serve de assento | 69 |
| placa | superfície rígida plana: apoia, cobre, senta, desliza | 55 |
| tora | cilindro grosso: rola num eixo, serve de ponte e banco, sustenta | 66 |
| vara | haste: alcança, alavanca, finca, espeta, queima na ponta | 55 |
| ponta | extremidade fina: fura, espeta, fisga | 9 |
| gume | aresta viva: corta; fere quem pisa ou segura | 14 |
| cunha | afina para um lado: racha e trava | 0 |
| folha | lâmina flexível: cobre, embrulha, pende, pega vento | 66 |
| cordão | linha: amarra, puxa, enrosca, pendura | 31 |
| malha | trama aberta: retém sólido, deixa água passar | 3 |
| vaso | côncavo: guarda líquido ou coisa, abriga; grande e oco ecoa | 158 |
| tampa | fecha um vaso: protege, veda | 33 |
| tubo | canal aberto nas duas pontas: conduz água e som | 4 |
| gancho | curva ou forquilha: pega, pendura, segura à distância | 4 |
| esfera | redondo: rola em qualquer direção, quica conforme o material | 31 |
| monte | massa solta: cobre, esconde, espalha, recebe marcas | 29 |

## 4. Materiais

Cada um tem uma reação ou diferença só dele. Água é **conteúdo** (doce, salgada, turva), não material de objeto.

| Material | Base | Marca própria | Usos |
|---|---|---|---|
| madeira | boia; queima se seca | incha molhada e racha ao secar | 131 |
| folha | cobre | seca, quebra e vira isca de fogo | 41 |
| fibra | amarra | aperta ao secar, apodrece úmida | 35 |
| tecido | cobre, absorve | encharcado pesa; pega vento | 26 |
| couro | flexível, resiste | endurece e encolhe ao secar molhado | 7 |
| borracha | não molha, boia | quica | 16 |
| pedra | dura, pesa | guarda calor | 97 |
| sílex | pedra que lasca em gume | solta faísca ao bater em ferro | 3 |
| coral | áspero e cortante | lixa e corta a pele | 2 |
| concha | dura e frágil | ecoa; quebrada corta | 40 |
| osso | leve e rígido | estilhaça em ponta | 4 |
| pena | leve, repele água | voa com qualquer sopro | 0 |
| casca | absorve, boia | vira fibra quando desfeita | 45 |
| ferro | duro, conduz calor | enferruja; soa | 29 |
| latão | brilha, soa | reflete e não enferruja | 6 |
| vidro | transparente | quebra em gume; concentra sol | 13 |
| cerâmica | guarda água e calor | quebra em cacos que não molham | 0 |
| argila | moldável molhada | endurece ao secar | 0 |
| areia | solta, drena | esquenta ao sol; guarda pegada | 28 |
| cinza | pó leve | voa; molhada vira marca | 8 |
| lama | mole | suja; prende o pé | 3 |
| cera | repele água | amolece com calor | 0 |
| papel | leva inscrição | desfaz na água | 9 |
| polpa | comestível | amassa e apodrece, cheira | 59 |
| fungo | cresce no úmido | solta pó; pode intoxicar | 9 |
| carne | comestível | estraga rápido e atrai bicho; cozinha | 33 |
| composto de ignição | atrito acende se seco | inútil úmido, volta ao secar | 2 |
| sal | conserva, dissolve | sobra quando água do mar seca | 0 |

Com 0 usos (cerâmica, argila, cera, pena, sal como coisa): ficam como alvo, entram quando houver o primeiro objeto. `pena` corrige a pena de `study_island`, hoje `plant_flesh`.

## 5. Estados (em faixas)

| Eixo | Faixas | Fase | Interações que o leem ou mudam |
|---|---|---|---|
| umidade | seco / úmido / encharcado | 1 | 32 |
| integridade | inteiro / gasto / rachado / quebrado | 1 | 32 |
| decomposição | fresco / passado / podre | 1 | 14 |
| abertura | aberto / fechado | 1 | 24 |
| conteúdo | vazio / parcial / cheio + o quê (água doce, salgada, turva, miolo) | 1 | 29 |
| fixação | solto / apoiado / preso / pendurado / tenso (usa as relações já existentes) | 1 | 39 |
| posição | em pé / deitado / virado | 2 | 27 |
| queima | apagado / brasa / chama | 3 | 25 |
| temperatura | fria / morna / quente | 3 | 12 |
| preparo | cru / cozido / queimado | 3 | 6 |
| vida | vivo (verde) / morto (seco): verde não queima, vivo rebrota | 3 | 0 |
| sujeira | limpo / sujo (lama, cinza, sal) | 2 | 4 |
| polimento | fosco / polido | 2 | 5 |
| oxidação | limpo / enferrujado | 2 | 2 |
| afiação | cego / afiado | 2 | 8 |

Wilson só ganha crença sobre faixa **visível**. Temperatura e oxidação podem ficar ocultas até o toque. Toxicidade, rigidez e valor nutritivo continuam propriedades fixas.

## 6. Regras

### Água

| Regra | Estímulo + condição → mudança | Usos |
|---|---|---|
| `ag_encharca` | água + absorvente → umidade sobe | 11 |
| `se_seca` | sol/ar + molhado → umidade desce | 8 |
| `ag_desfaz` | água + papel encharcado → quebrado; inscrição perdida | 3 |
| `ag_enche` | chuva/fonte/mergulho + vaso aberto em pé → conteúdo sobe | 11 |
| `gr_derrama` | vaso aberto virado → conteúdo esvazia | 1 |
| `ag_turva` | água + lama/cinza → conteúdo vira turvo | 3 |
| `ag_leva` | onda/maré + solto e (leve ou que boia) → muda de lugar | 18 |
| `ag_sobe_mare` | maré + lugar baixo → o que está ali fica submerso | 1 |
| `ag_escorrega` | passo/apoio + placa/tora/pedra molhada → queda | 6 |
| `ag_apaga` | água + marca em monte → marca some | 3 |
| `ag_marca` | cinza/lama úmida + superfície → marca visível | 1 |
| `ag_retem` | chuva + monte de folha → guarda gotas e solta ao toque | 1 |
| `ag_incha` | água + madeira → não encaixa mais | 1 |
| `ag_enferruja` | umidade + tempo + ferro → enferrujado | 2 |
| `se_salga` | secar água salgada no vaso → sobra sal | 1 |
| `pe_afunda` | peso G + areia/lama molhada → enterra | 1 |

### Quebra e corte

| Regra | Estímulo + condição → mudança | Usos |
|---|---|---|
| `im_quebra` | impacto + frágil ou gasto → fragmentos do mesmo material (vidro, concha, sílex viram gume) | 11 |
| `im_abre` | impacto + vaso fechado → aberto; conteúdo exposto | 11 |
| `im_solta` | impacto + podre/fungo/seco → solta pó ou o que tem dentro | 3 |
| `im_fere` | bloco/esfera cai ou golpe erra + corpo → ferida | 8 |
| `ct_fere` | pisar/pegar gume ou ponta → ferida | 6 |
| `ct_fura` | ponta + material mole → furo; espeta | 2 |
| `ct_corta` | gume + cordão/folha/polpa/fibra → parte em dois | 8 |
| `te_rompe` | carga/uso + gasto → solta ou parte (já existe: relation_failure) | 2 |
| `pe_cede` | peso + estrutura fraca ou solo oco → colapso | 6 |

### Cheiro e ingestão

| Regra | Estímulo + condição → mudança | Usos |
|---|---|---|
| `tm_apodrece` | tempo (+calor/umidade) + polpa/carne/fungo/fibra/folha → passa, depois podre | 4 |
| `ch_atrai` | podre ou comida exposta → emite cheiro: atrai bicho, dá nojo | 6 |
| `in_malestar` | comer/beber tóxico, podre, cru ou salgado → mal-estar | 8 |

### Gravidade, tensão, vento, som, luz (fase 2)

| Regra | Estímulo + condição → mudança | Usos |
|---|---|---|
| `gr_cai` | sem apoio/sem fixação → cai; vira impacto | 20 |
| `gr_rola` | esfera/tora + declive ou empurrão → rola | 12 |
| `gr_desliza` | placa lisa + declive → desliza; a carga separa | 6 |
| `im_move` | impacto + solto → empurra, ricocheteia | 8 |
| `te_prende` | cordão/malha + quem puxa ou passa → enrosca, arrasta, derruba | 12 |
| `pe_ancora` | bloco preso ao leve → o leve não vai | 2 |
| `pe_marca` | arrastar peso/andar + areia → rastro | 2 |
| `ve_leva` | vento + leve ou folha solta → voa | 9 |
| `ve_vela` | vento + folha G presa → arrasta o que a segura | 3 |
| `ve_derruba` | vento + leve em pé → vira | 2 |
| `ve_balanca` | vento/movimento + pendurado → oscila; vira som se bate | 10 |
| `ve_som` | vento + vaso G oco → uiva | 1 |
| `im_som` | impacto + duro/oco → som do material | 13 |
| `im_eco` | som + vaso G fixo → eco | 3 |
| `lu_reflete` | sol + polido → clarão dirigido | 5 |

### Calor e fogo (fase 3)

| Regra | Estímulo + condição → mudança | Usos |
|---|---|---|
| `ca_queima` | pele + material quente → dor | 5 |
| `ca_guarda` | sol/fogo + pedra/ferro → fica quente por um tempo | 1 |
| `ca_cozinha` | quente + carne/polpa → cozido; depois queimado | 6 |
| `fo_faisca` | sílex×ferro ou composto seco + atrito → faísca | 2 |
| `fo_acende` | faísca/brasa + seco inflamável → brasa, chama | 14 |
| `fo_fumaca` | fogo + úmido/verde/tecido → fumaça (sinal e cheiro) | 9 |
| `fo_apaga` | água/areia/massa fria + fogo → apagado | 4 |
| `lu_concentra` | sol + vidro curvo ou vaso de vidro cheio + seco → acende | 2 |

**Ações que a forma libera** (não são reações; várias já existem no jogo): pegar 20, comer 17, carregar 17, cobrir 16, arranjar 15, abrir 13, sentar 12, jogar 11, amarrar 11, beber 9, por_sobre 8, olhar 8, pendurar 7, bater 7, vestir 6, alcancar 5, subir 5, guardar 4, deitar 2.

## 7. Funções, sistemas e proibições

| Função | O que é | Por que as três camadas não bastam | Usos |
|---|---|---|---|
| `inscrição` | o objeto carrega um conteúdo legível (mapa, mensagem) | dois papéis iguais em forma, material e estado dizem coisas diferentes | 3 |
| `mecanismo` | armazena e solta movimento (relógio; depois caixa de música, mola) | nenhuma forma ou material faz algo seguir andando depois do gesto | 2 |

**Candidatas rejeitadas** (nenhuma função se repete o bastante para virar forma ou estado):
- ignição: é material (sílex; composto de ignição) + atrito + seco.
- abrir guarda-chuva, caixa ou garrafa: estado `abertura`.
- refletir: estado `polido`. Lente: vidro + vaso cheio.
- eco, uivo: vaso grande oco. Boiar: material + fechado.
- rebrotar: sistema de Renovação + estado `vivo`. Anêmona, ave, caranguejo: sistema de Animais.
- toxicidade, alimento: propriedade do tipo, já existe.

**Sistemas que as interações pedem** (uma interação pode pedir vários):

| Sistema | Interações |
|---|---|
| Espaço (relevo, lugar, rota, movimento) | 80 |
| Comportamento animal | 74 |
| Hábito e gosto | 65 |
| Crença e atribuição | 53 |
| Emoção | 39 |
| Corpo (ferida, dor, conforto) | 37 |
| Memória/episódios | 27 |
| Presença/jogador | 27 |
| Projetos | 19 |
| Clima e maré (ciclo) | 18 |
| Percepção e engano | 15 |
| Renovação/crescimento | 6 |

**Combinações proibidas.** A tabela de admissão libera 149 de 448 pares forma × material; fora dela o dado é rejeitado na carga.

| Forma | Materiais admitidos |
|---|---|
| bloco | madeira, borracha, pedra, sílex, coral, concha, osso, ferro, latão, vidro, cerâmica, argila, cera, polpa, fungo, carne, sal |
| placa | madeira, couro, borracha, pedra, concha, osso, casca, ferro, latão, vidro, cerâmica, argila |
| tora | madeira, pedra, osso, ferro |
| vara | madeira, fibra, osso, pena, casca, ferro, latão, vidro, fungo |
| ponta | madeira, pedra, sílex, coral, concha, osso, ferro, latão, vidro |
| gume | pedra, sílex, coral, concha, osso, ferro, latão, vidro, cerâmica |
| cunha | madeira, pedra, osso, ferro |
| folha | folha, fibra, tecido, couro, borracha, pena, ferro, latão, cera, papel, fungo |
| cordão | folha, fibra, tecido, couro, borracha, ferro, latão |
| malha | folha, fibra, couro, ferro |
| vaso | madeira, folha, fibra, tecido, couro, borracha, pedra, concha, osso, casca, ferro, latão, vidro, cerâmica, argila, areia, cera, papel |
| tampa | madeira, folha, tecido, couro, borracha, pedra, casca, ferro, latão, vidro, cerâmica, cera |
| tubo | madeira, osso, ferro, latão, cerâmica |
| gancho | madeira, pedra, concha, osso, ferro, latão |
| esfera | madeira, fibra, couro, borracha, pedra, casca, ferro, vidro, argila, polpa |
| monte | madeira, folha, fibra, pedra, coral, concha, vidro, argila, areia, cinza, lama, sal |

Proibições de estado: `decomposição` só em polpa, carne, fungo, folha, fibra; `oxidação` só em ferro; `encharcado` só em absorvente (os outros ficam no máximo `úmido`); `preparo` só em carne, polpa, fungo; `polimento` só em ferro, latão, vidro, concha; `monte` não tem `aberto/fechado`; `abertura` só em vaso e tubo. Vaso de papel ou areia é permitido e se desfaz com água.

**Juntar (sem perda):** madeira à deriva, lenha e tronco são tora de madeira (mudam tamanho e umidade); tábua e prancha são placa de madeira; cuia, concha-vaso e pote são vaso P (muda o material); fogueira é pilha de pedras + lenha em brasa, não objeto. **Não juntar:** cipó e corda (vivo × morto), ferro e latão, pedra e sílex, concha e osso.

**Falta no jogo atual:** forma como dado; tamanho/peso; conteúdo de vaso; faixas de estado; fragmentos por material (no lugar das transformações de origem e resultado fixos); emissores de estímulo além do clima; material em nascente e poça.

## 8. Primeiro catálogo

- **Formas (12):** bloco, placa, tora, vara, ponta, gume, folha, cordão, vaso, tampa, esfera, monte. Depois: cunha, malha, tubo, gancho.
- **Materiais (14):** madeira, folha, fibra, tecido, pedra, concha, casca, ferro, vidro, areia, papel, polpa, fungo, carne. Depois: os demais.
- **Estados (6):** umidade, integridade, decomposição, abertura, conteúdo, fixação.
- **Reações:** as 24 regras de fase 1 (água, quebra/corte, cheiro/ingestão).

| Passo | Cobre (de 382) | % | Das quais só composição |
|---|---|---|---|
| A. Recorte + só ações | 113 | 30% | 29 |
| B. Recorte + água, quebra, cheiro | 178 | 47% | 49 |
| C. Recorte + gravidade, tensão, vento, som, luz | 247 | 65% | 60 |
| D. Catálogo inteiro de formas e materiais + fases 1 e 2 | 293 | 77% | 75 |
| E. Catálogo inteiro + fogo | 330 | 86% | 90 |

- Teto físico: 330 (86%). O resto é só sistema.
- Uma interação só conta se **todas** as formas, materiais e regras dela estão no passo (critério estrito).
- Exemplos que o passo B já dá: coco que abre na pedra, mapa que se desfaz, garrafa que vira caco, fruta que apodrece e cheira, balde de água do mar.
- A fase 2 depende de o mundo ter declive, altura e apoio (sistema de Espaço); sem isso, `gr_*` não tem o que ler.

## 9. Decisões do operador

| # | Pergunta | Opções | Recomendo |
|---|---|---|---|
| 1 | Quais funções existem? | a) só `inscrição` e `mecanismo`, como dados, sem implementar agora; b) nenhuma; c) lista aberta | **a**: fecha a porta a exceção por objeto e não custa nada agora |
| 2 | Tamanho e peso? | a) atributo da parte em 3 faixas; b) formas separadas (pedra grande) | **a** |
| 3 | Como Wilson lembra os estados? | a) só faixas visíveis, nova substitui; b) todos os eixos; c) faixas com histórico | **a**: o detalhe tipado fica no mundo e nas propriedades; histórico, se vier, em episódios |
| 4 | Recorte da primeira implementação? | a) água, quebra e cheiro (47%); b) já com gravidade e vento (65%); c) com fogo | **a**, admitindo desde o início os dados do catálogo rico |
| 5 | Qual sistema vem depois das reações? | a) Animais (caranguejo); b) Espaço (relevo, altura, lugar); c) Crença/atribuição | **b** (o mínimo: apoio, altura, declive) e depois **a**: quase empatados (80 × 74), mas queda e rolagem dependem de espaço; o relatório põe animais no bloco 4 |
| 6 | Objeto composto? | a) partes ligadas pelas relações atuais (guarda-chuva = folha + varas); b) uma forma única por objeto | **a**: quebrar solta as partes sem regra própria. Passa pelo desenho antes de virar tarefa |
