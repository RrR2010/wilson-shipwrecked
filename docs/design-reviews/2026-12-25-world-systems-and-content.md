Status: OPEN

# Preencher o mundo: diagnóstico dos sistemas e guia de conteúdo

- **Data:** 2026-12-25. **Base medida:** `main` em `77cf6a3` (inclui o PR 206: "ir ver", memória que apaga, curvas de necessidade).
- **Natureza:** análise e proposta para decidir os próximos passos. Nenhum código mudou. Não é contrato.
- **Conteúdo analisado:** a ilha de estudo (`tools/decision_study/content/study_island.json`), a mais rica que existe.
- **Complementa:** [auditoria de arquitetura](2026-12-25-architecture-audit.md), [mapa de decisão](2026-12-25-decision-map-analysis.md) e [primeira ilha](2026-12-25-island-and-composition.md).

## 1. Em uma página

**Wilson tem uma mente profunda num mundo raso.** Ele percebe, acredita, aprende e decide bem. O mundo quase não reage, os animais mal vivem e muitos objetos são o mesmo objeto com outra cor.

1. **Preencher o mundo é o passo certo**, mas quantidade sozinha não gera história. Hoje 15 objetos se dividem em só 6 papéis, e dois terços das combinações de ação e objeto não mudam nada no mundo.
2. **A novidade acaba cedo.** Em seis vidas de 15 minutos, as descobertas caem de 317 nos minutos 5 a 10 para 77 nos minutos 10 a 15.
3. **O que multiplica histórias são reações**, não objetos: uma regra "água encharca o que absorve" vale para tudo que absorve, inclusive o que ainda não existe.
4. **Três consertos vêm antes de encher a ilha:**
   - estados visíveis em faixas (seco, úmido, encharcado), senão a memória dele explode (seção 6);
   - tentativa recusada precisa ensinar: em 3 das 6 vidas ele insistiu dezenas de vezes em pegar algo impossível;
   - objetos novos precisam passar na ficha da seção 8.
5. **O custo cresce quase junto com a quantidade.** Cerca de 200 coisas num só lugar já consomem quase todo o tempo disponível em 4x.

**Recomendação:** fazer os consertos, criar uma camada pequena de reações com água e quebra, e só então produzir a primeira leva de conteúdo (seção 9).

## 2. O que dirige o Wilson hoje

Para cada decisão livre, recalculei as chances de escolha sem um tipo de motivo. O número diz quanto da distribuição muda. São seis vidas de 12,5 minutos, com três perfis e duas sementes.

| Motivo | Influência média | Aparece em | Leitura |
|---|---|---|---|
| Curiosidade | **51%** | 100% das decisões | domina, e é justamente o que se esgota |
| Gosto por coisas | 13% | 99% | saudável |
| Necessidades do corpo | 12% | 55% | presentes; quando aparecem, pesam 22% |
| Esforço | 12% | 99% | deve crescer com distâncias reais |
| Projetos | 9% | 54% | varia de 2% a 20% conforme a vida |
| Hábitos | 5% | 39% | aceitável em vidas curtas |
| Emoções | 4% | **7%** | raras, mas quando surgem mudam 54% da escolha |
| Vontades guardadas | 2% | 21% | discreto |
| Tédio | 2% | 17% | discreto |
| Consequência prevista | menos de 1% | 20% | quase invisível |
| Perigo | menos de 1% | 15% | quase invisível |

A soma não precisa dar 100%: os motivos se sobrepõem.

**Antes do PR 206**, com as mesmas vidas, os projetos pesavam 24% e o corpo 9%. A mudança veio na direção certa.

### Sinais das vidas completas

Seis vidas de 15 minutos, 1.425 escolhas:

