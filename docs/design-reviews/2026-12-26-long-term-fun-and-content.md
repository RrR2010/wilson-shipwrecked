Status: OPEN

# Diversão de médio e longo prazo: importância, ambição, obras e conteúdo

- **Data:** 2026-12-26. **Base medida:** `d47d9d7`, antes do bloco de tédio e desconforto.
- **Natureza:** proposta de consultoria. Nada aqui foi implementado, e os números sugeridos são ponto de partida para calibrar.
- **Continua:** [diagnóstico dos sistemas do mundo](2026-12-25-world-systems-and-content.md).

## 1. Resumo

1. **Falta o tempo médio.** Emoções duram de 30 a 180 segundos; crenças e hábitos ficam. Quase nada dura uma hora ou alguns dias, e é aí que mora a história.
2. **Três peças novas resolvem a maior parte da lista:** importância (a "dopamina"), humor com causa e ambição.
3. **As obras têm boa estrutura e pouco sentido.** Em seis vidas de uma hora, nenhuma foi concluída. Das seis obras que existem, quatro não liberam nada quando prontas.
4. **Testar pouco e bem:** poucas regras fixas, exemplos de referência e vidas simuladas. Nada de um teste por objeto.
5. **Conteúdo rico é relação, não quantidade.** A base já admite 1.002 combinações de forma, material e tamanho. O gargalo é ter usos, obras e problemas que as liguem.

## 2. O que foi medido

Seis vidas de uma hora (três perfis, duas sementes), sem cena. São poucas para diferenças pequenas; as conclusões abaixo se apoiam em diferenças grandes. Ninguém assistiu a essas vidas na tela.

| Janela | Combinações inéditas de ação e tipo de coisa (média por vida) |
|---|---|
| 0 a 5 min | 22 |
| 5 a 10 min | 15 |
| 10 a 15 min | 7 |
| 25 a 30 min | 8 |
| 55 a 60 min | 3 |

- **Lugar:** depois dos primeiros 5 minutos, passa cerca de 80% de cada janela em um só lugar, quase sempre a nascente.
- **Obras:** três vidas começaram o varal de comida; nenhuma terminou.
- **Orgulho forte:** cerca de uma vez por minuto. Dos diretos, 9 em 10 vieram de comer, sobretudo frutinhas depois de achar o arbusto vazio.
- **Raiva:** 5 vezes nas seis horas somadas.

### Causas encontradas no código

| Causa | Onde |
|---|---|
| O interesse por uma obra vale no máximo 0,35 e a caminhada desconta até 0,25. Com a peça longe, a obra vale menos que ficar parado | `decision_rules.gd`, `site_project_candidate_source.gd` |
| Uma ideia aberta impede qualquer outra. Ele palpita "o poste precisa ser rosa", não testa, e a ideia fica aberta a vida toda | `project_idea_service.gd` |
| Concluir uma obra só gera emoção se houve tropeços | `site_project_progress_service.gd` |
| O orgulho cresce com tentativas falhas, sem olhar o tamanho do que foi conseguido | `emotion_appraisal_service.gd` |
| Tristeza tem rosto, voz e animação, mas nenhuma regra a provoca. Obra danificada só pode gerar raiva | `catalogue.json` |
| A fase do dia nunca muda durante a vida | `environment_state.gd` |

## 3. O que a psicologia sugere

