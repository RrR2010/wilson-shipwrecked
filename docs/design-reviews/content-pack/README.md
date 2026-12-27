# Pacote de conteúdo: catálogo refinado

Status: OPEN

Este é o catálogo que sobrou depois de juntar, cortar e conferir os oito rascunhos (mais de 110 fichas de objeto e mais de 30 obras). É só texto de desenho: nada foi implementado, nada entra no jogo por este PR.

## Em uma olhada

| Item | Total |
|---|---|
| Objetos novos | **99** (7 âncoras, 26 de papel, 66 variações) |
| Obras | **30** (11 pequenas, 7 grandes, 9 expressivas, 3 de sonho) |
| Feitos | 10 |
| Modelos 3D novos | 33 objetos; os outros 66 reusam um modelo com outra cor, tamanho ou textura |
| Obras por sentido | segurança 7, fartura 7, beleza 5, companhia 4, maestria 4, partir 3 |
| Obras por onda | A2: 1, A3: 13, B5: 3, B-fire: 3, C7: 9, C8: 1 |

Camadas: 7% âncora, 26% papel, 67% variação (alvo 5/25/70, dentro da folga de 10 pontos).

### Como foi conferido

Um script de rascunho (fora do repositório) recalculou as capacidades de cada ficha a partir das peças, com as mesmas regras de `content/core_composition.json`, e conferiu: forma combina com material; o que a ficha diz usar as peças permitem; quem quer o objeto consegue pegá-lo; cada vaga de obra tem pelo menos três candidatos; contagem de peças por escala; etapas cobrindo cada peça essencial. Sobrou zero erro **nessa** conferência. Ela não é o validador do jogo (ainda não existe), então trate como triagem, não como garantia.

## As dez melhores ideias

1. **Mesa do Gerald.** Ele serve jantar para dois; o convidado come os dois pratos e leva a colher.
2. **Sino do ladrão.** Gerald rouba, o sino toca e Gerald descobre que gosta do sino.
3. **Monumento torto.** Erguido para si mesmo, vira poleiro do Gerald. Se cair, nasce a ambição de reparo.
4. **Jangada.** Ele faz o discurso de despedida e o mar o devolve antes da última frase. Liga com a lógica de voltar (C8).
5. **Sala do capitão.** O luxo completo, com poltrona e caneca, até uma visita de verdade cagar no telhado.
6. **Ninho do penhasco + escada.** Comida no alto, com uma dona que bica; dá razão para construir.
7. **Castelo de areia.** Âncora barata, visível, que o mundo desfaz e ele refaz.
8. **Pedra desenhada + bilhete na garrafa.** Alguém esteve aqui antes, sem precisar de história escrita.
9. **Cisterna.** Ele cava o buraco perfeito e o caranguejo se muda antes do primeiro copo.
10. **Pista de pinos.** Um jogo de verdade com um adversário que rouba peça.

## Como os temas se conectam

- **Praia → tudo:** o casco naufragado e a maré trazem pano, ferro, vidro e corda, que viram peça das obras do acampamento e das brincadeiras.
- **Mata → horta → acampamento:** larvas, goiabas, resina, folhas e cipó alimentam o canteiro, a despensa e o fogo.
- **Gerald (o pássaro), gaivota e caranguejo** querem coisas específicas (brilho, leve, comida). Quase toda obra de segurança existe por causa deles e quase toda obra de companhia os traz de propósito.
- **Caverna:** barro, ocre e cristal dão beleza e água; o desenho antigo aponta para a ambição de partir.

## Por tema

