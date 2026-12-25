Status: OPEN

# Auditoria de arquitetura: refatorar ou recomeçar?

- **Data:** 2026-12-25. **Código lido:** `origin/main` em `4310a7f`.
- **Pergunta:** o jogo virou um Frankenstein de sistemas? Vale reiniciar?
- **Natureza:** opinião independente, sem mudança de código. Este texto é evidência para decidir, não contrato.

## 1. Veredito

**Não recomece. Refatore as junções, antes de construir a cena nova (passo 19).**

A suspeita está certa, mas aponta para o lugar errado:

- **Os sistemas novos não são um Frankenstein.** Necessidades, memória, emoções, gostos, hábitos, projetos e decisão falam a mesma língua: Wilson percebe, acredita, pesa motivos, age, sente o resultado e aprende. Cada informação tem um dono. Conteúdo é dado, não código.
- **O Frankenstein está nas junções.** Há dois jogos no repositório: a cena que você assiste usa as regras antigas de decisão, e os sistemas novos só rodam numa ferramenta de teste sem imagem. Ligar as peças é manual e repetitivo.

Recomeçar jogaria fora a parte boa e deixaria para resolver justamente a parte difícil: juntar tudo numa cena real.

**O maior risco hoje não é código feio. É que os sistemas novos nunca rodaram com espaço, caminhada e visão de verdade, então ninguém sabe ainda se juntos divertem.**

## 2. O que foi medido

| Medida | Valor | O que significa |
|---|---|---|
| Código do jogo (`src/`) | 351 arquivos, 27,9 mil linhas | tamanho médio |
| Testes | 227 arquivos, cerca de 37 mil linhas | boa rede de proteção para refatorar |
| Usado pela cena antiga e pelos sistemas novos | 174 arquivos, 14,3 mil linhas | a base é comum |
| Só pelos sistemas novos | 70 arquivos, 7,7 mil linhas | você ainda não os vê no jogo |
| Só pela cena antiga | 39 arquivos, 2,5 mil linhas | candidato a remoção, mais a cena em si (1,1 mil) |
| Por nenhum dos dois (só testes ou ferramentas de estudo) | 68 arquivos, 3,4 mil linhas | construído e nunca ligado |
| Ciclos de dependência entre arquivos | nenhum | bom sinal; existem dependências mútuas entre pastas |
| Arquivos de `src/` alterados por sistema novo | 11 a 25 | o preço de cada novidade |

As contagens de uso seguem as referências entre arquivos: são uma boa aproximação, não prova de que cada linha roda.

Quase todos os sistemas novos entraram em 24 e 25 de dezembro. É pouco tempo para terem amadurecido em uso real.

## 3. Sistema por sistema

Tamanho: **P** = um PR pequeno; **M** = um a dois PRs; **G** = três ou mais.

| Sistema | Decisão | Por quê | Tamanho |
|---|---|---|---|
| Mundo, objetos, relações, propriedades, materiais | Manter | Um dono por fato; mudanças passam por um único caminho validado | – |
| Ações e resultados | Manter | O executor genérico atende qualquer objeto | – |
| Núcleo de decisão novo | Manter | Motivos nomeados e limitados; explica cada escolha | – |
| Gerador de opções do Wilson | Refatorar | Uma classe conhece necessidade, medo, gosto, hábito e curiosidade; projetos repetem parte da conta e deixam de fora emoção e gosto | M |
| Decisão antiga (`DecisionRouter` e fontes ligadas à cena) | Remover após o passo 19 | Segundo caminho para a mesma coisa | M |
| Memória, aprendizado, palpites, crenças | Manter | Coerente e bem testado; só a leitura das crenças precisa ficar mais barata | P |
| Emoções e suspeita | Manter | Emoções são dados; causas e reações são uma lista fechada, o que é aceitável | – |
| Necessidades | Refatorar pouco | São dados, mas avançam dentro do ciclo na cena antiga e fora dele nos sistemas novos | P |
| Traços e perfis | Manter | Perfil novo é dado; traço novo é código, e deve ser raro | – |
| Projetos novos e ideias | Manter | Bem delimitados, embora o serviço de progresso acumule tarefas | P |
| Projetos antigos | Remover após o passo 19 | Só a cena antiga usa | P |
| Renovação e crescimento | Refatorar | Dois serviços repetem o mesmo algoritmo | P |
| Percepção | Refatorar | A visão real e a visão simplificada são fontes diferentes; os sistemas novos só conhecem a simplificada | G |
| Outros atores (Gerald) | Refatorar | Regras antigas na cena, novas na ferramenta | M |
| Ciclo da simulação (`SimulationOrchestrator`) | Refatorar | A ordem explícita é ótima; a montagem é frágil | M |
| Montagem do jogo completo | **Reescrever** | Só existe em `tools/`; precisa virar parte do jogo | M |
| Salvar e carregar | Refatorar | Correto, mas cada estado novo passa por cerca de 8 arquivos | M |
| Carregador e registro de conteúdo | Refatorar | Dois arquivos gigantes (1.489 e 949 linhas) que toda novidade altera | M |
| Cena atual | **Reescrever** (é o passo 19) | 1.107 linhas, tudo montado à mão, com nomes de objetos no código | G |
| Ameaça imediata | Ligar ao núcleo novo | Construída e testada, mas fora dos dois caminhos atuais | M |
| Diretor, intervenção do jogador, morte e ressurreição | Congelar | Construídos e fora dos dois caminhos atuais | decisão sua |