| Ideia | Consequência no jogo |
|---|---|
| A resposta de dopamina vem do que supera o esperado e some quando o prêmio é previsto ([Schultz](https://pmc.ncbi.nlm.nih.gov/articles/PMC2876988)) | Medir surpresa, não só prazer |
| Emoção, humor e personalidade têm durações diferentes ([ALMA](https://alma.dfki.de/)) | Criar a camada do meio |
| Curiosidade é notar uma lacuna, e é maior no "quase entendo" ([Kidd e Hayden](https://pmc.ncbi.nlm.nih.gov/articles/PMC4635443)) | O melhor objeto novo é meio familiar |
| Necessidades se sobrepõem, não são degraus rígidos ([Kenrick](https://pmc.ncbi.nlm.nih.gov/articles/PMC3161123)) | Ele pode sonhar com fome, só que menos |
| Poucos impulsos explicam muito do comportamento animal ([Panksepp](https://pmc.ncbi.nlm.nih.gov/articles/PMC6344464)) | Animais usam o núcleo do Wilson, reduzido |
| Torcemos por quem gostamos quando o resultado está em risco ([teoria da disposição](https://www.frontiersin.org/articles/10.3389/fpsyg.2016.01913)) | Objetivo e risco visíveis |
| Rimos do que dá errado sem dano real ([McGraw](https://leeds-faculty.colorado.edu/mcgrawp/pdf/Benign_Violation_Theory.html)) | Confiança, queda, recomposição |
| Pessoas tendem a retomar o que ficou inacabado ([meta-análise](https://ideas.repec.org/a/pal/palcom/v12y2025i1d10.1057_s41599-025-05000-w.html)) | Terminar a visita com algo em aberto (inferência nossa para quem assiste) |

Não foi achada boa evidência sobre o que faz alguém voltar a jogos ociosos; essa parte é opinião.

## 4. As peças novas

```mermaid
flowchart LR
  A[Acontecimento] --> I[Importância]
  I --> E[Expressão em 4 níveis]
  I --> H[Marca de humor]
  I --> M[Memória]
  I --> T[Tema de vida]
  T --> Am[Ambição]
  Am --> O[Obra]
  O --> R[Recursos guardados]
  O --> A
```

### 4.1 Importância

> **importância = tamanho × graça**
>
> **tamanho** = o maior entre: necessidade aliviada, dano, valor do que se ganhou ou perdeu, esforço investido
>
> **graça** = o maior entre: surpresa, raridade recente, esforço investido, urgência extrema

Alívio de necessidade para no nível 3: água nunca vira marco.

| Caso | Tamanho | Graça | Resultado | Nível |
|---|---|---|---|---|
| Beber de novo, sem sede | 0,3 | 0,1 | 0,03 | nenhum |
| Comida gostosa | 0,4 | 0,5 | 0,20 | 1 sussurro |
| Coco na cabeça | 0,6 | 0,8 | 0,48 | 2 reação |
| Primeira ferramenta | 0,7 | 0,9 | 0,63 | 3 celebração |
| Água com sede extrema | 1,0 | 1,0 | 1,00 | 3 (teto) |
| Cabana pronta | 0,95 | 0,95 | 0,90 | 4 marco |
| Tempestade destrói monumento | 0,9 | 0,9 | 0,81 | 4 marco |

Limites iniciais: 0,10, 0,35, 0,55 e 0,75.

O tédio deve ler **esta mesma medida**. Dois sistemas de "perder a graça" entrariam em conflito.

### 4.2 Humor com causa

O humor é a soma de até seis **marcas**, cada uma com causa, sinal e duração: "triste: a cabana caiu, 2 dias". Ele muda andar, voz, ritmo e disposição, e nunca toma o controle das escolhas. Toda marca pode ser mostrada ao jogador.

### 4.3 Ambição

Momentos de nível 3 e 4 alimentam um **tema**: segurança, fartura, companhia, maestria, beleza ou partir. Quando um tema domina, vira ambição. Só há uma por vez, e ela pode ser realizada, trocada ou perdida.

> passou fome várias vezes → fartura → "nunca mais passar fome" → plantação → sementes, cerca, água

### 4.4 Matriz de ações

- **Separar "tentar" de "conseguir".** Hoje sentar só é oferecido onde dá para sentar; a queda do coco nunca acontece.
- **Guardar a expectativa.** Sem ela há queda, mas não piada.
- **Todo resultado passa pela importância**, e a repetição perde a graça sozinha.
- **Primeiro encontro:** parar → observar → palpitar → testar → reagir. A duração segue o quanto a coisa é desconhecida.

## 5. Obras: a base está pronta?

A parte física, sim. O sentido, ainda não.

| Aspecto | Hoje | Avaliação |
|---|---|---|
| Requisitos | Vagas por função ("algo que sustenta"), etapas, conhecimento exigido | Bom |
| Origem | Por necessidade ou por ideia | Bom, mas a ideia trava |
| Perda e abandono | Peças somem, o interesse cai, a obra pode ser retomada | Bom |
| Interações liberadas | Só abrigo (cobre) e coletor (recipiente) dão algo. Cama, varal, espantalho e enfeite não dão nada | **Fraco** |
| Tipo físico ou emocional | Existe o campo (utilidade, conforto, crença), mas nenhuma regra de comportamento o lê | **Só rótulo** |
| Propósito | Uma necessidade opcional, que só pesa na última peça | Fraco |
| Emoção | Só ao concluir com tropeços; perda vira raiva | Fraco |
| Memória | Guarda momentos fortes em geral; obra não tem história própria | Fraco |
| Recursos | Não há reserva: ele pode gastar ou largar a peça de que a obra precisa | Falta |
| Quantidade | Uma obra de cada tipo por vida, para sempre | Limita |

### Como completar

Uma obra passa a ser **função + lugar + peças + significado**:

1. **Função:** o que ela muda no mundo ou nele. É obrigatória; o validador recusa obra que não libera nada.
2. **Significado:** o tema que ela serve (segurança, beleza, companhia...). Substitui o rótulo atual e liga obra a ambição.
3. **Reserva:** peças prometidas a uma obra perdem apelo para outros usos. Uma necessidade urgente ainda pode gastá-las, e isso é história.
4. **História:** quando começou, quantas perdas, quem estragou, quando terminou. Alimenta tristeza, orgulho, álbum e painel.
5. **Depois de pronta:** usar, manter, melhorar, enfeitar, mostrar apego. Hoje a vida da obra acaba na conclusão.
6. **Mais de uma por tipo:** "ampliar" e "refazer melhor" passam a existir.

| Tipo | O que libera | Exemplos |
|---|---|---|
| Utilidade | transforma ou guarda | varal seca comida, coletor, cerca, despensa |
| Conforto | muda como ele se sente ali | cama melhora o sono, banco com vista |
| Expressão | marca de humor, apego | enfeite, monumento, boneco |
| Vínculo | muda a relação com um animal | poleiro, comedouro |
| Sonho | uma etapa da ambição | jangada, sinal, plantação |

### 5.1 Conquistas pessoais: obras sem peças

Conhecer um animal a fundo, desvendar um objeto ou dominar um gesto também são obras. Têm começo, progresso, tropeços e fim, só que o que se completa está na cabeça dele.

| | Obra física | Conquista |
|---|---|---|
| Vagas | peças | coisas a descobrir ou a conseguir |
| Progresso | peça encaixada | descoberta confirmada, feito repetido |
| Fim | todas as vagas cheias | ele **acredita** que entendeu ou dominou |
| Resultado | muda o mundo | muda ele: habilidade, apego, uso novo |

| Tipo | Exemplo | Como avança |
|---|---|---|
| **Desvendar** | saber tudo de um coco | tentou as ações que lhe ocorrem e viu o resultado |
| **Conhecer** | os hábitos do caranguejo | viu o que come, teme, onde dorme, quando sai |
| **Dominar** | equilibrar qualquer coisa na cabeça | acertos em condições cada vez mais difíceis |
| **Percorrer** | ir a todo canto da costa | lugares visitados |
| **Colecionar** | pedras brilhantes | exemplares diferentes |

- **O fim é crença, não verdade.** Ele pode comemorar "sei tudo sobre caranguejos" e ser beliscado em seguida. É a ironia de saber algo que ele não sabe.
- **Nunca mostrar porcentagem.** O projeto já decidiu não medir exploração assim. Mostre no comportamento, no álbum e no painel do objeto.
- **Nasce da curiosidade e do apego,** não de uma lista: ele se interessa pelo que já o surpreendeu mais de uma vez.
- **Uma por vez,** ao lado da obra física ativa, para caber na cabeça de quem assiste.

### 5.2 Habilidades sem explodir as decisões

O medo é justo: habilidade como lista de poderes multiplicaria as opções. A saída é uma regra só:

> **Habilidade nunca cria opção. Ela muda o resultado das opções que já existem.**

- **Um número por família de ação,** não por ação nem por objeto. Seis bastam: bater e quebrar, amarrar e montar, colher e procurar, equilibrar e mover, lidar com animais, cultivar.
- **Cresce com a prática,** mais com erro e novidade do que com repetição fácil, e cada vez mais devagar. Quase não se perde.
- **O encaixe já existe para a chance.** Os resultados com sorteio já somam fatores como dureza e umidade; a habilidade seria mais um. Tempo e qualidade ainda precisam ser criados.
- **Ele julga a própria habilidade.** O que ele *acha* que sabe pode ser mais do que sabe. Excesso de confiança gera trapalhada; confiança conquistada gera orgulho.

| Efeito | Novato | Experiente |
|---|---|---|
| Chance | erra, a peça cai | acerta quase sempre |
| Tempo | hesita, refaz | gesto rápido e seguro |
| Qualidade | nó torto, dura pouco | firme, resiste à tempestade |

Comece por **chance**; depois **qualidade**, porque uma obra torta é visível e gera história; **tempo** por último.

**Custo:** seis números salvos, uma tabela que liga ação a família e um fator a mais no sorteio. A lista de decisões não cresce.

### 5.3 Rotina e profissão como consequência

> prática → habilidade → acerta mais → gosta mais → repete → rotina → "o pescador da ilha"

- **Rotina** é o que ele repete no mesmo período do dia. Precisa do ciclo de dia e noite.
- **Profissão** é um nome dado a quem ele já se tornou, pela habilidade mais alta e pelo tema mais forte. Não tranca nada e pode mudar.
- **Perfil inicial** pode dar um pequeno pendor: aprende mais rápido uma família.

**Risco: a especialização vira repetição.** O ciclo acima se alimenta sozinho. Dois freios já previstos resolvem: a importância cai com o que é comum, e o domínio pede desafios mais difíceis. Teto inicial: nenhuma família passa de 40% das ações de uma hora.

## 6. Como implementar sem explodir

**Regra geral:** cada bloco entrega algo visível em uma vida de 15 minutos. Se não dá para ver, ainda não é um bloco.

| Bloco | O que entra | O que reaproveita | Como saber que deu certo |
|---|---|---|---|
| 1. Consertos | valor das obras, ideia que expira, orgulho pelo tamanho, emoção ao concluir, cama e varal com função | tudo | obra concluída em ao menos metade das vidas de uma hora |
| 2. Importância e humor | um cálculo, quatro níveis, marcas, tristeza | avaliação de emoções, animações, vozes | os sete casos da seção 4.1 caem no nível certo |
| 3. Matriz e primeiro encontro | tentar ≠ conseguir, resultado por característica | composição, livro de experiências | três trapalhadas diferentes em 15 min |
| 4. Dia, noite e rotina | ciclo, sono, hábitos por período | hábitos, exposição | dá para prever a noite dele |
| 5. Ambição, reserva e obras longas | temas, uma ambição, reserva, história da obra | projetos, memórias | contar a vida em três frases |
| 5b. Conquistas e habilidades | uma conquista por vez, seis famílias, efeito na chance e depois na qualidade | sorteio de resultados, crenças, livro de experiências | a primeira e a décima tentativa são visivelmente diferentes |
| 6. Jogador | provocações, painel de objetos, álbum | sugestão, presença | quem assiste quer interferir |
| 7. Diretor | escolhe a hora do que já poderia acontecer | clima, atores, maré | poucas janelas longas sem nada marcante |

Para o tempo não crescer:

- **Dados antes de código.** Níveis, temas e resultados são listas; o código só as lê.
- **Substituir, não somar.** A importância assume o lugar das escalas soltas de prazer e orgulho.
- **Um protótipo curto antes do sistema inteiro.** A ambição pode começar com dois temas, fartura e segurança.
- **Parar no primeiro "deu para ver".** Refinar só depois de assistir.

## 7. Como testar com pouco

Três camadas, cada uma com uma pergunta:

| Camada | Pergunta | Tamanho | Quando |
|---|---|---|---|
| Regras fixas | algo impossível aconteceu? | 3 a 5 por sistema | a cada mudança naquele sistema |
| Casos de referência | os exemplos combinados ainda valem? | uma tabela por sistema | a cada mudança naquele sistema |
| Vidas simuladas | ainda é interessante? | 3 vidas de 15 min | ao fechar um bloco |

- **Regras fixas** são poucas e gerais: valor sempre dentro do limite, mesma semente dá a mesma vida, salvar e carregar continua igual.
- **Casos de referência** são uma tabela só, como a da seção 4.1. Acrescentar um caso é acrescentar uma linha.
- **Um único teste cobre todo o conteúdo.** Ele percorre todos os objetos e obras e recusa: nada a fazer com a coisa, requisito impossível, obra que não libera nada. Objeto novo nunca pede teste novo.
- **Vidas de uma hora** só ao fim dos blocos 1, 2, 5 e 7. Cada uma leva alguns minutos, e seis rodam ao mesmo tempo.
- **Não testar** número exato de calibração, frase, ícone ou animação. Isso se vê.
- **Todo teste novo deve proteger algo que doeria perder.** Quando dois protegem o mesmo, fica um.

Isso é compatível com a regra atual do `AGENTS.md`: só os testes do que mudou antes do PR, suíte completa no GitHub depois.

## 8. Como calibrar

1. **Defina a faixa antes de mexer.** Calibrar é entrar na faixa, não achar o número perfeito.
2. **No máximo três botões por sistema**, no painel de ajuste que já existe (tecla T).
3. **Mude um botão por vez, com as mesmas sementes.**
4. **Simulação elimina o que está quebrado; assistir decide o que é bom.**
5. **Pare quando entrar na faixa em duas rodadas seguidas.**

| Por hora de vida | Hoje | Faixa inicial |
|---|---|---|
| Obras concluídas | 0 | 1 a 2 |
| Celebrações (nível 3) | orgulho forte ~1 por minuto | 1 a 3 |
| Marcos (nível 4) | não existe | 0 a 1 |
| Tempo no lugar preferido | ~80% | até 50% |
| Inéditos entre 55 e 60 min | 3 | 6 ou mais |
| Mortes | não medido | raras |

**Teste humano de 10 minutos:** assista e responda três perguntas. O que ele queria? O que mudou? O que você quer ver depois? Sem três respostas, o bloco não está pronto.

## 9. Riqueza de conteúdo

### Minha opinião

Você está certo em que diversidade sustenta exploração e caminhos diferentes. Mas há uma diferença importante: em Minecraft e Factorio, **o jogador** usa o conteúdo. Aqui, quem usa é o Wilson. Conteúdo que ele não acha, não entende ou não usa de modo visível não existe para quem assiste.

O que esses jogos ensinam não é a quantidade em si, é a **ligação**: cada coisa serve para várias outras. O Breath of the Wild mostra o mesmo com poucos elementos e materiais que mudam o estado uns dos outros ([palestra da GDC](https://www.engadget.com/2017/03/12/breath-of-the-wild-gdc-talk/)). O risco oposto é o "mingau de aveia": milhares de variações únicas que ninguém distingue ([Compton, comentada por Emily Short](https://emshort.blog/2016/09/21/bowls-of-oatmeal-and-text-generation/)).

### A base escala?

**Para objetos, sim.**

| Medida | Valor |
|---|---|
| Pares possíveis de forma e material | 334 |
| Combinações com tamanho | 1.002 |
| Conjuntos diferentes de usos, estados e reações | 610 |
| Conjuntos já cobertos pelos objetos atuais | 36 |
| Formas em uso | 15 de 21 |
| Materiais em uso | 18 de 28 |

Uma pedra é uma linha de dados: forma, material e tamanho. O resto se deduz. Os 610 são teto, não promessa: muitas diferenças são sutis demais para o olho.

**Três limites ainda seguram a escala:**

1. **Obras** são escritas à mão, com vagas, lugar e etapas próprias.
2. **Consequências.** Há 28 regras de reação, mas pouco cria uma cadeia longa.
3. **Desempenho.** No relatório anterior, cerca de 390 coisas custavam 216 ms por passo, contra um limite de 125 ms em 4x. A ilha pode ter muitos tipos; muitas coisas ativas ao mesmo tempo exigem atualizar mais devagar o que está longe.

### Três camadas de conteúdo

| Camada | O que é | Custo | Proporção |
|---|---|---|---|
| **Variação** | mesmo papel, outro material, tamanho ou estado | uma linha, modelo reaproveitado | ~70% |
| **Papel** | algo que faz o que nada mais faz | linha, uma regra, um modelo | ~25% |
| **Âncora** | lugar, animal ou achado que gera histórias | desenho cuidadoso | ~5% |

Variação deixa a ilha crível. Papel cria caminhos. Âncora cria lembrança.

### Produzir por kits, não por listas

Um kit é um pequeno mundo fechado:

> 1 âncora + 3 papéis + 6 variações + 1 obra + 1 problema + 1 surpresa

| Kit | Âncora | Papéis | Obra | Problema | Surpresa |
|---|---|---|---|---|---|
| Costa | poça de maré | concha, alga, isca | armadilha de peixe | maré leva | caranguejo mora na bota |
| Horta | terra fértil | semente, adubo, água | cerca | praga | brota o que ele não plantou |
| Naufrágio | porão | tábua, prego, lona | baú com tampa | ferrugem | carta que ele não sabe ler |
| Ninhal | rochedo | pena, ovo, galho | poleiro | aves atacam | filhote o segue |
| Caverna | fundo escuro | barro, cristal, morcego | forno, quando houver fogo | escuridão | desenho antigo |

**Regra de entrada:** cada objeto de papel precisa de duas entradas (de onde vem, o que o muda) e duas saídas (para que serve, quem o quer). Sem isso, é variação.

### Obras em série

Em vez de escrever cada obra, combine **função × estrutura × significado**:

- **Funções:** cobrir, guardar, secar, juntar água, cercar, sustentar, marcar, atrair, flutuar.
- **Estruturas:** estaca, moldura, pilha, buraco, cordame, plataforma.
- **Significados:** os seis temas.

Nove funções e seis estruturas dão 54 pares no papel; talvez 15 a 20 façam sentido. Os modelos já serão montados com as peças reais, então o custo visual é o gabarito de cada estrutura, não de cada obra.

### Fábrica de conteúdo

1. **Ficha:** papel, duas entradas, duas saídas, uma situação engraçada.
2. **Dados:** a IA rascunha o kit inteiro fora do jogo; você escolhe.
3. **Validador automático:** recusa o que não carrega, não se liga a nada ou repete um existente. O relatório de capacidades já faz parte disso.
4. **Ilha de teste:** três vidas de 15 min com forma simples. Ele achou? Usou? Aconteceu algo?
5. **Modelo só para o que passou.** Variações usam material e efeito de superfície.
6. **Corte:** o que ninguém usa em dez vidas muda ou sai.

O validador vem primeiro. Sem ele, cada kit custa revisão manual.

### Soltar aos poucos

A ilha não deve mostrar tudo no primeiro dia. O conteúdo chega por:

- **distância:** lugares longe do centro;
- **maré e tempestade:** achados novos na praia, sem intervenção óbvia;
- **tempo:** plantas crescem, frutas mudam;
- **conhecimento:** o objeto velho ganha uso quando ele aprende algo;
- **obras:** cada uma atrai ou permite algo novo.

O penúltimo é o mais barato: **novidade sem objeto novo**.

### Fins diferentes

Uma vida não precisa de final, mas a ambição sim. Os seis temas dão seis tipos de capítulo, e o mesmo material leva a lugares diferentes: a tábua pode virar cerca, banco, monumento ou jangada. O álbum registra qual foi.

### Quanto fazer agora

**Dois kits completos, Costa e Horta, depois do bloco 1.** Eles provam a fábrica. Só depois decida o ritmo. Encher a ilha antes de as obras funcionarem daria mais coisas para ele ignorar.

## 10. Estado dos sistemas

| Situação | Sistemas |
|---|---|
| Manter | necessidades, crenças e aprendizado, memória por semelhança, composição, reações do mundo, continuidade |
| Revisar | orgulho e prazer, valor das obras, ideias, exploração, Gerald |
| Criar | importância, humor, tristeza, ambição, conquistas, habilidades, matriz, dia e noite, rotina, reserva, validador de conteúdo |
| Adiar | Diretor, profissões, visão completa do cérebro |
| Remover | caminho antigo de decisão, já congelado |

## 11. Decisões do operador

1. **Humor com causa.** Contraria "No global mood model" (`BEHAVIORAL_MODEL.md` §14). Recomendo aceitar, com marcas limitadas e explicáveis.
2. **"Partir" como sonho dele.** O `PRODUCT.md` diz que não há objetivo de fuga. Recomendo manter isso para o jogo e permitir a ambição ao Wilson.
3. **Mais de uma obra por tipo.** Recomendo aceitar.
4. **Primeiros kits.** Recomendo Costa e Horta.
5. **Habilidades por família, sem criar opções; profissão como consequência.** Recomendo aceitar, depois da ambição.
6. **Progresso com o jogo fechado.** Recomendo pouco, sem tragédia, com um ou dois fatos ao voltar.

## 12. Limites

- Seis vidas e nenhuma observação na tela.
- "Conjuntos diferentes" conta regras, não o que o olho percebe.
- As proporções, faixas, kits e limites são julgamento de design, sem prova.
- As fontes foram consultadas por busca e resumo, não lidas por inteiro.
