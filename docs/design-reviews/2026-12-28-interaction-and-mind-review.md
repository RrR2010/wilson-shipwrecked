Status: OPEN

# Adversarial review of the interaction and mind specification

- **Reviewed:** [2026-12-28-interaction-and-mind-spec.md](2026-12-28-interaction-and-mind-spec.md) at `5ea44b3` (PR 275), with the [gap analysis](2026-12-27-interaction-gap-analysis.md) (PR 274), parts of the blueprint (PR 273) and the 2026-12-27 designs. Code and content checked at `1bd66a2`.
- **Nature:** advisory. The specification was not edited and no code or content changed. No test ran. I did run two existing measurement tools (section 6 and section 2).
- **Severity:** **S1** settle before any code; **S2** settle before the step that builds it; **S3** improve when convenient.

## 0. Para o operador

**Veredito: a direção está certa, mas ainda não dá para construir.** Manter: tudo age por estímulo, tudo é feito de partes, uma moeda e um planejador, donos separados. O problema está em cinco pontos que custariam caro depois, e na ordem de construção, que deixa a parte mais arriscada para o meio.

### O que importa

1. **O planejador, como está escrito, não faz a história da jangada.** O limite é de três atos e o exemplo usa quatro. Ele também não sabe lidar com um ato que pede várias coisas juntas (cabo, pedra e corda). E conta a chance de dar certo duas vezes.
2. **Duas forças opostas para o mesmo objetivo parado.** Hoje o interesse cai e em cerca de um dia e meio ele abandona a obra. A proposta soma uma impaciência que sobe, mas bem menos do que o interesse desce. A obra esquecida não chama: morre.
3. **Amarrar não guarda a corda.** O modelo diz "a lona está presa no poste", sem dizer com qual corda. Então a corda não pode gastar, arrebentar nem ser cortada.
4. **Água suja não tem onde morar.** A sujeira fica no balde, não na água. Ao passar a água para outro balde, ela sai limpa.
5. **A ordem não fecha.** Gaivota e Gerald (etapa 5) usam peças que só existem nas etapas 6 e 7.

### A sua cena (cabana, fome, coco na cabeça, jangada)

Rodei o jogo de hoje sem imagem, seis vidas de 24 minutos. Um coco machucou ele ao cair 8 vezes, e ele sente dor e raiva. Mas **ele chuta; nunca bateu com pedra**. E só uma vez em 29 sacudiu o coqueiro por fome: nas outras foi por curiosidade.

- **Já existe:** dor, susto e raiva, e a raiva é maior com fome.
- **Falta:** o sinal da barriga, a raiva e a fome apontarem para o mesmo ato (bater no coco), a raiva passar porque deu certo, a pausa olhando o mar depois de comer, e o plano da jangada nascer **sem passar na frente da cabana**.
- **Pela especificação, a jangada venceria a cabana** em cerca de 6 a 7 de cada 10 escolhas entre as duas (conta minha).

**Recomendo que esta cena seja a primeira fatia a construir.** Ela testa o risco maior (fome, emoção e objetivo na mesma moeda) usando só coisas que já existem na ilha. Passo a passo na seção 2.

### As 160 situações

Reclassifiquei 40, uma a cada quatro, sem escolher. Das 29 que o autor deu como "cabe", **9 cabem só em parte**. Se a proporção valer para todas, cabem perto de 90, não 132 (entre 67 e 109, pela amostra). Quase todas voltam com os consertos acima.

### Só você decide

| # | Pergunta | Recomendo |
|---|---|---|
| 1 | Com a cabana em andamento, a jangada fica só como sonho até a cabana acabar ou travar? | Sim, com recaídas: ele olha o mar e pensa, mas não trabalha nela |
| 2 | Obra esquecida: chama de volta ou ele desiste? | Chama por uns dois dias; depois ele desiste, e isso aparece na tela |
| 3 | De onde nasce a jangada na primeira vez? | De algo que ele viu (madeira boiando, destroço), e a pausa no mar revela. Não do nada |
| 4 | Com que frequência a cena do coco inteira? | Rara: o esqueleto (fome, comer, voltar à obra) quase sempre, o coco na cabeça de vez em quando |
| 5 | Bichos: mente completa já? | Não. Reação e lugares lembrados primeiro |
| 6 | Cavar e fazer buraco ou torre de areia importam? | Não agora. Se importarem, o chão precisa virar "coisa" desde já |