### Costa ([fichas](costa.md)): 13 objetos, 3 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **jangada** (sonho, partir, C8) | tenta partir | Empurra a jangada com um discurso de despedida; o mar o devolve antes de ele terminar a frase. |
| **muro de pedrinhas** (pequena, segurança, A3) | cerca o estoque | Ergue o muro contra a gaivota; a gaivota passa por cima, que é o que gaivotas fazem, e ele fica muito magoado. |
| **poste de carrilhões** (expressiva, beleza, A3) | enfeita a praia | Pendura a última concha, fecha os olhos para ouvir e, quando abre, falta uma concha. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| castelo de areia (âncora) | mexe por curiosidade; examina | Capricha numa torre com janela de concha; o primeiro chute desfaz metade e ele finge que era o plano. |
| rede da maré (papel) | amarra; peça de poleiro do ninhal | Joga a rede na poça e tira uma bota, um caranguejo ofendido e a certeza de que pescar é ciência. |
| lapas (papel) | come | Tenta arrancar uma lapa com o dedo e é a lapa que não solta mais o dedo. |
| bilhete na garrafa (papel) | mexe por curiosidade; examina | No bilhete há um barco desenhado, um pássaro de capitão e uma seta para a caverna; quem desenhou parece muito confiante. |
| bóia de vidro (variação) | peça de roda de batuque; mexe por curiosidade | Empurra a bóia para o fundo de um balde para provar que ela afunda; ela volta e bate no queixo dele. |
| alga seca (variação) | amarra; peça de braseiro de fumaça | Amarra a cerca com alga; ao secar ela aperta tanto que nem ele consegue desamarrar. |
| pedaço de coral (variação) | peça de pista de pinos; carrega | Bate pedra no coral à espera de uma faísca; sai um caranguejo indignado. |
| galho de coral (variação) | carrega; peça de alvo de pontaria | Cutuca a areia com o galho; o caranguejo lê aquilo como declaração de guerra. |
| vidro do mar (variação) | peça de poste de carrilhões; mexe por curiosidade | Acha um caco verde e anuncia um tesouro; no terceiro dia tem doze tesouros e nenhum bolso. |
| concha de raspar (variação) | peça de poste de carrilhões; carrega | Usa a concha como faca para abrir um coco: corta o dedo, o coco fica inteiro. |
| osso de siba (variação) | carrega; mexe por curiosidade | Risca um peixe na pedra com o osso; Gerald tenta comer o desenho. |
| búzio comprido (variação) | peça de poste de carrilhões; grita dentro | Fala dentro do búzio para ouvir a própria voz grave, gosta demais e passa a dar ordens ao caranguejo. |
| bóia vermelha (variação) | carrega; mexe por curiosidade | Prende a bóia como marco; Gerald pousa nela e passa a dar as ordens dali. |

### Horta ([fichas](horta.md)): 12 objetos, 3 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **canteiro** (grande, fartura, A3) | planta comida | Cerca o canteiro contra o caranguejo e percebe, do lado de dentro, o caranguejo. |
| **braseiro de fumaça** (pequena, segurança, B-fire) | espanta bichos com fumaça | Sopra a fumaça para o lado dos bichos; o vento devolve e quem foge é ele. |
| **treliça de cabaça** (expressiva, beleza, A3) | cultiva cabaças | A cabaça sobe a treliça e ele posa ao lado, orgulhoso como se tivesse subido junto. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| monte de terra preta (âncora) | peça de canteiro; examina | Deita de bruços na terra para saber se ela respira. |
| punhado de sementes (papel) | come; peça de canteiro | Prova uma semente, faz careta e planta o resto como castigo. |
| monte de algas (papel) | peça de braseiro de fumaça; examina | Cheira a mar de três dias, e ele espalha no canteiro com orgulho de quem planta rosas. |
| tora com larvas (papel) | come; peça de berçário de larvas | Racha a tora atrás de lenha e encontra um almoço que se contorce. |
| saquinho de sementes (papel) | guarda coisas; peça de despensa de salvados | Guarda as sementes no saquinho e o saquinho some; reaparece dias depois, na caverna. |
| monte de barro (variação) | mexe por curiosidade; examina | O barro gruda no pé; ele passa a tarde negociando a própria liberdade. |
| vasinho de terra (variação) | peça de canteiro; examina | Espeta um galho num montinho e apresenta a todos como seu jardim. |
| monte de cinza (variação) | peça de canteiro; examina | Sopra a cinza para ver se sobrou brasa e vira um fantasma até a hora do banho. |
| sementes verdes (variação) | peça de canteiro; come | Cheira para ver se já amadureceu; cheira de novo dez minutos depois, por desconfiança. |
| graveto com larva (variação) | come; peça de berçário de larvas | O graveto pula na mão dele e os dois gritam. |
| cabaça-balde (variação) | bebe; guarda coisas; peça de treliça de cabaça | Enche na nascente, tropeça e volta com metade da água e toda a areia. |
| furador de plantar (variação) | carrega; peça de braseiro de fumaça | Faz uma fileira perfeita de buracos e esquece em quais já pôs semente. |

