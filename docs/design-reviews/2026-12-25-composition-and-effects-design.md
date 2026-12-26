Status: OPEN

> **Decisões do operador (2026-12-25), todas na opção recomendada (A) da seção de decisões:** regras sobre características, com grafo apenas como relatório gerado; efeitos na mente surgem da percepção, com poucas reações inatas; peças de objeto montado ficam embutidas até se soltarem; capacidade é sim/não com nota de qualidade; um estado pode tirar uma capacidade por faixa; o balão de ícones aparece na seleção e sozinho só em momentos marcantes.
> Catálogo: funções só `inscrição` e `mecanismo`; tamanho P/M/G como atributo da parte; Wilson lembra só a faixa visível mais recente; primeiro água, quebra e cheiro; caranguejo antes de altura e declive.

> **Decisões do operador (2026-12-26), para o bloco 4:**
> - Todo momento de emoção forte, boa ou ruim, é lembrado. Lembrar acorda uma emoção em relação ao que é parecido; não há outro caminho até as escolhas.
> - A memória perde força e detalhe. A característica mais rara é a que dura mais.
> - Lembrar reforça a força, mas nunca devolve detalhe. Só viver de novo, com a própria coisa ou com algo parecido, devolve.
> - Memórias fracas somem. Umas poucas muito fortes ficam para sempre, vagas.
> - Se Wilson olha de perto algo parecido e nada acontece, a reação àquele parecido enfraquece. A memória original fica.
> - Por enquanto, sem memórias misturadas nem falsas.
> - Fica espaço para que traços de personalidade mudem quanto duram as memórias boas e as ruins (não implementado).
> - Ele nasce com uma memória muito antiga, no último nível de detalhe: só "redondo", com carinho e saudade. É um dado do perfil, sem código próprio; outros perfis podem declarar outras. Ela nunca ganha detalhe nem é explicada. Uma bola de verdade fica para depois.

> **Situação:** blocos 1 a 4 implementados (2026-12-26); os contratos valem em `DOMAIN_CATALOGS.md` §18 e `DOMAIN_OPERATIONS.md` §13 e §15. O balão existe só na ferramenta `tools/thought_preview`; nenhuma cena o mostra ainda.

# Desenho do sistema de composição e interação

Data: 2026-12-25. Este documento é só desenho; nada no repositório foi alterado. Ele parte de `main` em `d1f68fe` (com o PR 208 já integrado).

Os números marcados **medido** vieram de execuções desta sessão. Os marcados **estimado** são contas minhas.

## 1. Resumo do modelo

1. **Forma, material e estado são dados com características.** A forma diz como a coisa é (oca, chata, com fio). O material diz do que ela é feita (dureza, absorção). O estado diz como ela está agora (encharcada, trancada).
2. **O que se pode fazer com a coisa é derivado.** Ninguém escreve "pedra grande é assento". O jogo conclui isso das características.
3. **Uma interação é uma regra.** Uma fonte emite um **estímulo** (água, impacto, cheiro). A regra compara o estímulo com a forma, o material, o tamanho e o estado de quem recebe, e aponta um ou mais **efeitos**.
4. **O efeito é um catálogo próprio.** Cada entrada é um dado com nome e parâmetros. Por trás dele há 11 operações em código.
5. **A mente não recebe efeitos escritos por combinação.** Emoção, memória, gosto e crença surgem de Wilson perceber o que mudou.
6. **O pensamento aparece como poucos ícones em fila.** Cada objeto tem o próprio ícone, gerado do modelo 3D. Estados, efeitos, necessidades e emoções têm ícones desenhados. A fila conta a história.

```text
        fonte (material, estado, clima, ação, animal)
                         │ emite
                         ▼
   estímulo ── canal (contato, área, exposição) ──► receptor
                         │                    forma × material × tamanho × estado
                         ▼
                       REGRA ──► EFEITO (catálogo) ──► mundo ou corpo muda
                                                           │
                    pode emitir outro estímulo ◄───────────┤
                    (só no passo seguinte)                 ▼
                                             percepção ──► mente avalia
                                             (emoção, memória, crença, gosto)
```

**Resposta à pergunta "objeto influencia estado ou estado influencia estado?"**: os dois casos viram o mesmo mecanismo.

- A poça emite água porque o material dela é água. O pano encharcado emite água porque o estado dele é encharcado.
- Quem recebe não precisa saber de onde veio. A absorção dele decide quanto entra.

## 2. Por que este modelo

| Modelo | O que tem de bom | Por que não é a base |
|---|---|---|
| **Grafo com nós de dados e ligações implementadas** | Fácil de visualizar; mostra o que está isolado | Uma ligação une dois nós, mas a interação une três ou mais (forma, material, estado, estímulo, tamanho). Seria preciso criar nós artificiais para cada combinação. Cada material novo pediria ligações novas |
| **Componentes que respondem a eventos** (Caves of Qud) | Flexível; objetos são dados | O comportamento fica em classes. Um líquido novo é código. Espalha a lógica |
| **Modelos de material com propriedades** (Dwarf Fortress) | Material novo é só dado; é a melhor base para o nosso material | Não resolve sozinho o que acontece no encontro entre duas coisas |
| **Estímulo e resposta** (Thief, Zelda BotW) | Poucas regras geram muitas situações; a fonte não conhece o receptor | Sem características ricas, tudo reage igual |
| **Recomendado: características + estímulos + regras** | Material do Dwarf Fortress, encontro do Zelda. A regra aceita quantas variáveis precisar | Exige validação forte ao carregar, para que uma regra larga demais não surpreenda |

No Zelda, os materiais não mudam uns aos outros diretamente: a mudança passa sempre por um elemento. Isso evita a tabela "todo material contra todo material". Adotamos o mesmo princípio com o estímulo.

**O grafo continua útil, como relatório.** O projeto já tem `capability_interaction_report.gd`, que deriva um grafo do conteúdo. A proposta é estendê-lo: os nós são formas, materiais, estados, estímulos e efeitos, e as ligações são calculadas das regras. Ele responde "o que o vidro faz?" e "que material ninguém usa?". Ninguém edita o grafo à mão, então ele não fica desatualizado.

## 3. O efeito

### 3.1 A distinção proposta: concordo, com um acréscimo

A separação em possibilidade, mundo e mente é correta. Acrescento o **corpo**, que não é mundo inerte nem mente. Ficam quatro famílias:

| Família | O que é | Quem decide | Guardado? | Exemplo |
|---|---|---|---|---|
| **Possibilidade** | O que dá para fazer agora | Derivada das características e do estado | Não; recalculada | A lasca de vidro corta |
| **Mundo** | Mudança real em coisas | World, com validação | Sim | A garrafa quebra |
| **Corpo** | Mudança em Wilson ou num animal | O dono do corpo | Sim | Corte no pé, enjoo depois de comer |
| **Mente** | Emoção, memória, gosto, crença | A avaliação do que foi percebido | Sim, no dono de cada uma | Raiva por perder a água |

