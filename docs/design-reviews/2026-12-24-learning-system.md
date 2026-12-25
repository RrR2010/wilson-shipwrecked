# Proposta: sistema de aprendizagem do Wilson

Status: OPEN

> Design review of the learning system (advisory evidence, not a contract). The operator accepted every recommendation on 2026-12-24: starting knowledge follows the same rule but is shaken less; learning rate 0.30, faster when hurt; no sceptic/fervent trait yet; superstitions about appearance now, rituals after step 19; no forgetting over time; the player notices learning through a short reaction on a big surprise plus a test panel. **Consumed by phase 1** (`runtime/131-learning-phase1`): lesson, per-feature hunches, starting knowledge, perceivable features. **Consumed by phase 2** (`runtime/131-learning-phase2`): the one-step consequence (§3.6). **Consumed by phase 3** (`runtime/131-learning-phase-3`): emotion, liking, habit and episodes from the lesson (§4), authored learning rules retired; habit derived from the dominant need (phase 4 of §8). **Still open:** reactions, observation, project ideas, presentation. Where this text and the canonical specs differ (`DOMAIN_MODEL.md` §15, `DOMAIN_OPERATIONS.md` §13, `GUARDS_AND_CALIBRATION.md` §11), the specs win.
Status: proposta para discussão. Nada daqui foi construído. Base lida: `main` em `8ff2327`, mais o trabalho ainda não commitado do passo 9 (emoções). Os números são pontos de partida, calculados à mão ou com um script de contas; não foram medidos no jogo.

## Resumo

- **Aprender é corrigir uma expectativa.** Antes de agir, Wilson espera algo. Depois ele percebe o que houve. A diferença (a surpresa) é o que ensina.
- **Ele guarda dois níveis**, no mesmo dono (o livro de experiência que já existe):
  - **Casos:** "fiz isto com este tipo de coisa e deu nisto". Já existe.
  - **Palpites:** "nesta ação, esta característica costuma dar este efeito". É a peça nova.
- **Um palpite vale como uma única tentativa.** Por isso ele orienta diante de um objeto novo e perde força quando Wilson experimenta de verdade.
- **Cada experiência produz uma "lição"** com surpresa, prazer ou dano e novidade. Emoção, gosto, hábito, memória e projetos leem a mesma lição, sem saber de que objeto se trata.
- **Falta hoje a ligação entre fazer e conseguir.** Wilson aprende que rachar coco diverte, mas não que rachar coco mata a sede.

---

## 1. O que significa aprender aqui

### O que ensina

| Acontecimento | O que ele aprende | Quando |
|---|---|---|
| Olhar, segurar ou abrir algo | características da coisa | existe |
| Agir e perceber o resultado | casos e palpites | casos existem; palpites são novos |
| Sentir alívio ou dano | quanto ajuda ou machuca | existe |
| O esperado **não** acontecer | enfraquece o palpite | só existe para o conhecimento inicial |
| Ver outro ator agir | palpite mais fraco, sem virar caso próprio | depois do passo 10 |
| Seguir uma sugestão do jogador | resultado da ação, e talvez confiança | fase do jogador |

Não ensinam: o que ele não percebeu, uma tentativa recusada antes de começar, e a falta de alívio quando a necessidade não apertava. Quem bebe sem sede não descobre que a água é inútil.

### O que se guarda e o que se deriva

| Guardado | Derivado na hora |
|---|---|
| fatos sobre as coisas (crenças) | chance de funcionar |
| casos: ação + tipos + resultados | quanto ainda é desconhecido |
| palpites: ação + característica → efeito | "isto se parece com algo que conheço" |
| gosto, hábito, episódios marcantes, relação com a presença | surpresa, receita aprendida, projeto liberado |

Regra de fronteira: **crenças dizem como as coisas são; experiência diz o que as ações fazem.**

---

## 2. O que já existe: manter, mudar, aposentar

