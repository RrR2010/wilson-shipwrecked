Status: COMPLETED

# Sistema de projetos (passo 17, #154)

**Aprovada pelo operador em 2026-12-24, com todas as recomendações da seção 13.** Consumida pelos PRs 1-6 (#154) em 2026-12-25, só em testes headless. As regras duráveis estão em `DOMAIN_MODEL.md` §18, `DOMAIN_OPERATIONS.md` §14 e `GUARDS_AND_CALIBRATION.md` §11.10-11.13; pontos adiados em `PROJECT_CONTROL.md`. O snapshot partiu da versão atual do `main` (hoje v25), e não da v20 citada abaixo. Este arquivo é histórico.

Proposta para revisão do operador e do arquiteto. Não há mudança de código. Todos os números são chute inicial de calibração.

## Resumo

- Um projeto é **um lugar no mundo com vagas**. Cada vaga pede uma característica ("algo que sustenta", "algo que cobre"), nunca um objeto pelo nome.
- O lugar é uma entidade comum. As peças ficam presas a ele com a montagem que já existe (`attached_to`, #153).
- O estágio não é salvo. Ele é lido das vagas preenchidas.
- O núcleo de decisão oferece "instalar uma peça". Cada sessão é uma decisão normal, com no máximo três buscas e um ato.
- O dono `ProjectStore` fica. A contagem de contribuições do abrigo atual sai junto com a cena velha, depois do passo 19.

## 1. O que existe e o que muda

| Peça | Hoje | Proposta |
|---|---|---|
| `ProjectStore`, `ProjectInstance` | identidade, ciclo de vida, snapshot | manter e estender |
| `ProjectDefinition` | um ato, um evento, N contribuições, nota fixa | substituir: vagas, estágios, interações exigidas, categoria |
| `ProjectContributionService` | conta recibos | substituir: conclusão vem das vagas preenchidas |
| `ProjectCandidateSource` | gera `DecisionCandidate` antigo | substituir: gera `WorthCandidate` |
| `AlreadyProtectedCandidateFilter`, 100 tábuas e fibras, recibos | específicos do abrigo | ficam só na cena velha |

A cena velha usa o código atual e precisa continuar rodando até o passo 19. Por isso as classes novas nascem ao lado das antigas. A remoção vai no PR que remove a cena velha.

## 2. Modelo de dados

### Conteúdo (autorado)

```text
project: rain_shelter
  outcome: utility            # utility | comfort | belief
  serves: comfort             # opcional; necessidade atendida
  requires_known: [plant, lay, lash]
  assembly: shelter_frame     # host com keeps_host: true
  stages:
    - [support_a, support_b, support_c]
    - [cover_a, cover_b]
    - [tie]                   # opcional

slot support_a: aceita has_capability structural_member; socket SOCKET_SUPPORT_01
slot cover_a:   aceita has_capability covering;          socket SOCKET_COVER_01
```

Um casco de tartaruga com a tag `covering` serve de cobertura sem código.

`keeps_host: true` é a única regra nova de montagem:

- o lugar **não se desfaz** quando perde uma peça essencial (a ferramenta se desfaz, o projeto não);
- o lugar nasce junto com a primeira peça (`assemble` com uma peça só). Antes disso nada existe no mundo;
- emprestar capacidades continua como hoje: com todas as vagas essenciais cheias, o lugar passa a ter o que as peças dão. O "resultado" do projeto é isso.

### Estado salvo

| Dado | Dono | Conteúdo |
|---|---|---|
| Lugar e peças | World | entidade e relações, como hoje |
| `ProjectInstance` | Projects | definição, lugar, ciclo de vida, `interest` (0..1), tempo sem progresso, espera de reanimação |
| `ProjectIdea` | cognição do Wilson | definição, objeto que inspirou, palpite de característica por vaga, falhas, `HYPOTHESIS / PROVEN / UNWORKABLE` |

Interações conhecidas são derivadas do livro de experiências. Não são salvas. O snapshot sobe de v20 para v21.

Há **no máximo uma instância por definição**. Isso limita todos os registros.

## 3. Como o Wilson sabe o que falta

Ele não lê a verdade do mundo. Ao ver o lugar, a percepção emite uma crença por vaga (`slot_support_a = cheia/vazia`), além das capacidades emprestadas. Hoje peças presas não são vistas sozinhas, e isso continua.

Se o Gerald tira uma peça longe dos olhos do Wilson, ele só descobre quando voltar e olhar.

Quando ele mesmo instala uma peça, o resultado do ato atualiza a crença. Assim ele não sai para "buscar" uma peça que já está no lugar.

## 4. Oferta de trabalho no núcleo de decisão

Para o projeto ativo, a fonte nova olha o **primeiro estágio com vaga que ele acredita vazia**. Para cada vaga e cada objeto conhecido que parece servir, ela propõe:

```text
[buscar peça] -> [ir ao lugar e instalar]
```

- Uma peça por ato. Cada peça aparece na tela sozinha.
- Limite atual: três buscas e um ato. A busca reaproveita a lógica do `ExperienceCandidateSource` (extraída, não copiada).
- Degrau (rung): **rotina**, como já diz `DOMAIN_OPERATIONS.md` §13.
- Valor: termo **gosto (L)**, com o teto de projeto de 0,35 que o código já tem.

```text
L = 0.30 x interest + 0.05 x fração do estágio pronta     (teto 0.35)
```

- Se falta só a última peça essencial, soma o motivo de "um passo de consequência" (fase 2 do aprendizado) para a necessidade que o projeto atende. Isso dá o "só mais uma peça".
- Projeto guardado também é oferecido, com metade do valor. Se ganhar o sorteio, vira o ativo e o anterior é guardado.
- Fome, sede e cansaço interrompem sem regra nova: o foco encolhe o termo L.
- Não há plano longo guardado. A continuidade vem de o projeto ser oferecido de novo em cada decisão, e de a obra estar visível.

O ato de instalar tem **duas saídas em ordem**: se a peça passa no filtro da vaga, prende; senão, "não ficou de pé". Assim um palpite errado é uma falha percebida, e não uma recusa silenciosa. O carregador gera essa resolução por vaga, a partir do conteúdo.

## 5. Desbloqueio

### Por necessidade

O projeto fica disponível quando:

1. cada item de `requires_known` já deu certo com ele (ou é conhecimento inicial forte, >= 0,50); e
2. ele já sentiu a necessidade de `serves` acima de 0,45 pelo menos uma vez.

Essas interações precisam existir **fora** do projeto (fincar um pau, estender uma folha, amarrar). Senão ele nunca as aprende.

Atenção: hoje `comfort` tem taxa 0 e nada a aumenta. Para um abrigo nascer de necessidade, chuva sem cobertura precisa aumentar `comfort`.

### Por ideia (rara)

Momento elegível: ele acabou de viver algo novo (lição com novidade) ou viu um objeto pela primeira vez, e o objeto serve em alguma vaga.

```text
chance = 0.03 x curiosidade        (sorteio por chave: seed, decisão, definição, objeto)
```

- No máximo uma ideia em aberto. Espera de 10 min entre ideias. Cada definição, uma vez.
- Exemplo: curiosidade 0,7 e 30 momentos elegíveis dão cerca de 47% de chance de uma ideia na run.
- A ideia libera o projeto **sem** as interações. Para cada vaga ele sorteia um palpite entre as características que percebe no objeto inspirador e em outros conhecidos. O palpite pode estar errado.
- Cada falha troca o palpite daquela vaga. Na **terceira falha** sem nenhum sucesso, a ideia vira `UNWORKABLE`. O projeto vira `ABANDONED` e as peças ficam no mundo.
- O primeiro estágio completo vira `PROVEN`.
- Projetos sem `serves` (enfeite, crença) só nascem por ideia.

## 6. Ciclo de vida e abandono

```text
ACTIVE (1)  <->  PAUSED = guardado (até 2)  ->  ABANDONED  ->  (reanima) PAUSED/ACTIVE
ACTIVE -> COMPLETED -> (perde peça) conserto oferecido
```

`interest` começa em 1,0. Fica sempre entre 0 e 1.

| Evento | Efeito |
|---|---|
| peça instalada | +0,35 |
| 5 min sem progresso (carência) | depois cai em linha reta: 1,0 em 20 min |
| obra perde peça ou instalação falha | -0,10 |
| volta a ver o lugar e uma peça que serve | sobe para 0,5, no máximo uma vez a cada 10 min |
| interest < 0,25 | sai de ativo, vira guardado |
| interest = 0 | vira abandonado |

Com uma busca no caminho, o projeto deixa de ganhar do ócio (0,12) quando `interest` cai abaixo de cerca de 0,57. Isso é por volta de 14 min parado. A pressão nunca cresce por estar parado (`GUARDS` §9.5).

Se entrar um quarto projeto vivo, o guardado com menor `interest` vira abandonado. A obra continua no mundo.

## 7. Aprendizado, emoção e desastre

**Aprendizado.** Instalar é um ato como os outros. Ensina o livro de experiências: quais características ficam de pé, quais caem. Um objeto novo parecido entra pelos palpites por característica.

**Tempestade e apodrecimento.** Já existem. Resposta ao clima baixa a integridade da peça. `RelationFailure` remove o `attached_to`. A peça volta a ser objeto solto. Nada novo além de conteúdo.

**Ladrão.** Falta uma coisa: hoje o ato de outro ator ignora qualquer coisa presa (`BOUND_RELATIONS`). O ato autorado ganha `takes_attached: true`, só para lugares com `keeps_host`. Ele solta e depois pega, como evento de mundo. Ferramentas não mudam.

**Emoção.** Usa o que existe:

- perda de peça em projeto que ele persegue: `lost_something_valued` / `goal_blocked_by_actor` (ver o roubo) ou `suspected_of_taking` (suspeitar);
- reações: perseguir, gritar, gritar ao céu (natureza ou presença);
- conclusão depois de falhas: `goal_reached_after_effort`, com comemoração.

**Refazer ou desistir** não precisa de regra própria. A vaga volta a ficar vazia e o trabalho volta a ser oferecido. Cada golpe tira `interest`; golpes repetidos levam à desistência.

## 8. Na tela

- O lugar é uma marca no chão. Cada peça aparece no seu `SOCKET_*`, com o modelo do próprio objeto.
- Cada estágio muda a silhueta na câmera de jogo: paus em pé, depois cobertura, depois amarração.
- Peça perdida aparece caída no chão ou some com o ladrão. A vaga fica visivelmente vazia.
- O ativo da fábrica (faixa P2, abrigo) precisa de sockets por vaga. Sem arte, primitivas bastam.
- Nada disso decide resultado. Animação não é autoridade.

## 9. Crença (desenhar agora, conteúdo depois)

Um projeto `outcome: belief` usa as mesmas vagas. A única diferença é o efeito: concluir ou visitar o altar conta como atenção à presença, com a mesma regra saturante do `GUARDS` §11.8 (crédito 0,1 x perfil). Roubo ou tempestade no altar entra na suspeita como qualquer perda. O passo 17 só valida o campo; não cria altar.

## 10. Exemplos

### Abrigo (por necessidade)

Ele já fincou um galho, estendeu uma folha e amarrou um cipó. Tomou chuva. O abrigo desbloqueia.

1. Calmo, `interest` 1,0, nada pronto: L = 0,30; uma busca custa 0,05; vale **0,25**. Ganha do ócio (0,12). Ele busca um bambu e finca. O lugar nasce.
2. Sede 0,80 (beber vale 0,54, foco 0,51): o projeto vale 0,30 x 0,64 - 0,05 = **0,14**, menos que metade de 0,54. Ele vai beber.
3. Três paus em pé. Ele põe um **casco de tartaruga** como cobertura. Ninguém programou isso.
4. Falta a última folha: L sobe e o motivo de consequência entra. "Só mais uma".
5. Noite de tempestade: uma folha solta. Ele grita ao céu, `interest` -0,10, depois repõe.

### Enfeite (por ideia, que falha)

Explorando uma concha brilhante, o sorteio dá a ideia de um marco. Vaga do topo aceita `shiny`, mas o palpite dele é "coisa branca".

1. Põe um osso branco: cai. 2. Troca o palpite, põe um pano claro: cai. 3. Põe uma pedra branca: cai.
4. `UNWORKABLE`. A base continua lá. Outra run, ou outro sorteio, pode acertar "brilhante" de primeira.

## 11. Testes headless (rápidos)

Todos em fixture pequena, sem cena, entrando na camada rápida.

1. Peça com a característica entra na vaga; objeto novo só de conteúdo também.
2. Lugar sobrevive à perda de peça essencial; a ferramenta continua se desfazendo.
3. Salvar e restaurar no meio do estágio e no meio do ato.
4. Desbloqueio: falta uma interação = nada; com todas e com a necessidade sentida = disponível.
5. Oferta: no máximo três buscas; nada lê verdade escondida.
6. Sede urgente e conhecida sempre fica acima do projeto.
7. Ideia: mesma chave dá a mesma ideia; três falhas dão `UNWORKABLE`; frequência em muitas seeds dentro de uma faixa.
8. Abandono: curva com tempo longo igual a muitos curtos; `interest` sempre em 0..1; nunca 2 ativos nem 3 guardados.
9. Tempestade e ladrão soltam peça; Wilson só sabe ao olhar; emoção esperada.
10. Run longa: registros limitados e sem ciclo infinito roubar-repor.

## 12. Ordem de construção (PRs pequenos)

| PR | Entrega | Prova |
|---|---|---|
| 1 | `keeps_host`, nascer com uma peça, crença por vaga, resolução de instalar com duas saídas | testes 1-3 |
| 2 | definição nova, `ProjectStore` estendido, snapshot v21, desbloqueio por necessidade, chuva sobe `comfort` | 3, 4 |
| 3 | fonte de candidatos e busca extraída | 5, 6 |
| 4 | `interest`, guardar, abandonar, reanimar | 8 |
| 5 | tempestade, `takes_attached`, emoções | 9, 10 |
| 6 | `ProjectIdea` | 7 |

Os PRs 1-5 cumprem "desbloqueia quando as interações são conhecidas". O PR 6 cumpre "uma ideia pode acabar impossível". Atualizar `DOMAIN_MODEL` §18, `DOMAIN_OPERATIONS` §14 e `GUARDS` §9 no PR que mudar cada regra.

## 13. Perguntas abertas

| # | Pergunta | Recomendação |
|---|---|---|
| 1 | O lugar nasce na primeira peça, ou ele marca o chão antes? | Na primeira peça. Menos um ato e não sobra lugar vazio. |
| 2 | Desbloqueio por necessidade exige ter sentido a necessidade? | Sim. E chuva sem cobertura passa a subir `comfort`. |
| 3 | Quão rara é a ideia? | Cerca de 1 em cada 2 runs curtas. Ajustar no estudo de decisões antes do passo 19. |
| 4 | Consertar projeto pronto ocupa o posto de ativo? | Não. Conserto é uma oferta comum, com o mesmo limite de L. |
| 5 | `UNWORKABLE` é para sempre? | Na run, sim, salvo se ele aprender sozinho o que faltava; então volta como necessidade. |
| 6 | Ladrão pode tirar peça instalada com que frequência? | Peça solta primeiro. Peça instalada com espera longa (ex.: 1 a cada 10 min), para não virar trabalho sem fim. |
| 7 | Dois projetos disputam peças? Ele desmonta um para fazer outro? | Disputam as soltas. Não desmonta no passo 17. |
| 8 | Uma definição pode ter duas obras na ilha? | Não por enquanto. |
| 9 | O palpite de uma ideia pode usar aparência (cor, brilho)? | Sim, só o que é perceptível. É o que permite errar de forma legível. |