"Liberar uma ação" é uma possibilidade. "Gerar um crafting" é um efeito de mundo: unir, separar ou transformar.

**Por que a mente não deve ser escrita por combinação:**

- "Garrafa quebrada causa tristeza" só cobre a garrafa. "Perdi algo de que gostava" cobre qualquer objeto, inclusive os que ainda não existem.
- Se a emoção viesse do objeto, Wilson reagiria a coisas que não viu.
- O mesmo fato deve gerar reações diferentes: perder uma garrafa vazia importa pouco, e perder a cheia, com sede, importa muito.

**A exceção: reações inatas.** São ligadas a uma qualidade sensorial, nunca a um objeto. Exemplos: cheiro podre é desagradável; som alto e súbito assusta; brilho atrai o olhar. São poucas (estimo de 8 a 12) e o aprendizado pode vencê-las.

**Um cuidado com possibilidades.** Existem duas perguntas diferentes:

- *"Dá para fazer?"* usa a verdade do mundo, no momento da tentativa.
- *"Wilson acha que dá?"* usa o que ele percebeu e acredita.

Misturar as duas faria Wilson saber coisas que nunca viu.

### 3.2 As operações (conjunto fechado, em código)

São 11. O `ActionEffect` atual já tem equivalente para boa parte.

| Operação | O que faz | Hoje |
|---|---|---|
| `change_state` | Aumenta, diminui ou fixa um eixo de estado | CHANGE_PROPERTY / SET_PROPERTY |
| `transfer` | Move quantidade de uma coisa para outra, sem criar nem perder | CHANGE_QUANTITY (falta conservar os dois lados) |
| `relate` | Une, coloca dentro, apoia, cobre | CREATE_RELATION / ASSEMBLE |
| `unrelate` | Solta, tira, desmonta | REMOVE_RELATION / DETACH / RELEASE_HELD |
| `split` | Divide em fragmentos ou partes | **novo** (hoje cada caso é uma transformação fixa) |
| `become` | Troca forma, material ou os dois (argila vira cerâmica) | TRANSFORM |
| `create` | Faz surgir uma coisa ou quantidade | parcial, nos subprodutos |
| `remove` | Faz sumir | DESTROY |
| `move` | Desloca (rola, cai, é levado) | **novo**, só na fase de espaço |
| `emit` | Solta outro estímulo, entregue no passo seguinte | **novo** |
| `change_body` | Muda necessidade, ferimento ou mal-estar, com ou sem atraso | parcial, em alívio e enfraquecimento |

`RECORD_EXECUTION_RECEIPT` continua existindo, mas é registro interno e não aparece no catálogo.

**Quando se cria uma operação nova?** Só quando nenhum conjunto das existentes descreve a mudança. Espero que seja raro: das 40 interações que conferi (seção 10), nenhuma das que dependem de composição pediu uma operação fora desta lista.

### 3.3 As entradas do catálogo (dados)

```json
{ "id": "shatter",
  "operation": "split",
  "parameters": {
    "pieces":       { "default": 3, "min": 2, "max": 4 },
    "piece_form":   { "default": "shard" },
    "releases_contents": { "default": true }
  },
  "event": "thing_shattered",
  "event_traits": ["sudden", "destroys", "loud"],
  "perceived_by": ["look", "hear"],
  "emits": [{ "stimulus": "sound", "strength": 0.8 }]
}
```

- A mesma entrada serve a impacto, queda e choque de calor. Quem muda é a regra.
- Uma regra pode ajustar os parâmetros dentro dos limites. Fora deles, o conteúdo não carrega.
- `event_traits` é o que a mente lê. Ela nunca pergunta "foi `shatter`?", e sim "foi súbito? destruiu algo?".

**Tamanho esperado (estimado):** cerca de 60 entradas no catálogo rico e 18 no primeiro conjunto útil. Ele cresce, mas mais devagar que os objetos.

### 3.4 Catálogo inicial de efeitos

| Grupo | Efeitos | Operação |
|---|---|---|
| Água | encharcar, umedecer, secar, encher, derramar, diluir | `change_state`, `transfer` |
| Integridade | gastar, rachar, estilhaçar, rasgar, amassar, esfarelar, consertar | `change_state`, `split`, `become` |
| Ligação | soltar, desmontar, prender, tampar, destampar, trancar, destrancar | `relate`, `unrelate`, `change_state` |
| Corte | cortar em pedaços, furar, afiar, cegar | `split`, `change_state` |
| Tempo | amadurecer, apodrecer, enferrujar, desbotar, brotar | `change_state`, `become`, `create` |
| Sinais | soltar cheiro, fazer som, brilhar | `emit` |
| Corpo | matar a sede, alimentar, enjoar, cortar a pele, molhar-se, aquecer-se | `change_body` |
| Espaço (depois) | rolar, cair, flutuar, ser levado, escorregar, afundar | `move`, `change_body` |
| Fogo (depois) | aquecer, acender, queimar, apagar, cozinhar, queimar argila | `change_state`, `become`, `emit` |

O catálogo da mente existe, mas lista **avaliações**, não combinações: perdi algo valioso, consegui depois de esforço, foi melhor que o esperado, algo me ameaça, falhei, alguém me atrapalhou, nunca vi isso, isto lembra aquilo. As seis primeiras já existem em `emotion_definition.gd`. As duas últimas são novas.

### 3.5 Quem consome cada efeito

| Sistema | O que lê |
|---|---|
| Decisão | Possibilidades que Wilson acredita existir |
| Emoção | Características do evento + o quanto a coisa importava |
| Memória | O evento e a assinatura do objeto (seção 6) |
| Crença | Faixa de estado vista; efeito observado depois de uma ação |
| Palpites | Características da coisa + efeito obtido ("duro e fino corta") |
| Animais | Estímulos (cheiro, som) e possibilidades (comestível, dá para pegar) |
| Projetos | Possibilidades exigidas por cada encaixe |
| Apresentação | Identificador do efeito, para animação, som e ícone do efeito |

## 4. Os dados

Todos os arquivos são validados ao carregar. Um erro impede o carregamento e diz onde está.

### 4.1 Forma

```json
{ "id": "bowl", "family": "hollow",
  "traits": { "axis": "compact", "thinness": 0.4, "flatness": 0.0, "roll": 0.1,
              "cavity": 0.6, "mouth": "wide", "edge": 0.0, "point": 0.0, "gaps": 0.0 },
  "requires_material": { "granular": false } }
```

### 4.2 Material

```json
{ "id": "glass", "family": "mineral",
  "traits": { "density": 0.7, "hardness": 0.7, "toughness": 0.1, "flexibility": 0.0,
              "absorbency": 0.0, "watertight": 1.0, "breaks": "shatters", "shine": 1.0 } }
```