| Peça | Avaliação | Proposta |
|---|---|---|
| `ExperienceLedger` | boa base: limitado a 256, persistido, conta resultados | **manter**, somar efeitos por caso e a tabela de palpites |
| `BeliefStore` (fatos e lugares) | correto para fatos | **manter** |
| Crença `RELIEF` + `ReliefKnowledgeRevision` | é um palpite com outro nome: "beber algo bebível mata a sede" | **unificar** com os palpites |
| `_similar_entries` em `ExperienceCandidateSource` | generaliza por "ter qualquer característica em comum" | **substituir** |
| `ExperienceLearningRule` / `Service` | gosto, hábito e episódio escritos à mão por evento; só os testes criam essas regras | **aposentar** quando as lições existirem |
| `AssociationStore` | bom: gosto e apego por indivíduo | **manter**, trocar o produtor e pôr limite |
| `HabitStore` | bom em conceito, mas o gatilho é autoral | **manter**, gatilho passa a ser derivado |
| `EpisodeStore` | bom, limitado a 64 | **manter**, importância vem da lição |
| Avaliação de emoções (passo 9, em andamento) | já lê um registro com "esperado", "falhas" e "dano" | **manter**; esse registro é o embrião da lição |

### Quatro problemas que encontrei

1. **A semelhança é larga demais.** Basta uma característica comum por papel. Quase tudo é "pegável", então quase tudo se parece com a pedra.
2. **O aprendizado pode sumir com o objeto.** As características de um tipo são lidas das coisas que Wilson conhece agora (`kind_capabilities`). Quando o único coco vira metade, nenhum sujeito conhecido é mais "coco", e a experiência antiga deixa de servir para objetos parecidos. Concluí isso pela leitura do código; não rodei um teste.
3. **Dureza não entra na conta.** Só rótulos sim/não são comparados, e a dureza nem é perceptível na ilha de teste.
4. **Dois donos crescem sem limite:** gosto e hábito não têm teto, e o depósito de crenças só limita lugares. Cada evento percebido grava uma crença, e não achei em `src/` uma decisão que leia essas crenças de evento depois.

---

## 3. A estrutura de dados

### 3.1 Vocabulário

**Pista** é uma característica percebida, presa ao papel que a coisa teve:

- rótulo: `tool.graspable`
- número em três faixas do intervalo declarado: `tool.hardness=alta`
- símbolo: `target.color=vermelho`
- `act`: a própria ação, que serve de base

Rótulos que a ação já exige naquele papel não viram pista. Eles estão sempre presentes e não explicam nada; a base `act` responde por eles.

**Efeito** é um conjunto fechado, deduzido do que ele percebeu, nunca escrito por objeto:

- `feels:<necessidade>`: sentiu alívio
- `hurts`: sentiu dano
- `gives:<característica>`: a coisa passou a mostrar algo que não mostrava, como `gives:drinkable`

### 3.2 As duas tabelas

```text
ExperienceLedger (dono único)
  casos      (ação, tipo por papel)   → resultados, alívio, dano, idades   [já existe]
                                       + por efeito: ocorreu / foi testado   [novo]
  palpites   (ação, efeito)           → pesos por pista, tamanho médio, usos, idade
```

| Limite inicial | Valor |
|---|---|
| casos | 256 (atual) |
| linhas de palpite (ação + efeito) | 96 |
| pistas por linha | 16 |
| pistas ativas por tentativa | 12, em ordem estável |
| gostos / hábitos | 128 / 64 |

**Custo de leitura.** Para um candidato, soma-se o peso de até 12 pistas em poucas linhas. No pior caso são alguns milhares de leituras por decisão, sem varrer casos nem objetos. Dobrar os objetos do jogo não dobra essa conta.

**Persistência.** Tudo entra na chave `experience` que o save já tem. É preciso subir a versão do snapshot. Pistas usam ids de conteúdo, então renomear uma característica exige migração, como já vale para o resto.

### 3.3 Como um palpite muda

Uso a regra de Rescorla-Wagner, um modelo clássico de aprendizagem associativa em que todas as pistas presentes dividem o mesmo erro de previsão [1]:

```text
previsto = soma dos pesos das pistas presentes, entre 0 e 1
surpresa = (1 se o efeito ocorreu, senão 0) - previsto
cada pista recebe  ritmo × surpresa / número de pistas
```

- **Ritmo:** 0,30. Com dano sobe para `0,30 + 0,40 × dano`, porque um susto ensina mais. A inspiração é a aversão alimentar, que pode se formar em uma única experiência [2].
- **Um sucesso** leva a previsão de 0 a 0,30: o "palpite fraco" que você pediu. O segundo leva a 0,51 e o terceiro a 0,66.
- **O irrelevante se separa sozinho.** Uma pista que aparece nos sucessos e nas falhas perde peso; a que só aparece nos sucessos fica.
- **O já explicado não gera crença nova.** Se ele já esperava o resultado, a surpresa é pequena.