**Balanço:** a maior parte fica. Só a montagem e a cena merecem reescrita.

## 4. Os problemas que mais custam

### 4.1 Dois jogos no mesmo repositório

A cena que você assiste escolhe pela maior nota com prioridade fixa. O sistema novo sorteia entre boas opções pesadas por motivos. Também há versões duplas de projetos, percepção, execução de ações e Gerald.

**Efeito:** o que você vê não reflete o que foi construído, e um agente pode corrigir o lado errado.

*Evidência:* `src/domain/cognition/decision_router.gd` e `decision_core.gd`; `tools/living_simulation/living_simulation.gd` não usa o núcleo novo. Só parte do lado antigo está marcada para remoção no passo 19.

### 4.2 O jogo novo só existe dentro de uma ferramenta de teste

A única montagem completa está em `tools/experience_trace/experience_rig.gd`. Nela, Wilson chega ao destino quase de imediato, a distância vale zero e nada bloqueia a visão.

**Efeito:** cansaço de caminhar, objetos escondidos, interrupção no meio do trajeto e Gerald se aproximando ainda não foram provados com os sistemas novos. O passo 19 encontraria todos esses problemas de uma vez.

O caso mais delicado é a **ameaça imediata**: o núcleo novo prevê essa pergunta (`decision_core.gd:20-30`), mas nada no jogo a aciona.

### 4.3 As peças são ligadas por posição

O ciclo da simulação recebe **36 peças em ordem fixa**, 22 delas opcionais (`simulation_orchestrator.gd:61`). Salvar recebe 22 (`simulation_snapshot_service.gd:42`). Quem monta passa sequências de "vazio, vazio, vazio" (`experience_rig.gd:261`).

Além disso, o ciclo pergunta 24 vezes "esta peça sabe fazer X?" em vez de exigir um contrato claro.

**Efeito:** uma peça esquecida pode desligar um sistema sem aviso. Isso já produz diferença: as necessidades avançam fora do ciclo na montagem nova (`experience_rig.gd:150`), então o aviso "a necessidade ficou urgente" não dispara ali. Wilson só percebe na revisão periódica.

### 4.4 Cada novidade paga pedágio nos mesmos arquivos

Um sistema com memória própria altera cerca de 8 arquivos centrais só para existir e ser salvo. O carregador de conteúdo mudou em 19 dos 35 commits de `src/` desse período; o gerador de opções, em 18.

**Efeito:** agentes em paralelo entram em conflito, e o custo cresce a cada sistema.

### 4.5 Quase tudo é recalculado a cada passo

Na ilha de estudo (48 objetos, cerca de 300 crenças), o PR 193 já reduziu muito o custo. Ainda são 107 ms por passo parado e 165 ms em movimento, para cada 0,5 s de jogo.

| Velocidade | Uso estimado de um núcleo, em movimento |
|---|---|
| 1x | cerca de 33% |
| 4x | cerca de 130%: não acompanha |
| 16x | impossível hoje |

