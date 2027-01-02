# Side tasks: Wilson Shipwrecked

Backlog de tarefas paralelas para o agente de arte, 3D, animação e interface. Enquanto o núcleo da simulação é redesenhado, estas tarefas preparam assets e telas. Só dizem **o quê**. Como fazer fica com quem executa, salvo onde está marcado.

Ordem: primeiro o que tem mais valor e depende de menos coisas.

## Regras para o agente

1. Uma branch e um PR em rascunho por bloco, sempre a partir de `origin/main`.
2. Nunca fazer merge. Quem decide o merge é o dono.
3. Atualizar a coluna `status` deste arquivo na mesma PR (só essa coluna).
4. Não tocar em `src/domain` nem em regras de conteúdo (o que muda a simulação). Presentation e assets são permitidos.
5. Nunca commitar áudio. Gerar som custa créditos: só com aprovação do dono, caso a caso.

## O que já existe (não duplicar)

- **Modelos 3D:** `assets/models/drafts/` (animais, praia, coco, caixote, pedras, paisagem, sucata, madeira) e `assets/_inbox/` (lotes gerados por script, com `.blend` e `.glb`). Há ainda `assets/_inbox/content_pack/` com cerca de 50 objetos novos.
- **Ícones:** `assets/icons/objects/`, `works/`, `places/`, `thought/` (sinais, traços, atos, necessidades).
- **Wilson:** modelo em `assets/models/characters/wilson/` e lote de animação em `assets/_inbox/wilson_duet/anim/`.
- **Balões:** painel de balões já desenhado em `docs/design-reviews/content-pack/icons/` e `docs/design-reviews/2026-12-27-contemplation-design.md`.
- **Som:** plano em `docs/design-reviews/2026-12-26-sound-design-plan.md`; `content/sound_look.json` e `src/infrastructure/presentation/sound/` já existem.
- **Já no jogo:** menu inicial, pausa, volume e controles (PR 267); painel de estatísticas com a aba Ritmo; efeitos de água, chuva, poeira e fogo (PR 268); 49 animações do Wilson (PR 264), com gestos como riso, "ué", tombo e cheirar.
- **Não existe ainda:** barra inferior com estado do Wilson, avatar, estilo visual da interface.

---

## Bloco 1: Inventário (só documentação)

**Precisa da escolha do dono:** não.

| id | tarefa | depende de | status |
|---|---|---|---|
| 1.1 | Cruzar `assets/_inbox/`, `assets/models/drafts/` e `docs/asset-catalog/`. Listar o que tem modelo, o que é só rascunho e o que falta. | – | em revisão (PR 277) |
| 1.2 | Listar ícones sem objeto correspondente e objetos sem ícone (objetos, obras, lugares). | – | em revisão (PR 277) |

## Bloco 2: Objetos 3D

**Precisa da escolha do dono:** sim, a 2.1 (quais objetos entram primeiro).

| id | tarefa | depende de | status |
|---|---|---|---|
| 2.1 | Primeira leva de objetos de náufrago que ainda não têm modelo (lista escolhida pelo dono). | 1.1 | em revisão (PR 282) |
| 2.2 | Imagens de superfície de uso geral (molhado, podre, sujo, queimado, gasto) que sirvam para qualquer modelo, sem criar um modelo por estado; os modelos existentes servem só de teste. Textura procedural do Blender precisa virar imagem ou material no Godot. Modelo novo só quando a forma muda (quebrado, brotando). | 1.1 | em revisão (PR 282) |
| 2.3 | Objetos de brincadeira e enfeite (bola, pião, concha que soa, flauta de osso). | 1.1 | em revisão (PR 282) |
| 2.4 | Peças de construção que faltam: apoios, cordas, travessas, cobertura de palha. | 1.1 | em revisão (PR 282) |

## Bloco 3: Animais e cenário

**Precisa da escolha do dono:** sim, a 3.1 (quais espécies novas).

| id | tarefa | depende de | status |
|---|---|---|---|
| 3.1 | Animais costeiros novos (ex.: tartaruga, peixe de poça, lagarto, rato-do-mato). Lista de espécies pelo dono. | 1.1 | em revisão (PR 286) |
| 3.2 | Vegetação da mata: arbustos, flores, cogumelos, folhagem, samambaia. | 1.1 | em revisão (PR 286) |
| 3.3 | Cenário da caverna e do ninhal (mata-caverna e ninho em penhasco, já descritos em `docs/design-reviews/content-pack/`). | 1.1 | em revisão (PR 286) |
| 3.4 | Marcas de passagem sem simulação: pegadas, riscos na areia, cinza de fogueira, restos de comida. | – | em revisão (PR 286) |

## Bloco 4: Animações

**Precisa da escolha do dono:** não.