As escolhas 1, 2, 6 e 9 da especificação estão boas como recomendadas. A 4 (insistência 0,5) tem um defeito: ele insistiria até no que já sabe que não funciona (achado P3).

## 1. Findings that would be expensive to change later

### P1 (S1). A want mixes what he wants with what an act would give

Section 3.5 defines a need's stake as "pressure x share of deficit x believed chance". The planner then multiplies the stake by the product of expected results.

- **Chance counts twice.** Share of deficit also belongs to an act (how much this food relieves), not to a want. The JSON example uses pressure alone (0.46), so the document has two definitions.
- The same holds for curiosity: `unknown` belongs to an act on a thing.

**Fix.** `Want = {condition, pressure, band, commitment, source_key}`. The operator supplies `chance`, `share` and `unknown`. Write the formula once, and prove that a one-act plan gives today's `need_relief`.

### P2 (S1). Operators have no joint preconditions, and depth 3 cannot reach the spec's own example

- **Depth.** The bound is 3 known acts. The raft table prices "knap a stone" as a chain of four (knap, haft, chop, push). That candidate would never be generated.
- **Conjunction.** `haft` needs a handle, a knapped head and a binding at once (`content/catalogue.json`). A product along a line cannot express "all of these". Today's `OneStepConsequence` accepts only acts with exactly one role besides the actor.
- **Cues are not preconditions.** A memory line says what a result goes with. What an act requires is in its authored requirements. The spec does not say how the two join.

**Fix.** Plan over a small AND/OR graph: the OR nodes are acts that give a condition, the AND nodes are the act's own requirements. A requirement he already meets costs nothing. Price an act by its *missing* parts, and offer the best missing part. Bound the graph by nodes (say 48), not by a depth that hides the cost. Depth can then be 4 for a goal and 2 for the rest.

### P3 (S1). Commitment keeps half the stake of a hopeless plan

`value = stake x (c + (1 - c) x product)`. With c = 0.5 and a product of 0, a raft plan keeps 0.275, more than twice the idle floor. Knowing that it fails does not lower it below that. `AttentionStore.hope` helps, but it is keyed by act and bindings, so another vine starts fresh.

**Fix.** Make commitment optimism about what he does *not* know: `p' = p + 0.5 x c x (1 - firm) x (1 - p)`. It fades as a line becomes firm, and a firm zero stays zero. Add a `blocked` mark on a requirement after N informative failures, cleared by a new line or a new kind of thing. The blueprint's goal lifecycle has `blocked`; the spec does not.

### P4 (S1). `tied_to` forgets the rope

The example is `{"tied_to", subject: sail_1, object: post_2}`. No rope is in it. So nothing can wear, break, be cut, get wet, or come back into his hands. The crab act `crab_cuts_cord` and the wet rope that tightens have nothing to act on. There is also a second way to be tied: a work's binding part uses `attached_to`.

**Fix.** The rope is the subject: `tied_to(rope, sail)` and `tied_to(rope, post)`. "Is it tied down?" becomes a derived query: is there a sound cord joining it to something anchored? Assemblies expose their binding part through the same query. The clause should be `{"none": "secured"}`, not the name of a relation. Retrofitting this after content exists means rewriting every rule, save and work that ties.

### P5 (S1). Water has no identity

`quantity` is a number on the holder (`EntityInstance.quantity`) and "drinkable" is a capability of the vessel. The spec puts `taint` on the container. Moving water then cleans it, an emptied bucket stays foul, and straining has nothing to change.

**Fix.** A stock is `{kind, amount, states}`, owned by the World on its holder. Transfer carries the states, mixed by amount. One liquid (water) and one state (taint) are enough to start. Decide the shape now, and fill it later.

### P6 (S1). The cycle rule stops a fire from heating twice

An origin may be "the entry into a state band", and the same rule on the same target fires once per origin. A burning log enters its band once. So it heats a neighbour once and never again. The same hits smoke and foul water.

**Fix.** The once-per-origin rule applies to `once` stimuli only. What lasts (`per_second`) already accumulates by time in `StimulusStore` and has no origin guard. Say so, and keep the fired set only while that origin has something waiting.

### P7 (S2). A body has two homes

An animal is already an `EntityInstance`, and its states live there like those of any thing. The spec puts animal body axes in `ActorRuntimeState`, which today holds only behaviour (mode, cooldown, walk). Wilson is not an entity at all (`RuntimeWorldRef.Kind.WILSON`), and the reactor's `_entity` returns null for him.

