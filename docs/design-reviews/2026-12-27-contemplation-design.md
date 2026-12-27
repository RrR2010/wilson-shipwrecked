Status: OPEN

# Contemplation: a mind the viewer can see at work

- **Date:** 2026-12-27. **Base:** `692caf7`. Design to discuss; no code, no canonical file edited.
- **Extends** [needs, ambition and works](2026-12-27-needs-ambition-and-works-design.md) (sections 3, 4 and 6). Numbers are starting points, calculated and not simulated.

## 0. Para o operador

A pausa longa é boa quando dá para ver que ele está pensando. Hoje quase não dá: ele olha o mar por 7 segundos e nada acontece na cabeça dele. As lembranças existem, mas só acordam quando ele vê algo **novo** ou que mudou. Parado no meio de coisas conhecidas, a mente fica muda.

A proposta: numa pausa calma, ele encadeia de um a quatro **pensamentos**, cada um puxado pelo anterior, pelo que está à vista ou pela memória.

| Pensamento | O que se vê | O que muda de verdade |
|---|---|---|
| **Reparar** | olha uma coisa; balão com ela e a característica (cor, brilho, forma, material, estado) | aquilo fica "na cabeça" por uns minutos e puxa a próxima escolha |
| **Lembrar** | balão amarelado: a coisa, ou só o que sobrou dela, e a emoção | a lembrança ganha força e a emoção volta, mais fraca |
| **Ligar** | uma coisa, o sinal de "parecido", a outra | dá vontade de testar, ou nasce uma ideia de objetivo |
| **Sonhar** | pausa mais longa, balão maior com o que ele quer | o próximo passo do sonho fica na cabeça |

**Regra:** se um pensamento não muda nada, ele não acontece e nenhum ícone aparece. Silêncio também vale.

### Exemplo: dois minutos

- **0:00** Bebeu, está calmo. Para na praia e olha o mar. Nenhum balão.
- **0:10** Baixa os olhos para uma concha. Balão: *concha + brilho*.
- **0:19** O brilho puxa uma lembrança velha, o espelho que o Gerald levou. Ele já não lembra que era um espelho. Balão amarelado: *algo que brilha + raiva*. Fecha a cara por um instante.
- **0:29** Olha de novo a concha. Balão: *concha, parecido, algo que brilha*, e surge a *ideia*: um enfeite para a praia.
- **0:37** Um coco cai atrás dele. O pensamento se corta e ele se vira.
- **0:50** Volta a andar. Tinha três coisas para fazer; pega a concha. O painel explica: "estava com o brilho na cabeça".
- **1:30** Olha o céu e segue. Nenhum balão: não havia nada novo para pensar.
- **2:00** Chega com a concha e procura onde fincar uma estaca.

Outro Wilson, sem a lembrança do espelho, só repararia na concha.

### Decisões para você

| # | Pergunta | Minha recomendação |
|---|---|---|
| 1 | Quanto tempo pensando? | De 6 a 14% do dia acordado: duas ou três pausas longas (25 a 40 s) por dia de 16 minutos, e algumas curtas |
| 2 | Quantos balões? | No máximo quatro por pausa, com respiro entre eles. Fora das pausas, nada muda |
| 3 | Ele pode remoer coisa ruim? | Sim, uma por pausa. Humor ruim puxa lembrança ruim, mas nunca em círculo |
| 4 | Lembrar devolve detalhes perdidos? | Não. Só força. Detalhe volta apenas se ele viver aquilo de novo (já é assim) |
| 5 | A ambição pode se revelar numa pausa? | Sim. É o melhor lugar para a primeira pista |
| 6 | Sonhar dormindo? | Depois, com a ambição: um balão por noite, com a lembrança mais forte do dia |
| 7 | Quando entra? | Um PR pequeno e próprio, logo depois do bloco A3. Você assiste antes da onda B |

## 1. What exists and what is missing