Esses números são sem imagem. No meu teste, 120 s de jogo nessa ilha levaram 23,7 s, incluindo a abertura do Godot. Numa ilha de 4 objetos o passo custa cerca de 8 ms, sem problema.

**Causa:** Wilson reexamina todos os objetos visíveis e cada regra testa todos os objetos, mesmo sem mudança. O jogo já produz a lista do que mudou (`SemanticChangeSet`), mas quase não a aproveita para isso.

**Um limite que vira comportamento:** Wilson considera no máximo 12 objetos por decisão, em rodízio, sem olhar a necessidade (`experience_candidate_source.gd:29`). A análise do PR 195 (rascunho, amostra pequena) mostra que ele "esquece" comida próxima: subir o limite para 48 levou a escolha de comer de 0,63 para 0,89. Vale escolher os 12 por relevância.

### 4.6 Documentação demais e parte dela atrasada

São 37 documentos principais e cerca de 110 mil palavras. Alguns trechos contradizem o estado atual (seção 7). Um agente que confia neles começa errado.

## 5. Teste de extensão

Rodei três pacotes de conteúdo temporários, sem tocar em código. Os demais itens vêm da leitura.

| Quero adicionar | O que muda | Resultado |
|---|---|---|
| Profissão, como perfil com conhecimento inicial | 1 arquivo de dados | **Testado em parte:** um perfil novo com traços diferentes carregou e rodou |
| Profissão com regras próprias (habilidade, bônus) | sistema novo | Não existe hoje; é decisão de design |
| Emoção com causa e reação já conhecidas | só dados | **Testado:** "tristeza" surgiu e influenciou a decisão |
| Emoção com causa nova ("sozinho há muito tempo") | cerca de 3 arquivos | **Testado:** o carregador recusa com erro |
| Necessidade | só dados | **Testado:** "calor" subiu, ele descobriu como aliviar e repetiu |
| Propriedade numérica | só dados | **Testado:** carregou |
| Capacidade nova ("magnético") | catálogo no código e as regras que a usam | **Testado:** recusada; a lista é fechada |
| Regra de renovação do tipo existente | só dados | **Testado:** carregou; não verifiquei o efeito ao longo do tempo |
| Regra de renovação de outro tipo | cerca de 4 arquivos | Por leitura |
| Projeto com partes e ações existentes | só dados | Por leitura; a ilha de estudo tem 6 |
| Traço de personalidade | cerca de 5 arquivos | Por leitura |
| **Sistema inteiro novo, com memória** | **11 a 25 arquivos** | Medido no histórico |

**Conclusão:** acrescentar *conteúdo* está muito bom. Acrescentar *sistemas* está caro. É isso que a refatoração deve resolver.

A checagem ao carregar também funcionou bem: minha primeira regra de renovação estava incompleta e o jogo explicou o problema em vez de falhar depois.

## 6. Padrões de projeto

### Já usados e que devem ficar

- **Um dono por informação**, com leitura e escrita separadas.
- **Composição em vez de herança**, com poucas classes-base.
- **Conteúdo como dados.**
- **Sorteio com semente**, que permite repetir uma partida.
- **Testes que vigiam a arquitetura**, por exemplo proibindo nomes de objetos no código genérico.

### Recomendados

| Padrão | Em palavras simples | Resolve |
|---|---|---|
| Raiz de composição, com configuração nomeada | Um único lugar que monta o jogo, com peças pelo nome | 4.1, 4.2, 4.3 |
| Lista de fases com ordem explícita | Cada sistema entra numa etapa declarada do ciclo | 4.3 |
| Registro de donos | Cada sistema sabe salvar e restaurar a própria parte | 4.4 |
| Contribuintes de motivo | Emoção, gosto e hábito acrescentam motivos a qualquer opção, inclusive projetos | contas repetidas |
| Um leitor por tipo de conteúdo | O carregador vira uma tabela de leitores pequenos | 4.4 |
| Atualização por mudança | Só reexaminar o que mudou | 4.5 |

### Não recomendados

- **Barramento global de eventos:** esconderia a ordem dos acontecimentos, que hoje é clara e reproduzível.
- **ECS** (arquitetura para milhares de entidades iguais): o custo aqui vem de um personagem que pensa muito, não de multidões.
- **Framework de injeção de dependências:** uma função de montagem com nomes basta.
- **Rede neural para decidir:** perderia a explicação de cada escolha.