Uma linha só nasce quando o efeito ocorre pela primeira vez. Daí em diante, a ausência dele também ensina, desde que tenha sido um teste justo.

### 3.4 Experiência própria vence palpite

```text
chance = (palpite × 1 + sucessos próprios) / (1 + testes próprios)
```

O palpite vale **uma** tentativa. Com zero testes, manda ele. Com cinco, vale um sexto. É a mesma forma da conta atual, com o palpite no lugar da "experiência emprestada".

O degrau também sai daqui: tem caso próprio, é *familiar*; só palpite de 0,10 ou mais, é *parecido*; nada, é *novo*.

### 3.5 Conhecimento inicial

"Bebível mata a sede, confiança 0,8" passa a ser um palpite que já nasce com peso 0,8. O jogo fica com um só mecanismo para o que ele traz, descobre e vê. O Legado futuro usa a mesma porta.

### 3.6 Uma consequência adiante

Para cada característica, o jogo pergunta: "ter algo assim me serve para quê, agora?"

```text
valor(bebível)          = pressão da sede × parte do déficit que resolve × chance de beber funcionar
motivo para rachar coco = chance de "gives:drinkable" × valor(bebível) × 0,8
```

É um passo só. Não há planejador nem encadeamento de receitas. O 0,8 faz a solução direta ganhar da indireta quando o resto empata.

### 3.7 Como uma crença errada nasce e morre

**Nasce** de coincidência: uma pista irrelevante estava presente quando algo surpreendente aconteceu e recebeu parte do crédito.

**Morre** quando a pista aparece sem o efeito, ou quando o efeito aparece sem a pista.

**Pode persistir** quando Wilson nunca testa o contrário. A pesquisa sobre ilusão de causalidade descreve isso: quanto mais a pessoa usa a suposta causa, mais coincidências vê, e testar sem ela enfraquece a ilusão [3]. Para o jogo é bom: a mania dura até a necessidade, o acaso ou o jogador forçar o teste.

### 3.8 Esquecimento

- Casos e palpites **não** apagam com o relógio. Só a experiência contrária ou a falta de espaço os remove.
- Quando falta espaço, sai a linha com menos força e uso, depois a mais antiga.
- Emoções já desbotam, e a memória de episódios já descarta os menos importantes.

### 3.9 Limite conhecido do modelo

A soma é simples: ele aprende "duro ajuda" e "quebradiço ajuda", mas não a regra "só se os dois juntos". Isso basta por ora, porque os requisitos da ação já filtram o absurdo e os casos próprios guardam as exceções.

---

## 4. Uma lição, vários impactos

### 4.1 A lição

É um resultado temporário, não salvo:

```text
Lição
  origem          própria | observada          credibilidade  1,0 | 0,4
  ação, participantes, tipos, pistas
  resultado       é novo para ele?
  por efeito      esperado antes, ocorreu, surpresa
  sentiu          alívio por necessidade, dano
  contexto        necessidade dominante ao escolher
```

### 4.2 Quem lê o quê

Nenhum consumidor conhece objetos. Cada um lê poucos números da lição e propõe uma mudança; o dono valida e aplica.

| Consumidor | Regra inicial | Dono |
|---|---|---|
| **Emoção** | alegria: surpresa boa × alívio; medo: dano; frustração: falhas repetidas | emoções (passo 9) |
| **Gosto** | valência: `0,2 × (alívio − dano) + 0,1 × surpresa`; apego: `0,05 + 0,15 × surpresa absoluta` | associações |
| **Hábito** | se funcionou, reforça "necessidade dominante → esta ação"; se podia e fez outra coisa, enfraquece | hábitos |
| **Memória marcante** | importância = maior entre surpresa, alívio, dano e estreia | episódios |
| **Novas ações** | nenhuma escrita: *novo* vira *parecido* ou *familiar* | derivado |
| **Curiosidade** | nenhuma escrita: o desconhecido cai com os casos | derivado |
| **Características** | segurar, abrir ou transformar revela mais | crenças |
| **Projetos** | consulta: "ele sabe que esta ação dá este efeito?" (chance ≥ 0,5 e ≥ 2 testes) | projetos |
| **Ideias** | surpresa boa e forte pode abrir um sorteio raro | ideias (passo 17) |
| **Confiança no jogador** | só se ele atribuiu o fato à presença ou seguiu uma sugestão | presença |