### Naufrágio ([fichas](naufragio.md)): 13 objetos, 4 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **despensa de salvados** (grande, fartura, B5) | guarda comida coberta | Fecha a despensa, confere a tranca, confere de novo, e a gaivota assiste anotando. |
| **mastro de vigia** (grande, partir, A3) | sinaliza para o mar | Hasteia o trapo para o horizonte; a única resposta é um pássaro que pousa no topo e assume o posto. |
| **sala do capitão** (sonho, segurança, A3) | senta, cobre-se e descansa com luxo | Senta na poltrona, cruza as pernas, levanta a caneca para visitas imaginárias, e uma visita de verdade caga no telhado. |
| **rede de dormir** (pequena, segurança, A2) | dorme melhor | Deita com um suspiro de rei, a rede vira e ele acorda de bruços olhando o caranguejo. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| lanterna de navio (âncora) | mexe por curiosidade; examina; peça de mastro de vigia | Passa um tempo fazendo caretas no vidro, até a careta de um pássaro aparecer atrás da dele. |
| caldeirão de bordo (papel) | guarda coisas; deixa para juntar água | Gerald toma banho no caldeirão antes de ele ser estreado. |
| baú de salvados (papel) | guarda coisas; peça de despensa de salvados | Guarda o jantar no baú, fecha com pompa e senta em cima para o caso de o jantar tentar fugir. |
| barril estanque (papel) | peça de sala do capitão; mexe por curiosidade | Sobe no barril para mostrar equilíbrio a ninguém; ninguém viu a queda, exceto o caranguejo. |
| gancho de ferro (papel) | carrega; usa para bater | Pendura o gancho no cinto, se sente um capitão e passa o dia preso em tudo. |
| caixote que chocalha (papel) | mexe por curiosidade; peça de mesa do Gerald | Passa o dia imaginando ouro; quando quebra, é um guizo. Ele guarda o guizo como se fosse ouro. |
| trapo encerado (variação) | peça de fogueira; peça de pira de sinal | Guarda o trapo no bolso para o dia do fogo; o dia do fogo chega e ele está assoando o nariz com ele. |
| vela rasgada (variação) | peça de rede de dormir; peça de jangada | Estende a vela como toldo, o vento a enche e ele atravessa a praia agarrado a ela. |
| bota de borracha (variação) | guarda coisas; peça de bacia do gotejo | Usa a bota de balde; Gerald usa a bota de casa. |
| fivela de latão (variação) | peça de mastro de vigia; peça de jangada | Prega a fivela no mastro com cerimônia; Gerald assiste, espera o fim e leva. |
| bolinha de gude (variação) | peça de pista de pinos; mexe por curiosidade | Rola a bolinha para o caranguejo, o caranguejo devolve, e a partida dura até escurecer. |
| caneca de latão (variação) | bebe; peça de sala do capitão | Levanta o dedo mindinho para beber água de chuva. |
| rolo de cabo (variação) | peça de jangada; peça de escada do penhasco | Tenta desenrolar o cabo e termina enrolado nele, pedindo calma a si mesmo. |

### Ninhal ([fichas](ninhal.md)): 12 objetos, 3 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **poleiro do ninhal** (expressiva, companhia, C7) | atrai a gaivota | Monta o poleiro para a gaivota; Gerald chega primeiro e não divide. |
| **sino do ladrão** (pequena, segurança, A3) | espanta o Gerald | Gerald rouba e o sino toca; Gerald descobre que gosta do sino. |
| **escada do penhasco** (grande, fartura, C7) | alcança os ovos | Sobe com um ovo na boca; a escada range e ele descobre que não sabe gritar de boca cheia. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| ninho do penhasco (âncora) | come; examina | Ergue a cabeça por cima da borda para olhar e dá de cara com a dona. |
| escada de cipó (papel) | peça de escada do penhasco; carrega | Sobe até a metade, o degrau range e Gerald vem conferir se a escada é dele. |
| ovo de gaivota (papel) | come | Carrega dois ovos com todo o cuidado do mundo e tropeça no único coco da praia. |
| apito de osso (papel) | mexe por curiosidade; carrega | Ele apita, Gerald responde, ele apita mais alto; meia hora depois os dois estão roucos. |
| montinho de guano (variação) | peça de canteiro; examina | Cai na cabeça dele no exato momento em que ele diz que está tudo sob controle. |
| pena cinza (variação) | mexe por curiosidade; carrega | Põe a pena atrás da orelha e passa a falar com mais autoridade. |
| ovo azulado (variação) | come | Bonito demais para comer. Admira o ovo a tarde toda e o come no jantar. |
| escada curta (variação) | peça de escada do penhasco; carrega | Sobe numa pedra com a escada curta, consegue, e descobre que descer é outro assunto. |
| flauta de osso (variação) | mexe por curiosidade; carrega; peça de roda de batuque | Tenta uma melodia; o único que reconhece a música é Gerald, que a estraga de propósito. |
| seixo com anel (variação) | carrega; usa para bater | Gerald senta em cima para chocar. |
| conta azul (variação) | peça de mesa do Gerald; mexe por curiosidade | Gerald leva a conta e deixa no lugar um botão. O botão era da camisa dele. |
| forquilha (variação) | peça de poleiro do ninhal; peça de escada do penhasco | Acha a forquilha perfeita e passa dez minutos usando como espada antes de usar como poste. |