| Sinal | Resultado | O que significa para o conteúdo |
|---|---|---|
| Combinações novas a cada 5 min | 178, 317, **77** | há conteúdo para cerca de 10 minutos |
| Variedade por vida | 42 a 135 combinações | duas das seis vidas ficaram muito estreitas |
| Escolhas de valor baixo (menos de 0,2) | 58% | na maior parte do tempo, nada importa muito |
| Emoções | alegria 110, raiva 106, **medo 0** | não há nada na ilha que o assuste |
| Perseguir ou gritar | 195 vezes, só 17 com animais | sem bichos interessantes, ele briga com objetos |
| Diferença entre perfis | 0,37 entre perfis diferentes, 0,41 no mesmo perfil | hoje o perfil não se reconhece assistindo |
| Travamentos | 3 de 6 vidas (16, 57 e 116 recusas ao pegar o mesmo objeto) | tentativa recusada não ensina |

O travamento típico: ele usa a corda numa ferramenta e depois tenta pegá-la de volta para uma obra, sem aprender que ela está presa.

## 3. Mapa dos sistemas

```mermaid
flowchart LR
  Clima --> Materia[Matéria e objetos]
  Materia --> Percepcao[Percepção]
  Animais --> Materia
  Animais --> Percepcao
  Percepcao --> Crencas[Crenças e aprendizado]
  Crencas --> Decisao[Decisão]
  Corpo[Necessidades] --> Decisao
  Emocoes[Emoções] --> Decisao
  Gosto[Gosto e hábito] --> Decisao
  Projetos --> Decisao
  Decisao --> Acao[Ação]
  Acao --> Materia
  Acao --> Emocoes
  Acao --> Gosto
  Acao --> Episodios[Episódios]
  Clima -.fraco.-> Corpo
  Materia -.falta.-> Materia
  Animais -.falta.-> Animais
  Episodios -.falta.-> Decisao
  Emocoes -.falta.-> Projetos
```

Linhas pontilhadas são as ligações fracas ou inexistentes. **São elas que faltam para o mundo parecer vivo**, mais do que sistemas novos.

| Sistema | Desenho | Conteúdo hoje | Diversão que entrega | Próximo passo |
|---|---|---|---|---|
| Crenças e aprendizado | forte | bom | alta | aprender com a recusa |
| Decisão | forte | bom | alta | ritmo e compromisso com o que começou |
| Exploração ("ir ver") | bom, recente | sem ilha com distâncias | potencial alto | regiões com motivo para visitar |
| Necessidades | bom | 5 | média | mais causas e consequências, não mais barras |
| Emoções | bom | 3 | alta quando aparece | coisas que assustem, enojem e orgulhem |
| Perfis | bom | 3 | **baixa** | jeitos próprios de agir |
| Episódios (memória de momentos) | iniciado | enche rápido (64) | **nenhuma** | algum sistema precisa lê-los |
| Materiais | bom | 12, rasos | **baixa** | reações próprias |
| Ações | bom | 33 | média | efeitos no mundo |
| Projetos | bom | 6 | média | obras que servem para algo depois de prontas |
| Clima e renovação | bom | 4 climas, 13 regras | média | agir sobre a matéria |
| Animais | fraco | 2, só roubam | **baixa** | vida própria |
| Dia e noite | ausente na ilha de estudo | nenhum | potencial alto | ciclo próprio, separado do clima |
| Diretor, jogador e morte | prontos em parte | congelados | potencial alto | manter congelados por enquanto |

## 4. Profundidade do conteúdo

### Objetos

Há 57 tipos, sendo 49 coisas de fato (fora locais de obra e animais). Olhando só o que cada uma permite fazer:

- **6 grupos são o mesmo objeto repetido:**

| Grupo | Diferença real hoje | Papel distinto sugerido |
|---|---|---|
| madeira à deriva, tábua, estaca, vara | cor e textura | tábua cobre e apoia; estaca crava; vara alcança e pesca; madeira à deriva boia |
| cipó, corda | cor | cipó apodrece e cresce de novo; corda é forte e rara |
| vela, cobertor, chapéu | cor e textura | vela pega vento; cobertor aquece; chapéu protege do sol |
| pedra chata, pedra redonda | dureza 0,7 e 0,9, ambas suficientes para abrir | chata é mesa e grelha; redonda rola e é arremessada |
| bota, mapa | nada relevante | bota guarda água e cheira mal; mapa se desfaz molhado |
| cano, moeda | cor e som | cano conduz água; moeda brilha e atrai ave |