### SOLID, em resumo

- **Responsabilidade única:** boa nos sistemas; ruim no ciclo, no carregador, no registro e na cena.
- **Aberto a extensão:** bom para conteúdo; ruim para sistemas.
- **Contratos e substituição:** fracos. Muitas peças não declaram tipo, e o erro só aparece ao rodar.
- **Dependência na direção certa:** boa. O domínio não depende do Godot, e um teste garante isso.

## 7. Documentos e código

| Ponto | Situação | O que deve mudar |
|---|---|---|
| Donos, camadas e ordem do ciclo | Batem com o código, no que comparei | nada |
| Duas perguntas de decisão ("e agora?" e "vale parar?") | Só nos sistemas novos; a cena usa a regra antiga | o código, no passo 19 |
| Ameaça imediata como regime próprio | Só no caminho antigo, e a cena não a usa | o código, antes do passo 19 |
| `DISCOVERY_STATUS.md` diz que a cena usa a mesma composição | Verdade para os donos, não para decisão, aprendizado, emoções e projetos | o documento |
| `DISCOVERY_STATUS.md` lista os passos 10, 16 e 17 como fora da `main` | Já entraram, sem estar na cena | o documento |
| `PROJECT_CONTROL.md` mostra a montagem de ferramentas (passo 16) como pendente | Já entrou (PR 175) | o documento |
| `DOMAIN_OPERATIONS.md` §13 com título "NOT IMPLEMENTED" | Quase tudo existe sem imagem | o documento |

## 8. Manutenção por agentes

**Ajuda:** nomes claros, comentários que explicam o porquê, arquivos quase todos pequenos, testes por regra e rastros que explicam decisões. Consegui entender memória, emoções e projetos separadamente.

**Atrapalha:**

- Descobrir **qual dos dois caminhos vale** exige ler a montagem.
- Alterar um sistema é local; **ligar** um sistema exige conhecer os arquivos centrais.
- 19 arquivos de teste montam o ciclo à mão, então mudar a montagem quebra testes sem relação.
- As instruções obrigatórias são longas (`AGENTS.md` tem 4 mil palavras) e misturam regra permanente com fase do projeto.

**Eixo que acrescento: tempo até ver no jogo.** Desde a decisão nova, tudo foi aceito sem imagem. Regras corretas não garantem uma cena interessante. Eu passaria a exigir que todo sistema apareça na cena logo depois de pronto.

## 9. Plano de refatoração

Regra para todas as fases: mesma semente, mesmo resultado antes e depois. Onde o comportamento muda de propósito, isso fica em PR separado. A suíte completa passa em cada PR.

### Antes do passo 19

| Fase | O que fazer | Pronto quando | Tamanho |
|---|---|---|---|
| 0. Congelar | Marcar todo o caminho antigo; corrigir os documentos da seção 7; decidir o destino do que nunca foi ligado | um agente sabe qual caminho vale | P |
| 1. Montagem única | Levar a montagem de `tools/` para `src/application/`, com peças nomeadas; ferramenta e mapa de decisão passam a usá-la | rastros idênticos aos atuais | M |
| 2. Necessidades no ciclo | Avançar as necessidades dentro do ciclo, com aviso de urgência | teste mostra a reação na hora (muda comportamento) | P |
| 3. Espaço real | Ilha mínima, com formas simples: caminhar, distância, visão bloqueada e ameaça imediata usando os sistemas novos | Wilson vive 10 minutos sem travar | G |
| 4. Registro de donos | Cada dono salva e restaura a própria parte | salvar e carregar dá a mesma continuação | M |

A fase 3 é a mais importante, e pode ser a primeira fatia do próprio passo 19.

A fase 4 também atende à sua ideia de **extrair uma situação estranha do jogo e levá-la ao mapa de decisão**. Se isso não for urgente, ela pode ficar para depois.

**Condicional:** se a ilha tiver perto de 50 objetos, ou se você quiser 4x ou mais, faça a percepção por mudança antes da calibração. Escolher os 12 objetos por relevância deve vir antes da calibração em qualquer caso, porque altera o comportamento.

### Depois do passo 19