### Caverna ([fichas](caverna.md)): 12 objetos, 3 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **bacia do gotejo** (pequena, fartura, A3) | coleta água | Espera a bacia encher gota a gota, vira as costas um instante e acha Gerald tomando banho. |
| **mural de ocre** (expressiva, beleza, A3) | pinta | Pinta um autorretrato; fica com três braços e ele defende cada um. |
| **bancada de lascar** (pequena, maestria, C7) | quebra e lasca melhor | Arruma as pedras como um mestre, bate no próprio dedo como um aprendiz. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| pedra de cristal (âncora) | mexe por curiosidade; examina; peça de mural de ocre | Gerald vê o brilho, puxa, não aguenta o peso e finge que só estava olhando. |
| ponta que goteja (papel) | bebe; peça de bacia do gotejo | Espera a gota de boca aberta; a gota cai na cabeça do Gerald. |
| pote de barro (variação) | guarda coisas; bebe; peça de bacia do gotejo | Enche o pote, comemora o primeiro gole limpo e derruba o pote comemorando. |
| fungo que brilha (variação) | mexe por curiosidade; examina | Leva o fungo no bolso e, à noite, procura o fungo pelo bolso que brilha na cintura de um desconhecido: ele mesmo. |
| pedra desenhada (variação) | mexe por curiosidade; examina; peça de mural de ocre | Um desenho antigo: um barco, um boneco acenando e, ao lado, outro de braços cruzados. |
| potinho de barro (variação) | guarda coisas; bebe; peça de bacia do gotejo | Cabe tão pouco que ele vai e volta da nascente cinco vezes, orgulhoso de cada viagem. |
| jarro vidrado (variação) | guarda coisas; bebe | Admira o próprio reflexo no jarro e ajeita o cabelo antes de beber. |
| lasca de cristal (variação) | peça de mural de ocre; mexe por curiosidade | Levanta a lasca contra o sol para admirar e Gerald a colhe da mão dele como uma fruta. |
| pedra de ocre (variação) | peça de mural de ocre; carrega | Lambe o ocre achando que é sal e sorri vermelho o dia todo sem saber. |
| torrão de barro (variação) | peça de mural de ocre; mexe por curiosidade | Modela um bichinho; fica tão feio que ele promete cuidar dele assim mesmo. |
| lamparina de barro (variação) | guarda coisas; peça de sala do capitão | Guarda uma única conta azul na lamparina e a chama de cofre. |
| pedra de fogo (variação) | faz fogo; carrega | Bate duas pedras, uma faísca pula e ele pede desculpa à pedra. |

### Mata ([fichas](mata.md)): 13 objetos, 3 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **cisterna de tronco** (grande, fartura, B5) | junta e guarda água | Cava um buraco perfeito, a chuva enche, e o caranguejo se muda antes do primeiro copo. |
| **berçário de larvas** (pequena, fartura, A3) | cria larvas | Cria larvas como quem cria galinhas e comete o erro de dar nome à primeira. |
| **moldura da vista** (expressiva, beleza, A3) | admira a vista | Enquadra o mar com todo o cuidado; Gerald se posta exatamente no meio do quadro. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| tronco oco (âncora) | batuca; mexe por curiosidade; peça de roda de batuque | Grita dentro do tronco para ouvir o eco e o eco vem com um besouro. |
| goiaba-do-mato (papel) | come; peça de berçário de larvas | A goiaba cai, rola, ele corre atrás, a gaivota corre atrás dele. |
| orquídea do tronco (papel) | mexe por curiosidade; examina | Cumprimenta a flor toda manhã; um dia ela está atrás da orelha de Gerald. |
| resina (variação) | peça de jangada; carrega | Cola o dedo na testa sem querer e passa um tempo muito pensativo. |
| larva da madeira (variação) | come; peça de berçário de larvas | A larva se enrola no dedo e ele faz cara de quem foi traído. |
| casca de tronco (variação) | peça de lenheiro; peça de berçário de larvas | Põe a casca na cabeça como chapéu de chuva; chove por dentro. |
| placa de fibra dura (variação) | peça de lenheiro; peça de canteiro | Usa a placa como escudo contra a gaivota; a gaivota ataca por trás. |
| resina escura (variação) | peça de jangada; peça de pira de sinal | Cheira, aperta, gruda; dali em diante segura tudo com a mesma mão, querendo ou não. |
| larva gorda (variação) | come; peça de berçário de larvas | Sente pena antes de comer; a pena dura até a segunda mordida. |
| goiaba azeda (variação) | come | Morde, faz a cara e, por teimosia, morde de novo. |
| caroço duro (variação) | peça de pista de pinos; usa para bater | Cospe o caroço longe, mede a distância em passos e tenta bater o recorde. |
| folhona (variação) | peça de despensa de salvados; peça de rede de dormir | Anda debaixo da folha como se fosse um guarda-chuva e tromba em tudo. |
| cipó longo (variação) | peça de escada do penhasco; peça de rede de dormir | Puxa o cipó para ver onde termina; termina em cima dele. |