**Fix.** Animal axes stay in `EntityInstance`. Wilson gets a body record behind the same small read and change interface. `ActorRuntimeState` gains nothing physical. Also decide which wins between `chill` or `moisture` on his body and the `comfort` need, which the rain already raises through `exposures`: the body state should be the cause, and comfort should read it.

### P8 (S2). Ground and sights are not participants

- **Ground.** Sand, a hole, shade and a puddle's edge cannot receive anything, yet A11 and A57 are marked as fitting while digging a spring (B13) is not. Two options: no ground interaction at all, or a few diggable spots as ordinary entities. I recommend the second when content asks, and "partly" until then.
- **Sights.** An occurrence "only sends". A boat or a rainbow must also be *seen*, pointed at and chased. **Fix:** an occurrence may declare a visible, placed sign that perception reads. It still receives nothing.

### P9 (S2). `with` binds one thing, and piles have several

"Candidates in stable key order, the first that fits" drops one of three things resting on a pulled stone. **Fix:** add `"each": true`, with a bound of 8. Also state the direction that `none` checks.

One more contradiction: `near` is "allowed only on stimuli marked `once`", while the glass example uses it on `sunlight`, which repeats every 30 s over all exposed things. Cut the example (section 7).

## 2. The owner's acceptance scene, beat by beat

> Wilson is building a hut and gets hungry. His belly rumbles, he puts a hand on it and looks around. He shakes the palm, the coconut falls on his head. Pain and fright. He angrily hits it with a stone. It opens. He celebrates, drinks, eats. The anger passes. He looks at the sea and thinks about a raft. He goes back to the hut. From then on the raft plan exists, but the hut comes first.

### What the game does today (measured)

Six lives of 1,440 s on `content/first_island.json`, explorer profile, seeds 1 to 6, with `tools/experience_trace/experience_trace.gd`:

| Count over six lives | |
|---|---|
| Palm shaken | 29 |
| of which chosen for a bodily need | **1** |
| Moments a coconut hurt him | 8 |
| Angry kicks at something | 15 |
| `strike` chosen at all | **0** |
| `look_at_sea` chosen | 19 |
| Choices with a goal reason (building) | 36, none of them the hut |

In three of the eight hits that I read in full, pain and anger followed at once, and the next act was a kick. Coconuts did open, but by `slam` in the cases I saw. **The pieces exist and do not join.**

### Trace

| # | Beat | Mechanism and owner in the spec | Data | Missing, or left to luck |
|---|---|---|---|---|
| 1 | Building a hut | goal want; `ProjectStore` | `rain_shelter` exists | It opens only when he knows `drive_in`, `spread` and `lash`. It never opened in the six lives |
| 2 | Hunger interrupts | need want; `DriveState` | `core_needs.json` | Works: acts are short, so the next free choice sees hunger. A choice, not a guarantee |
| 3 | Belly rumbles, hand on it | **none** | none found | No design gives a need a *sign*. Today only a slumped idle from hunger 0.70 (`wilson_look.json`) |
| 4 | Looks around, thinking what to eat | `AttentionStore` has a look-around moment; the planner has the options | balloon exists | Nothing links the moment to the need. The plan is chosen, but the looking is not caused by it |
| 5 | Shakes the palm *for food* | planner: hunger ← edible ← open coconut ← coconut on the ground ← shake | `shake` is believed to bring things down from birth | The core test. Needs P1 and P2. Today one in 29 |
| 6 | It falls on his head | World: `let_fall`, `ComingDown` | chance 0.3 for each that falls within reach | Luck, and rightly so: about 23% to 42% a shake with two nuts hanging |
| 7 | Pain and fright | `EmotionStore` from the felt event | `feelings` table | Works for pain. Startle and face order belong to presentation |
| 8 | Hits **that** coconut with a stone, in anger | emotion want `confronted` + need want, merged on one act | `strike` has no `confront` response; `kick`, `chase`, `shout_at` have | **Blocked by data and by the design**: see below |
| 9 | It opens | World: `strike` outcome | odds 0.45 with a stone of hardness 0.7 | About 83% within three blows. Repeated misses are good comedy |
| 10 | Celebrates | joy, `celebrate` response | `dance_at` | Joy must reach 0.5. Surprise and effort spent should raise it |
| 11 | Drinks, then eats | need wants | halves give water and pulp | The thing must stay his subject. The thread term helps |
| 12 | The anger passes | fade over 90 s | `fade_seconds` | **Time, not success.** Nothing ties the end of anger to having won |
| 13 | Looks at the sea | leisure, then contemplation | `look_at_sea` exists | The spec's own story 4.2 prices a stroll to the sea at 0.07, under the floor, with a goal open. So with a hut open the pause rarely happens |
| 14 | Thinks about a raft | contemplation `dream`; milestone birth | raft sheet | `dream` needs an open ambition or goal. A thought never feeds a theme. So **the sea cannot start it**: some earlier cause must |
| 15 | Goes back to the hut | goal want again | works | Nothing needed beyond the goal pull. The suspended slot is for threats only |
| 16 | Raft exists, hut first | no state between "no ambition" and "competing ambition" | none | **The design does the opposite**: see below |