### 4.3 Eixo de estado

```json
{ "id": "moisture", "min": 0, "max": 1, "initial": 0,
  "applies_when": { "material": { "absorbency": { "min": 0.05 } } },
  "bands": [ { "id": "dry", "from": 0 }, { "id": "damp", "from": 0.3 }, { "id": "soaked", "from": 0.8 } ],
  "perceived_by": ["look", "handle"],
  "on_split": "copy",
  "changes_over_time": true }
```

- `applies_when`: o vidro não tem eixo de umidade. Ninguém lista exceções.
- `on_split`: hoje, cada estado novo obriga a editar todas as transformações. Com a regra declarada uma vez no próprio eixo, isso acaba.
- As faixas reaproveitam o que o PR 208 criou em `property_definition.gd`.

### 4.4 Possibilidade derivada

```json
{ "id": "sittable",
  "when": { "form": { "flatness": { "min": 0.5 }, "edge": { "max": 0.5 } },
            "size": { "min": "M" }, "derived": { "rigid": true },
            "material": { "toughness": { "min": 0.5 } } },
  "blocked_by": { "wear": ["broken"], "moisture": ["soaked"] },
  "quality": { "size": { "M": 0.5, "L": 1.0 } } }
```

- `when` é resolvido uma vez, ao carregar.
- `blocked_by` é conferido na hora, comparando faixas. É barato.
- `quality` deixa a tora média ser um assento ruim, e a pedra grande chata, um bom.

### 4.5 Regra

```json
{ "id": "impact_shatters",
  "stimulus": "impact",
  "receiver": { "material": { "breaks": "shatters" } },
  "compare": { "strength": "stimulus.strength", "against": "receiver.toughness" },
  "effects": [ { "effect": "shatter", "pieces": 3 } ] }
```

- **Mais de uma regra vale?** Sim, todas as que combinam. Regras que disputam o mesmo resultado declaram o mesmo `group`; nele vence a mais específica. Empate é erro de carregamento.
- **Acaso:** se a força passa do limite com folga, acontece sempre. Se fica bem abaixo, nunca. Só perto do limite (margem de 0,1) há sorteio, com a mesma semente reproduzível que o projeto usa.

### 4.6 Objeto

```json
{ "id": "axe",
  "parts": [
    { "role": "handle",  "form": "rod",   "material": "wood",  "size": "M" },
    { "role": "blade",   "form": "shard", "material": "flint", "size": "S", "joined_to": "handle" },
    { "role": "binding", "form": "cord",  "material": "fiber", "size": "S", "joins": ["handle", "blade"] } ] }
```

Um objeto simples tem uma parte só e cabe em uma linha. A função (`inscription`, `mechanism`) é um campo opcional, sem uso por enquanto.

### 4.7 As partes

- O peso é a soma das partes. Fio e ponta vêm da parte que os tem. Só as partes expostas recebem estímulos de fora.
- **Tampa não é forma, é papel.** Qualquer placa ou pedaço que feche uma boca é tampa.
- Isso resolve o coco: casca fechada (`frasco`), polpa e água dentro. A chuva molha a casca e não a polpa. O impacto racha a casca, e só então o interior fica acessível.

**Contestação à decisão "partes ligadas":** concordo com o princípio, mas não com cada parte ser uma entidade desde o início. O passo custa por entidade, e um machado viraria quatro (três partes e o conjunto). Proponho que as partes fiquem **dentro** do objeto e só virem entidades quando se separam. O que Wilson constrói (abrigo, projetos) continua com o sistema de montagem atual.

## 5. Como a interação roda

### 5.1 Canais

| Canal | Estímulos | Quem recebe |
|---|---|---|
| **Contato** | água, impacto, corte, perfuração, sujeira | Coisas ligadas por relação: dentro, em cima, presa, na mão |
| **Área** | cheiro, som, calor de fogueira | Quem percebe, dentro de um raio |
| **Exposição** | chuva, sol, vento, mar | Tudo que não está coberto |

**Contestação à decisão "contato é o canal":** ela serve para água e quebra, mas não para cheiro, que foi escolhido como o terceiro sistema inicial. Cheiro e som precisam de área; chuva precisa de exposição, que já existe no `ExposureResolver`. O custo extra é pequeno, porque cheiro só é lido por quem tem olfato.

### 5.2 Água

- **Fonte pequena:** o que um recebe, o outro perde.
- **Chuva e mar:** ilimitados.
- **Dois absorventes em contato:** a água vai do mais úmido para o mais seco até igualar. Não há troca entre coisas que não se tocam.
- **Vidro e metal:** não absorvem, então ficam fora da conta.

### 5.3 Quando é calculado

1. **Eventos** (ação, queda, quebra): no próprio passo.
2. **Processos lentos** (secar, apodrecer, encharcar na chuva): a cada 10 passos, com o tempo acumulado. As coisas são distribuídas em 10 grupos, um por passo, para não haver pico.
3. **Só as coisas ativas** entram na conta. Um pano seco sob sol sai da lista até algo molhá-lo.

**Contestação a "periodicamente, só coisas em contato":** secar e apodrecer acontecem sem contato nenhum. O critério certo é "ativo", e contato é um dos motivos para ficar ativo.

### 5.4 Cadeias

- Um elo por passo. A garrafa quebra; no passo seguinte o mapa molha; no outro, ele se desfaz. Isso também dá tempo de o jogador entender.
- No máximo 32 estímulos por passo. O resto espera na fila e nada se perde. A fila faz parte do jogo salvo.
- **A cadeia sempre termina:** todo `emit` precisa gastar algo (quantidade, integridade ou a própria coisa) ou ser um sinal sem retorno, como som. A validação recusa o resto.

### 5.5 Onde entra no passo atual

O reator roda em dois pontos, sempre antes da percepção: depois do avanço do clima e depois do resultado da ação. Ele propõe mudanças; o World valida e confirma. Não há barramento geral de eventos: a fila só guarda estímulos.

## 6. Como cada sistema do mundo lê isso

| Sistema | O que usa | O que muda |
|---|---|---|
| **Clima** | Emite água, sol e vento por exposição | As duas respostas atuais viram regras comuns |
| **Animais** | Cheiro, som e possibilidades | O animal declara o que o atrai ("cheiro de comida"), nunca um objeto |
| **Física e espaço** | Tamanho, densidade, `roll`, `flatness` | O peso é derivado. Rolar e cair só na fase de espaço |
| **Percepção** | `perceived_by` de cada eixo e efeito | Ganha as rotas cheirar e ouvir, além de olhar, mexer e abrir |
| **Crenças** | Faixas, nunca o número | Lembra só a última faixa vista, como já decidido |
| **Palpites** | Características e famílias | "Mineral + fio corta" se aplica a uma lasca nunca vista |
| **Memória** | Assinatura do objeto no episódio | Permite esquecer detalhes e lembrar por semelhança |
| **Emoção** | `event_traits` e reações inatas | Não conhece objetos |
| **Hábito e gosto** | Objeto e, com o tempo, família | "Gosta de coisas brilhantes" |
| **Projetos** | Encaixe pede possibilidade e qualidade | Material novo serve sem editar o projeto |
| **Jogador** | Emite os mesmos estímulos | Jogar água é água. Wilson só atribui à Presença o que percebe |