### Acampamento ([fichas](acampamento.md)): 13 objetos, 5 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **fogueira** (pequena, segurança, B-fire) | faz fogo e cozinha | Acende, comemora, dança em volta, e dança tanto que apaga. |
| **lenheiro** (grande, fartura, B5) | guarda e seca lenha | Empilha a lenha com tanto capricho que se recusa a queimar a de cima. |
| **tear de cipó** (pequena, maestria, C7) | trança cestos | Tece a primeira cesta tão torta que ela roda sozinha. |
| **banco da praia** (pequena, segurança, A3) | senta para olhar | Senta para ver o pôr do sol, o banco tomba para trás e ele vê o céu inteiro. |
| **pira de sinal** (grande, partir, B-fire) | acende um sinal | Acende o sinal no meio do cochilo do Gerald; o navio não vem, o Gerald vem tirar satisfação. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| tufo de fibra de coco (âncora) | faz fogo; peça de fogueira | Sopra o tufo com tanta força que a fibra entra no nariz e espirra três vezes, sem fogo nenhum. |
| cesto trançado (papel) | guarda coisas; peça de despensa de salvados | Gerald usa o cesto de chapéu e sai marchando. |
| tocha (papel) | carrega; peça de pira de sinal | Ergue a tocha como herói e queima a própria franja. |
| cepo (papel) | peça de banco da praia; peça de bancada de lascar | Declara o cepo mesa, banco e travesseiro, nessa ordem, no mesmo dia. |
| sal do mar (variação) | carrega; mexe por curiosidade | Salga a primeira comida assada com entusiasmo e passa a tarde procurando água. |
| cesto grande (variação) | guarda coisas; peça de despensa de salvados | Entra no cesto para ver se cabe; cabe; não sai. |
| maço de folha seca (variação) | faz fogo; peça de fogueira | Junta um maço perfeito e o maço perfeito vai embora com o primeiro chute. |
| tocha de palha (variação) | carrega; peça de pira de sinal | Faz tanta fumaça que pede socorro sem querer. |
| carapaça-tigela (variação) | guarda coisas; peça de bacia do gotejo | Serve água nela enquanto o caranguejo observa; ninguém comenta. |
| graveto seco (variação) | peça de fogueira; peça de braseiro de fumaça | Arruma os gravetos por tamanho, admira e não quer mais queimar. |
| vela de cera (variação) | peça de fogueira; peça de pira de sinal | Guarda a vela para uma ocasião especial e inventa ocasiões especiais. |
| chapa de ferro (variação) | usa para bater; peça de roda de batuque | Bate na chapa para anunciar o jantar; só o caranguejo aparece. |
| esteira de fibra (variação) | peça de rede de dormir; peça de banco da praia | Deita na esteira nova, suspira fundo e descobre que ela está em cima de um formigueiro imaginário: ele coça meia hora. |

### Brincadeiras ([fichas](brincadeiras.md)): 11 objetos, 6 obras

| Obra (tipo, onda) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| **pista de pinos** (expressiva, companhia, C7) | joga boliche | Faz um strike, comemora de braços abertos, e Gerald já está indo embora com um pino. |
| **roda de batuque** (expressiva, companhia, C7) | batuca para visitas | Toca para uma plateia de um caranguejo, que sai no meio; ele muda o repertório. |
| **trave de equilíbrio** (sonho, maestria, C7) | treina equilíbrio | Atravessa de braços abertos, a um passo do fim olha para ver se alguém está vendo. |
| **alvo de pontaria** (pequena, maestria, C7) | treina pontaria | Erra nove vezes, acerta a décima de olhos fechados e nunca mais abre mão da técnica. |
| **monumento torto** (expressiva, beleza, A3) | ergue um monumento | Ergue um monumento a si mesmo; Gerald o adota como poleiro e, na prática, o monumento passa a ser dele. |
| **mesa do Gerald** (expressiva, companhia, C7) | janta com o Gerald | Serve o jantar para dois; o convidado come os dois pratos e leva a colher. |