**Beat 8.** Kick and strike should compete on the same thing. Anger alone gives both about 0.6 (today's traces: 0.56 to 0.64). If `strike` may also confront, it gains the hunger reason too, about 0.74 after fetching a stone. The cube law then gives strike about 65% against kick. That is the single currency doing exactly what the owner wants: *one act, two wants*. Better than listing acts by emotion: let `confronted:<thing>` be met by any act that sends a blow to that thing.

Hunger already makes the anger. By the game's own formula, a coconut angers a calm, fed Wilson at 0.25, under the 0.35 that makes him act. At hunger 0.60 it is about 0.52.

**Beat 16.** The spec sets the raft's stake at 0.55. My estimate for a half-built hut is 0.41. After a meal the bands weigh almost the same (about 0.81 to 0.96 against 0.96), and effort on the way to an ambition counts only 0.4. The raft's first step then wins **62% to 73%** of choices between the two. In addition, a goal of the ambition does not fade (needs design, section 4), while the hut's interest does.

### What makes it a recognisable story without a script

Script nothing and fix no order. Give each beat a cause that the viewer can see.

| Need | Rule (general, by trait) | Owner |
|---|---|---|
| **A need shows before it acts** | entering a band opens a short moment: the need's sign, then a look around. Data on the need: `"sign": "belly"`. Any need, any being | `AttentionStore`; the band is `DriveState`'s |
| **He decides in view** | the balloon of the look-around shows the end of the chosen plan (food), then the first act's thing (palm) | presentation of the plan; no new state |
| **Feelings and needs meet on one act** | `confronted:<thing>` is a condition, met by any act that sends a blow to it | emotion want; `EmotionStore` unchanged |
| **Feelings end for a reason** | a met emotion want halves that emotion; relief above a size halves anger and frustration | `EmotionStore`, in appraisal |
| **Relief opens a pause** | a large relief with no need above 0.45 opens a contemplation moment. It is not an option competing with the hut | `AttentionStore` |
| **Dreams start dormant** | an ambition is `adopted`, and its works `waiting`, while another work is active and has a step he can take. Waiting works are offered in thought, not in the draw | `ProjectStore` |
| **The pause reveals, it does not invent** | the raft is born from what he lived (wood afloat, wreck, a theme); the sea pause is where it is shown | `ThemeStore`, as the needs design says |
| **He returns to the same work** | after the meal and the pause, the last active work keeps its thread | see C1 |

**How reliable, as targets to measure** (starting values, not results):

| Measure | Target |
|---|---|
| Hunger during a work → sign → food → back to the *same* work within 180 s | 80% or more |
| A laden palm within 15 m chosen for hunger, when he knows it | 25% to 50% |
| Hit on the head, given a shake | 25% to 45% (unchanged) |
| The next act on what hit him also serves the need, given a hit while hungry | 60% or more |
| A pause after a large relief | 50% or more |
| The active work still first, a day after the raft is born | 80% or more of work choices |

With mid values (0.4 x 0.42 x 0.6 x 0.83), the whole coconut episode comes in about 8% of hunger episodes. That is right for a story: **the frame is common and the accident is rare.** To show it to someone, start from a valid prepared state (hut half built, hunger 0.54, laden palm near, stone beside it). That is an ordinary fixture, not a script.

## 3. Can one planner and one currency work?

Yes, with the fixes above. More dangers:

### C1 (S1). Nothing holds a plan together between acts

Only the first act is chosen and plans are stored by nobody. After each act he draws again. At 60% a draw, four steps in a row happen 13% of the time. He will pick up a handle, wander off and put it down. Memory v2 had a remedy (a *thread*: the end on his mind, dropped after 300 s, two failures, or when the need calms). The spec replaces that section and does not carry it over.

**Fix.** One small record, `pursuit = {end condition, source key, since, failures}`, in `CurrentIntentionStore`. It adds a bounded bonus to any first act that serves the same end. It expires as memory v2 says.

### C2 (S1). "One act, two wants" does not hold under today's merge

The spec relies on the merge for "a fetch that feeds him and fills the pantry adds both". But `DecisionCore` merges by *intention plus bindings*, and fetches are hidden steps inside it. "Eat this coconut" and "store this coconut" are different candidates, and both contain the same fetch. Nothing adds up. One coconut also cannot be both eaten and stored.

Story 3, the answer to "does the long term lose to hunger?", rests on that "eat and keep" candidate.

Also, "the same condition from two sources counts once" is false today: facts are unique per *term and key*, and the source is the term. A goal and curiosity wanting the same thing count twice.

**Fix.** Make the shared first act a candidate of its own (`take coconut`), with the reasons of every plan it starts, each with its own condition and amount. Two plans may share it only if it serves both (two coconuts, or one act that truly does both). Key facts by condition across terms, and keep the strongest.

### C3 (S1). Impatience and interest pull opposite ways

`SiteProjectProgressService`: after 300 s without a part, interest fades by 1/1200 a second. At 0.25 the work is shelved, at 0 it is **abandoned**, 1,500 s after the last part (a day is 960 s). Impatience rises 0.25 a waking day.

| Seconds without progress | Interest part | Impatience part | Sum |
|---|---|---|---|
| 300 | 0.35 | 0.01 | 0.37 |
| 768 (one waking day) | 0.21 | 0.04 | 0.25 |
| 1,200 | 0.09 | 0.06 | 0.15 |
| 1,500 | 0 (abandoned) | 0.07 | - |

**Fix.** One number, `interest`, with one curve: a short rise when he is fed and idle, then a decline, then a visible giving up. Do not add impatience as a second state. This needs owner decision 2.

### C4 (S2). Starving and dominating

- **The spec's own check says the dream dominates.** The goal takes 52% of the time, where the needs design wants 8% to 18% for dreams. The model called "today-like" already gives 35% to 39%. The caveat is honest, but this is the main result of the check, not a detail.
- **"Top 12 wants by stake" starves curiosity.** Goal requirements sit near 0.4 to 0.7. Curiosity is at most 0.35 before its factors. **Fix:** quotas by source (needs 4, goals 4, curiosity 2, emotion and suggestion 2).
- **The urgent guard blocks the cure.** At need 0.80, goal reasons count only on acts that *relieve* the need. Finishing a rain catcher while parched does not relieve thirst yet. **Fix:** exempt goals whose `answers` is the pressing need and whose remaining steps fit within a time bound, when no direct relief is known.
- **A band weight is quoted at the edge of its use.** "At pressure 0.72 a band-4 want still weighs 0.46" is a need of 0.80, exactly where the guard closes.
- **Rungs are not mentioned.** A candidate also carries a rung (routine to whim), and "new" acts are closed below a reach of 0.40. Say which rung a plan's first act has. If it is the act's own, a goal cannot make a strange act happen. If it is routine, goals bypass caution.

### C5 (S1). Uncertainty and false beliefs enter only halfway

- **Good:** a wrong line gives a wrong plan.
- **Leak:** "a requirement is a state of the world, however it came about" (3.6). Then a plank that the sea leaves on the site satisfies his goal before he sees it. `AGENTS.md` keeps World truth and belief apart. **Fix:** a requirement is met when he *believes* it is. Today's `ProjectInstance.met` ("requirements he last knew to be met") is the right model.
- **Where things are** is missing from the product. A coconut seen two days ago is not certain. Include the location belief's confidence.
- **Independence.** Multiplying steps that share one doubt ("is this flint?") punishes twice. Price a shared cue once.
- **Investigating a gap never gets cheaper.** `V x looks fit x 0.6` has no term for what he has already tried. He tugs at every vine. **Fix:** multiply by what trying would teach (1 - firmness of the relevant line).

### C6 (S2). No way to wait or to look ahead

No operator means "wait until", and no want means "this will be lost". So he cannot hold a fish until the tide returns, lift baskets before high water, or reinforce a wall before the storm. `safe_from:crab` appears in stories but no row of the want table states it.

**Fix.** One want source, *expected loss*: lines of the form "occurrence → takes what lies there", multiplied by the value of the thing. And one operator, *wait*, allowed only with a believed time and a bound. Build it with the tide, not before.

## 4. Two mechanisms, or two owners

| # | Overlap | Severity | Resolution |
|---|---|---|---|
| O1 | Impatience against interest fading (C3) | S1 | one curve |
| O2 | "Want" already means something: `AgendaWant`, stored, at most three, in canon. The spec's wants are derived and "stored by nobody" | S2 | call the new one `Motive` |
| O3 | Six things bring him back: suspended intention, agenda wants, line of thought, on his mind, shelved goals, impatience | S1 | keep the suspended slot (threats), `pursuit` (C1) and the goal record. Measure, then drop agenda wants or the thread |
| O4 | **Storm damage twice.** `environmental_responses` and `relation_failures` already tear covers and drop parts in a storm. The gust does it again, with other guards | S1 | the gust replaces the sudden half; wear stays slow. One guard for all losses |
| O5 | Repetition. Memory v2 *lowers* the feeling with repetition, and a fall or a discovery has a floor of 0. The comedy table *raises* it x1.4 the third time | S1 | do not multiply surprise. The third time is a different appraisal: the same culprit spoils the same aim again, so anger or laughter grows while surprise falls |
| O6 | Liking: `pleases` lines, `AssociationStore`, `HabitStore` | S2 | lines for kinds, association for one individual, habit only for time and place |
| O7 | Animal trust: small lines, and `ActorRelationshipStore` with its affinity | S2 | affinity is the record for Wilson; lines are for places and food |
| O8 | Three names for timed world events: `HappeningStore`, `OccurrenceStore`, weather progression; and `mussel_tide` beside the tide | S3 | occurrences own the tide clock, and the mussel renewal reads it |
| O9 | Idea of a goal: `ProjectIdeaStore`, `idea_from`, themes, milestone | S2 | `ProjectIdeaStore` is not mentioned in the spec. Say whether themes feed it or replace it |

**Repetition cannot happen on the present clock.** The window is 600 s. The needs design allows at most one theft from a store per 600 s, and `ATTACHED_EVERY` is 600 s for installed parts. A third raid "in ten minutes" cannot come from the pantry, so story 3's day 5 cannot happen as told. Count over about two days, or by the last few meetings with that culprit.

## 5. Re-classification of 40 situations

**Sample:** every fourth line (A4, A8 … A80, B4 … B80), so that I did not pick. Same criterion as the author. One reader, nothing run.

| # | Author | Mine | Why |
|---|---|---|---|
| A4 | yes | **partly** | the rope is not in the tie (P4) |
| A8 | yes | **partly** | he throws the bottle; no motive brings him back daily to check on something expected |
| A12 | no | no | |
| A16 | yes | yes | |
| A20 | yes | **partly** | rope identity (P4); counting what was lost is excluded elsewhere by the author |
| A24 | yes | yes | |
| A28 | yes | yes | |
| A32 | partly | partly | |
| A36 | yes | **partly** | nothing says that a netted being cannot move or act |
| A40 | partly | partly | |
| A44 | yes | yes | |
| A48 | yes | yes | |
| A52 | yes | yes | |
| A56 | partly | partly | |
| A60 | yes | **partly** | "until the tide returns" needs waiting (C6) |
| A64 | no | no | |
| A68 | yes | yes | |
| A72 | partly | partly | |
| A76 | yes | **partly** | stones that mark the way are signs with meaning, excluded for B56 |
| A80 | no | no | |
| B4 | yes | yes | |
| B8 | yes | yes | needs `each` for a wide pile (P9) |
| B12 | yes | **partly** | the gull lands; "stays still so as not to disturb it" has no motive |
| B16 | yes | yes | |
| B20 | partly | partly | there is also no moon |
| B24 | yes | yes | |
| B28 | yes | yes | |
| B32 | yes | yes | needs a low-water occurrence |
| B36 | yes | **partly** | an occurrence cannot be seen or chased (P8) |
| B40 | yes | yes | |
| B44 | partly | partly | |
| B48 | partly | partly | |
| B52 | yes | yes | |
| B56 | partly | partly | |
| B60 | yes | yes | |
| B64 | yes | yes | |
| B68 | yes | yes | as long as the water is never poured (P5) |
| B72 | yes | yes | |
| B76 | yes | **partly** | shade and hot sand belong to the ground (P8); an animal's home is fixed content |
| B80 | yes | yes | |

**Result:** yes 20, partly 17, no 3 (author: 29, 8, 3). Nine of 29 "yes" fall, 31%. Applied to the 132, that gives about 91 yes, with a 95% range of 67 to 109.

**Outside the sample, where the author's own rule is applied unevenly** (all marked yes; I would say partly):

| # | Against |
|---|---|
| A15 (offering to a bird) | A77, where an offering is only a care want |
| A11, A57 (hole, sand tower) | B13, where digging does not fit |
| A18 (boat on the horizon) | the boat "only sends", so it cannot be seen |
| A58 (lifts things before the tide) | anticipation (C6) |
| B6 (marker stones) | B56 |
| B59 (crabs march under a full moon) | no moon, and no following in line |
| B66 (misses the friendly bird) | B44, where missing an absence does not fit |

P4, P5, P8 and C6 recover most of these. That is why they come first.

## 6. Performance and migration

### Performance, measured again

The 216 ms the spec quotes dates from 2026-12-25, before the day, work and interaction blocks. Today, with `tools/step_cost/measure_step_cost.gd`, one run each, seed 1, no rendering, on this machine with other programs open:

| Case | Things | Beliefs | Steps | Mean per step |
|---|---|---|---|---|
| Study island | 51 | 345 | 120 | 39 ms |
| First island | 73 | 331 | 120 | 42 ms |
| First island, longer | 76 | 542 | 1,000 | **55 ms** |
| First island, things x3 | 214 | 692 | 120 | 102 ms |
| First island, things x5 | 354 | 1,107 | 120 | 123 ms |

The budget is 125 ms a step at 4x, and drawing must fit in it too. The x3 and x5 packs are copies I made outside the repository.

- **Better than 216 ms, still no room.** Cost grows with what he *believes* and with time lived, so a short measurement flatters.
- **The planner estimate is for the wrong size.** 5,000 look-ups is memory v2's figure for one set of wanted lines (12 x 12 x 12 x 3). The spec adds 12 wants and keeps the figure. Without sharing, that is about 62,000. **Fix:** plan once over conditions, not once per want, and keep a work counter with a limit.
- **The cache would hardly ever hold.** It expires on "a known thing changes", and animals and sight change things all the time. Cache the *shape* (which acts lead to which condition) by lines and kinds. Recompute values at each decision.
- **Sunshine and nightfall** fire every 30 s over every exposed thing, while the spec says a scan happens "only when one fires". Use the existing per-second exposures, which are spread over ten groups.

### Migration: where it stalls

| # | Problem | Severity |
|---|---|---|
| M1 | **Step 5 needs steps 6 and 7.** The gull and Gerald are `opportunity`: "wants + the planner at depth 1", with memory lines. Only the crab could ship | S1 |
| M2 | **The game's main source is missing from the plan.** The spec converts `DriveCandidateSource` and `BelievedOpportunityCandidateSource`, which I found used only by the frozen old scene and tests. The running game uses `ExperienceCandidateSource` (1,011 lines), plus site projects, explore, cover and leisure | S1 |
| M3 | **Step 2 is not "same behaviour".** The queue is first in, first out. The spec delivers by (due, key). With two blows waiting, order and draws change. Keep arrival order as the tie-break | S2 |
| M4 | **"Shadow and live agree on need-only cases" will fail for good reasons**: the discount goes from 0.8 to 0.9 and chains appear. Compare one-act plans exactly, and the rest as distributions | S2 |
| M5 | **Wind arrives (4) before he can answer it (8).** For several steps the game only takes things away | S2 |
| M6 | **The riskiest idea comes sixth**, after bodies, weather and animals, and its first story needs step 8 | S1 |
| M7 | About seven save changes, each refusing old saves. Group them | S3 |
| M8 | Animals must not use Wilson's decision counter (`RunRandomState.decision_number`), or a gull's choice would change his draws. Give each being its own keyed stream | S2 |

### A smaller first slice: the owner's scene

**Slice A, headless, no new World system and no save change.**

- **Scope.** Motives from hunger, thirst, anger and one goal (the hut), and the AND/OR planner. Existing things only: palm, coconut, stone, hut parts, sea.
- **Where.** In shadow beside `ExperienceCandidateSource`, over about 30 prepared states and 20 seeds, with the existing decision map tools. Then live behind a switch.
- **Passes when:**

| Check | Threshold |
|---|---|
| One-act plans give today's worth | equal to 1e-6 |
| Hungry, laden palm near, no loose food: first act is a step to food | 70% or more |
| Hit by a coconut while hungry: a blow that may open it beats a kick | 60% or more |
| Half-built hut: after eating, the next work is the hut | 80% or more |
| A goal raises an otherwise ignored small act | at least three times its share without the goal |
| A hopeless requirement stops being tried | within one day |
| A false line is acted on, then revised | at most three vain tries |
| A goal's share of waking time over 5 days | 8% to 25% |
| Time with a need at 0.80 or more | no more than 0.5 points over today |
| Planner work, worst decision, 76 and 214 things | a counted limit, and under 5 ms here |

- **Stop rule.** If the share of time or the return to the hut cannot be met by changing at most three numbers, the single currency is wrong. Nothing else has been built on it.

**Then:**

| Slice | Contents |
|---|---|
| **B. The scene on screen** | need signs, the pause after relief, anger that ends, dormant ambition, birth of the raft from something seen |
| **C. Things that hold** | P4 and P5 shapes, `with`, `relate`. Clothes line and one gust together, so the loss comes with its answer |
| **Performance** | before D |
| **D. Crab, then gull** | reactions first, remembered places next |
| **E. The rest** | memory v2, tide, themes, fire |

Memory v2 can wait for E because today's ledger already holds `gives:` and `feels:` lines. I agree with the author's "planner first".

## 7. What to cut

| Cut | Why | Instead |
|---|---|---|
| Lightning, sun through glass | one situation each, and the second scans every exposed thing | later, as data |
| `opportunity` minds with needs, emotions, lines and habits for gull and parrot | five stores for animals judged by what they do on screen | reaction list, hunger timer, three remembered places |
| Intensity table x1.0, x1.15, x1.4, x0.7 | a script of the joke, and it fights surprise (O5) | appraise the repeated culprit |
| Impatience as its own state | O1 | one interest curve |
| State bands that override derived numbers (rust, wet weight) | derived traits are computed once from parts. Overriding them touches every reader | add it when a rule cannot do the job with `state` |
| Eight wind directions | only smoke and drift use it, and neither exists yet | with fire |
| Depth limit *and* cycle limit *and* queue cap | once per origin (fixed by P6) and the cap are enough | log the depth |
| Milestone as a rule of its own | a large moment can simply add enough to a theme to cross 0.6 | one path to a birth |
| Three evaluators for every visible step | 60 runs for a round of 20 | one contrarian per step, three per slice |

**Keep as it is:** one receiver plus `with` (option A), no fire spread, guards on losses, warnings before harm, `cause_seen`, separate owners, works instead of free relations, no starting knowledge, no mod work.

## 8. Verified and assumed

**Verified in code or data:**

- the merge key and facts per term; rungs; band formula; `MAX_FETCHES`; the agenda want;
- interest fading, shelving and abandonment; the projects' requirements;
- queue order, ten slow groups, and `_entity` being null for Wilson;
- `quantity` on entities; fields of `ActorRuntimeState` and `WilsonBodyState`;
- which candidate sources the running game builds; who uses the two named by the spec;
- storm wear and part failure data; knock chance; emotion responses by act; anger by agent and distress; snapshot version 32.

**Measured:** the step costs of section 6 (single runs, noisy machine) and the counts of section 2 (six seeds, one profile, text traces). Hits were counted by distinct times of "pain (hurt)" about a coconut or a hanging thing. They include those brought down by kicks.

**Calculated, not simulated:** draw shares, the hut and raft comparison (assumed effort 0.05 for the hut and 0.04 for the raft), the strike and kick comparison, the interest table, the 8% episode, and the range for the 160.

**Assumed or not checked:**

- that the sample of 40 represents the 160; the two lists differ in style, and my reading is also one reader's;
- that nothing in the six lives was special to the explorer profile or to the high starting needs of the tool;
- the performance of a planner, which nobody has built;
- the blueprint beyond its interaction, goal, animal, motivation and part of its performance models;
- the experience gate beyond its README and the start of its example.