- **8 objetos não têm ação própria.** Cinco são normais (plantas que só produzem e a machadinha, que recebe a função das peças). Os outros três, bota, mapa e pena, são enfeite.
- **O sino e a garrafa são os mais ricos** (5 usos cada). Servem de modelo: som, brilho, impacto e recipiente no mesmo objeto.

### Materiais

| Material | O que o distingue hoje | Reação própria sugerida |
|---|---|---|
| madeira | estrutura | incha molhada, boia, racha seca |
| fibra | amarra | aperta ao secar, apodrece úmida |
| folha | cobre, desgasta | seca e quebra |
| tecido | cobre, absorve | pesa molhado, pega vento |
| pedra | bate | guarda calor, lasca em pedra |
| metal | bate, brilha | enferruja, conduz calor, ecoa |
| vidro | quebra, brilha | corta quando quebrado, concentra sol |
| casca de coco | absorve | boia, vira fibra |
| papel | absorve | se desfaz na água |
| concha | só brilho | ecoa o mar, serve de lâmina fraca |
| borracha | **nada** | quica, boia, não molha |
| polpa | **nada** | apodrece, atrai bichos |

Pedra e metal têm as mesmas funções, assim como casca e papel. Cor, textura e som não são usados por nenhuma regra do mundo; servem apenas para Wilson generalizar.

### Ações

- Das 386 combinações válidas de ação e objeto, **128 (um terço) mudam o mundo**.
- As outras só aliviam tédio, em quantidades parecidas. Para o jogo, lamber e sacudir são quase a mesma coisa.
- Perseguir, gritar e dançar aceitam **qualquer** objeto. É a origem do Wilson que briga com pedras.
- Expor um recipiente aceita a nascente e a poça, que não se carregam. É uma exigência que falta nos dados.

**Regra sugerida:** uma ação só fica no jogo se muda o mundo, revela algo ou expressa uma emoção que o jogador reconhece.

### Emoções e necessidades

Cinco necessidades bastam. O problema é a falta de causas: conforto só responde à chuva, e em 2 das 6 vidas terminou no máximo, sem ação que o resolva diretamente.

As emoções também bastam por agora. **O medo precisa primeiro de coisas para temer**: água funda, bicho que ataca, escuridão, trovão. Depois, na ordem: nojo (podre), orgulho (obra pronta) e saudade (a vida de bola).

## 5. Conflitos e redundâncias

| O que há | Por que atrapalha o preenchimento | Caminho |
|---|---|---|
| Projetos ignoram emoção, gosto e perigo | uma obra nunca é "a obra querida" ou "o lugar assustador" | usar os mesmos motivos das outras decisões |
| 10 ações de montagem (levantar, fixar, deitar, amarrar...) em pares "primeira" e "seguinte" | cada obra nova multiplica ações | 5 ações |
| 20 das 34 propriedades são contagem de estoque e crescimento | cada planta nova pede campos próprios | um "reservatório" genérico por objeto |
| Transformação tem origem e resultado fixos | cada coisa que quebra precisa de regra própria | resultado por forma e material |
| Estado novo exige editar as transformações afetadas | comprovado: a umidade só carregou depois disso | regra padrão por propriedade |
| Raiva inclui "não achei nada" e "errei" | ele se zanga com a poça | raiva só contra quem age; frustração para o resto |
| Caminho de decisão antigo ainda existe | duas verdades | já planejado: sai após o passo 19 |

## 6. O que já dá para criar só com dados

Testei com uma ilha temporária, sem mudar código. Ela tinha umidade, onda de calor, argila, um caranguejo e a ação de torcer.

| Conteúdo | Resultado |
|---|---|
| Material e objeto novos | funcionou |
| Clima novo (onda de calor) | funcionou |
| Chuva encharca tudo que absorve; calor seca | funcionou, inclusive no tronco |
| Cogumelo só nasce em tronco úmido | funcionou |
| Animal que quer certo tipo de coisa | carregou; não verifiquei o comportamento |
| Ação nova que depende do estado | virou opção, mas não foi escolhida em 4 minutos: ficou no degrau de novidade fechado |
| **Estado visível que muda aos poucos** | **não usar ainda** |