| Objeto (camada) | O que o Wilson faz | O momento engraçado |
|---|---|---|
| cordão de conchas (papel) | mexe por curiosidade; carrega; peça de poste de carrilhões | Pendura para ouvir o vento; o que ouve é Gerald puxando uma concha por vez. |
| pino de coco (papel) | peça de pista de pinos; mexe por curiosidade | Arruma três, derruba dois e discute o terceiro com o caranguejo. |
| boneco de barro (papel) | mexe por curiosidade; conversa | Faz o boneco com um nariz enorme, a chuva leva o nariz e ele pede desculpas ao boneco. |
| dado de osso (papel) | mexe por curiosidade; chuta | Joga o dado para decidir se vai trabalhar; joga até sair que não. |
| pião (papel) | mexe por curiosidade; examina | O pião roda, ele prende a respiração, o caranguejo atravessa a arena. |
| cordão de vidro (variação) | mexe por curiosidade; carrega; peça de poste de carrilhões | Os cacos tilintam tão bonito que ele passa a quebrar garrafa com cara de artista. |
| pino de pedra (variação) | peça de pista de pinos; carrega | Não cai nunca. Ele declara o pino campeão. |
| pino de madeira (variação) | peça de pista de pinos; carrega | Conta quantos sobraram e finge que sobraram mais. |
| boneco de louça (variação) | mexe por curiosidade; conversa | Desconfia que o boneco novo está julgando e o vira de costas. |
| bola de casca (variação) | peça de pista de pinos; chuta; mexe por curiosidade | Chuta a bola na pedra e a bola, leal, volta direto na cara dele. |
| pedra de quicar (variação) | usa para bater; carrega | Três quiques! Olha em volta para ver se alguém viu. Ninguém viu. |

## O que foi cortado e por quê

| Corte | Motivo |
|---|---|
| Variantes "molhado" e "podre" (casca, fibra, alga, goiaba, larva) | O motor já tem umidade e apodrecimento como estados; ficha separada duplica. |
| Segundo colar de conchas, segundos cacos de vidro do mar, segundos potes de chuva e velas rasgadas | Iguais a algo do rascunho ou do catálogo. |
| Duas jangadas e dois carrilhões de conchas | Viraram uma obra cada. |
| Despensa de pedra, despensa da gruta, cofre de sementes, cesto do dia, depósito de sal, poço da maré | Cinco "guardar" iguais; ficaram despensa, cisterna e lenheiro, cada um com uma função diferente. |
| Bolsa trançada como obra | Virou o tear, que ensina a fazer cesto. |
| Canteiro de guano; toldo de vela | Repetem o canteiro e o `rain_shelter` que já existe. |
| Fichas impossíveis (bloco de terra, folha de osso, tufo de fungo, copa de vidro, bola de guano) | Forma não combina com material nas regras do jogo. Foram refeitas ou cortadas. |
| "Problema" e "surpresa" como camada de objeto | Não existem na ficha. Ficaram como texto no fim de cada tema. |
| Morcegos e vespeiro | Pedem ator novo que só serve a um tema, e ferrão é dano sem regra. |
| Pipas | Não há vento no clima. |
| Tufo de penugem | Nada conseguia usá-lo de forma visível. |
| Gerald como caranguejo ou bicho de quatro patas | Gerald é um pássaro; as situações foram reescritas. |

Também rebaixei para variação várias fichas "de papel" que eram só uma versão de algo existente (pedra desenhada, fungo que brilha, resina, larva da madeira).

## Decisões para você

Para cada regra nova pedida pelos rascunhos, minha recomendação. "Incluir" significa que vale o trabalho na onda indicada.