1. Apagar a cena antiga, a decisão antiga, os projetos antigos e seus testes.
2. Separar os motivos em contribuintes. Se a calibração mostrar projetos ignorando medo ou gosto, antecipe.
3. Dividir o carregador e o registro por tipo de conteúdo.
4. Unir renovação e crescimento.
5. Declarar tipos nas peças que hoje não têm contrato.
6. Enxugar a documentação.

### O que não fazer agora

- Criar mais um sistema de comportamento antes da fase 3.
- Refatorar o que será apagado.
- Limpar tudo antes de ver a cena. Só as fases 0 a 3 precisam vir primeiro.

## 10. O que eu faria diferente começando hoje

1. **Uma ilha feia e jogável desde o primeiro dia**, com cada sistema entrando nela.
2. **Uma única montagem**, usada por jogo, testes e ferramentas.
3. **Cada sistema como um pacote:** estado, regras, conteúdo e gravação registrados num só lugar.
4. **Substituir em vez de somar:** quando entra a versão nova, a antiga tem data para sair.
5. **Diretor e intervenção do jogador só quando a cena pedisse.**
6. **Menos documentos.**

Eu manteria a separação entre mundo e crença, o ciclo de aprendizado, os motivos nomeados, o conteúdo como dados e o sorteio com semente. **Um recomeço chegaria a um domínio muito parecido com o atual.** Esse é o principal argumento contra ele.

## 11. Recomeçar ou refatorar

| | Refatorar | Recomeçar |
|---|---|---|
| O que se aproveita | A base comum e os sistemas novos: cerca de 22 mil linhas de `src/` e a maioria dos testes | As ideias, os dados e os documentos |
| O que se corrige | As junções | As junções, depois de refazer todo o resto |
| Risco principal | Conviver algum tempo com o caminho antigo | Repetir os mesmos erros de integração, sem a rede de testes |
| Quando você vê os sistemas juntos | Na fase 3 | Só depois de refazer a base |

**Recomendação: refatorar.** O desejo de um jogo "integrado e calibrado desde o início" se atende com a montagem única e a cena nova. A cena antiga, essa sim, será recomeçada.

### O que me faria mudar de ideia

- **A cena nova, já calibrada, não diverte.** O teste está previsto em `SCENE_VALIDATION.md` §13: desligar um sistema por vez e ver se as histórias mudam, e você recontar o que assistiu. Se quase nada mudar, o problema é o modelo de comportamento. Aí eu refaria essa parte, ainda sem recomeçar tudo.
- **A premissa muda:** jogador controlando Wilson diretamente, vários personagens com mente completa ou centenas de atores.
- **A montagem única (fase 1) não puder ser feita com rastros idênticos.** Seria sinal de dependências escondidas que esta leitura não viu.
- **Troca de motor.** Mesmo assim seria mais tradução que recomeço, pois o domínio não depende do Godot.

## 12. Perguntas para você

1. Diretor, intervenção do jogador e morte entram na próxima etapa ou ficam congelados?
2. Quantos objetos a ilha deve ter, e a aceleração de 4x ou 16x precisa funcionar nela?
3. "Profissão" é um perfil com conhecimento inicial, ou algo com regras próprias?
4. Partidas salvas precisam sobreviver a atualizações? Hoje uma versão diferente é recusada.
5. Posso considerar a cena antiga congelada já e apagada logo após o passo 19?

## 13. Limites desta auditoria

- **Não rodei a suíte completa.** Rodei os dois testes que vigiam a arquitetura (passaram), a ilha de estudo por 120 s e os três pacotes da seção 5.
- **Não assisti à cena atual.** O que digo dela vem do código.
- **Li pouco ou nada de:** física e montagem de objetos, transformações, processos dinâmicos, progressão do clima, Diretor, jogador, morte, adaptadores espaciais do Godot, gerador de partidas, parte visual da cena, interior do mapa de decisão, arte e a maioria dos testes. Para esses, a tabela da seção 3 se apoia em estrutura, dependências e uso, não em leitura completa.
- **Os documentos foram comparados por amostra**, principalmente arquitetura, estado atual, controle do projeto e decisão.
- **Os tempos por passo são do PR 193**, não medidos de novo. As porcentagens por velocidade são conta simples sobre eles.
- **Os tamanhos P, M e G são estimativas.**