### Memória: a assinatura

Hoje o episódio guarda sujeito, evento e papel. Ele não guarda como a coisa era, então não há como perder detalhe nem comparar. A proposta é gravar uma assinatura pequena:

```json
{ "individual": "crab_7", "kind": "crab", "form": "crab_body", "form_family": "animal_low",
  "material": "shell", "material_family": "animal", "color": "red", "size": "S",
  "bands": {}, "event": "body_hurt", "event_traits": ["sudden", "harmful"] }
```

| Nível de detalhe | O que resta |
|---|---|
| 0 | Tudo |
| 1 | Perde o indivíduo e as faixas de estado |
| 2 | Perde o tipo exato e o tamanho; material e forma viram família |
| 3 | Resta a característica mais marcante e o que aconteceu |

**A característica mais marcante** é a mais rara entre as coisas que ele já viu. Se todo caranguejo é marrom e um era vermelho, "vermelho" sobrevive.

**A semelhança** é a soma ponderada das características iguais, contando metade quando só a família coincide.

## 7. O pensamento em ícones

> Revisado pelo operador em 2026-12-25. A versão anterior usava um ícone por conceito, e um armário aparecia como baú. Agora cada objeto aparece como ele mesmo. Implementado no bloco 4 (2026-12-26), menos quando o balão aparece numa cena.

### 7.1 A ideia

Um balão mostra poucos ícones em fila, e a fila conta a cena. Ela deve ser entendida mesmo com Wilson longe ou de costas, sem ver o rosto dele.

O exemplo do operador:

```text
1. Decide guardar:   [ armário ] [ lanterna ] [ guardar ]
2. Chega e vê:       [ armário ] [ lanterna ] [ guardar ] [ cadeado ] [ dúvida ]
```

- O alvo é o **armário**, com o ícone dele. Um baú no lugar criaria ambiguidade.
- "Guardar" é o efeito desejado: uma caixa aberta com uma seta curva entrando.
- O cadeado é o estado que impede. Entra no fim da fila, com um pequeno tremor, quando Wilson **percebe** que está trancado.

### 7.2 Quem tem ícone

| Vocabulário | De onde vem o ícone | Exemplos |
|---|---|---|
| **Objetos e seres** | Gerado do próprio modelo 3D; uma forma primitiva provisória enquanto não há modelo | armário, lanterna, caranguejo |
| **Estados** que mudam uma escolha | Desenhado | trancado, encharcado, quebrado, podre, vazio |
| **Efeitos e intenções** | Desenhado | guardar, abrir, quebrar, cortar, beber, comer, sentar, amarrar |
| **Necessidades** | Desenhado | fome, sede, sono |
| **Emoções** | Desenhado | raiva, tristeza, medo, alegria, dúvida |
| **Categorias gerais** | Desenhado; poucas | criatura, recipiente, comida, coisa qualquer |

- **Nenhum objeto exige desenho à mão.** O número de desenhos cresce com estados, efeitos e emoções, e não com o catálogo de objetos.
- **Formas e materiais não têm ícone.** As categorias gerais só aparecem quando a lembrança já não identifica a coisa.

### 7.3 A fila

A ordem é fixa. Só aparecem os lugares que o momento preenche:

```text
[ alvo ]  [ o que está na mão ]  [ efeito desejado ]  [ estado que impede ]  [ emoção ou dúvida ]
```

| Momento | De onde vem | Fila |
|---|---|---|
| Decidiu | Registro da decisão: ação e coisas envolvidas | fruta · comer |
| Pretende guardar | Idem | armário · lanterna · guardar |
| Foi impedido | A condição que falhou na tentativa | armário · lanterna · guardar · cadeado · dúvida |
| Sentiu | A causa da emoção | gaivota · raiva |
| Lembrou | O episódio recuperado | caranguejo · dor |
| Notou | O estado percebido | fruta · podre |

- **O pensamento cresce, não pisca.** Enquanto a intenção é a mesma, os ícones ficam e o novo entra no lugar dele.
- O balão muda um pouco conforme o modo: pensando, lembrando ou sentindo. São três molduras, e não ícones novos.
- A emoção no balão acompanha a expressão do rosto. Assim a expressão não precisa carregar a cena sozinha.

### 7.4 Memória e dúvida

| Nível de detalhe | Fila |
|---|---|
| 0 e 1 | caranguejo · dor |
| 2 | criatura · dor |
| 3 | mancha vermelha · dor |

- Ao perder o tipo exato (seção 6), a coisa passa do ícone próprio para o da categoria.
- Quando ele **nunca soube** algo, aparece a dúvida.
- A mancha de cor é uma bolinha simples, para quando só a cor sobrou.

### 7.5 A fronteira com o domínio

O domínio entrega um registro sem arte, só com identificadores que já existem:

```json
{ "mode": "thinking", "thought_id": 412,
  "target":   { "object": "cupboard", "category": "container" },
  "held":     { "object": "lantern" },
  "intent":   "store",
  "obstacle": { "axis": "closure", "band": "locked" },
  "emotion":  "confusion" }
```

- `object` falta quando a lembrança perdeu o tipo. Então vale `category`.
- `thought_id` igual significa o mesmo pensamento, então a apresentação só acrescenta.
- A apresentação liga cada identificador ao seu ícone. **O catálogo de composição não guarda nome de ícone nenhum.**
- A fila mostra o que Wilson **acredita**. Se ele acha o cogumelo bom, o balão não revela o veneno.
- Uma ferramenta lista estados, efeitos e emoções que apareceram e não têm desenho. A falta de um desenho nunca trava o jogo.

**Limite existente:** `PRODUCT.md` diz que balões são raros, e que atividade, motivo e desejos só aparecem com Wilson selecionado. Ver a decisão 6.

## 8. Como adicionar coisas

