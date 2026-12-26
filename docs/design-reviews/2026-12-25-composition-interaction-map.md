Status: OPEN

# Mapa de composição (objetos e interações)

IDs de linha: A = sobrevivente, B = sobrevivente 2, C = comédia, D = comédia 2; `e` = esperada, `u` = inusitada. Classe: COMP só composição; MIX composição + sistema; SIS só sistema; FUN função. Regras e ações: `2026-12-25-composition-catalogue-draft.md`. Sistemas: es=Espaço (relevo, lugar, rota, movimento), an=Comportamento animal, hb=Hábito e gosto, cr=Crença e atribuição, em=Emoção, cp=Corpo (ferida, dor, conforto), mm=Memória/episódios, pr=Presença/jogador, pj=Projetos, cl=Clima e maré (ciclo), pc=Percepção e engano, rn=Renovação/crescimento.

## Objetos (fundidos)

| id | nomes nos brainstorms | partes: forma(material, tamanho) | estados / função | interações |
|---|---|---|---|---|
| `fruta` | fruta de árvore/caída; arbusto: os frutos | esfera(polpa,P) | decomposição | 20 |
| `arbusto` | arbusto de frutas | vara(madeira,M)+folha(folha,M)+fruta | vida | 3 |
| `cogu` | cogumelo comestível/venenoso/parecido, fungo | folha(fungo,P)+vara(fungo,P) | decomposição; propriedade toxicidade | 13 |
| `oferta_pedra` | fruta sobre pedra (usar fruta + pedrachata) | (composição de outros) | relação em-cima-de | 0 |
| `caixa` | armazém, caixote (de comida, de materiais), recipiente | vaso(madeira,G)+tampa(madeira,M) | abertura, integridade | 17 |
| `selado` | caixote de metal, recipiente selado | vaso(ferro,M)+tampa(ferro,P) | abertura, oxidação | 8 |
| `coco` | coco, coco no alto, coco pendurado | vaso(casca,M,fechado)+miolo(polpa)+água | abertura, vida | 14 |
| `cascas` | cascas de coco em pilha | fragmento vaso(casca,P) em pilha | umidade | 2 |
| `cuia` | coco-cuia, concha grande de bivalve, balde de casca, pote | vaso(casca ou concha,P) | conteúdo, posição | 11 |
| `balde` | balde | vaso(madeira ou ferro,M) | conteúdo, posição | 2 |
| `colher` | colher de coco | vara(casca,P)+vaso(casca,P) | integridade | 8 |
| `panela` | panela de ferro | vaso(ferro,M) | oxidação, temperatura, cabo ausente | 3 |
| `barril` | barril vazio | tora(madeira,G)+vaso(madeira,G,fechado) | umidade, queima | 2 |
| `cano` | cano salvado | tubo(ferro,M) | conteúdo, oxidação | 4 |
| `garrafa` | garrafa | vaso(vidro,P)+tampa(casca: rolha,P) | abertura, integridade, conteúdo | 9 |
| `caco` | caco de vidro polido, espelho quebrado | gume(vidro,P) | polimento, afiação | 5 |
| `metalpol` | metal polido | placa(latão,P) | polimento | 1 |
| `papelg` | papel da garrafa, mensagem | folha(papel,P) | umidade, integridade; FUNÇÃO inscrição | 3 |
| `mapa` | mapa (molhado) | folha(papel,M) | umidade; FUNÇÃO inscrição | 4 |
| `pedra` | pedra, pedra redonda, pedra menor, pedrinhas, pedras soltas | bloco(pedra,P) | temperatura | 29 |
| `pedrag` | pedra pesada | bloco(pedra,G) | temperatura | 10 |
| `pedrachata` | pedra chata, pedra musgosa, pedra quente, pedra-banco | placa(pedra,M) | umidade, temperatura; musgo=cobertura | 21 |
| `pilha` | pedras empilhadas, estátua de Gerald, fogueira (pedras) | bloco(pedra,P) x n empilhados | relação em-cima-de | 9 |
| `rocha` | degrau de rocha, rocha do gotejamento | placa(pedra,G,fixa) | umidade | 6 |
| `lasca` | lasca de pedra, pederneira | gume(sílex,P)+ponta(sílex,P) | afiação | 3 |
| `coral` | pedra afiada (coral) | gume(coral,P) | afiação | 2 |
| `faca` | faca enferrujada | gume(ferro,P)+vara(madeira,P) preso | oxidação, afiação | 4 |
| `espinho` | espinho, anzol | ponta(osso ou madeira,P) | integridade | 2 |
| `osso` | ossos de ave | ponta(osso,P)+vara(osso,P) | integridade | 2 |
| `pinca` | pinça (galho em V), gancho de pedra | gancho(madeira ou pedra,P) | vida | 2 |
| `vara` | vara curta/longa, galho, graveto, pau, espeto | vara(madeira,P-M) | vida (verde/seco), queima | 11 |
| `estaca` | poste, estaca, cunha, cabideiro de estaca | vara(madeira,M)+ponta+gancho | fixação | 3 |
| `tabua` | tábua, tábua larga, prancha do abrigo, cepo de corte | placa(madeira,M) | integridade, umidade | 14 |
| `cepo` | cepo de corte | tora(madeira,M)+fenda(vaso P) | integridade | 2 |
| `lenha` | lenha seca/molhada, madeira, madeira à deriva | tora(madeira,M) | umidade, queima | 20 |
| `tronco` | tronco caído/carregado/escorregadio/de apoio | tora(madeira,G) | umidade, decomposição | 12 |
| `troncop` | tronco podre, tronco úmido | tora(madeira,G)+vaso(oco) | decomposição=podre, umidade | 8 |
| `casco` | seção do casco | placa(madeira,G)+vaso(oco)+placa | integridade | 8 |
| `mesa` | mesa instável, esteira | placa(madeira,M)+vara(madeira,P)x n | integridade | 4 |
| `palmeira` | coqueiro, palmeira fraca, palmeira com cacho | tora(madeira,G)+folha(folha,G)+coco | vida, fixação | 11 |
| `folha` | folha de palmeira, folhas caídas, folhas verdes, folhagem | folha(folha,M) | umidade, vida (verde/seca) | 14 |
| `capim` | tufos de capim, samambaia | monte(folha,M) | vida, umidade | 4 |
| `alga` | alga seca/úmida | monte(folha,M: alga) | umidade, decomposição | 2 |
| `musgo` | musgo seco, tinder | monte(folha,P) | umidade | 2 |
| `flor` | flor, erva estranha | folha(folha,P)+vara(fibra,P) | decomposição; propriedade cheiro | 2 |
| `corda` | corda (de navio, pendurada, de amarrar) | cordão(fibra,M) | integridade, tensão, umidade | 17 |
| `cipo` | cipó solto/vivo, linha | cordão(fibra,M) | vida (vivo/seco), tensão | 13 |
| `tecido` | tecido, camisa, roupa (molhada) | folha(tecido,M) | umidade, sujeira | 11 |
| `cobertor` | cobertor | folha(tecido,G) | umidade | 2 |
| `vela` | vela do navio | folha(tecido,G) | umidade, queima | 5 |
| `esteira` | esteira de folhas, cama | folha(folha,G) trançada | umidade | 2 |
| `chapeu` | chapéu (de palha) | vaso(folha,P)+folha(folha,P) | umidade | 5 |
| `bota` | bota | vaso(borracha ou couro,P) | conteúdo, cheiro | 6 |
| `guarda` | guarda-chuva | folha(tecido,M)+vara(ferro,P)+vara(madeira,M) | abertura | 6 |
| `rede` | rede, rede de pesca | malha(fibra,G) | integridade, umidade | 3 |
| `saco` | saco de carga | vaso(tecido,M) | conteúdo | 6 |
| `bola` | bola pesada (boliche) | esfera(borracha densa/pedra,M) | — | 6 |
| `bolac` | bola de couro | esfera(couro,M) | — | 1 |
| `boia` | boia redonda | esfera(borracha,M,oca) | — | 4 |
| `ancora` | âncora pequena + corrente | bloco(ferro,M)+gancho(ferro)+cordão(ferro) | oxidação | 2 |
| `sino` | sino | vaso(latão,M)+vara(latão,P: badalo) | integridade | 3 |
| `leme` | leme | placa(madeira,M)+vara(madeira,P) radiais | fixação | 4 |
| `moeda` | moeda | placa(latão,P) | polimento | 5 |
| `relogio` | relógio de bolso | vaso(latão,P)+tampa(vidro) | oxidação; FUNÇÃO mecanismo | 2 |
| `fosforo` | caixa de fósforos | vara(madeira,P)+cabeça(composto de ignição)+vaso(papel,P) | umidade | 2 |
| `concha` | concha, conchas coloridas/pequenas, concha pendurada | vaso(concha,P) | integridade | 22 |
| `marisco` | mariscos, marisco preso na rocha | vaso(concha,P,fechado)+miolo(carne)+água | abertura | 5 |
| `ourico` | ouriço-do-mar | vaso(concha,P)+ponta(concha)xN+miolo(carne) | abertura | 4 |
| `carapaca` | carapaça vazia, carapaça de Gerald | vaso(concha,P) | decomposição | 3 |
| `carne` | peixe, carne de caranguejo, ovo | bloco(carne,P) | preparo, decomposição | 8 |
| `anemona` | anêmona (animal) | (animal) | — | 2 |
| `animal` | Gerald, caranguejo, ave, insetos, moscas, larvas, anêmona | (sistema Animais) | — | 48 |
| `ninho` | ninho de ave + ovo | vaso(fibra,P)+carne(ovo) | — | 3 |
| `comida` | comida genérica, recurso, restos | (qualquer polpa/carne) | preparo, decomposição | 24 |
| `agua` | água doce, do mar, gota, gotejamento, poça de água | conteúdo água (doce/salgada/turva) | — | 18 |
| `nascente` | nascente | vaso(pedra,M,fixo)+água doce | conteúdo, sujeira | 6 |
| `poca` | poça de maré, poça, buraco, toca | vaso(areia ou pedra,M,fixo)+água/vazio | conteúdo | 24 |
| `areia` | areia quente/molhada, pegadas, rastros, trilha, caminho | monte(areia,G) | umidade, temperatura | 16 |
| `cinza` | cinza de fogueira, fogueira apagada | monte(cinza,P) | umidade, queima | 8 |
| `lama` | lama | monte(lama,P) | umidade | 3 |
| `brasa` | brasa, fogo, fogueira, tocha | (lenha em estado brasa/chama; fase 2) | queima | 20 |
| `sumo` | sumo de fruta | líquido(polpa) | — | 1 |
| `gruta` | boca da gruta, escuridão | vaso(pedra,G,fixo) | — (sistema Espaço) | 7 |
| `objeto` | objeto qualquer/estranho/precário/três alinhados | (qualquer composição) | — | 9 |
| `sol` | sol, sombra, luz | (estímulo) | — | 13 |