A diferença entre "gravar" e "consultar" importa. Projeto, curiosidade e ação nova **não precisam ser avisados**: eles perguntam ao livro quando precisam. Assim há menos estado para salvar e menos chance de contradição.

### 4.3 Ordem no passo de simulação

```text
1. mundo confirma o resultado
2. percepção
3. calcular o ESPERADO (antes de mudar qualquer coisa)
4. livro de experiência: casos e palpites      → produz a Lição
5. emoção
6. crenças sobre as coisas
7. gosto, hábito, episódios
8. presença (só se houver atribuição)
9. nova decisão
```

O passo 3 precisa vir antes de tudo: se Wilson atualiza primeiro, nunca se surpreende. A ordem fica explícita no coordenador, com chamadas nomeadas, sem barramento de eventos. Ela é próxima da que o passo 9 já está montando.

### 4.4 Regras de autoridade respeitadas

- Nada lê a verdade do mundo; só percepção, crenças, corpo e necessidades dele.
- Cada dono muda só o seu estado, com limites próprios.
- Uma lição toca cada dono no máximo uma vez.
- Sem sorteio na aprendizagem. O acaso continua só na escolha e no mundo.
- Emoção não altera palpite. O dano altera, uma vez. Isso evita o ciclo "medo aumenta a crença, que aumenta o medo".

---

## 5. Aspectos psicológicos

| Aspecto | O que é | O que o jogador VÊ | Onde encaixa | Custo | Quando |
|---|---|---|---|---|---|
| Surpresa | diferença entre esperado e ocorrido | ele para, olha de novo, comemora | lição → emoção | baixo | **agora** |
| Generalização por características | o que vale para um vale para o parecido | pega um martelo desconhecido e tenta | palpites | médio | **agora** |
| Exceção | um caso contraria a regra | "esta pedra não presta", mas segue usando pedras | casos | já existe | **agora** |
| Superstição de aparência | crédito a algo irrelevante | recusa frutas vermelhas | palpites | grátis | **agora** |
| Aversão rápida | dano ensina mais depressa | uma vez doente, passa a evitar | ritmo com dano | baixo | **agora** |
| Aprender para um fim | saber que um ato leva a outro | com sede, vai atrás do coco | consequência | médio | **agora** |
| Aprendizado latente | aprende sem precisar, usa quando precisa [4] | racha por tédio hoje, por sede amanhã | casos e palpites | grátis | **agora** |
| Habituação | repetir perde a graça | larga a brincadeira | frescor do livro | já existe | **agora** |
| Gosto e apego | experiência colore o objeto | volta à "sua" pedra | associações | baixo | **agora** |
| Hábito | contexto dispara a ação | mesma fonte toda vez | hábitos | médio | antes da cena, se couber |
| Aprender olhando | imita o que viu dar certo [5] | vê Gerald abrir algo e copia mal | lição observada | médio | **depois** (passo 10) |
| Ritual | gesto antes do ato "para dar sorte" | conversa com o coco antes de bater | pista "antes disso" | médio | **depois** |
| Atribuição de causa | "quem fez isso?" | culpa Gerald ou a presença | investigação | alto | **depois** |
| Cético ou fervoroso | quão rápido aceita um sinal | duvida ou se ajoelha | ritmo do palpite + presença | baixo no código, alto no ajuste | **depois** |
| Curiosidade por progresso | prefere o que ainda rende descoberta | insiste no que está quase entendendo | termo K | médio | **depois** |
| Sensibilização | susto deixa tudo mais ameaçador | pula com qualquer barulho | emoção | baixo | **depois** |
| Volta do medo antigo | o extinto reaparece; extinguir não é apagar [6] | evita de novo após um susto | exigiria duas memórias | alto | **nunca**, salvo cena que peça |
| Níveis de habilidade | barra de experiência por ofício | número subindo | nenhum | médio | **nunca** |
| Humor geral, sanidade | estado global | tudo muda sem motivo claro | proibido no cânone | alto | **nunca** |

**O que os outros jogos ensinam**