### O alerta principal

Cada pequena variação de um estado visível vira **uma crença nova**, e as antigas ficam.

| Tempo | Crenças sem umidade visível | Com umidade visível |
|---|---|---|
| 30 s | 258 | 619 |
| 60 s | 277 | 1.173 |
| 120 s | 295 | **2.126** |

No primeiro minuto, o custo por passo subiu de 42 para 77 ms. Com vários estados, a ilha pararia.

**Solução recomendada:** o mundo guarda o número, e Wilson percebe a **faixa** ("seco", "úmido", "encharcado"). Uma faixa nova substitui a anterior. Além de barato, é o que o jogador também consegue ver.

### Semáforo

- **Verde, pode criar já:** objetos com papéis distintos, comidas, fontes de água, recipientes, materiais, climas, estados que Wilson não vê diretamente.
- **Amarelo, funciona mas custa retrabalho:** plantas e fontes que se renovam (campos próprios), coisas que quebram (regra por objeto), obras novas (ações em pares).
- **Vermelho, espere o sistema:** estados visíveis, fogo e reações em cadeia, dia e noite, animais com vida própria.

## 7. Como multiplicar: forma, material e estado

Hoje cada objeto é escrito à mão. A proposta é compor:

> **forma** (o que se faz com ele) × **material** (como reage) × **estado** (como está agora)

| Camada | Exemplos | Quantos bastam |
|---|---|---|
| Forma | vara, lâmina, bloco, folha, corda, vaso, tampa, esfera, tubo, gancho, rede, fragmento | cerca de 12 |
| Material | os 12 atuais, depois argila, osso, coral, cera | 12 a 16 |
| Estado | molhado, quente, quebrado, podre, sujo | 5, em faixas |

Com 12 formas, 12 materiais e 5 estados, cerca de 30 definições abrem até 720 combinações. Muitas não farão sentido e devem ser barradas (corda de pedra). O jogo já compõe material e objeto; faltam a forma e os estados.