| Piece | Today | Missing |
|---|---|---|
| Quiet acts | `look_at_sea`, `look_at_sky`, `admire`, `stroll` (leisure, 5 to 7 s, weighted by dreaminess and calm) | anything happening in the mind meanwhile |
| Pauses | `AttentionStore` moments: hold him, count in simulation time, give way to threats, strong feelings and news | a moment that carries a thought |
| Recall | `EpisodicMemoryService`: likeness, waits, reinforcement (0.3 of lost strength), four levels of detail | **a trigger from familiar things.** Sight sends evidence only for what he does not already believe, so a known thing in view reminds him of nothing |
| Visible tags | `ThingLikeness.signature`: form, material, size, looks, qualities, features, state. All learned at first sight | attention to **one** of them |
| Linking | cues in `ExperienceLedger` already predict from shared features; `ThingLikeness.likeness` compares a memory with a thing | comparing two things he knows and acting on it |
| Goal ideas | `ProjectIdeaService`: born at first sight of a thing or from a new lesson, 0.03 x curiosity | a birth from thinking |
| Balloon | modes `thinking`, `remembering`, `feeling`, each with its paper; objects, traits, emotions, `idea` | a "similar" sign; the trait beside a thing |

In the operator's run of 33 min (before A1) he looked at sea, sky or things for about 80 s, 4% of the time, against 36% in reactions.

## 2. The rule

**One thought = one cause he can access + one typed change.** `ContemplationService` works out the change first; with none, there is no thought and no balloon. The changes are a closed list:

| Thought | Cause | Change | Owner |
|---|---|---|---|
| `notice` | a thing in view and its most telling visible trait (rarest among what he knows, as `EpisodeMemory` already ranks) | the trait goes **on his mind** | `AttentionStore` |
| `recall` | a memory like what he is looking at or thinking of; or a strong one, unprompted | strength restored, emotion raised (the existing recall) | `EpisodeStore`, `EmotionStore` |
| `connect` | two things he knows that share the trait on his mind | with an untried act that worked on the other: **that act on this thing** goes on his mind. Else one try at a goal idea with this thing | `AttentionStore`, idea service |
| `dream` | the open ambition, or without one the goal he most wants | its next unmet requirement goes on his mind | `AttentionStore` |

**On his mind** is the only new state: at most three entries `{trait, thing + act, or requirement; strength}`, halving in 180 s and gone below 0.1. A candidate that matches one gains up to 0.08 in the term it already has (curiosity or goal), inside that term's cap. It creates no option, and hunger silences it as it does any optional want. The why-panel names it.

Nothing here teaches a World fact. Seeing has already taught him the colour; a connection is a guess, and the act that follows proves it or not.

## 3. How a pause runs

1. **Start.** A quiet act ends (the leisure acts, `sit`, `rest`; a flag in content) with no body need above 0.45, no threat and no fear. The act itself stays as it is.
2. **Chain.** The service offers what applies and makes one keyed draw (`mind|<ordinal>`), or stops. The thought becomes a moment of a new kind, 4 to 8 s, followed by 2 to 4 s of just looking. At most four thoughts (five for `dream`), so 25 to 40 s.
3. **What pulls the next one:** the trait on his mind first, then things in view, then memory. That makes it read as a line of thought and not as a list.
4. **Weights:** rarity of the trait x freshness (`Novelty`, counted per thing and trait) x dreaminess x mood. The same thought soon stops coming, like the celebration of familiar things.
5. **End:** interruption by the ordinary moment rules, no thought left, or the limit. A want just born wins or loses in the normal decision.

**Limits against noise and brooding:** the existing waits of recall (300 s a memory, 120 s a thing); one painful recall a pause; one goal idea every 600 s, as today; a rest of about 240 s between long pauses. A thought never leaves a mood mark and never feeds a theme, so thinking cannot feed itself.

**First encounter** (3.3 of the needs design) uses the same parts: look is `notice`, guess is `connect`, test is the act on his mind. Block A2b (`2026-12-27-interaction-matrix-design.md`) builds the first encounter before this one; contemplation then enriches its look and its guess. Memory v2 (`2026-12-27-memory-v2-design.md`, before A3) brings "on his mind" and the learned lines that `recall` and `connect` read.