- **Creatures:** redes que ligam situação a ação e reforçam o que alivia um impulso, generalizando por classes de objeto [7]. Aproveito o reforço por alívio; evito a rede, difícil de explicar e de testar.
- **Black & White:** separa crenças, desejos e opiniões, com aprendizado por aprovação do jogador [8]. Aproveito a separação; evito o jogador como professor direto, porque Wilson é autônomo.
- **Dwarf Fortress:** poucas vagas de memória, e o que é forte passa à memória longa [9]. Confirma o caminho das vagas limitadas.
- **RimWorld e Project Zomboid:** habilidade por pontos de experiência [10]. Bom para gestão, fraco para surpresa.
- **Robótica (affordances):** modelos que ligam características, ação e efeito transferem para objetos novos sem reconhecer o objeto [11]. É o parente mais próximo desta proposta.

---

## 6. Três cenas com números

Valores usados: necessidade com alívio esperado de 0,30; conhecimento inicial 0,8; Explorador com curiosidade 0,85 e tolerância a risco 0,65; Cauteloso com 0,60 e 0,30. O piso para agir é 0,12.

### Cena A: a pedra abre o coco, depois aparece um martelo

**Primeiro golpe com a pedra.** Pistas: `act`, `pegável`, `dureza alta`, `cinza`. O coco abre.

- Efeito `gives:drinkable`: esperado 0, ocorreu, surpresa 1.
- A previsão vai a 0,30. Cada pista fica com 0,075.
- Chance para pedra em coco: (0,30 + 1) / 2 = **0,65**.
- Lição: surpresa máxima. Ele se alegra, guarda um episódio e gosta um pouco mais da pedra.

**Aparece um martelo.** Pistas: `act`, `pegável`, `dureza alta`, `comprido`. Três são conhecidas.

- Palpite: 3 × 0,075 = **0,225**. O degrau é *parecido*, sem uma linha escrita sobre martelos.

| Tentativa com o martelo | Palpite depois | Chance depois |
|---|---|---|
| antes de tentar | 0,225 | 0,225 |
| 1ª: nada acontece | 0,158 | 0,079 |
| 2ª: abre | 0,410 | 0,470 |
| 3ª: abre | 0,587 | 0,647 |

A falha do martelo quase não abala a pedra: a chance dela vai de 0,65 a 0,625.

**Uma pedra-pomes cinza e mole** começa com o mesmo palpite, 0,225, porque Wilson ainda não sabe qual característica importou. Depois de três falhas ela cai a 0,077, enquanto o martelo fica em 0,151. Ele está descobrindo que o segredo é a dureza.

### Cena B: a sede faz rachar o coco

Sede em 0,80. A fonte secou. Ele já abriu um coco uma vez, por tédio.

- Pressão da sede: 0,508. Parte do déficit que um gole resolve: 0,857.
- Valor de "algo bebível": 0,508 × 0,857 × 0,8 = **0,348**.

| Opção (Explorador) | Necessidade | Curiosidade | Buscar | Total |
|---|---|---|---|---|
| beber na fonte, se houvesse água | 0,348 | – | – | **0,348** |
| pedra no coco | 0,348 × 0,8 × 0,65 = 0,181 | 0,096 | −0,05 | **0,227** |
| martelo novo no coco | 0,348 × 0,8 × 0,225 = 0,063 | 0,192 | −0,05 | **0,204** |
| pedra no coco, sem saber que dá bebida | 0 | 0,192 | −0,05 | **0,142** |

O que se vê: com a fonte cheia ele bebe. Com a fonte seca, vai ao coco. O Explorador fica dividido entre pedra e martelo. Para o Cauteloso as opções valem 0,199 e 0,148, e o degrau *parecido* fica fechado se ele não estiver entediado (alcance 0,18 contra 0,20): ele usa a pedra. A personalidade aparece sem regra própria.

**Alerta.** Para quem ignora tudo e tem sede extrema (0,95), a tentativa vale só 0,067, abaixo do piso. O desespero abre o degrau *novo*, mas hoje nada dá valor ao desconhecido nessa hora. Vale medir na fase 2 antes de corrigir.

### Cena C: a superstição das frutas vermelhas

Wilson já comeu frutas verdes cinco vezes sem problema. Come um cogumelo vermelho e mole, e passa mal (dano 0,6).