| id | tarefa | depende de | status |
|---|---|---|---|
| 4.1 | Gestos que ainda faltam (beliscão do caranguejo, tropeço carregando algo, abraçar, encostar, agachar para observar) e conferir em movimento os 49 já feitos. | – | em revisão (PR 280) |
| 4.2 | Movimentos de animal: andar, bicar, voar (gaivota), pinça (caranguejo), balançar (papagaio). | 3.1 para espécies novas | em revisão para as espécies atuais (PR 280) |
| 4.3 | Movimento sem esqueleto: palmeira ao vento, folhas, objeto boiando, objeto quicando. | – | em revisão (PR 280) |

## Bloco 5: Efeitos visuais

**Precisa da escolha do dono:** não.

| id | tarefa | depende de | status |
|---|---|---|---|
| 5.1 | Revisar em movimento os efeitos já feitos e completar o que faltar: respingo de onda, folhas caindo, brisa. | – | em revisão (PR 281) |
| 5.2 | Efeitos de momento: brilho de descoberta, faísca de ideia, leve tremor de susto. | 5.1 | em revisão (PR 281) |
| 5.3 | Efeito de objeto que muda de estado (quebrar, secar, brotar). | 2.2 | em revisão (PR 281) |

## Bloco 6: Interface e estilo

**Precisa da escolha do dono:** sim, a 6.1 (estilo). Nada de 6.2 a 6.5 começa antes dela.

| id | tarefa | depende de | status |
|---|---|---|---|
| 6.1 | Estilo da interface com liberdade criativa: surpreender o dono com um visual marcante que combine com a proposta do jogo (náufrago, diorama vivo, assistido no canto da tela). Entregar uma proposta principal caprichada, em imagens, e se quiser até duas alternativas. Implementar só depois da aprovação. | – | aprovada (PR 279) |
| 6.2 | Barra inferior com o estado de Wilson (necessidades, humor, ação atual). Ideia do dono, no espírito de jogos de vida, sem copiar nenhum jogo. | 6.1 | em revisão (PR 283) |
| 6.3 | Avatar de Wilson na barra: retrato que mostra o estado e a expressão. | 6.1, 6.2 | em revisão (PR 283) |
| 6.4 | Melhorar menu e pausa já existentes no estilo escolhido; controle de velocidade do tempo na tela. | 6.1 | em revisão (PR 283) |
| 6.5 | Molduras do balão nos três modos (pensar, lembrar, sentir), como arte, sem mudar a regra. | 6.1 | em revisão (PR 283) |

## Bloco 7: Ícones e balões

**Precisa da escolha do dono:** não.

| id | tarefa | depende de | status |
|---|---|---|---|
| 7.1 | Ícones dos objetos da leva 2.1 e 2.3 (mesmo padrão dos ícones que já existem). | 2.1, 2.3 | em revisão (PR 278) |
| 7.2 | Ícones de necessidade e de estado para a barra da 6.2. | 6.1 | em revisão (PR 283) |
| 7.3 | Ícones de lugares que faltam na ilha, a partir do resultado da 1.2. | 1.2 | em revisão (PR 278) |

## Bloco 8: Sons (só lista, nada gerado)

**Precisa da escolha do dono:** sim, antes de qualquer geração. Gerar custa créditos e precisa de aprovação.

| id | tarefa | depende de | status |
|---|---|---|---|
| 8.1 | Fechar a lista da primeira onda de ambiente (mar, vento, mata, nascente, chuva): duração e prioridade, só em texto. | plano de som | em revisão (PR 287) |
| 8.2 | Lista de sons de ação: passos, impactos, comer, beber, quebrar. | plano de som | em revisão (PR 287) |
| 8.3 | Lista de resmungos e "pensar alto" de Wilson (voz sem palavras, já aprovada). | plano de som | em revisão (PR 287) |
| 8.4 | Simular o custo em créditos (quantidade, duração, total por onda) e levar ao dono para aprovar antes de gerar qualquer som. | 8.1 a 8.3 | em revisão (PR 287) |

## Bloco 9: Inspetor de objeto (só leitura)

**Precisa da escolha do dono:** sim, a 9.1 (quais campos mostrar).

| id | tarefa | depende de | status |
|---|---|---|---|
| 9.1 | Tela que mostra, para um objeto escolhido, forma, material, estado e as propriedades que o objeto tem. Só leitura. | 1.1 | em revisão (PR 288) |
| 9.2 | Tela de checagem de assets: lista os objetos sem modelo, sem ícone ou sem ponto de encaixe. | 1.1, 1.2 | em revisão (PR 288) |

---

Fora desta lista, de propósito: qualquer tela que mude valores de calibração, regras de necessidade, ritmo da simulação ou conteúdo de regra. Esses ficam para depois do redesenho do núcleo.