| O que | Dados | Código | Arte |
|---|---|---|---|
| **Objeto** | 1 linha por parte | Nenhum | Malha própria, ou a genérica da forma; o ícone sai dela |
| **Material** | 1 entrada com 8 a 10 características | Nenhum | 1 cor da paleta, textura e som |
| **Forma** | 1 entrada com 9 características | Nenhum | 1 malha ou gerador em P, M e G |
| **Estado** | 1 entrada com faixas + regras que o alteram | Nenhum, na maioria | Ajuste de material ou variante; 1 ícone, se mudar escolhas |
| **Possibilidade** | 1 entrada | Nenhum; a ação que a usa também é dado | Nada |
| **Efeito** | 1 entrada sobre uma operação existente | Nenhum | Animação e som se for visível; ícone só se for marcante |
| **Regra** | 1 entrada | Nenhum | Nada |
| **Estímulo** | 1 entrada com canal e unidade | Raro: só se precisar de canal ou lei de transferência novos | Efeito visual |
| **Característica nova** | 1 campo no esquema e o valor em cada item | Pequeno: registrar o nome | Nada |
| **Operação nova** | — | Sim, com testes. Muito raro | — |

### Passo a passo: material "bambu"

1. Copiar `madeira` e ajustar: densidade 0,3; flexibilidade 0,3; tenacidade 0,7.
2. Carregar. O validador mostra as formas possíveis e o que cada uma permite.
3. Escolher cor, textura e som.

A vara de bambu já serve de estaca, absorve água e pode ser lembrada como "coisa de planta". Nenhum outro arquivo muda.

### Passo a passo: forma "colher"

1. Primeiro, perguntar: é forma ou composição? Colher é uma tigela pequena presa a uma vara pequena. **Não precisa de forma nova.**
2. Só criar uma forma quando nenhuma existente, nem uma composição, dá as características certas.

### Passo a passo: objeto "armário"

1. Uma linha: caixa, madeira, G, com fechamento.
2. Fazer a malha, ou usar a caixa genérica.
3. Pronto. Guarda coisas, quebra, molha, pode ser trancado e aparece com o próprio ícone nos pensamentos.

### Passo a passo: efeito "grudar"

1. Entrada `stick`, operação `relate`, relação `attached_to`, força como parâmetro.
2. Regra: estímulo de contato, com fonte pegajosa.
3. Nenhum código, desde que "pegajoso" já exista como característica ou estado.

### O que torna um item útil aos outros sistemas

- **Família** obrigatória: sem ela, memória e palpites não generalizam.
- **Todas as características**, sem valor padrão silencioso nos números físicos.
- **Rota de percepção** em cada estado: sem ela, Wilson nunca saberia.
- **Pelo menos uma regra ou possibilidade** que o use. Se não houver, o relatório avisa.

## 9. Catálogo revisado

Todos os valores numéricos são pontos de partida para calibrar.

### 9.1 Formas: 19

| Família | Forma | Como é | O que mudou no rascunho |
|---|---|---|---|
| Maciça | pedaço | Compacto e irregular | **Separado** de bloco |
| | bloco | Compacto, faces planas, empilha | Assento passa a ser derivado |
| | esfera | Compacta, rola | Igual |
| Chata | placa | Plana e rígida | Igual |
| | folha | Plana e fina | Igual |
| | lasca | Fina, com fio | Era "gume" |
| | rede | Plana, com vãos | Era "malha" |
| Comprida | tora | Grossa, rola | Igual |
| | vara | Fina | Igual |
| | espinho | Termina em ponta | Era "ponta" |
| | cordão | Fino e maleável | Igual |
| | gancho | Prende | Igual |
| Oca | tigela | Boca larga | **Vaso separado** em quatro |
| | frasco | Boca estreita, tampável | |
| | caixa | Oca, faces planas | |
| | saco | Oco e maleável | |
| | tubo | Aberto nas duas pontas | Igual |
| Solta | tufo | Fios soltos (palha, ninho) | **Novo** |
| | monte | Grãos ou cacos | Igual |

Saíram **tampa**, que virou papel, e **cunha**, que é uma lasca grossa.

**Sobre "container":** é uma possibilidade, não uma forma. Toda forma oca guarda coisas. Guardar **líquido** pede também material estanque e ausência de vãos:

| Coisa | Guarda sólido | Guarda líquido |
|---|---|---|
| Tigela de concha | sim | sim |
| Saco de pano | sim | não |
| Caixa de madeira | sim | sim no protótipo; as frestas pedem um valor em `gaps` |
| Tubo de ferro | sim | não, é aberto nas duas pontas |

**Sobre o bloco de barro** (saída do protótipo):

| Objeto | Possibilidades físicas derivadas |
|---|---|
| Bloco de argila M | pegar |
| Bloco de cerâmica M | pegar, superfície de trabalho, quebra com impacto |
| Placa de pedra M | pegar, trabalho, bater, cobrir, estrutura, assento ruim (0,5) |
| Tora de madeira G | assento bom (1,0), estrutura, bater, rola |
| Pedaço de pedra G | bater; **não** é assento, por não ter topo plano |
| Bloco de pedra G | assento bom, trabalho, bater |

O tijolo não é assento porque cerâmica é quebradiça e argila é mole. Falta a possibilidade **empilhar** (compacto e com faces planas), que dá ao bloco seu uso real em construção. Ela não estava no protótipo.

### 9.2 Possibilidades derivadas: 21

- **Testadas no protótipo (15):** pegar, guardar, guardar líquido, cobrir, estrutura, amarrar, bater, cortar, furar, absorver, quebrar com impacto, comer, sentar, superfície de trabalho, rolar.
- **Propostas, não testadas (6):** empilhar, vestir, enganchar, pendurar, flutuar, iluminar.

### 9.3 Materiais: 27

Dens. = densidade; Ten. = tenacidade; Flex. = flexibilidade; Abs. = absorção; Est. = estanque.