- Ritmo com dano: 0,30 + 0,40 × 0,6 = 0,54.
- O dano previsto para o cogumelo vai a 0,54, dividido entre `act`, `vermelho` e `mole`: 0,18 cada.
- Fruta vermelha, que nunca fez mal: 0,18 + 0,18 = **0,36** de chance imaginada de fazer mal.
- Fruta verde: o palpite seria 0,18, mas cinco casos próprios derrubam a 0,03.

| Cauteloso | Vermelha | Verde |
|---|---|---|
| fome 0,70 | 0,075: **recusa** | 0,231: come |
| fome 0,85 | 0,201: come se não houver verde | 0,358: come |

Ele passa dias ignorando um arbusto cheio. Um dia as verdes acabam, a fome aperta e ele arrisca.

| Refeições vermelhas sem problema | Chance de dano desta fruta | Outra fruta vermelha, fome 0,70 |
|---|---|---|
| 0 | 0,360 | 0,075: recusa |
| 1 | 0,126 | 0,109: recusa |
| 2 | 0,059 | 0,133: aceita |
| 5 | 0,010 | 0,169: aceita |

A mania morre primeiro para aquela fruta e depois para o vermelho em geral. O cogumelo continua temido, com 0,67. Se o jogador esconder as verdes, acelera a cura; se nunca faltar fruta verde, a superstição pode durar a partida inteira.

---

## 7. O que eu NÃO construiria

- Rede neural, árvore de decisão ou inferência bayesiana completa.
- Planejador de vários passos.
- Lista de receitas "A + B = C".
- Aviso de "ação desbloqueada".
- Barramento de eventos para distribuir a lição.
- Um depósito novo separado do livro de experiência.
- Regras de emoção ou gosto por objeto.
- Decaimento por tempo de tudo.
- Peso extra para características raras. Testei nas contas e não melhorou a generalização; os casos próprios já protegem o que ele conhece.

---

## 8. Plano por fases

Restam os passos 9 e 14 (em andamento), 10, 16, 17 e 19. Os passos 9 e 14 mexem nos mesmos arquivos, então a fase 1 começa **depois** que os dois entrarem.

| Fase | Conteúdo | Pronto quando | Posição |
|---|---|---|---|
| **1. Palpites** | lição, efeitos, tabela de palpites, conhecimento inicial unificado, dureza e cor perceptíveis na ilha | cenas A e C passam; um objeto criado só com dados é usado certo; save no meio mantém tudo | **antes do 17 e do 19** |
| **2. Consequência** | valor de uma característica, um passo adiante | cena B passa; necessidade urgente com solução conhecida continua vencendo | **antes do 19** |
| **3. Impactos** | emoção usa surpresa; gosto e episódios vêm da lição; limites; aposentar regras autorais | trocar o objeto não muda nenhum consumidor | **antes do 19** |
| **4. Hábito derivado** | necessidade dominante → ação; enfraquece se ignorado | rotina se forma e some | antes do 19 se couber |
| **5. Aprender olhando** | lição de outro ator, credibilidade 0,4 | copia, erra e corrige | depois do 10; não bloqueia o 19 |
| **6. Relação e crença** | rituais, confiança por sugestão, cético ou fervoroso, atribuição | cenas 40 e 41 do catálogo | depois do 19 |

As fases 1, 2 e 3 são um PR cada. O passo 17 usa a consulta "ele sabe que…" da fase 1, em vez de criar a sua.

O cânone muda junto com a fase 1: `DOMAIN_MODEL.md` §15 (hoje diz "sem segundo depósito", o que se mantém, porque o dono é o mesmo), `DOMAIN_OPERATIONS.md` §13 (semelhança e conhecimento inicial) e `GUARDS_AND_CALIBRATION.md` §11.

### Testes rápidos

- **Conta pura.** A tabela de palpites é testada sem mundo, com sequências de sucesso e falha.
- **Lição feita à mão** para testar cada consumidor isolado.
- **Um só teste integrado por fase**, na bancada `experience_rig` que já existe.
- **Troca de nomes.** Renomear todos os tipos do conteúdo deve gerar a mesma história. Prova que nada depende de objeto. Exige preservar a ordem dos ids, porque ela desempata sorteios.
- **Muitas sementes em um único processo**, sem abrir o Godot a cada vez.
- **População longa fora do conjunto rápido**, medindo duração das crenças falsas, correções e repetição de falhas.

### Riscos