**O risco é o "mingau":** [milhares de variações que ninguém percebe como diferentes](https://gamedeveloper.com/design/practical-procedural-generation-for-everyone-). Por isso, todo material precisa de **uma reação só dele e uma diferença visível**.

### A camada de reações

Uma reação é uma linha de dados: *estímulo + condição → mudança, e às vezes um novo estímulo*.

| Estímulo | Quem emite | Exemplo de reação |
|---|---|---|
| água | chuva, mar, recipiente virado | absorvente encharca; papel se desfaz |
| secura e calor | sol, onda de calor, depois fogo | molhado seca; polpa apodrece mais rápido |
| impacto | golpe, queda, onda | frágil quebra em fragmentos do mesmo material |
| corte | lâmina, vidro quebrado | fibra solta; planta é colhida |
| vento | tempestade | folha e tecido soltos voam |
| som | sino, trovão, grito | animal se assusta; Wilson olha |
| cheiro | podre, comida | atrai bicho; dá nojo |
| fogo (depois) | brasa, raio | inflamável queima e emite calor |

Forma ilustrativa; **este formato ainda não existe**:

```json
{ "id": "soaked_paper_dissolves",
  "stimulus": "water", "when": { "material": "paper", "moisture": "soaked" },
  "becomes": { "form": "scrap" }, "event": "fell_apart" }
```

**O que reaproveitar:**

| Já existe | Serve para | Falta |
|---|---|---|
| resposta ao clima | estímulo gradual sobre uma propriedade | aceitar fontes que não sejam o clima |
| falha de relação por limite | "ao passar de X, acontece Y" | transformar ou destruir, não só soltar |
| transformação | trocar o objeto mantendo identidade | resultado por forma e material |
| proteção e exposição | quem está coberto não molha | ligar à montagem nova |
| processos e perigo | coisas em andamento que ameaçam | ligar à montagem nova |

**Limites desde o começo:** número máximo de reações por passo, alcance curto e faixas em vez de valores contínuos. Sem isso, um incêndio também derruba o desempenho.

### Uma regra, várias histórias

Com só água, impacto e cheiro:

1. A chuva encharca o mapa, ele se desfaz, e Wilson perde algo de que gostava.
2. O coco cai na pedra durante a tempestade e abre sozinho. Wilson vê e aprende sem ter tentado.
3. Ele esquece peixe no acampamento, o cheiro atrai o caranguejo, e ele põe a culpa no Gerald.
4. A garrafa quebra, o caco corta melhor que a pedra, e um acidente vira ferramenta.

Nenhuma é um evento escrito. Cada uma usa regras que servem a muitos outros objetos.

## 8. Ficha para cada objeto novo

Um objeto entra na ilha se responder a estas perguntas:

| Pergunta | Mínimo |
|---|---|
| O que muda no mundo ao usá-lo? | 2 ações com efeito |
| Com quais sistemas conversa? | 3, entre corpo, clima, animais, projetos, emoção, exploração |
| De onde vem e para onde vai? | uma origem e um fim ou transformação |
| Se eu o trocar pelo parecido, algo muda? | sim, além da cor |
| O jogador vê a diferença de longe? | sim, por silhueta ou estado |
| Que erro engraçado ele permite? | pelo menos 1 |
| Precisa de código novo? | se sim, qual **sistema** falta, nunca um caso especial |

**Exemplo aprovado, garrafa:** guarda água, quebra, brilha, atrai ave; o caco corta. Vem do naufrágio e vira fragmento. Erro engraçado: beber água do mar.

**Exemplo reprovado, segunda pedra igual:** mesma ação e mesmo resultado. Vira outra quantidade, não outro tipo.

**Proporção sugerida por região:** 40% recursos úteis, 25% coisas que reagem, 15% curiosidades, 10% perigos, 10% marcos e mistérios. É um ponto de partida para calibrar.

## 9. Primeira leva de conteúdo

São 20 itens, cada um escolhido por criar ligações. As regiões seguem a [proposta da primeira ilha](2026-12-25-island-and-composition.md).

| # | Item | Região | O que acrescenta | Pronto para criar? |
|---|---|---|---|---|
| 1 | vara longa | coqueiral | alcança o que está alto | depende de "alto" |
| 2 | tábua larga | praia | apoio e cobertura no mesmo objeto | sim |
| 3 | vela do navio | praia | cobre muito, vento leva | cobertura sim, vento depois |
| 4 | chapéu | praia | protege do sol, apego | depende de sol |
| 5 | balde | praia | carrega água | depende de encher e despejar |
| 6 | garrafa e caco | praia | acidente vira ferramenta | sim, com regra própria |
| 7 | caixote fechado | praia | conteúdo desconhecido, expectativa | em parte |
| 8 | bola de couro | praia | brincar e "a vida de bola" | sim; sentido emocional depois |
| 9 | coco no alto | coqueiral | cai sozinho, assusta, abre na pedra | depende de queda |
| 10 | palmeira caída | coqueiral | ponte, assento, cogumelos | parte |
| 11 | tronco úmido | mata | cogumelo conforme a chuva | **sim, testado** |
| 12 | fruta que apodrece | mata | urgência, cheiro, nojo | depende de estado em faixas |
| 13 | cipó vivo | mata | corte e renovação | sim, com regra própria |
| 14 | argila | mata | molda molhada, endurece seca | depende de estado em faixas |
| 15 | flor ou erva estranha | mata | efeito incerto, superstição | sim |
| 16 | poça de maré | costão | conteúdo muda a cada maré | depende de ciclo |
| 17 | caranguejo | costão | belisca, foge, rouba comida, tem toca | depende de vida própria |
| 18 | ouriço | costão | dói pisar, é comida se aberto | dor depende de medo e ferimento |
| 19 | coral ou pedra afiada | costão | primeira lâmina | sim |
| 20 | boca da gruta | gruta | escuridão, eco, promessa | marco sim; interior depois |

**Antes de criar tipos novos, dê papéis distintos aos 6 grupos repetidos da seção 4.** É o ganho mais barato.

### Animais: o segundo multiplicador

Um animal com quatro traços simples já gera situações: **fome, medo, território e uma relação com Wilson**. Módulos compartilhados e uma tabela de relações permitem criar vários com poucos dados.

| Animal | Quer | Teme | História típica |
|---|---|---|---|
| Gerald | coisas brilhantes, atenção | gritos, por pouco tempo | rivalidade que vira amizade |
| gaivota | comida exposta | gente perto | ensina a guardar comida |
| caranguejo | restos, toca | sombra, impacto | belisca e disputa a praia |
| peixe | água calma | movimento | frustração da pesca |

## 10. Desempenho para encher a ilha

Medição com um processo por vez, 30 segundos de jogo, tudo num só lugar e sem imagem. Em 4x há 125 ms por passo, e o desenho da tela também precisa caber neles.

| Coisas | Tempo por passo | Situação em 4x |
|---|---|---|
| 50 | cerca de 24 ms (16 a 31) | confortável |
| 98 | 53 ms | bom |
| 194 | 97 ms | no limite |
| 386 | 216 ms | não cabe |

- **O custo sobe quase junto com a quantidade.** Minha primeira estimativa, mais otimista, foi feita com vários processos ao mesmo tempo e estava errada.
- **Variedade não custa mais:** 194 coisas de muitos tipos gastam o mesmo que 194 repetidas.
- **Ele fica mais caro com o tempo:** com 50 coisas, a média de uma vida de quase 6 minutos foi 40 ms.
- **Regiões devem aliviar a visão**, mas não as crenças acumuladas nem a renovação.

**Orçamento sugerido:** até 60 coisas na primeira ilha, com meta de 30 ms por passo, como já proposto. Passar de 150 só depois de estados em faixas, crenças que se substituem e renovação por agenda (processar cada planta só quando algo vai mudar).

## 11. Curto, médio e longo prazo de jogo

| Horizonte | O que sustenta | Situação | O que o preenchimento deve trazer |
|---|---|---|---|
| 10 minutos | curiosidade e descoberta | bom | objetos que surpreendem |
| 1 hora | obras úteis, animais, emoções | **fraco** | utilidade depois de pronto, perigos, rivais |
| 10 horas | memória, marcas na ilha, relações | **quase ausente** | coisas que envelhecem, lugares com passado |
| Muitas partidas | perfis, sorteio da ilha, raridades | iniciado | achados raros e regiões que variam |

Um teste simples para cada leva: **a novidade dos minutos 10 a 15 deve subir**. Hoje são 77 combinações somadas nas seis vidas. Meta inicial sugerida: 150.

## 12. O que outros jogos ensinam

| Jogo | Essência | Aplicação aqui |
|---|---|---|
| [RimWorld](https://gamedeveloper.com/design/the-simulation-dream) | simular o mínimo que gera a história; o que o jogador não percebe não vale | todo estado precisa de sinal visível |
| [Zelda: Breath of the Wild](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/) | elementos mudam o estado dos materiais | camada de reações |
| [Caves of Qud](https://unity.com/resources/systems-driven-design-in-caves-of-qud) | um objeto é um conjunto de propriedades | já é assim; falta que elas colidam |
| [Rain World](https://unity.com/blog/exploring-procedural-design-rain-world) | módulos de comportamento e relações entre criaturas | animais variados e baratos |
| [Dwarf Fortress](https://dwarffortresswiki.org/index.php/Memory_(thought)) | lembranças fortes voltam e podem mudar a personalidade | dar uso aos episódios |
| [Crusader Kings 3](https://admin-forum.paradoxplaza.com/forum/developer-diary/ck3-dev-diary-31-a-stressful-situation.1399764/page-2) | estresse equilibra traços e pode mudá-los | perfis reconhecíveis |
| [Wildermyth](https://www.wildermyth.com/wiki/Event_Types) | escolher o acontecimento que cabe na situação | diretor leve, no futuro |
| [Ultima Online](https://www.raphkoster.com/?p=46439) | uma economia de recursos fechada travou o ecossistema | recursos com entrada e saída, nunca total fixo |
| [Johnny Castaway](https://en.wikipedia.org/wiki/Johnny_Castaway) | cenas curtas somadas a uma história longa | ritmo de contemplação com marcos |

## 13. Sequência recomendada

Blocos grandes, cada um com um resultado que se vê.

| Bloco | Conteúdo | Pronto quando |
|---|---|---|
| **0. Limpeza segura** | recusa ensina; estados em faixas; raiva só contra quem age; exigências das ações corrigidas | nenhum travamento em 6 vidas; crenças estáveis com um estado visível |
| **1. Papéis distintos** | os 6 grupos repetidos viram objetos diferentes; ações sem efeito são cortadas ou ganham um | metade das combinações muda o mundo (hoje um terço) |
| **2. Reações: água, quebra e cheiro** | camada de reações, fragmentos por material, reservatório genérico | um objeto novo reage sem regra própria |
| **3. Primeira leva** | os itens da seção 9, por região | novidade dos minutos 10 a 15 dobra |
| **4. Animais e perigo** | fome, medo, território e relação; medo com causa | medo aparece; Gerald tem história com Wilson |
| **5. Tempo e memória** | dia e noite, apodrecer, episódios que voltam | o jogador reconta algo de antes |

O bloco 1 pode andar junto com o 0, desde que não mexam nos mesmos arquivos. O fogo entra depois do 2, porque depende dele e você já decidiu que vem mais tarde.

**Ver cedo:** recomendo montar uma praia simples com imagem ao fim do bloco 1. Números não dizem se é engraçado.

## 14. Decisões para você

| # | Pergunta | Opções | Recomendo |
|---|---|---|---|
| 1 | Começar por onde? | a) limpeza e papéis distintos; b) direto na leva de conteúdo | **a**: evita refazer objetos |
| 2 | Como criar objetos? | a) forma × material × estado; b) um a um, como hoje | **a** |
| 3 | Primeiras reações? | a) água, quebra e cheiro; b) incluir fogo já | **a** |
| 4 | Ações sem efeito? | a) cortar ou dar efeito; b) manter pelo humor | **a**, preservando as mais expressivas, como dançar |
| 5 | Primeiro animal com vida própria? | a) Gerald; b) caranguejo | **b**: mais simples; as lições servem ao Gerald |
| 6 | Tamanho da primeira leva? | a) 20 itens fortes; b) 50 mais simples | **a** |