| Família | Material | Dens. | Dureza | Ten. | Flex. | Abs. | Est. | Quebra |
|---|---|---|---|---|---|---|---|---|
| Planta | madeira | 0,4 | 0,5 | 0,6 | 0,2 | 0,3 | 0,7 | racha |
| | folha | 0,1 | 0,1 | 0,2 | 0,9 | 0,1 | 0,7 | rasga |
| | fibra | 0,2 | 0,1 | 0,7 | 1,0 | 0,5 | 0,1 | rasga |
| | casca | 0,2 | 0,35 | 0,6 | 0,3 | 0,5 | 0,8 | racha |
| Comida | polpa | 0,5 | 0,1 | 0,15 | 0,4 | 0,2 | 0,5 | amassa |
| | fungo | 0,2 | 0,1 | 0,1 | 0,4 | 0,5 | 0,2 | amassa |
| | carne | 0,5 | 0,1 | 0,3 | 0,6 | 0,2 | 0,6 | amassa |
| Pano | tecido | 0,2 | 0,05 | 0,5 | 1,0 | 0,9 | 0,2 | rasga |
| | couro | 0,4 | 0,2 | 0,8 | 0,8 | 0,4 | 0,7 | rasga |
| | papel | 0,1 | 0,05 | 0,1 | 1,0 | 1,0 | 0,05 | rasga, desfaz na água |
| Mineral | pedra | 0,9 | 0,9 | 0,8 | 0 | 0,05 | 1 | racha |
| | sílex | 0,9 | 0,95 | 0,35 | 0 | 0 | 1 | estilhaça |
| | coral | 0,6 | 0,7 | 0,4 | 0 | 0,1 | 0,6 | esfarela |
| | vidro | 0,7 | 0,7 | 0,1 | 0 | 0 | 1 | estilhaça |
| Terra | areia | 0,7 | 0,1 | 0 | 0 | 0,4 | 0 | já é grão |
| | terra | 0,6 | 0,1 | 0 | 0,2 | 0,6 | 0,2 | já é grão |
| | argila | 0,7 | 0,2 | 0,3 | 0,6 | 0,4 | 0,6 | esfarela |
| | cerâmica | 0,7 | 0,7 | 0,2 | 0 | 0,05 | 1 | estilhaça |
| | cinza | 0,1 | 0 | 0 | 0 | 0,6 | 0 | já é grão |
| | sal | 0,7 | 0,2 | 0,1 | 0 | 0,8 | 0 | já é grão |
| Animal | concha | 0,6 | 0,6 | 0,35 | 0 | 0 | 1 | estilhaça |
| | osso | 0,4 | 0,6 | 0,5 | 0,05 | 0,1 | 0,9 | racha |
| | pena | 0,02 | 0 | 0,4 | 0,9 | 0 | 1 | rasga |
| Metal | ferro | 1,0 | 0,8 | 1,0 | 0,1 | 0 | 1 | entorta, enferruja |
| | latão | 1,0 | 0,7 | 1,0 | 0,1 | 0 | 1 | entorta, brilha |
| Outros | borracha | 0,4 | 0,2 | 0,95 | 0,7 | 0 | 1 | não quebra |
| | cera | 0,4 | 0,15 | 0,3 | 0,3 | 0 | 1 | esfarela |

Lama deixou de ser material: é terra encharcada. O composto de ignição espera o fogo.

**Combinações possíveis:** o rascunho listava à mão 149 pares permitidos. Agora cada forma declara o que exige do material, e o jogo calcula. Pelo protótipo, 296 de 513 pares são possíveis. Um par possível não obriga ninguém a criá-lo.

### 9.4 Estados: 11 eixos

| Eixo | Faixas | Vale para | Quando |
|---|---|---|---|
| umidade | seco, úmido, encharcado | material que absorve | Bloco 2 |
| desgaste | inteiro, gasto, rachado, quebrado | tudo que não é grão | Bloco 3 |
| decomposição | fresco, passado, podre | comida e planta | Bloco 3 |
| fechamento | aberto, fechado, trancado | formas ocas | Bloco 3 |
| marcação | limpo, sujo, marcado | qualquer superfície | depois |
| vida | brotando, vivo, murcho, morto | planta e animal | depois |
| preparo | cru, seco, cozido | comida | depois |
| fio | cego, afiado | formas com fio | depois |
| oxidação | brilhante, fosco, enferrujado | metal | depois |
| calor | frio, morno, quente | tudo | com o fogo |
| queima | intacto, em chamas, carbonizado | inflamáveis | com o fogo |

O rascunho tinha 15. **Conteúdo, fixação e posição** saíram porque são relações ou quantidades que o World já guarda. **Polimento** foi unido a oxidação.

## 10. O que foi testado

### 10.1 Possibilidades derivadas contra o conteúdo atual (medido)

Traduzi 35 das 57 entidades da ilha de estudo para forma, material e tamanho, e comparei 10 possibilidades físicas.

- **73 iguais, 7 faltando, 27 sobrando.**
- **Sobras que parecem corretas:** o espelho quebrado corta; concha, coco e cabaça quebram; bota e chapéu guardam coisas.
- **Faltas explicáveis:** a metade de coco vazia tem polpa, que é outra parte; o chapéu cobre a cabeça, que é "vestir".
- **Faltas a ajustar:** bota que absorve, boia que recebe impacto, sino que serve para bater, sílex como martelo, feixe de palha que amarra.

**Limites:** a tradução foi minha, e ajustei alguns limiares (bater, estrutura e sentar) depois de ver o primeiro resultado. Isso mostra que o método funciona, não que os valores estão calibrados.

### 10.2 As 382 interações

Contei por programa quais linhas têm todas as formas, materiais e regras disponíveis. O número diz que a **parte física** pode ser representada, não que a cena acontece.

| Conjunto | Interações | % |
|---|---|---|
| Rascunho, passo B, no meu contador | 184 | 48% |
| **Blocos 1 a 3 deste desenho** (água, quebra, cheiro) | **174** | **46%** |
| Com espaço, vento, som e tensão | 289 | 76% |
| Tudo, com fogo | 327 | 86% |

- **A cobertura não aumentou.** Ela é praticamente a do rascunho. O ganho é o custo de criar coisas novas e a coerência.
- Meu contador dá 184 onde o rascunho dizia 178, e 327 onde dizia 330. Ele lê as linhas de forma um pouco diferente, então compare só números da mesma tabela.
- O bloco inicial fica 10 abaixo do passo B, principalmente porque adiei maré, escorregar, afundar e ceder ao peso, que dependem do espaço.

**Conferência manual de 40 linhas sorteadas:**

| Resultado | Linhas |
|---|---|
| Parte física representável nos blocos 1 a 3 | 16 |
| Mesmo formato, em fase posterior (vento, calor, rolar, som) | 11 |
| Dependem sobretudo de outro sistema (animal, espaço, visão, mãos, crença) | 13 |

Das 16, algumas ainda pedem uma ação que não existe, como vestir. **Não conferi à mão as outras 342.** O mapeamento original também foi feito em uma única passada.

## 11. Desempenho

### 11.1 Ponto de partida (medido, 50 coisas, 120 passos, 3 repetições)

| Cenário | ms por passo |
|---|---|
| Ilha atual | 30 a 37 |
| Chuva constante | 37 a 42 |
| Chuva + umidade feita do jeito atual | 56 a 70 |

A umidade ingênua acrescenta **cerca de 23 ms por passo**. Dois motivos:

- As respostas do clima percorrem todas as coisas em todo passo.
- Cada mudança mínima no número faz Wilson "olhar de novo". As coisas examinadas subiram de 21 para 45 por passo.

### 11.2 Protótipo do reator (medido, fora do repositório)

| Coisas | Calmo | Chuva | Muitos impactos | Pior passo |
|---|---|---|---|---|
| 60 | 0,004 ms | 0,026 ms | 0,023 ms | 0,94 ms |
| 200 | 0,005 ms | 0,050 ms | 0,046 ms | 1,27 ms |
| 600 | 0,020 ms | 0,175 ms | 0,145 ms | 6,20 ms |

Também conferi: a água total se conservou (3,6 antes e depois), e a cadeia garrafa, mapa molhado, mapa desfeito ocorreu em três passos.