- **Conteúdo pobre em aparência não gera superstição.** Cada objeto precisa de duas ou três características visíveis, como cor, forma e textura.
- **Crença falsa demais.** Meta inicial a medir: poucas por partida, e a maioria corrigida quando testada.
- **Desistir cedo.** Uma falha derruba a chance de um objeto novo a menos da metade. Pode ser engraçado ou irritante; ver na cena.

---

## 9. Decisões para você

**1. O que ele já sabe ao chegar segue a mesma regra do que aprende?**
- a) Sim, um mecanismo só.
- b) Não, manter separado como hoje.
- **Recomendo a.** Menos código, e o Legado entra pela mesma porta. Efeito colateral: uma decepção abala um pouco menos o saber geral (0,8 vai a 0,56, em vez de 0,40), embora a chance daquele tipo de coisa caia na hora a 0,28.

**2. Quão depressa ele tira conclusões?**
- a) Devagar (0,15): sensato, menos cômico.
- b) Médio (0,30), mais rápido quando se machuca.
- c) Rápido (0,50): muitas manias, muda de ideia o tempo todo.
- **Recomendo b.**

**3. Cético ou fervoroso vira um traço novo?**
- a) Não agora; deixar o ritmo de aprendizado pronto para receber um traço depois.
- b) Sim, já, como quarto traço "credulidade".
- c) Nunca; usar só a crença na presença.
- **Recomendo a.** O traço só aparece bem quando o jogador interfere. O cânone hoje proíbe um traço de superstição, então a opção b exige revê-lo.

**4. Ele pode ter rituais, como conversar com o coco antes de bater?**
- a) Só superstições de aparência por enquanto.
- b) Rituais já na cena de teste.
- c) Nunca.
- **Recomendo a, e rituais logo após o passo 19.** Pelas contas, o ritual rende tão pouco que nunca seria escolhido pelo valor. Precisaria de uma regra própria: permitir um gesto simbólico antes do ato. Ele também gruda: numa simulação de 40 tentativas com ritual inútil, quem sempre o fazia ainda acreditava em 94% dos casos; quem às vezes o pulava, em 52%.

**5. Ele esquece com o tempo?**
- a) Não: só experiência contrária ou falta de espaço apaga.
- b) Palpites fracos desbotam em alguns dias.
- c) Tudo desbota.
- **Recomendo a.** É mais simples, e a mania antiga que volta rende história.

**6. Como você percebe que ele aprendeu algo?**
- a) Só pelo comportamento.
- b) Uma reação curta quando a surpresa é grande, e a lista completa no painel de teste.
- c) Um diário do que ele acredita, visível ao jogador.
- **Recomendo b.** Sem sinal, uma superstição parece defeito. O diário combina com o jogo, mas pode vir depois.

---

## Fontes

Consultei resumos e páginas por busca, não os artigos completos, salvo indicação. A aplicação ao jogo é inferência minha.

1. Rescorla-Wagner: https://en.wikipedia.org/wiki/Rescorla%E2%80%93Wagner_model. A página também lista falhas do modelo, como a recuperação espontânea.
2. Aversão alimentar: https://en.wikipedia.org/wiki/Conditioned_taste_aversion
3. Matute et al. (2015), ilusões de causalidade: https://www.frontiersin.org/articles/10.3389/fpsyg.2015.00888/full (lido em parte)
4. Aprendizado latente (Tolman): https://en.wikipedia.org/wiki/Latent_learning
5. Aprendizagem por observação (Bandura): https://www.simplypsychology.org/bandura.html
6. Bouton (2002), extinção: https://www.appstate.edu/~steelekm/classes/psy5150/Documents/Bouton2002.pdf
7. Creatures: https://www.alanzucconi.com/2020/07/27/the-ai-of-creatures/
8. Black & White: https://en.wikipedia.org/wiki/Black_%26_White_(video_game)
9. Dwarf Fortress: https://dwarffortresswiki.org/index.php/Memory_(thought)
10. RimWorld: https://rimworldwiki.com/wiki/Skills. Project Zomboid: https://pindrop.gg/project-zomboid/skills (guia de fã)
11. Montesano et al. (2007), affordances: https://isr.tecnico.ulisboa.pt/wp-content/uploads/2015/05/1746_IROS07_crc.pdf

Sem fonte consultada: habituação e sensibilização (conhecimento geral).