A forma, as reações e os animais são sistemas novos. Pelo [processo do projeto](../WORKFLOW.md), pedem uma conversa de desenho antes de virar tarefa.

## 15. Limites e como repetir

- Poucas vidas (6 por medição), uma ilha, um só lugar e caminhada quase instantânea. **A exploração recente quase não foi exercitada.**
- Tudo sem imagem. Graça, ritmo e legibilidade não foram avaliados.
- A influência mede o efeito imediato na escolha, não o efeito acumulado de um sistema ao longo da vida.
- As 386 combinações vêm da leitura dos dados: consideram exigências de função e propriedade e supõem que o objeto já esteja na mão quando preciso. Ações com três participantes ou mais, e as de montagem, ficaram fora.
- Metas, proporções e quantidades sugeridas são palpites a calibrar.
- A suíte completa não foi repetida nesta base: este documento não altera código.

Comandos existentes:

```powershell
godot --headless --path . --script tools/experience_trace/experience_trace.gd -- --pack=res://tools/decision_study/content/study_island.json --profile=explorer --seed=1 --seconds=900
godot --headless --path . --script res://tools/step_cost/measure_step_cost.gd -- res://tools/decision_study/content/study_island.json 60 1
```

A medição de influência, as ilhas ampliadas e a ilha de teste da seção 6 usaram arquivos temporários, que não estão no repositório.