| # | Regra | Quem precisa | Recomendação |
|---|---|---|---|
| 1 | Três olhares novos: **pedroso**, **terroso**, **pigmento** (como "brilhante" e "redondo") | fogueira, muro, braseiro, monumento, bacia, canteiro, mural | **Incluir em A3.** É pequeno. Sem eles, um graveto servia de pedra de fogueira. |
| 2 | Obra que **produz** objeto (`made_by`) | cesto, cesto grande, esteira, tocha, cinza | **Incluir em B5.** Quase de graça e dá motivo para o tear. |
| 3 | Transformações novas (quebrar casco, rachar tora, cortar, sacudir árvore, comer goiaba) | várias fichas; cada tema lista as suas no topo | **Incluir junto de cada kit.** É dado, como `break_crate`. |
| 4 | Fogo: `burns`, combustível, faísca, cozinhar | fogueira, braseiro, pira, assados | **Incluir (B-fire, já no desenho).** |
| 5 | Guardar e tirar (`put_in`, `take_out`) | despensa, cisterna, lenheiro | **Incluir (B5, já no desenho).** |
| 6 | Atrair, facilitar, flutuar | 10 obras | **Incluir (C7/C8, já no desenho).** |
| 7 | Desenhar na areia | dica de ambição | **Incluir (B6, já no desenho).** |
| 8 | Ciclo de maré e erosão da areia | castelo de areia, maré alta | **Adiar** para depois de C8. A tempestade cumpre o papel por enquanto. |
| 9 | Clima de vento | pipas, varal | **Adiar.** |
| 10 | Ovo que choca, filhote que segue | surpresa do ninhal | **Adiar**, mas é forte: vale um bloco próprio depois de C. |
| 11 | Bicho morando dentro de objeto | tronco que responde o batuque | **Adiar.** |
| 12 | Esconderijo conhecido do Gerald | caverna | **Adiar.** |
| 13 | Alcance de lugares altos | ninho, escada | **Adiar.** Por ora `high` é só um lugar de obra; a escada facilita. |
| 14 | Luz no escuro | lanterna, fungo | **Adiar** até o fogo estar no ar. |
| 15 | Sal conserva comida | sal do mar | **Adiar.** |
| 16 | Plantar, broto, material "semente" | horta | **Adiar.** `grows` cobre o essencial. |
| 17 | Rolar a bola, andar na trave | pista, trave | **Adiar.** `kick` e `balance_on_head` servem. |
| 18 | Calor guardado em pedra; resina que gruda ou endurece; barro que amolece; vidro que corta a boca; adubo; isca; morcegos; vespas; campo `scarce` | diversos | **Descartar.** Custo alto para um momento só. A escassez vem da taxa de chegada. |

### Outras decisões

- **A. Ordem de carga.** Recomendo carregar primeiro **Costa e Horta** (25 objetos), como o relatório sugeria. O pacote inteiro somado em `at_once` dá 302 coisas possíveis. Decisão do operador (2026-12-26): **não há limite de 200 coisas ativas**; o mundo deve ser rico, e o desempenho é otimizado depois se for preciso. A carga em etapas é só ordem de trabalho.
- **B. Maestria e partir são nível 4, mas há obras pequenas com esses sentidos** (bancada de lascar, tear, alvo de pontaria). O desenho liga nível 4 a "sonho". Recomendo: deixar as pequenas existirem e só as de sonho virarem ambição.
- **C. Modelos novos passam de 30% em seis dos oito kits** (todos menos costa e caverna). O validador vai avisar. Recomendo aceitar: a silhueta própria é o que faz o objeto ser reconhecido.
- **D. Condições de vaga.** `capability: structural_member` aceita tanto tábua quanto graveto. Se quiser obras com cara mais fiel (cama só de pano, parede só de tábua), precisamos de mais condições. Recomendo ver na tela antes.

## Lista de modelagem

Obras não precisam de modelo próprio: os objetos das vagas aparecem sobre **6 moldes** (`heap` 8 obras, `platform` 6, `stake` 5, `frame` 5, `lashing` 4, `pit` 2). Os moldes são o primeiro trabalho de modelagem.

### Modelos novos (33)