**Este protótipo é muito mais simples que o jogo.** Ele não usa os donos de estado, a validação nem a percepção. O valor serve para mostrar que o algoritmo não é o gargalo.

### 11.3 Orçamento proposto (estimado)

| Item | Teto por passo, ~60 coisas |
|---|---|
| Reator, média | 1,5 ms |
| Reator, pior passo | 6 ms |
| Percepção extra por mudança de faixa | 2 ms |
| Memória por semelhança | 0,5 ms, só quando algo chama atenção |
| **Total médio** | **até 4 ms** sobre os ~30 atuais |

### 11.4 O que mantém o custo limitado

1. Possibilidades resolvidas ao carregar, não durante o jogo.
2. Só coisas ativas são processadas.
3. Regras indexadas por estímulo. A água nunca testa as regras de impacto.
4. **O número muda, mas a coisa só conta como "mudou" quando troca de faixa.** Este é o item mais importante.
5. Folga na volta de faixa (0,03), para não oscilar no limite.
6. Trabalho lento dividido em 10 grupos.
7. Limite de 32 estímulos por passo.
8. Quebra gera de 2 a 4 pedaços. Fragmentos pequenos viram um `monte` com quantidade, e não dezenas de entidades. Hoje registros destruídos nunca são apagados, então esse limite importa.
9. O registro de pensamento só é refeito quando a intenção, a emoção ou a lembrança muda.

## 12. Seis interações passo a passo

### 1. A cadeia: garrafa cheia cai sobre o mapa

1. A garrafa cai; a queda emite `impact` 0,6. (Quedas soltas dependem da fase de espaço; antes dela, o impacto vem de uma ação, como bater.)
2. Vidro estilhaça e tem tenacidade 0,1. A folga é grande, então não há sorteio. Efeito `shatter`: três lascas, som alto e água liberada.
3. **Passo seguinte:** a água chega ao mapa. Papel absorve tudo; efeito `soak`, faixa "encharcado".
4. **Outro passo:** papel encharcado se desfaz.
5. Wilson viu. A avaliação "perdi algo valioso" usa o quanto ele gostava do mapa. Se estava de costas, ouviu o som e só descobre a perda depois.
6. As lascas cortam. Isso ninguém escreveu: vidro + forma `lasca`.

### 2. Chuva, telhado e cobertor

1. A chuva emite água por exposição.
2. A folha de palmeira cobre o cobertor; a cobertura reduz o que passa.
3. O telhado se desgasta e rasga. "Cobrir" fica bloqueado pela faixa "quebrado".
4. O cobertor passa a receber chuva e encharca.
5. Wilson só liga as duas coisas pelo que viu. O balão mostra `telhado · quebrado`.

### 3. Coco podre atrai o caranguejo

1. A polpa vai de "fresco" a "podre", mais depressa por estar úmida.
2. Ao entrar em "podre", passa a emitir cheiro, com as qualidades `food` e `rotten`.
3. O caranguejo declara atração por `food`. Wilson tem aversão inata a `rotten`.
4. O mesmo cheiro traz um e afasta o outro.
5. Fechar o coco numa caixa reduz o cheiro. É uma solução que Wilson pode descobrir.

### 4. A lanterna e o armário trancado

1. Wilson segura a lanterna e acredita que o armário guarda coisas. Decide guardar. Balão: `armário · lanterna · guardar`.
2. Ele chega e percebe a faixa "trancado". A possibilidade "guardar" está bloqueada por ela.
3. A tentativa é recusada, e a recusa ensina, como o PR 208 já faz. Balão: `armário · lanterna · guardar · cadeado`.
4. "Trancado" só sai com a chave, ou com impacto que vença a madeira.
5. Ele pode querer algo que bata. Balão: `armário · martelo · quebrar`.
6. Se quebrar, a caixa vira pedaços de madeira, e o conteúdo fica solto.

### 5. O machado se desfaz

1. Cada golpe emite impacto no alvo e desgasta a amarração.
2. A fibra chega à faixa "quebrado". Efeito `unrelate`.
3. O machado vira uma vara e uma lasca, agora duas coisas independentes. O estado de cada parte vai junto.
4. O encaixe do projeto pede "amarrar". Corda, cipó ou tira de couro servem.

### 6. O caranguejo vermelho

1. Wilson é beliscado por um caranguejo vermelho. O episódio guarda a assinatura completa.
2. Dias depois, no nível 1, ainda é "um caranguejo vermelho me machucou". Balão da lembrança: `caranguejo · dor`.
3. Mais tarde, no nível 3, restam "vermelho" e "dor súbita", porque vermelho era raro.
4. Ele vê uma **boia vermelha**. A cor coincide, e o resto não. Semelhança fraca: ele hesita e olha melhor. Balão: `mancha vermelha · dor`.
5. Se visse um **caranguejo marrom** ainda no nível 1, tipo, forma e material coincidiriam: medo moderado.

Isso não foi escrito para caranguejos. Surge da assinatura, do esquecimento e da semelhança.

## 13. Migração

1. **O formato antigo continua válido.** Uma entidade sem `parts` carrega como hoje.
2. Cada entidade é convertida e comparada. Toda diferença entra em uma lista aprovada, com motivo.
3. `graspable` sai dos 12 materiais e passa a vir do peso e do tamanho.
4. As propriedades booleanas `breaks`, `rattles` e `knapped` viram características ou estados. `satiety`, `toxicity` e `hydration_relief` ficam no objeto por enquanto, pois dependem da espécie e não só do material.
5. As 5 transformações: `break_bottle` e `break_crate` viram regra + `split`; `split_coconut` usa partes; `drain_half` vira `transfer`; `cut_palm` vira corte.
6. As 2 respostas ambientais e a falha de `attached_to` viram regras.
7. **Regra documentada a mudar:** hoje, mudar uma capacidade exige transformação. Passa a existir o bloqueio por faixa. É a decisão 5.

## 14. Implementação em quatro blocos

### Bloco 1: vocabulário e derivação

Formas, materiais, tamanhos, partes embutidas, possibilidades derivadas e o relatório em grafo.

**Aceite:**
- O conteúdo não convertido dá resultados idênticos nas mesmas sementes.
- No convertido, nenhuma diferença fora da lista aprovada.
- Criar um material só com dados, em teste, produz as possibilidades esperadas.
- O custo por passo não aumenta além do ruído da medição.

### Bloco 2: estados, efeitos e água

Eixos com faixas, catálogo de efeitos, reator, chuva, contato, secagem.

**Aceite:**
- A água de um sistema fechado se conserva (diferença menor que 0,000001).
- Processar só os ativos dá **exatamente** o mesmo que processar todos.
- Salvar no meio de uma cadeia e carregar dá o mesmo resultado.
- A ordem de criação das coisas não muda nada.
- Chuva com umidade custa no máximo 4 ms a mais que chuva sem ela.