## Interações

A combinação é a união das partes dos objetos citados (tabela acima).

| linha | interação | objetos | formas · materiais | regras/ações | sistema / função | classe |
|---|---|---|---|---|---|---|
| A01e | come a fruta direto ou guarda no armazém | fruta, caixa | vaso tampa esfera · madeira polpa | comer guardar | — | COMP |
| A01u | a fruta do armazém amolece e atrai mosca antes de ele abrir | fruta, caixa | vaso tampa esfera · madeira polpa | tm_apodrece ch_atrai | an | MIX |
| A02e | joga fora e vai buscar fruta nova | fruta, caixa | vaso tampa esfera · madeira polpa | jogar pegar | — | COMP |
| A02u | come a fruta podre por fome e passa mal | fruta | esfera · polpa | comer in_malestar | cp em | MIX |
| A03e | esmaga e joga no caminho | fruta | esfera · polpa | im_abre jogar | — | COMP |
| A03u | a casca podre atrai caranguejo para a rota de casa | fruta | esfera · polpa | ch_atrai | an es | MIX |
| A04e | prova um pedaço e espera | cogu | vara folha · fungo | comer in_malestar | — | COMP |
| A04u | o cogumelo nasce só depois da chuva no tronco úmido | cogu, troncop | tora vara folha vaso · madeira fungo | ag_encharca | rn | MIX |
| A05e | evita e não come | cogu | vara folha · fungo | — | cr hb | SIS |
| A05u | sente medo sem saber por quê e dá a volta na mata | cogu, gruta | vara folha vaso · pedra fungo | — | em mm cr es | SIS |
| A06e | espera e depois come a própria oferta | fruta, pedrachata | placa esfera · pedra polpa | por_sobre comer | hb | MIX |
| A06u | a ave leva a fruta e Wilson interpreta como resposta | fruta, animal | esfera · polpa | — | an cr pr | SIS |
| A07e | bebe da nascente cheia | nascente, cuia | vaso · pedra concha casca | beber | — | COMP |
| A07u | a chuva enche a nascente mas leva lama e ele bebe assim mesmo | nascente, lama | vaso monte · pedra lama | ag_enche ag_turva beber | cl | MIX |
| A08e | junta água da chuva em recipiente | cuia, coco | vaso · concha casca polpa | ag_enche | — | COMP |
| A08u | o recipiente virado pelo vento esvazia no meio da tarde | cuia | vaso · concha casca | ve_derruba gr_derrama | — | COMP |
| A09e | bebe água do mar por engano | coco, agua | vaso · casca polpa | beber in_malestar | pc | MIX |
| A09u | deixa água do mar secar numa concha e colhe sal | cuia, agua | vaso · concha casca | se_salga | — | COMP |
| A10e | protege a comida com uma tampa | comida, tabua | bloco placa · madeira polpa carne | cobrir | an | MIX |
| A10u | Gerald carrega a comida inteira para a toca, que passa a ser o estoque dele | comida, animal, poca | bloco vaso · pedra areia polpa carne | — | an | SIS |
| A11e | deixa restos perto da rota dele | comida, poca | bloco vaso · pedra areia polpa carne | por_sobre | an | MIX |
| A11u | encontra a carapaça de Gerald seca na poça e fica quieto por horas | carapaca, poca | vaso · pedra concha areia | — | an mm em | SIS |
| A12e | corre atrás do caranguejo | comida | bloco · polpa carne | — | an | SIS |
| A12u | o buraco que ele pisou é toca, e o caranguejo fica preso lá dentro | poca, areia | vaso monte · pedra areia | pe_cede | an | MIX |
| A13e | pesca na maré baixa | vara, espinho, cipo, carne | bloco vara ponta cordão · madeira fibra osso carne | amarrar alcancar | an | MIX |
| A13u | o peixe grande puxa a vara e ele cai na poça | vara, cipo, animal, poca | vara cordão vaso · madeira fibra pedra areia | te_prende ag_escorrega | an | MIX |
| A14e | acende fogo no lugar novo | lasca, lenha | tora ponta gume · madeira sílex | fo_faisca fo_acende | — | COMP |
| A14u | a cinza do lugar velho é levada pelo vento e ele acha que a pedra ainda queima | cinza, pilha | bloco monte · pedra cinza | ve_leva | cr | MIX |
| A15e | põe lenha antes de dormir | brasa, lenha | tora · madeira | fo_acende | pj | MIX |
| A15u | a fumaça de tecido queimado atrai ave e chama a atenção do horizonte | tecido, brasa | tora folha · madeira tecido | fo_fumaca | an pr em | MIX |
| A16e | assa a comida com espeto | comida, vara, pinca, brasa | bloco tora vara gancho · madeira pedra polpa carne | alcancar ca_cozinha | — | COMP |
| A16u | o espeto verde pega fogo pela ponta e a comida cai na cinza | vara, brasa, comida | bloco tora vara · madeira polpa carne | fo_acende gr_cai | — | COMP |
| A17e | cozinha a comida na pedra | pedrachata, pinca, comida | bloco placa gancho · madeira pedra polpa carne | ca_cozinha alcancar | — | COMP |
| A17u | a pedra guarda calor por horas e queima o pé de Gerald | pedrachata, animal | placa · pedra | ca_queima | an | MIX |
| A18e | faz fumaça para o barco | brasa, folha | tora folha · madeira folha | fo_fumaca | pr | MIX |
| A18u | a vela molhada faz fumaça preta que o barco confunde com incêndio e se afasta | vela, brasa | tora folha · madeira tecido | fo_fumaca | pr cr | MIX |
| A19e | reflete o sol para o barco | caco, sol | gume · vidro | lu_reflete | pr | MIX |
| A19u | o reflexo cega o próprio Wilson por um instante | caco, sol | gume · vidro | lu_reflete | cp em | MIX |
| A20e | concentra o sol para acender | garrafa, agua, sol | vaso tampa · casca vidro | lu_concentra fo_acende | — | COMP |
| A20u | a lente acende a lenha do lado errado | garrafa, lenha, sol | tora vaso tampa · madeira casca vidro | lu_concentra fo_acende | pc | MIX |
| A21e | encaixa a peça e para para comer | tabua, estaca, corda, folha | placa vara folha cordão · madeira folha fibra | amarrar cobrir | pj cp | MIX |
| A21u | o telhado meio pronto cai sobre o armazém na chuva | folha, tabua, caixa | placa folha vaso tampa · madeira folha | pe_cede ag_encharca | pj cl | MIX |
| A22e | usa a madeira no telhado | lenha, tabua, pedrachata | placa tora · madeira pedra | cobrir | pj | MIX |
| A22u | a madeira boia e a maré a leva antes de ele decidir | lenha | tora · madeira | ag_leva | cl | MIX |
| A23e | pendura para secar ao sol | tecido, cipo, cobertor | folha cordão · fibra tecido | pendurar se_seca | — | COMP |
| A23u | o tecido seco é levado pelo vento e fica preso numa palmeira | tecido, palmeira | tora folha vaso · madeira folha tecido casca polpa | ve_leva te_prende | — | COMP |
| A24e | leva o essencial para dentro | caixa, cobertor, bolac, chapeu, folha, tabua | placa folha vaso tampa esfera · madeira folha tecido couro | carregar | pj em | MIX |
| A24u | o vento prende a vela pelo cipó e a transforma em bandeira que atrai ave | vela, cipo | folha cordão · fibra tecido | ve_balanca te_prende | an | MIX |
| A25e | abre e fica embaixo | guarda, tecido | vara folha · madeira tecido ferro | abrir cobrir | — | COMP |
| A25u | o guarda-chuva aberto puxa Wilson como vela e o arrasta pela praia | guarda | vara folha · madeira tecido ferro | ve_vela | es cr | MIX |
| A26e | amarra o objeto solto | cipo, tabua, concha | placa cordão vaso · madeira fibra concha | amarrar | — | COMP |
| A26u | a concha pendurada vira alarme, e ele passa a pendurar outras de propósito | concha, corda | cordão vaso · fibra concha | ve_balanca im_som pendurar | cr em hb | MIX |
| A27e | acende luz para ver | brasa | tora · madeira | fo_acende | pc | MIX |
| A27u | a luz atrai insetos e o caranguejo para perto da casa | brasa, animal | tora · madeira | — | an pj | SIS |
| A28e | arruma as conchas e troca duas de lugar | concha, pedra, flor | bloco vara folha vaso · folha fibra pedra concha | arranjar | hb | MIX |
| A28u | o caranguejo leva as conchas para a toca uma a uma | concha, animal | vaso · concha | — | an hb | SIS |
| A29e | põe a flor perto do abrigo | flor | vara folha · folha fibra | por_sobre | hb | MIX |
| A29u | a polpa esquecida apodrece e o cheiro vira motivo de nojo | fruta | esfera · polpa | tm_apodrece ch_atrai | em | MIX |
| A30e | bate na tampa com pedra | selado, pedra | bloco vaso tampa · pedra ferro | im_abre bater | — | COMP |
| A30u | o pau quebra e a tampa voa; dentro, moedas molhadas já enferrujaram | vara, selado, moeda, agua | placa vara vaso tampa · madeira ferro latão | im_quebra im_abre ag_enferruja | — | COMP |
| A31e | solta a bola sobre a casca do coco | bola, coco | vaso esfera · borracha pedra casca polpa | gr_cai im_abre | — | COMP |
| A31u | a bola rola ladeira abaixo e fura o cano que estava na praia | bola, cano | tubo esfera · borracha pedra ferro | gr_rola im_quebra | es | MIX |
| A32e | quebra o coco com pedra | coco, pedra | bloco vaso · pedra casca polpa | im_abre | — | COMP |
| A32u | o coco cai da palmeira, quica e abre sozinho sob a pedra | coco, palmeira, pedra | bloco tora folha vaso · madeira folha pedra casca polpa | gr_cai im_abre | — | COMP |
| A33e | desce a ladeira sentado | tabua, folha, tecido | placa folha · madeira folha tecido | sentar gr_desliza | es | MIX |
| A33u | a tábua quebra no meio e a carga rola até o fundo | tabua, saco | placa vaso · madeira tecido | im_quebra gr_rola | es | MIX |
| A34e | tira o conteúdo sem quebrar | garrafa, papelg, pedra | bloco folha vaso tampa · pedra casca vidro papel | abrir | hb | MIX |
| A34u | quebra a garrafa e o caco fere a mão, mas corta melhor que a pedra | garrafa, pedra, caco | bloco gume vaso tampa · pedra casca vidro | im_quebra ct_fere ct_corta | cp | MIX |
| A35e | lê o papel depois | papelg, garrafa | folha vaso tampa · casca vidro papel | olhar | mm FUNÇÃO:inscrição | FUN |
| A35u | o papel molhado se desfaz antes de ele entender | papelg, sumo | folha · papel polpa | ag_desfaz | mm | MIX |
| A36e | arruma o caixote de novo | caixa, cipo, pedra | bloco cordão vaso tampa · madeira fibra pedra | guardar arranjar | hb | MIX |
| A36u | o cipó arrastado espalha tudo pela praia | cipo, pedra | bloco cordão · fibra pedra | te_prende im_move | es | MIX |
| A37e | puxa a madeira para longe | lenha | tora · madeira | carregar | es | MIX |
| A37u | a madeira boia e sai com a maré, sem que ele tenha tocado nela | lenha | tora · madeira | ag_leva | cl | MIX |
| A38e | corta a palmeira e a faz cair num lado | palmeira, tronco, corda | tora folha cordão vaso · madeira folha fibra casca polpa | ct_corta gr_cai amarrar | — | COMP |
| A38u | a corda puxa a palmeira para o lado da obra | palmeira, corda | tora folha cordão vaso · madeira folha fibra casca polpa | te_prende gr_cai | es | MIX |
| A39e | atravessa o tronco com carga | tronco, cipo, saco | tora cordão vaso · madeira fibra tecido | subir carregar | es | MIX |
| A39u | o cipó arrebenta e ele fica pendurado sobre a água | cipo | cordão · fibra | te_rompe | es cp | MIX |
| A40e | leva um item só | cano, lenha, concha | tora vaso tubo · madeira concha ferro | carregar | hb | MIX |
| A40u | leva o cano cheio de água, que cai e espalha tudo | cano, agua | tubo · ferro | gr_cai ag_enche | — | COMP |
| A41e | marca o caminho com pedras | pilha, corda | bloco cordão · fibra pedra | arranjar | es mm | MIX |
| A41u | a maré apaga as marcas e a corda some | areia, corda | cordão monte · fibra areia | ag_apaga ag_leva | cl | MIX |
| A42e | gira o leme | leme, sino, caixa, cano | placa vara vaso tampa tubo · madeira ferro latão | pegar | es pc | MIX |
| A42u | o leme solto desce e prende a mão dele | leme | placa vara · madeira | gr_cai im_fere | cp | MIX |
| A43e | rola a bóia | boia | esfera · borracha | gr_rola | — | COMP |
| A43u | a bóia bate no caixote e atravessa o acampamento | boia, caixa | vaso tampa esfera · madeira borracha | gr_rola im_move | es | MIX |
| A44e | senta na pedra | pedrachata, tronco, concha | placa tora vaso · madeira pedra concha | sentar | hb | MIX |
| A44u | a pedra molhada escorrega e ele cai de costas | pedrachata | placa · pedra | ag_escorrega | cp em | MIX |
| A45e | desvia pela areia | poca, palmeira | tora folha vaso · madeira folha pedra casca areia polpa | — | es cr | SIS |
| A45u | a poça seca no verão e o caminho "perigoso" vira atalho sem ele perceber | poca | vaso · pedra areia | se_seca | es cl cr | MIX |
| A46e | empurra a pedra de volta | pedrachata, tronco | placa tora · madeira pedra | carregar | hb es | MIX |
| A46u | o rastro da pedra arrastada vira trilha que ele segue | pedrachata, areia | placa monte · pedra areia | pe_marca | es hb cr | MIX |
| A47e | monta a estátua de Gerald | pedra, concha | bloco vaso · pedra concha | arranjar | pj em | MIX |
| A47u | Gerald sobe na estátua e a derruba | pilha, animal | bloco · pedra | pe_cede | an em | MIX |
| A48e | a ave pousa e come | moeda, comida, animal | bloco placa · latão polpa carne | — | an | SIS |
| A48u | a ave leva a moeda para o ninho e Wilson fica sem ela | moeda, animal, ninho | placa vaso · fibra latão | — | an hb | SIS |
| A49e | afugenta o caranguejo | animal, sol | — | — | an | SIS |
| A49u | o caranguejo foge para dentro do abrigo pela porta | animal, casco | placa vaso · madeira | — | an es | SIS |
| A50e | come a carne cozida | carne, brasa | bloco tora · madeira carne | ca_cozinha comer | — | COMP |
| A50u | come a carne crua e passa mal | carne | bloco · carne | comer in_malestar | cp | MIX |
| A51e | Wilson põe o chapéu | chapeu | folha vaso · folha | vestir | pr hb | MIX |
| A51u | o chapéu cai na água e a bota passa a ser o único objeto que ele quer | chapeu, bota, agua | folha vaso · folha couro borracha | ag_leva | em pr hb | MIX |
| A52e | procura a colher no lugar | colher | vara vaso · casca | — | hb mm | SIS |
| A52u | a colher está presa num galho de palmeira, fora do campo de visão | colher, palmeira | tora vara folha vaso · madeira folha casca polpa | pendurar | pc es | MIX |
| A53e | procura o lugar onde deixou | colher, concha, pedrag | bloco vara vaso · pedra concha casca | — | mm hb | SIS |
| A53u | o caranguejo pegou a colher e a escondeu na toca | colher, animal, poca | vara vaso · pedra casca areia | — | an mm | SIS |
| A54e | alinha três objetos | pedra, concha, bota | bloco vaso · couro borracha pedra concha | arranjar | pr cr | MIX |
| A54u | os três alinhados atraem caranguejo, que ele confunde com resposta | objeto, animal | — | — | an cr pr | SIS |
| A55e | espera o material aparecer | lenha, cipo | tora cordão · madeira fibra | — | pj pr hb | SIS |
| A55u | a madeira que caiu na água boia de volta até ele | lenha | tora · madeira | ag_leva | cl cr pr | MIX |
| A56e | tenta mover sozinho | pedrag | bloco · pedra | carregar | es | MIX |
| A56u | a pedra cai rolando sobre o pé dele | pedrag | bloco · pedra | gr_rola im_fere | cp | MIX |
| B01e | apoia-se nela para pegar itens do casco | casco | placa vaso · madeira | sentar alcancar | — | COMP |
| B01u | uma parte solta cai e forma uma poça funda que ele passa a evitar | casco, poca | placa vaso · madeira pedra areia | gr_cai ag_enche | es mm em | MIX |
| B02e | estende para secar e pega peixe na maré | rede | malha · fibra | pendurar se_seca | an | MIX |
| B02u | a rede presa no casco arrasta a pedra e vira armadilha de caranguejo | rede, pedra, animal | bloco malha · fibra pedra | te_prende ag_leva | an | MIX |
| B03e | usa como peso para prender a rede ou a vela | ancora, rede, vela | bloco folha cordão malha gancho · fibra tecido ferro | pe_ancora amarrar | — | COMP |
| B03u | a corrente enrolada no pé faz ele tropeçar e cair na areia | ancora | bloco cordão gancho · ferro | te_prende gr_cai | cp | MIX |
| B04e | rola para transportar carga leve | barril | tora vaso · madeira | gr_rola carregar | es | MIX |
| B04u | rola até o fogo e a madeira do barril pega fogo sozinha | barril, brasa | tora vaso · madeira | gr_rola fo_acende | es | MIX |
| B05e | colhe e come cozido na pedra | marisco, pedrachata | placa vaso · pedra concha carne | pegar ca_cozinha comer | — | COMP |
| B05u | o marisco fechado guarda água salobra e ele a bebe de sede | marisco, agua | vaso · concha carne | beber in_malestar | pc | MIX |
| B06e | seca sobre a pedra e usa como cobertura leve | alga, pedrachata | placa monte · folha pedra | se_seca cobrir | pj | MIX |
| B06u | a alga úmida solta cheiro forte e atrai moscas à obra | alga | monte · folha | ag_encharca tm_apodrece ch_atrai | an | MIX |
| B07e | caminha descalço e sente o calor | areia, sol | monte · areia | ca_queima | cp | MIX |
| B07u | a areia do meio-dia queima os pés e ele cruza pela sombra mais longa | areia, sol | monte · areia | ca_queima | es cp hb | MIX |
| B08e | fica à sombra dele e marca o acampamento | palmeira | tora folha vaso · madeira folha casca polpa | cobrir | es | MIX |
| B08u | um coco cai com o vento forte e quase acerta a cabeça dele | coco, palmeira | tora folha vaso · madeira folha casca polpa | ve_derruba gr_cai | cp em | MIX |
| B09e | recolhe para cobertura ou cama | folha | folha · folha | pegar cobrir | pj | MIX |
| B09u | as folhas secas pegam fogo quando passam perto da brasa | folha, brasa | tora folha · madeira folha | fo_acende | — | COMP |
| B10e | apoia o machado e corta lenha nele | cepo, faca | tora vara gume · madeira ferro | por_sobre ct_corta | — | COMP |
| B10u | a fenda do cepo prende um objeto pequeno que ele esquece | cepo, objeto | tora · madeira | guardar | mm | MIX |
| B11e | pendura roupa e ferramenta | estaca, tecido | vara folha · madeira tecido | pendurar | — | COMP |
| B11u | o cabideiro cai com o peso da roupa molhada | estaca, tecido | vara folha · madeira tecido | ag_encharca pe_cede | — | COMP |
| B12e | deita e descansa sobre ela | esteira | folha · folha | deitar | cp | MIX |
| B12u | a esteira molhada vira uma cama fria e ele acorda tremendo | esteira | folha · folha | ag_encharca | cp | MIX |
| B13e | espalha para limpar o local | cinza | monte · cinza | arranjar | pj | MIX |
| B13u | a cinza úmida marca a pedra e ele passa a usá-la como sinal | cinza, pedrachata | placa monte · pedra cinza | ag_marca | cr es | MIX |
| B14e | abaixa-se entre eles para se esconder | capim | monte · folha | — | es an | SIS |
| B14u | um caranguejo se esconde dentro do tufo e ele o pisa sem ver | capim, animal | monte · folha | — | an pc cp | SIS |
| B15e | bebe e enche o recipiente | nascente, cuia | vaso · pedra concha casca | beber ag_enche | — | COMP |
| B15u | a lama da chuva entra e a água fica turva, mas ele bebe assim mesmo | nascente, lama | vaso monte · pedra lama | ag_turva beber | cl | MIX |
| B16e | colhe e come no caminho | arbusto, fruta | vara folha esfera · madeira folha polpa | pegar comer | rn | MIX |
| B16u | uma ave come as frutas e deixa sementes na praia, criando novo arbusto | fruta, animal | esfera · polpa | — | an rn es | SIS |
| B17e | senta, abre e pega larvas para comer | troncop, animal | tora vaso · madeira | sentar abrir comer | an | MIX |
| B17u | o tronco esfarela e solta insetos que o fazem recuar com nojo | troncop | tora vaso · madeira | im_quebra im_solta | an em | MIX |
| B18e | sobe para ver o caminho | pedrachata | placa · pedra | subir | es | MIX |
| B18u | a pedra escorregadia põe o pé dele numa poça | pedrachata, poca | placa vaso · pedra areia | ag_escorrega | es | MIX |
| B19e | junta para acender o fogo | musgo | monte · folha | pegar fo_acende | — | COMP |
| B19u | o musgo úmido chia e produz fumaça que chama a atenção do barco | musgo, brasa | tora monte · madeira folha | ag_encharca fo_fumaca | pr | MIX |
| B20e | olha e pensa em pegar o ovo | ninho | vaso · fibra | pegar | an cr | MIX |
| B20u | a ave ataca e ele desiste do ovo e foge | ninho, animal | vaso · fibra | — | an em | SIS |
| B21e | para à sombra dela no calor | capim, sol | monte · folha | cobrir | es | MIX |
| B21u | a samambaia guarda gotas da chuva e as solta quando ele passa | capim, agua | monte · folha | ag_retem ve_balanca | es | MIX |
| B22e | abre o ouriço e come a parte de dentro | ourico, pedra | bloco ponta vaso · pedra concha carne | im_abre comer | — | COMP |
| B22u | o espinho quebra no pé e ele passa dias mancando e com medo do costão | ourico | ponta vaso · concha carne | ct_fere im_quebra | cp em es | MIX |
| B23e | toca e vê ela fechar | anemona | — | — | an | SIS |
| B23u | a anêmona fecha em volta do dedo dele e ele a arranca às pressas | anemona | — | — | an cp | SIS |
| B24e | corta cordas e fibras | lasca, corda | ponta gume cordão · fibra sílex | ct_corta | — | COMP |
| B24u | a lasca cai e fere quem pisa nela na maré | lasca | ponta gume · sílex | gr_cai ct_fere | cp | MIX |
| B25e | sobe para olhar o mar | rocha | placa · pedra | subir | es | MIX |
| B25u | o degrau escorregadio na maré faz ele deslizar até a poça | rocha, poca | placa vaso · pedra areia | ag_escorrega gr_desliza | es | MIX |
| B26e | recolhe o marisco que sobra na maré baixa | poca, marisco | vaso · pedra concha areia carne | pegar | cl | MIX |
| B26u | a maré volta mais cedo e ele fica preso entre duas pedras | pedrag, poca | bloco vaso · pedra areia | — | cl es cp | SIS |
| B27e | olha de longe e pensa em entrar | gruta | vaso · pedra | — | es hb | SIS |
| B27u | o vento na boca faz um som que ele associa a alguém | gruta | vaso · pedra | ve_som | cr mm es | MIX |
| B28e | põe um recipiente para pegar a água | cuia, rocha, agua | placa vaso · pedra concha casca | ag_enche | — | COMP |
| B28u | a água para na seca e ele volta para um recipiente cheio de lodo | cuia, lama | vaso monte · concha casca lama | se_seca ag_turva | cl rn | MIX |
| B29e | guarda como troféu ou marca | carapaca | vaso · concha | pegar arranjar | hb | MIX |
| B29u | um caranguejo novo se muda para dentro e ele não sabe se é Gerald | carapaca, animal | vaso · concha | — | an cr | SIS |
| B30e | usa como ponta de ferramenta | osso | vara ponta · osso | ct_fura | — | COMP |
| B30u | o osso fino quebra e a ponta espeta a mão dele | osso | vara ponta · osso | im_quebra ct_fere | cp | MIX |
| B31e | espia a escuridão e recua | gruta | vaso · pedra | — | es em | SIS |
| B31u | o eco da voz volta devagar e ele espera uma resposta | gruta | vaso · pedra | im_eco | cr es | MIX |
| B32e | tenta dar corda | relogio | vaso tampa · latão vidro | — | hb FUNÇÃO:mecanismo | FUN |
| B32u | o relógio volta a andar depois de um dia ao sol, e ele fica desconfiado | relogio, sol | vaso tampa · latão vidro | — | cr FUNÇÃO:mecanismo | FUN |
| B33e | risca e não acende | fosforo | vara vaso · madeira papel composto de ignição | ag_encharca | — | COMP |
| B33u | secada ao sol, acende uma vez e ele acha que foi milagre | fosforo, sol | vara vaso · madeira papel composto de ignição | se_seca fo_faisca | cr | MIX |
| B34e | corta comida e fibra | faca, fruta, corda | vara gume cordão esfera · madeira fibra ferro polpa | ct_corta | — | COMP |
| B34u | o cabo solta na mão e a lâmina cai na areia | faca | vara gume · madeira ferro | te_rompe gr_cai | — | COMP |
| B35e | cozinha na brasa | panela, brasa, comida | bloco tora vaso · madeira ferro polpa carne | ca_cozinha | — | COMP |
| B35u | sem cabo, esquenta tanto que ele queima a mão ao segurar | panela | vaso · ferro | ca_queima | cp | MIX |
| B36e | tenta ler o desenho | mapa | folha · papel | olhar | mm FUNÇÃO:inscrição | FUN |
| B36u | o papel se desfaz na água antes de ele entender | mapa, agua | folha · papel | ag_desfaz | mm | MIX |
| C01e | sentar e olhar o mar | pedrachata | placa · pedra | sentar | hb | MIX |
| C01u | a maré sobe e ele fica sentado com água na canela, fingindo que não é com ele | pedrachata, agua | placa · pedra | ag_sobe_mare | cl hb em | MIX |
| C02e | sentar no tronco quando a pedra está ocupada | tronco | tora · madeira | sentar | hb | MIX |
| C02u | evita o tronco porque um caranguejo passou ali; fica de pé ao lado dele por minutos | tronco, animal | tora · madeira | — | an em hb | SIS |
| C03e | ir ao caixote e depois comer a fruta | caixa, fruta | vaso tampa esfera · madeira polpa | abrir comer | hb | MIX |
| C03u | come a fruta no caminho e volta ao caixote só para conferir | fruta, caixa | vaso tampa esfera · madeira polpa | comer | hb | MIX |
| C04e | abrir o caixote | caixa | vaso tampa · madeira | abrir | — | COMP |
| C04u | encontra um caranguejo lá dentro e passa a abrir com a tampa na frente do corpo | caixa, animal | vaso tampa · madeira | abrir | an cr hb | MIX |
| C05e | levar a carga pelo caminho curto | tronco, poca | tora vaso · madeira pedra areia | carregar | es | MIX |
| C05u | faz a volta enorme pela areia mole porque a poça "tem cara de" caranguejo | poca, areia | vaso monte · pedra areia | — | es cr mm | SIS |
| C06e | jogar pedra na água antes de passar | pedra, poca | bloco vaso · pedra areia | jogar im_som | an | MIX |
| C06u | joga uma pedra, depois outra "por garantia"; a pedra cai no buraco do caranguejo e ele se ofende | pedra, poca, animal | bloco vaso · pedra areia | jogar im_move | an cr em | MIX |
| C07e | sentar na pedra | pedrachata | placa · pedra | sentar | hb | MIX |
| C07u | senta no lugar exato da areia onde a pedra estava, ainda molhada, e alinha o corpo | pedrachata, areia | placa monte · pedra areia | — | hb es | SIS |
| C08e | empurrar a pedra de volta | pedrachata | placa · pedra | carregar | es | MIX |
| C08u | não consegue arrastar; senta numa pedra menor ao lado e passa a usar as duas | pedrag, pedra | bloco · pedra | sentar | es hb | MIX |
| C09e | bater na tampa com pedra | selado, pedra | bloco vaso tampa · pedra ferro | bater im_som | — | COMP |
| C09u | prende entre os pés e puxa; depois mergulha o recipiente na onda "para soltar", porque a última coisa que soltou foi a água | selado, agua | vaso tampa · ferro | ag_enferruja | cr | MIX |
| C10e | bater com pedra até a tampa ceder | selado, pedra | bloco vaso tampa · pedra ferro | im_abre | — | COMP |
| C10u | a tampa cede, o recipiente rola morro abaixo e cai no mar; ele corre atrás da tampa | selado | vaso tampa · ferro | gr_rola ag_leva | es em | MIX |
| C11e | bater com madeira | lenha, selado | tora vaso tampa · madeira ferro | bater | — | COMP |
| C11u | a madeira racha e a lasca voa no olho do caranguejo, que passa a odiá-lo | lenha, selado, animal | tora vaso tampa · madeira ferro | im_quebra im_move | an em cp | MIX |
| C12e | erguer e soltar sobre casca de coco | bola, coco | vaso esfera · borracha pedra casca polpa | gr_cai im_abre | — | COMP |
| C12u | segura errado, quase esmaga o pé, a casca abre e a bola ricocheteia para dentro do caixote de comida | bola, coco, caixa | vaso tampa esfera · madeira borracha pedra casca polpa | gr_cai im_abre im_move im_fere | cp | MIX |
| C13e | rolar até o mar | bola | esfera · borracha pedra | gr_rola | — | COMP |
| C13u | rola morro abaixo, derruba o caixote, e o caixote boia com ele | bola, caixa | vaso tampa esfera · madeira borracha pedra | gr_rola im_move ag_leva | es | MIX |
| C14e | carregar carga pela encosta | tabua, saco | placa vaso · madeira tecido | carregar | es | MIX |
| C14u | senta na tábua, ela desliza, a carga cai e a tábua chega inteira embaixo | tabua, saco | placa vaso · madeira tecido | gr_desliza gr_cai | es | MIX |
| C15e | descer sentado | tabua | placa · madeira | sentar gr_desliza | es | MIX |
| C15u | desliza por cima de um caranguejo escondido na areia, que se agarra à tábua e desce junto | tabua, animal | placa · madeira | gr_desliza | an es | MIX |
| C16e | olhar o conteúdo contra o sol | garrafa, sol | vaso tampa · casca vidro | olhar | — | COMP |
| C16u | bate a garrafa na pedra para ouvir o som; o som atrai o caranguejo, que vem investigar | garrafa, pedra, animal | bloco vaso tampa · pedra casca vidro | bater im_som | an | MIX |
| C17e | guardar sem abrir | garrafa | vaso tampa · casca vidro | guardar | hb | MIX |
| C17u | passa horas tentando tirar o conteúdo sem quebrar; no fim usa a garrafa como recipiente de água | garrafa, agua | vaso tampa · casca vidro | abrir ag_enche | — | COMP |
| C18e | acender a fogueira antiga, que tem lenha seca | lenha, pilha | bloco tora · madeira pedra | fo_acende | hb | MIX |
| C18u | monta a nova a três passos; a fumaça dela sopra para a antiga, que "acende por vingança" | brasa, cinza, pilha | bloco tora monte · madeira pedra cinza | fo_fumaca fo_acende ve_leva | cr | MIX |
| C19e | desmontar a antiga por raiva | vara, pilha | bloco vara · madeira pedra | carregar | em | MIX |
| C19u | desmonta e leva as pedras para a nova, que agora tem pedras "com rancor" | pilha, pedra | bloco · pedra | arranjar | cr mm hb | MIX |
| C20e | virar o peixe com a vara longa | carne, vara | bloco vara · madeira carne | alcancar ca_cozinha | — | COMP |
| C20u | a ponta da vara pega fogo e ele a apaga na areia, que cai sobre o peixe | vara, areia, carne | bloco vara monte · madeira areia carne | fo_acende fo_apaga | pc | MIX |
| C21e | pegar a pedra quente para a panela | pedrachata, panela | placa vaso · pedra ferro | ca_guarda carregar | — | COMP |
| C21u | deixa a pedra cair no pé; por horas evita qualquer pedra de perto | pedrachata | placa · pedra | ca_queima gr_cai im_fere | cp em mm | MIX |
| C22e | checar a fogueira e pôr lenha | cinza, vara | vara monte · madeira cinza | fo_acende | hb | MIX |
| C22u | joga um galho sobre as cinzas frias "para garantir" e faz um gesto de agradecimento | vara, cinza | vara monte · madeira cinza | por_sobre | hb cr | MIX |
| C23e | acender à noite | lenha, brasa | tora · madeira | fo_fumaca | — | COMP |
| C23u | sopra até ficar tonto; a fumaça preta o faz tossir e ele leva isso como resposta da fogueira | lenha, brasa | tora · madeira | ag_encharca fo_fumaca | cp cr | MIX |
| C24e | levantar a comida quando algo se mexe | comida, folha | bloco folha · folha polpa carne | carregar | pc hb | MIX |
| C24u | levanta a comida por causa de qualquer folha; depois fica com o braço esticado sem motivo | comida, folha | bloco folha · folha polpa carne | ve_balanca | hb em | MIX |
| C25e | afastar o caranguejo | animal | — | — | an | SIS |
| C25u | ele sobe pela perna e se instala na barriga de Wilson, que não se atreve a tirá-lo | animal | — | — | an em | SIS |
| C26e | seguir o caranguejo, andando de costas | comida, animal | bloco · polpa carne | — | an | SIS |
| C26u | pisa no buraco de andar de costas; a comida cai dentro dele e o caranguejo a pega | poca, comida | bloco vaso · pedra areia polpa carne | gr_cai | an es | MIX |
| C27e | provocar com gestos amplos | animal | — | — | an | SIS |
| C27u | a dança ampla faz o caranguejo levantar as pinças no mesmo ritmo | animal | — | — | an | SIS |
| C28e | empilhar em forma de caranguejo | pedra, concha | bloco vaso · pedra concha | arranjar | pj | MIX |
| C28u | Gerald passa a usar a estátua como toca; a obra vira ponto de roubo | pilha, animal | bloco · pedra | cobrir | an | MIX |
| C29e | arranjar em volta da estátua | concha, pilha | bloco vaso · pedra concha | arranjar | hb | MIX |
| C29u | cada concha que a maré leva vira uma busca na água | concha | vaso · concha | ag_leva | cl hb mm | MIX |
| C30e | levantar a comida ao ver a folha mexer | folha, comida | bloco folha · folha polpa carne | ve_balanca | an hb | MIX |
| C30u | levanta a comida por causa da folha, depois joga a folha onde Gerald costumava estar | folha, comida | bloco folha · folha polpa carne | jogar | hb cr mm | MIX |
| C31e | seguir o rastro | areia | monte · areia | — | es mm | SIS |
| C31u | segue um rastro que é da maré; quando o rastro some, culpa a maré | areia | monte · areia | ag_apaga | cl cr | MIX |
| C32e | estender ao sol | tecido, corda | folha cordão · fibra tecido | pendurar se_seca | — | COMP |
| C32u | a chuva volta; a roupa encharcada atrai um caranguejo, que se enfia nela | tecido, animal | folha · tecido | ag_encharca | an cl | MIX |
| C33e | deixar secar | tecido, arbusto | vara folha esfera · madeira folha tecido polpa | se_seca | — | COMP |
| C33u | o vento leva a roupa para um arbusto, onde ela vira bandeira que espanta pássaros | tecido, arbusto | vara folha esfera · madeira folha tecido polpa | ve_leva te_prende ve_balanca | an | MIX |
| C34e | levar ferramenta e comida | faca, comida, concha | bloco vara gume vaso · madeira concha ferro polpa carne | carregar | pj | MIX |
| C34u | leva a concha primeiro porque ela é a única que o vento não derruba; a comida some na mesma rajada | comida, concha | bloco vaso · concha polpa carne | ve_leva | hb cr | MIX |
| C35e | amarrar o tronco | pedrag, tronco, corda | bloco tora cordão · madeira fibra pedra | amarrar pe_ancora | — | COMP |
| C35u | prende o tronco à pedra, e o vento arrasta a pedra pela areia com o tronco preso | pedrag, tronco, corda | bloco tora cordão · madeira fibra pedra | ve_vela te_prende | es | MIX |
| C36e | abrir para se proteger | guarda | vara folha · madeira tecido ferro | abrir cobrir | — | COMP |
| C36u | abre violento e acerta o pé; depois o vento o levanta pela ponta e o leva até o mar | guarda | vara folha · madeira tecido ferro | abrir im_fere ve_leva ag_leva | cp | MIX |
| C37e | fazer sombra | guarda, vela | vara folha · madeira tecido ferro | cobrir | — | COMP |
| C37u | prende a vela e o guarda-chuva juntos, e o conjunto puxa Wilson pela praia como vela | guarda, vela | vara folha · madeira tecido ferro | amarrar ve_vela | es | MIX |
| C38e | proteger do sol | chapeu | folha vaso · folha | vestir cobrir | — | COMP |
| C38u | o chapéu molha, pesa e cai sobre os olhos; ele o tira e o usa como balde para a chuva | chapeu | folha vaso · folha | ag_encharca pe_cede ag_enche vestir | pc | MIX |
| C39e | recolher água da nascente | balde, poca | vaso · madeira pedra ferro areia | ag_enche | — | COMP |
| C39u | enche o balde na poça; só depois de beber percebe que a água é do mar | balde, poca, agua | vaso · madeira pedra ferro areia | beber in_malestar | pc mm | MIX |
| C40e | colher o fungo | troncop, cogu | tora vara folha vaso · madeira fungo | pegar | — | COMP |
| C40u | o fungo nasce de novo sempre que chove; ele passa a esperar a chuva antes de colher | cogu, troncop | tora vara folha vaso · madeira fungo | ag_encharca | rn hb cr | MIX |
| C41e | cheirar e decidir se come | cogu | vara folha · fungo | olhar | cr em | MIX |
| C41u | cheira, faz cara de nojo e o joga para o caranguejo; o caranguejo come e fica lento, e Wilson conclui que cogumelo é comida de caranguejo | cogu, animal | vara folha · fungo | jogar in_malestar | an cr | MIX |
| C42e | abrir o caixote para comer | fruta, caixa | vaso tampa esfera · madeira polpa | abrir | — | COMP |
| C42u | a fruta estoura ao ser cheirada; a poeira da fruta voa no rosto dele | fruta | esfera · polpa | tm_apodrece im_quebra im_solta ch_atrai | em | MIX |
| C43e | jogar fora | fruta | esfera · polpa | jogar | — | COMP |
| C43u | joga no mar e a onda devolve a fruta, grudada no pé dele | fruta | esfera · polpa | ag_leva | cl em | MIX |
| C44e | evitar | cogu | vara folha · fungo | — | em hb | SIS |
| C44u | arremessa o cogumelo em Gerald como arma; Gerald come e fica lento | cogu, animal | vara folha · fungo | jogar in_malestar | an em cr | MIX |
| C45e | atravessar com a carga | tronco, saco | tora vaso · madeira tecido | subir carregar | es | MIX |
| C45u | a carga escorrega primeiro; ele se joga atrás dela na água e nada com o tronco embaixo | tronco, saco | tora vaso · madeira tecido | gr_desliza ag_escorrega ag_leva | es em | MIX |
| C46e | encaixar a peça e comer | tabua, comida | bloco placa · madeira polpa carne | comer | pj | MIX |
| C46u | encaixa a peça no lugar errado e chama a comida de "a peça que faltava" | tabua, comida | bloco placa · madeira polpa carne | — | pj cr | SIS |
| C47e | bater o prego do projeto | pedra | bloco · pedra | bater | pj | MIX |
| C47u | erra a pancada, acerta o próprio pé e passa a bater mais devagar | pedra | bloco · pedra | im_fere | cp mm | MIX |
| C48e | consertar a mesa | lenha, mesa | placa tora vara · madeira | amarrar | pj | MIX |
| C48u | a madeira vira apoio de telhado para a mesa; a mesa fica de pé, e o caranguejo se instala embaixo dela | mesa, animal | placa vara · madeira | cobrir | an pj | MIX |
| C49e | sentar à mesa | mesa, comida | bloco placa vara · madeira polpa carne | sentar | — | COMP |
| C49u | senta, a mesa cede e a comida caída atrai o caranguejo | mesa, comida | bloco placa vara · madeira polpa carne | pe_cede | an | MIX |
| C50e | arranjar, dar um passo atrás | concha | vaso · concha | arranjar | hb | MIX |
| C50u | a maré leva uma concha, e ele arranja a falta como se fosse um padrão | concha | vaso · concha | ag_leva | cr hb | MIX |
| C51e | pendurar como decoração | concha, cipo | cordão vaso · fibra concha | pendurar | hb | MIX |
| C51u | as conchas tilintam com o vento e Gerald passa a rondar a cortina | concha | vaso · concha | ve_balanca im_som | an | MIX |
| C52e | refletir o sol para o barco | caco, metalpol, sol | placa gume · latão vidro | lu_reflete | pr | MIX |
| C52u | o reflexo cai no caranguejo, que foge pela areia levando a luz consigo | caco, animal, sol | gume · vidro | lu_reflete | an pc | MIX |
| C53e | alimentar o fogo para fazer fumaça | brasa, folha | tora folha · madeira folha | fo_fumaca | pr | MIX |
| C53u | a fumaça atrai pássaros que pousam no fogo e o apagam | brasa, animal | tora · madeira | fo_fumaca fo_apaga | an | MIX |
| C54e | bater para chamar a atenção | bota, pedra | bloco vaso · couro borracha pedra | bater im_som | pr | MIX |
| C54u | bate a bota na pedra e o som atrai Gerald, que chega antes do avião | bota, pedra, animal | bloco vaso · couro borracha pedra | im_som | an pr | MIX |
| C55e | calçar para ir ao mato | bota | vaso · couro borracha | vestir | es | MIX |
| C55u | volta do mato com a bota cheia de água de chuva e cheiro ruim | bota, agua | vaso · couro borracha | ag_enche ch_atrai | cp | MIX |
| C56e | escolher o que levar | concha, lenha | tora vaso · madeira concha | carregar | hb | MIX |
| C56u | leva a concha na boca e a madeira na mão, e larga as duas para pegar outra coisa | concha, lenha | tora vaso · madeira concha | carregar | cp hb | MIX |
| C57e | segurar o leme e posar | leme | placa vara · madeira | pegar | hb cr | MIX |
| C57u | um pássaro pousa no leme; ele o solta e o pássaro passa a ser o timoneiro | leme, animal | placa vara · madeira | — | an cr | SIS |
| C58e | observar | boia | esfera · borracha | olhar | — | COMP |
| C58u | a boia rola pelo convés inclinado e cai no mar; ele fica olhando para o mar | boia | esfera · borracha | gr_rola ag_leva | es em | MIX |
| C59e | ir dormir ignorando o objeto | objeto | — | deitar | pr hb | MIX |
| C59u | tropeça no objeto, que foi empurrado para a trilha; ele vai dormir com o pé ardendo | objeto | — | te_prende im_fere | es pr cp | MIX |
| C60e | colocar na cabeça | objeto, cuia | vaso · concha casca | vestir | — | COMP |
| C60u | cai sobre os olhos; ele passa a usar só a metade que não bate | cuia | vaso · concha casca | vestir | pc hb | MIX |
| C61e | pegar a colher no lugar de sempre | colher | vara vaso · casca | pegar | hb | MIX |
| C61u | a colher caiu numa rachadura; ao puxar, vem com um caranguejo agarrado | colher, animal | vara vaso · casca | pegar | an es | MIX |
| C62e | arrumar a colher de volta | colher, pedra | bloco vara vaso · pedra casca | por_sobre | hb | MIX |
| C62u | arruma a colher sobre a pedra ao lado, e a pedra vira o novo "lugar da colher" | colher, pedra | bloco vara vaso · pedra casca | por_sobre | hb mm | MIX |
| C63e | esperar a ajuda | comida | bloco · polpa carne | — | pr | SIS |
| C63u | espera, nada vem, e ele pega o galho que estava atrás dele; a pergunta fica no ar | vara | vara · madeira | — | cr pr | SIS |
| C64e | deixar a fruta como oferta | fruta, pedrachata | placa esfera · pedra polpa | por_sobre | pr | MIX |
| C64u | deixa a fruta, Gerald come, e ele conclui que o caranguejo é o recebedor oficial | fruta, animal | esfera · polpa | comer | an cr pr | MIX |
| C65e | apontar e esperar | pedrag | bloco · pedra | — | pr | SIS |
| C65u | aponta, espera, e a pedra cede a uma brisa; ele atribui a brisa a um milagre | pedrag | bloco · pedra | ve_leva | cr pr | MIX |
| C66e | abrir e procurar | caixa | vaso tampa · madeira | abrir | mm | MIX |
| C66u | acha uma pedra na praia, outra na pedra favorita, e a terceira dentro do caixote de comida; desconfia de Gerald | pedra, caixa | bloco vaso tampa · madeira pedra | — | cr mm an | SIS |
| C67e | alcançar o objeto | objeto | — | pegar | es | MIX |
| C67u | a onda leva o objeto antes de ele chegar; ele fica furioso e vai buscar o objeto na água | objeto | — | ag_leva | em cr es | MIX |
| C68e | virar as costas e esperar | objeto | — | arranjar | pr | MIX |
| C68u | quando volta, um dos três está torto por causa de uma onda; ele se ofende com o silêncio | objeto | — | ag_leva | cr pr em | MIX |
| C69e | apagar a fogueira | coco, brasa | tora vaso · madeira casca polpa | fo_apaga | — | COMP |
| C69u | o coco pendurado bate no abrigo ao vento; ele o tira e o deixa cair na cabeça de Gerald | coco, animal | vaso · casca polpa | ve_balanca im_som gr_cai im_fere | an | MIX |
| C70e | amarrar algo com firmeza | corda, casco | placa cordão vaso · madeira fibra | amarrar | — | COMP |
| C70u | a corda amarrada passa a ser a fonte do barulho que ele se recusa a desatar | corda | cordão · fibra | ve_balanca im_som | mm em hb | MIX |
| D01e | Wilson se abriga nas frestas do casco | casco | placa vaso · madeira | cobrir | es | MIX |
| D01u | bate na madeira oca, o eco faz ele achar que há alguém lá dentro | casco | placa vaso · madeira | im_som im_eco | cr | MIX |
| D02e | serve de recipiente para água | cuia, agua | vaso · concha casca | ag_enche | — | COMP |
| D02u | usa como colher de sopa, a onda a carrega e ele caminha atrás dela | cuia | vaso · concha casca | ag_leva | es | MIX |
| D03e | enfeite e coleta | concha | vaso · concha | pegar arranjar | hb | MIX |
| D03u | pisa numa quebrada, corta o pé e passa a andar na ponta dos pés | concha | vaso · concha | im_quebra ct_fere | cp hb | MIX |
| D04e | amarrar a carga | corda, casco | placa cordão vaso · madeira fibra | amarrar | — | COMP |
| D04u | prende a corda numa palmeira, a maré puxa e ele é arrastado pelo cós | corda, palmeira | tora folha cordão vaso · madeira folha fibra casca polpa | te_prende ag_leva | cl es cp | MIX |
| D05e | banco improvisado | lenha | tora · madeira | sentar | — | COMP |
| D05u | inchou e não entra mais no vão do casco | lenha, casco | placa tora vaso · madeira | ag_incha | pj | MIX |
| D06e | chão de passagem | areia | monte · areia | subir | es | MIX |
| D06u | afunda com a pedra pesada e precisa desenterrá-la | pedrag, areia | bloco monte · pedra areia | pe_afunda | — | COMP |
| D07e | comer ou abrir | coco | vaso · casca polpa | abrir comer | — | COMP |
| D07u | rola morro abaixo até a fogueira e apaga o fogo | coco, brasa | tora vaso · madeira casca polpa | gr_rola fo_apaga | es | MIX |
| D08e | colher os cocos | palmeira, coco | tora folha vaso · madeira folha casca polpa | pegar | es | MIX |
| D08u | cai sempre no mesmo ponto e ele passa a esperar debaixo dele | coco, palmeira | tora folha vaso · madeira folha casca polpa | gr_cai | hb es cr | MIX |
| D09e | varrer, cobrir o chão | folha | folha · folha | cobrir arranjar | — | COMP |
| D09u | a varredura espalha a comida e os objetos leves da mesa | folha, comida | bloco folha · folha polpa carne | im_move ve_leva | — | COMP |
| D10e | fogo residual | cinza | monte · cinza | fo_acende | — | COMP |
| D10u | o sopro leva cinza para cima da comida | cinza, comida | bloco monte · cinza polpa carne | ve_leva | — | COMP |
| D11e | sentar | tronco | tora · madeira | sentar | — | COMP |
| D11u | abre o tronco e come as larvas sem saber que são larvas | troncop, animal | tora vaso · madeira | abrir comer | an pc | MIX |
| D12e | beber | nascente | vaso · pedra | beber | — | COMP |
| D12u | o fio de água molha o chão e ele escorrega ao se abaixar | nascente | vaso · pedra | ag_escorrega | cp | MIX |
| D13e | colher cogumelo, quebrar | troncop, cogu | tora vara folha vaso · madeira fungo | pegar im_quebra | — | COMP |
| D13u | bate no tronco e uma nuvem de pó o faz espirrar até cair | troncop | tora vaso · madeira | im_solta | cp | MIX |
| D14e | cortar, amarrar | cipo | cordão · fibra | ct_corta amarrar | — | COMP |
| D14u | ao puxar, o cipó se enrola na perna dele e o leva de volta ao tronco | cipo | cordão · fibra | te_prende | es cp | MIX |
| D15e | colher | cogu | vara folha · fungo | pegar | — | COMP |
| D15u | crescem de um dia para o outro, e ele trata a mudança como sinal | cogu | vara folha · fungo | — | rn cr | SIS |
| D16e | arremessar | pedra | bloco · pedra | jogar | — | COMP |
| D16u | a pedra cai na poça e o caranguejo volta em segundos, e Wilson leva isso como desafio | pedra, poca, animal | bloco vaso · pedra areia | jogar im_som | an cr | MIX |
| D17e | bater e comer | marisco, rocha | placa vaso · pedra concha carne | im_abre comer | — | COMP |
| D17u | bate o marisco na pedra e ele salta para dentro da poça | marisco, poca | vaso · pedra concha areia carne | im_move | es | MIX |
| D18e | cortar | coral, corda | gume cordão · fibra coral | ct_corta | — | COMP |
| D18u | corta a corda sem querer e fica com o pedaço que sobrou | coral, corda | gume cordão · fibra coral | ct_corta | pc | MIX |
| D19e | evitar | ourico | ponta vaso · concha carne | — | hb | SIS |
| D19u | pisa, espinho cravado, e ele guarda o espinho como agulha | ourico, espinho | ponta vaso · madeira concha osso carne | ct_fere ct_fura | cp hb | MIX |
| D20e | pescar | poca, carne | bloco vaso · pedra areia carne | pegar | an | MIX |
| D20u | espera o peixe e um caranguejo ocupa o lugar de pesca | poca, animal | vaso · pedra areia | — | an es | SIS |
| D21e | ir ver | gruta | vaso · pedra | olhar | es | MIX |
| D21u | grita e responde ao próprio eco, como se alguém respondesse | gruta | vaso · pedra | im_eco | cr | MIX |
| D22e | beber | rocha, agua | placa · pedra | beber | — | COMP |
| D22u | a gota cai na cabeça dele e ele culpa a rocha | rocha, agua | placa · pedra | gr_cai | cr | MIX |
| D23e | seguir o caminho | areia | monte · areia | — | es | SIS |
| D23u | a maré apaga a trilha e ele se perde no próprio caminho | areia | monte · areia | ag_apaga | cl es | MIX |
| D24e | pescar | carne | bloco · carne | pegar | an | MIX |
| D24u | Gerald chega primeiro, e Wilson rouba o peixe de volta | carne, animal | bloco · carne | — | an | SIS |
| D25e | tocar | sino | vara vaso · latão | bater im_som | — | COMP |
| D25u | o vento toca o sino e ele olha para o mar, esperando alguém | sino | vara vaso · latão | ve_balanca im_som | cr pr em | MIX |
| D26e | ler | mapa | folha · papel | olhar | mm FUNÇÃO:inscrição | FUN |
| D26u | molhado, se desfaz, e ele continua desenhando o caminho no papel mole | mapa | folha · papel | ag_desfaz arranjar | hb | MIX |
| D27e | brilhar | moeda | placa · latão | lu_reflete | — | COMP |
| D27u | Gerald leva a moeda e Wilson passa a cobrá-la dele | moeda, animal | placa · latão | — | an cr em | SIS |
| D28e | jogar fora | cascas | vaso · casca | jogar | — | COMP |
| D28u | vira abrigo de caranguejo, e ele passa a dar a volta na pilha | cascas, animal | vaso · casca | cobrir | an es hb | MIX |
| D29e | rastrear | areia | monte · areia | olhar | es | MIX |
| D29u | segue as próprias pegadas até chegar de volta ao abrigo | areia | monte · areia | pe_marca | es mm | MIX |