| Modelo | Kit | Silhueta |
|---|---|---|
| `sand_castle` (castelo de areia) | Costa | torre troncuda de areia com três janelas, uma torta |
| `drift_net` (rede da maré) | Costa | malha frouxa de fibra com borda de corda |
| `limpets` (lapas) | Costa | cone baixo e riscado, em cacho |
| `black_soil` (monte de terra preta) | Horta | monte largo e escuro, topo remexido |
| `seed_heap` (punhado de sementes) | Horta | montinho pontilhado cor de areia |
| `wrack_heap` (monte de algas) | Horta | monte marrom, úmido e brilhante |
| `seed_bag` (saquinho de sementes) | Horta | saco de pano amarrado na boca |
| `ship_lantern` (lanterna de navio) | Naufrágio | gaiola redonda de latão com globo de vidro e alça |
| `ship_kettle` (caldeirão de bordo) | Naufrágio | panela funda de ferro com alça de gancho |
| `salvage_trunk` (baú de salvados) | Naufrágio | baú azul desbotado com fecho de ferro |
| `buoyant_cask` (barril estanque) | Naufrágio | barrilzinho com dois aros |
| `iron_hook` (gancho de ferro) | Naufrágio | gancho curvo enferrujado |
| `cliff_nest` (ninho do penhasco) | Ninhal | tigela alta de fibra, forro de penas, pedra respingada de branco |
| `nest_ladder` (escada de cipó) | Ninhal | cordão pendente com nós e dois degraus |
| `gull_guano` (montinho de guano) | Ninhal | monte branco baixo |
| `bone_whistle` (apito de osso) | Ninhal | osso branco com furos e alça de couro |
| `clay_pot` (pote de barro) | Caverna | jarro bojudo de barro ocre |
| `drip_spike` (ponta que goteja) | Caverna | estalagmite creme com topo molhado |
| `hollow_log` (tronco oco) | Mata | tronco deitado, oco nas duas pontas, com musgo |
| `resin_lump` (resina) | Mata | gota âmbar achatada com escorridos |
| `wild_guava` (goiaba-do-mato) | Mata | fruta redonda verde-amarela |
| `wood_grub` (larva da madeira) | Mata | larva gorducha e pálida |
| `orchid` (orquídea do tronco) | Mata | tufo com uma flor lilás |
| `coir_tuft` (tufo de fibra de coco) | Acampamento | tufo marrom cabeludo |
| `woven_basket` (cesto trançado) | Acampamento | cesto de trama grossa |
| `torch` (tocha) | Acampamento | vara com cabeça de fibra chamuscada |
| `sea_salt` (sal do mar) | Acampamento | montinho branco em crosta |
| `chopping_block` (cepo) | Acampamento | toco cortado reto |
| `shell_chime` (cordão de conchas) | Brincadeiras | cordão com cascata de conchas |
| `coconut_pin` (pino de coco) | Brincadeiras | pino gordinho com cabeça redonda |
| `clay_figure` (boneco de barro) | Brincadeiras | figura de barro com cabeça redonda |
| `bone_die` (dado de osso) | Brincadeiras | cubo de osso com furos |
| `spinning_top` (pião) | Brincadeiras | pião de madeira com disco |

### Reuso com outra superfície (66 objetos, 37 modelos base)

| Modelo base | Usado por |
|---|---|
| `round_stone` | pedaço de coral, ovo de gaivota, ovo azulado, seixo com anel, conta azul, pedra de cristal, pedra de ocre, torrão de barro, caroço duro |
| `stake` | galho de coral, furador de plantar, graveto seco, vela de cera, forquilha |
| `flat_stone` | osso de siba, pedra desenhada, chapa de ferro, pedra de quicar |
| `shell_bowl` | concha de raspar, lamparina de barro, carapaça-tigela |
| `black_soil` | monte de barro, vasinho de terra, monte de cinza |
| `buoy` | bóia de vidro, bóia vermelha |
| `bottle` | bilhete na garrafa, jarro vidrado |
| `rope` | alga seca, rolo de cabo |
| `broken_mirror` | vidro do mar, lasca de cristal |
| `driftwood` | tora com larvas, graveto com larva |
| `gourd` | cabaça-balde, potinho de barro |
| `leather_ball` | bolinha de gude, bola de casca |
| `plank` | casca de tronco, placa de fibra dura |
| `thatch_bundle` | maço de folha seca, esteira de fibra |
| `coconut_pin` | pino de pedra, pino de madeira |
| `conch` | búzio comprido |
| `seed_heap` | sementes verdes |
| `crate` | caixote que chocalha |
| `blanket_scrap` | trapo encerado |
| `sailcloth` | vela rasgada |
| `old_boot` | bota de borracha |
| `old_coin` | fivela de latão |
| `husk_cup` | caneca de latão |
| `feather` | pena cinza |
| `nest_ladder` | escada curta |
| `bone_whistle` | flauta de osso |
| `mushroom` | fungo que brilha |
| `sharp_flint` | pedra de fogo |
| `resin_lump` | resina escura |
| `wood_grub` | larva gorda |
| `wild_guava` | goiaba azeda |
| `palm_frond` | folhona |
| `fiber_vine` | cipó longo |
| `woven_basket` | cesto grande |
| `torch` | tocha de palha |
| `shell_chime` | cordão de vidro |
| `clay_figure` | boneco de louça |