### Bloco 3: quebra, cheiro e caranguejo

`split`, decomposição, fechamento e tranca, cheiro, som de impacto, e o primeiro animal que os lê.

**Aceite:**
- A cadeia garrafa e mapa ocorre em três passos.
- Quebrar conserva o conteúdo e respeita `on_split` em todo estado.
- 500 quebras não ultrapassam o teto de entidades.
- O caranguejo reage a uma comida criada só no teste.
- Sem ver nem ouvir, Wilson não muda crença nem emoção.

### Bloco 4: memória por semelhança e pensamento em ícones

Assinatura no episódio, perda de detalhe, lembrança por semelhança, registro de pensamento, ícones de objeto gerados do modelo 3D e os primeiros ícones desenhados de estados, efeitos, necessidades e emoções.

**Aceite:**
- A história do caranguejo vermelho passa como teste.
- A história da lanterna gera exatamente as sequências descritas, com um armário e com um baú.
- Um objeto criado só no teste, sem arte, gera um pensamento legível.
- O domínio não contém nenhuma referência a arte.
- Um pensamento nunca contém algo que Wilson não percebeu ou não acredita.

O registro de pensamento e os ícones não dependem da memória nem dos blocos 2 e 3. **Podem ser adiantados** para logo depois do bloco 1, se a prioridade for tornar o jogo legível. Nesse caso, começam com decisões e recusas.

Depois vêm altura e inclinação e, por último, o fogo.

## 15. Riscos

| Risco | Como reduzir |
|---|---|
| **Consequências inesperadas** de uma regra larga | O relatório mostra tudo que a regra atinge antes de aceitar |
| **Muitos números para calibrar** | No máximo 10 características por material. Comparar por ordem ("vidro é mais frágil que concha") e não por valor absoluto |
| **O jogador não entende a cadeia** | Um elo por passo, som e balão curto |
| **Ícones ambíguos** (o baú é "guardar" ou "aquele baú"?) | Ordem fixa, no máximo três, e testar com alguém que não conhece o jogo antes de desenhar todos |
| **Wilson tem escolhas demais** | Possibilidade não vira opção sozinha; ele precisa acreditar nela. O limite atual de 12 pistas pode ser curto e deve ser medido |
| **Só 64 episódios guardados** | Fundir episódios parecidos no nível 2, em vez de apagar |
| **Partes embutidas e montagens coexistem** | Regra única: feito pelo autor é embutido; construído por Wilson é montagem |
| **O custo real passar do estimado** | O bloco 2 tem teto como critério de aceite |
| **Arte não acompanha os estados** | Tom de cor primeiro; malha própria só para quebrado |

## 16. Contestações às decisões aprovadas

| Decisão | Posição |
|---|---|
| Função só para inscrição e mecanismo | Concordo |
| Tamanho P, M, G na parte | Concordo; volumes 1, 4 e 16 |
| Lembrar só a última faixa | Concordo para crenças. O episódio guarda a faixa daquele momento |
| Contato é o canal | **Insuficiente.** Cheiro e som pedem área; clima pede exposição |
| Periodicamente, só coisas em contato | **Trocar** por "só coisas ativas" |
| Partes ligadas que se separam | Concordo, mas **embutidas** até a separação |
| Cadeia limitada por passo | Concordo; um elo por passo, e o resto espera |
| Água, quebra e cheiro primeiro; caranguejo antes de altura | Concordo |

## 17. Decisões para o operador

**1. Qual é a base das interações?**
- A. Regras sobre características, com o grafo gerado como relatório. **Recomendada.** Aceita três ou mais variáveis, e material novo não pede ligações.
- B. Grafo editado à mão. Mais visual, mas cresce a cada item.

**2. Quem cria os efeitos na mente?**
- A. A avaliação do que Wilson percebe, mais poucas reações inatas a qualidades sensoriais. **Recomendada.**
- B. Também permitir emoção escrita por objeto. Dá controle em cenas especiais, mas enfraquece o que é emergente.

**3. As partes são entidades desde o início?**
- A. Ficam embutidas e viram entidades ao se separar. **Recomendada**, pelo custo.
- B. Sempre entidades. Mais uniforme, porém um machado passa a contar como quatro coisas.

**4. Uma possibilidade é sim ou não, ou tem qualidade?**
- A. Sim ou não, mais uma nota de qualidade (tora média é assento ruim). **Recomendada.** Gera preferências.
- B. Só sim ou não. Mais simples, mas todo assento é igual.

**5. O estado pode tirar uma possibilidade sem transformar o objeto?**
- A. Sim, por faixa: telhado rasgado deixa de cobrir. **Recomendada.** Muda uma regra documentada.
- B. Não; manter transformações. Cada estado novo multiplicaria os tipos de objeto.

**6. Quando o balão de ícones aparece?**
- A. Sempre com Wilson selecionado; sozinho, só em momentos que contam história: decisão nova, impedimento, lembrança e emoção forte. **Recomendada.** Mantém o balão raro.
- B. Sempre visível. Mais claro, mas muda a regra de interface discreta de `PRODUCT.md`.
- C. Só com Wilson selecionado. Mais discreto; o jogador perde momentos bons.

## 18. Fontes e limites

**Fontes externas:**
- Zelda BotW, motor de química: [GamesBeat](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/) e [CheatCC](https://www.cheatcc.com/?p=211379)
- Dwarf Fortress, materiais: [definição de material](https://dwarffortresswiki.org/index.php/Material_definition_token) e [materiais inorgânicos](https://dwarffortresswiki.org/index.php/Inorganic_material_definition_token)
- Caves of Qud: [objetos](https://wiki.cavesofqud.com/wiki/Modding:Objects), [partes](https://wiki.cavesofqud.com/wiki/Modding:Parts) e [líquidos](https://wiki.cavesofqud.com/wiki/Modding:Liquids)
- Thief, estímulo e resposta: [DromEd](https://thief.fandom.com/wiki/DromEd/Properties/Act_React/Sources) e [The Dark Mod](https://wiki.thedarkmod.com/index.php?title=S/R)

A página do Dwarf Fortress recusou a leitura direta. Usei só o que a busca mostrou, então os detalhes finos dela não foram verificados.

**Não verificado:**
- O custo do reator dentro do jogo real.
- As 6 possibilidades marcadas como não testadas na seção 9.2.
- 342 das 382 interações, à mão.
- 22 das 57 entidades atuais.
- A leitura dos ícones: nenhum foi desenhado nem gerado.

**Protótipos usados** (descartáveis):
- `proto/comp.py` (protótipo temporário, fora do repositório)
- `proto/cov.py` (protótipo temporário, fora do repositório)
- `proto/bench/bench.gd` (protótipo temporário, fora do repositório)