## 4. What the viewer sees

- **Body first:** he turns his head to the thing he is thinking of, and the face follows the emotion. Without a balloon, the gaze alone must read as thinking.
- **Balloon:** at most three pictures, in the present papers.

| Thought | Paper | Row |
|---|---|---|
| `notice` | white | thing, trait |
| `recall` | sepia | what is left of the thing, emotion (exists) |
| `connect` | white | thing, *similar*, other thing; then the act or *idea* |
| `dream` | white, larger | the goal's picture, then the missing requirement |

- **New art:** the *similar* sign, and small signs for the traits that have none (form, material, state). Colour is already a spot.
- The panel and the statistics gain "Pensando", apart from "Olhando e reagindo", with a count per kind and what each led to.

The service emits a `Thought` with ids only. A missing picture changes nothing in the simulation.

## 5. Mood, ambition and dreams

- **Mood** (B4) weighs recalls of its own sign up to 1.5 times. A sad Wilson remembers sad things more, not only.
- **Ambition** (B6): a theme that is ready waits for the next pause, at most half a day, so that it is born on screen. Its first hint is a `dream`. Before B6, `dream` serves the goal he most wants.
- **Goals:** `connect` uses the ordinary idea service, with its own chance (start: 0.10 x curiosity). The sheet's `idea_from` and `knows` still decide.
- **Home:** the memory he is born with (longing for something round) already comes through `recall`.
- **Asleep** (B6, if accepted): one recall in the night, of the strongest memory of the day.

## 6. Authority, restore, cost

- The service belongs to Wilson Cognition, reads beliefs and memories only, and changes state through the owners above. It stores nothing itself.
- Saved in the `AttentionStore` section: the chain in progress, what is on his mind, freshness counts (at most 48) and the draw ordinal. One schema bump.
- Engine independent. No object, trait or goal is named in code.
- Cost: work only at the start of a thought, over at most 12 things in view and 12 known ones. The existing recall budget (0.5 ms) is the limit to keep.
- **Canonical changes when built:** `DOMAIN_OPERATIONS.md` §13 (a recall may start from a pause, not only from what catches his eye; `UpdateThought` shows contemplation), `GUARDS` §11.18 and §11.19 (limits above), `STATE_REQUIREMENTS.md` (on his mind).

## 7. Delivery

| When | What | Focused tests |
|---|---|---|
| **A2** (under way) | familiar things stop triggering celebration | its own |
| **Own PR after A3** | pause chain, `notice`, `recall`, `connect`, `dream` for goals, on his mind, balloon rows, statistics | no thought without its change; same seed, same chain, also after a restore in the middle; a familiar scene falls silent; a threat cuts it |
| **B4** | mood weight | with its block |
| **B6** | ambition born and hinted in a pause; the night dream | with its block |

After A3 because `connect` and `dream` need idea expiry (A2) and requirements (A3); today one open idea blocks all others for life. If the operator wants it sooner, `notice` and `recall` can come alone after A2.

## 8. How to measure

From the statistics of three lives of two days (three profiles), plus one 15-minute watch:

| Measure | Target |
|---|---|
| Time thinking, share of the waking day | 6 to 14% |
| Long pauses (25 s or more) with at least one thought | 80% or more |
| Thoughts whose entry on his mind was a reason of a later choice, or that gave an idea | at least 1 in 4 |
| Same thing and trait noticed in one day | at most twice |
| Painful recalls among recalls | at most a third, on days without a level-3 loss |
| Dreamy profile against the least dreamy | clearly more time thinking |
| **Watching without the panel** | the operator can say what he was thinking in 3 of 4 pauses |

The last row decides. If the numbers pass and it fails, fix the gaze and the balloon, not the rates. The "no activity" row of the needs design does not count this time; reactions and idling still do, so a pause cannot hide emptiness.

## 9. Risks

- **0.08 may be too little to notice or enough to distract.** It is the one number to tune first.
- With few things on the island the chains repeat; freshness then makes him silent, which is honest, and content is the cure.
- "Similar" may be too abstract a sign. Test it on screen before drawing the rest.
