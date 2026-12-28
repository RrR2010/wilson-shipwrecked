# Gap analysis: system model blueprint vs `main`, and 160 expected situations

> **Status: OPEN, advisory, docs only.** Read on 2026-12-27/28 from `main` at `b08973f` (after PR 271 and PR 272) and the blueprint branch `docs/system-model-blueprint` at `462226e` (PR 273). Nothing was run: every claim about behaviour comes from reading code and data.

## 0. Resumo em português

- **Situações (160):** 12 já acontecem, 17 cabem no formato atual (falta regra ou conteúdo), 131 não cabem.
- **O que mais trava:** bicho que não reage a nada, e regra que não sabe **onde** a coisa está. Depois, o que depende de decisão do Wilson e o mundo como causa (vento, maré, noite).
- **Menor mudança nas regras:** a regra passa a ver **um segundo participante e a relação entre eles** (em cima, dentro, preso, segurado) e pode fazer ou desfazer essa relação; e o mundo passa a mandar estímulos de uma vez só (rajada, maré). Sozinha, libera 19 situações por inteiro e a parte do mundo de 32.
- **O salto vem com os bichos reagindo:** somando isso, 51 por inteiro e 76 na parte do mundo.
- **Duas especificações para a mesma coisa:** regra de interação, efeitos, memória, objetivos, emoção, contemplação e escolha de ação (seção 1.2).
- **Para decidir:** as perguntas da seção 4.

## 1. Blueprint areas against `main`

**exists** = a working owner in the running game. **partial** = part of it, or narrower. **unwired** = domain code and tests, not composed into the game. **missing** = nothing found. "Conflict" means the blueprint and the code or a design disagree.

### 1.1 By area

| Area | State | Evidence on `main` | Note |
|---|---|---|---|
| System architecture | partial | `src/application/simulation/simulation_orchestrator.gd` | One orchestrator, typed owners. Conflict: two decision paths still in the tree (`decision_core.gd` and the frozen `decision_router.gd`) |
| Semantic vocabulary | partial | `src/domain/composition/trait_schema.gd`, `content/core_composition.json` | Forms, materials, states, affordances exist; no process or sensory-quality vocabulary beyond smell |
| Content definition | exists | `src/infrastructure/content_loading/content_pack_loader.gd`, `content/catalogue.json` | Typed, validated on load |
| Content packs and modding | partial | `content_pack_loader.gd` (`base` lists) | A pack extends a base; I found no manifest, override policy or save compatibility by pack |
| World state | exists | `src/domain/world/entity_store.gd`, `world_relation_store.gd`, `default_world_command_port.gd` | |
| Physical and spatial | partial | `src/infrastructure/spatial/godot_motion_adapter.gd`, `src/domain/world/coming_down.gd` | Places and points; falls and rolls are drawn, not simulated; things do not collide with things |
| Process | partial | `content/core_composition.json` (state axes), `src/domain/world/growth_advance_service.gd`, `dynamic_process_advance_service.gd` | Rot, wet, ripen, growth, refill. No combustion, infestation or healing |
| Causality and scheduling | partial | `src/domain/world/interaction_reactor.gd`, `stimulus_store.gd` | One chain link per step, 32 blows per step, saved. No causal-depth record or delayed consequence |
| Simulation orchestration | exists | `simulation_orchestrator.gd`, `semantic_due_scheduler.gd` | |
| Performance and fidelity | partial | `semantic_due_scheduler.gd`, `src/domain/core/work_meter.gd` | Cadence and counters; slow states in 10 groups. No fidelity levels |
| Sensory and perception | partial | `coarse_sight_perception_source.gd`, `smell_perception_source.gd`, `perception_access_resolver.gd` | Sight and smell. Catalogue events declare vision; I found no hearing resolver |
| Perception and evidence | exists | `src/domain/cognition/perception_service.gd`, `perceptual_evidence.gd` | Observer-relative |
| Cognition and memory | partial | `belief_store.gd`, `episode_store.gd`, `experience_ledger.gd`, `hunch_table.gd`, `habit_store.gd` | Memory v2 would replace part of this (1.2) |
| Appraisal and emotion | exists | `emotion_appraisal_service.gd`, `felt_equation.gd`, `content/catalogue.json` (`emotions`) | |
| Learning and personality | partial | `belief_learning_service.gd`, `suspicion_service.gd`, `src/domain/cognition/trait_profile.gd`, `content/wilson_profiles.json` | No skill growth |
| Needs and drives | partial | `content/core_needs.json` | hunger, thirst, energy, comfort, stimulation. No injury, temperature or company |
| Motivation and valuation | exists | `decision_core.gd`, `worth_candidate.gd`, `worth_reason.gd` | |
| Goals, ambitions, works | partial | `src/domain/projects/project_definition.gd`, `site_project_progress_service.gd` | Six building projects; no abstract goal or ambition |
| Curiosity and leisure | partial | `leisure_candidate_source.gd`, `explore_candidate_source.gd`, `boredom_service.gd` | |
| Attention and salience | exists | `attention_service.gd`, `attention_store.gd` | |
| Director and opportunity | unwired | `src/domain/director/director_opportunity_service.gd` | Persisted and tested, not composed |
| Decision and intention | exists | `decision_core.gd`, `current_intention_store.gd` | |
| Agenda and continuity | exists | `agenda_policy.gd`, `interrupted_intention_resume_coordinator.gd` | |
| Player interaction | unwired | `player_intervention_service.gd`, `src/domain/player/player_suggestion_service.gd` | Tests only. The stats panel and menu are views, not intervention |
| Experience design, fun, quality gate, LLM review | partial | `src/infrastructure/presentation/stats/run_rhythm.gd`, `docs/design-reviews/engine-evaluator/evaluate.py` | Run metrics and a paper evaluator; no gate in the workflow |
| Presentation and engine | exists | `src/infrastructure/presentation/diorama/diorama.gd`, `sound/sound_stage.gd` | |
| Interaction model | partial | `interaction_rule_definition.gd`, `interaction_reactor.gd`, `content/core_composition.json` (57 rules) | Conflict: one receiver, no other roles (1.2) |
| Effect model | partial | `effect_definition.gd` | 10 operations carried out; `relate`, `create`, `change_body` declared only |
| Animal behaviour | partial | `actor_act_service.gd`, `content/catalogue.json` (`actors`) | Timed acts and fleeing. Conflict: an older reactive path (`actor_behavior_rule.gd`) is used only by `tools/living_simulation/living_simulation.gd` |
| Persistence | exists | `src/infrastructure/persistence/run_save_service.gd`, `simulation_owner_sections.gd` | |
| Validation and diagnostics | partial | `tests/headless/director_player_state_test.gd` and about 300 test scripts, `src/domain/composition/interaction_matrix.gd` | Flags for silent acts and dead rules |
| Scenario generation, pre-engine strategy | missing | only hand-written scenarios | No scenario grammar or generator |
| Agent workflow | exists (process) | `docs/WORKFLOW.md`, `docs/AGENT_TASK_PROTOCOL.md` | Blueprint protocol overlaps these |

### 1.2 Two specifications for the same thing

| Subject | Blueprint | 2026-12-27 design | Code today | Where they differ |
|---|---|---|---|---|
| Interaction rule | `INTERACTION_MODEL.md` | `2026-12-27-interaction-rules-design.md` | `interaction_rule_definition.gd` | Blueprint: many roles, trigger families, priority, cooldown. Design and code: act or stimulus + one receiver, group and chance |
| Effects | `EFFECT_MODEL.md` | rules design §2 | `effect_definition.gd` | Blueprint families include body conditions and processes; design has a short list of one-off body facts |
| What may occur to him | `DECISION_AND_INTENTION_MODEL.md`, `MOTIVATION_AND_VALUATION_MODEL.md` | `2026-12-27-interaction-experience-memory-engine-design.md` §2 | `decision_core.gd`, `experience_candidate_source.gd` | Design fixes can / looks fit / occurs with numbers; blueprint stays generic |
| Emotion | `APPRAISAL_AND_EMOTION_MODEL.md` | engine design §3 and §4 | `felt_equation.gd` | Compatible; the numbers live only in the design and code |
| Memory and learning | `COGNITION_AND_MEMORY_MODEL.md` §5, `LEARNING_AND_PERSONALITY_MODEL.md` | `2026-12-27-memory-v2-design.md` | `experience_ledger.gd`, `hunch_table.gd` | Blueprint: working, episodic, semantic, associative, procedural. v2: one "act to effect" line with weighted cues. The mapping is not written |
| Goals | `GOAL_AND_AMBITION_MODEL.md` | `2026-12-27-needs-ambition-and-works-design.md` §4 | `project_definition.gd` | Same shape (meaning, requirements, trial, effects); design has closed word lists, blueprint keeps `ProjectStore` until a reviewed migration |
| Needs | `NEEDS_AND_DRIVES_MODEL.md` | needs design §2 | `content/core_needs.json` | Design adds `company` and `expression`; blueprint asks for evidence before a new bar |
| Contemplation | `COGNITION_AND_MEMORY_MODEL.md` §11 | `2026-12-27-contemplation-design.md` | none found | Design defines four thoughts and one new state ("on his mind") |

The blueprint says conflicts are decisions to resolve and that it must not become a permanent parallel specification. Today it is one for the rows above.

## 2. The 160 situations

**Criterion.** The class judges the link *cause → effect in the world*, plus Wilson only where the situation is mostly his behaviour (`MIND`).

- **J** already happens (the core of it; details and jokes may be missing).
- **R** fits today's format: a rule, act, state axis, entity or number is missing, all data.
- **N** does not fit: needs code. The codes say what is missing; a line needs **all** its codes.

Totals: **J 12, R 17, N 131**. The classification is my reading, one pass, not tested in the game.

### 2.1 Gaps by type

"Alone" counts N situations whose only missing code is that one. "World side" also counts those that additionally need `MIND`.

| Code | What is missing | Situations needing it | Alone | World side |
|---|---|---|---|---|
| `ANIM` | Animals react to nothing: acts run on a timer; no habit, home, body; cannot take held or hanging things | 52 | 10 | 17 |
| `PLACE` | A rule cannot ask or change where a thing is (in, on, under, touching, tied, carried) | 51 | 8 | 11 |
| `MIND` | Needs a plan, rite, belief, speech or goal of Wilson; decision and memory work, not rule format | 50 | 3 | - |
| `HAP` | A world happening (wind, tide, wave, night, sun, lightning) cannot act once on a thing | 41 | 0 | 3 |
| `SPREAD` | A state cannot act on a neighbour or holder (fire, heat, smoke, foul water) | 25 | 1 | 4 |
| `NEW` | Nothing brings a new thing or substance into being (`create` is declared, not carried out) | 18 | 0 | 1 |
| `BODY` | No lasting injury, illness or temperature on Wilson or anyone | 8 | 1 | 1 |
| `PART2` | A rule sees only the receiver, not the source, tool, surface or second thing | 8 | 1 | 1 |
| `LATE` | No consequence later in time unless a state of the same thing carries it | 7 | 0 | 0 |
| `COUNT` | Rules cannot count repetitions or amounts | 6 | 0 | 2 |
| `TRAIT` | A state cannot change size, weight, edge or strength of a thing | 6 | 2 | 3 |
| `STOCK` | A rule cannot move, leak or take a stored amount (water, food) | 3 | 0 | 1 |

Adding one type at a time, always the one that completes most (cumulative N situations completed, of 131): `ANIM` 10 → `PLACE` 33 → `MIND` 49 → `HAP` 72 → `SPREAD` 83 → `NEW` 98 → `BODY` 104 → `LATE` 111 → `PART2` 117 → `TRAIT` 123 → `COUNT` 128 → `STOCK` 131.

### 2.2 A. Wilson and things

- A1 · **R** · knife slips on coconut: strike can already miss; add a slip outcome. Staring at the blade is MIND
- A2 · **R** · rain puts fire out: burn state + rain exposure as data; fire content missing
- A3 · **N** · `ANIM PLACE` · gull trapped in basket escapes; basket ends on his head
- A4 · **N** · `PLACE` · rope breaks mid-haul; no bundle relation to break or retie
- A5 · **N** · `HAP PLACE ANIM MIND` · stacking stones as a tide gauge; crab climbs
- A6 · **N** · `HAP PLACE MIND` · tide cuts the path; improvised raft
- A7 · **N** · `HAP PLACE` · wind takes the sail into the tide pool
- A8 · **N** · `LATE HAP MIND` · bottle thrown to sea; daily return to the rock
- A9 · **N** · `ANIM PLACE MIND` · crab raids the shell bowl; bowl kept inside itself
- A10 · **J** · storm wears the cover, the part gives way, he rebuilds it; no preventive reinforcement
- A11 · **N** · `NEW MIND` · digs a hole, talks to it
- A12 · **N** · `SPREAD NEW MIND` · roof on fire, knocks it down to save the rest
- A13 · **J** · balance on head slips, round coconut rolls; the watching crab is not modelled
- A14 · **N** · `PART2 SPREAD MIND` · turbid spring, strain through cloth, boil
- A15 · **N** · `ANIM MIND` · offering to a bird that carries it off
- A16 · **J** · glass breaks, sharp piece cuts; dressing and gathering shards is MIND
- A17 · **N** · `PLACE` · heavy stone on a box blocks opening it
- A18 · **N** · `HAP NEW SPREAD MIND` · boat on the horizon, smoke signal
- A19 · **N** · `TRAIT PART2` · husk leaks; wax changes what it holds
- A20 · **N** · `STOCK PLACE MIND` · rope snaps with full bucket; counts lost water
- A21 · **N** · `ANIM MIND` · sees the thief in a shell mirror, pretends not to
- A22 · **N** · `HAP PLACE MIND` · floor floods; belongings raised on a platform
- A23 · **N** · `ANIM MIND` · crab taps a reply; he imitates it
- A24 · **N** · `NEW SPREAD` · carries an ember in a husk
- A25 · **N** · `PLACE` · cloth stuck in a corked bottle
- A26 · **R** · plank cracks under load (damp boards already give way); add a cracked state. Tying and marking is MIND
- A27 · **N** · `PLACE` · improvised rod; shell drops into the water
- A28 · **J** · hunger makes him eat what he knows; nothing forbids trying the unknown
- A29 · **J** · gull snatches loose edible food; anger, chase
- A30 · **N** · `BODY LATE MIND` · wound gets infected; aloe treatment
- A31 · **N** · `PLACE MIND` · swing falls, hangs upside down
- A32 · **N** · `COUNT STOCK MIND` · measures the well and rations
- A33 · **N** · `HAP PLACE MIND` · wave takes a row of shells
- A34 · **N** · `MIND` · storm exists; lying low holding a rope is behaviour
- A35 · **R** · urchin is new content; sharp-prick rule and gesture exist
- A36 · **N** · `ANIM PLACE` · bird tangled in net, cut free
- A37 · **N** · `HAP PLACE SPREAD` · hat blown into fire and used to beat it out
- A38 · **R** · cover already keeps rain off, wood stays dry; fire lighting is content
- A39 · **N** · `ANIM PLACE` · crab grips the stick inside the bowl
- A40 · **N** · `COUNT SPREAD MIND` · food inventory; rotten coconut as compost (rot exists)
- A41 · **N** · `NEW HAP MIND` · test boat sinks
- A42 · **R** · tools already shatter on recoil, but chopping sends no recoil; add the emission
- A43 · **N** · `SPREAD NEW` · wood bursts into sparks in the fire
- A44 · **N** · `ANIM SPREAD MIND` · fish dropped by a gull, smoked
- A45 · **N** · `HAP MIND` · tide takes the statue's head
- A46 · **N** · `HAP BODY SPREAD` · night cold, leaves and fire warmth
- A47 · **N** · `PLACE` · hammock poles collapse, net on his head
- A48 · **N** · `HAP NEW` · lightning on a palm; replanting
- A49 · **N** · `ANIM MIND` · bird perches on him, he freezes
- A50 · **N** · `ANIM PLACE` · crab steals through the window
- A51 · **R** · shell lid splits into plates he can reuse
- A52 · **N** · `STOCK MIND` · refills a husk at the spring at night
- A53 · **N** · `SPREAD NEW` · straw torch burns the hand holding it
- A54 · **N** · `MIND` · sorts wreckage into tool, shelter, junk
- A55 · **N** · `HAP PLACE ANIM` · wind wraps him in the net
- A56 · **N** · `HAP SPREAD` · wind turns smoke into the shelter
- A57 · **N** · `NEW ANIM MIND` · sand tower, crab knocks it down
- A58 · **N** · `HAP MIND` · tide reaches belongings at dawn
- A59 · **R** · taking is supported; the gull only wants edible things, widen its acts
- A60 · **N** · `HAP PLACE ANIM` · big fish held until the tide returns
- A61 · **N** · `ANIM MIND` · bird whistles back at his speech
- A62 · **N** · `PLACE MIND` · clothes line as a storm guide
- A63 · **N** · `MIND` · sail used as towel then sail; complaint
- A64 · **N** · `PLACE PART2 MIND` · shim a table leg, test with water
- A65 · **N** · `ANIM PLACE` · crab sits on the dropped sticks
- A66 · **N** · `SPREAD NEW MIND` · smothers a smoky fire with green leaves
- A67 · **N** · `HAP PLACE` · sea carries cooling coconuts away
- A68 · **N** · `SPREAD MIND` · air drying exists; drying by the fire and turning does not
- A69 · **N** · `NEW PLACE` · shell spoon sinks in soup
- A70 · **J** · rain and storm wear the cover until the part gives way; he rebuilds (cumulative, not one gust)
- A71 · **N** · `PLACE` · bamboo bridge slips into the pool
- A72 · **N** · `PLACE MIND` · old note, kept in a box, answered
- A73 · **N** · `SPREAD NEW` · whole coconut explodes on the fire
- A74 · **N** · `BODY NEW MIND` · salt deficiency; harvesting crystals
- A75 · **N** · `ANIM PLACE` · crab adopts a shell hat as a house
- A76 · **N** · `SPREAD MIND` · lantern and stone markers in the dark
- A77 · **N** · `ANIM PLACE` · lasso on a gull that pulls him over
- A78 · **N** · `COUNT MIND` · second failed build, then an inventory and a plan
- A79 · **N** · `HAP COUNT MIND` · named stones, wave takes three, funeral
- A80 · **N** · `COUNT MIND` · end-of-day tally written on a stone

### 2.3 B. The living island

- B1 · **N** · `PART2` · rolling husk clinks a bottle: no thing-to-thing collision
- B2 · **N** · `TRAIT PLACE` · wet rope shrinks and the knot tightens
- B3 · **N** · `HAP PLACE` · wind takes the hat into the pool
- B4 · **N** · `ANIM PLACE` · crab drags the sail into its burrow
- B5 · **N** · `ANIM LATE` · rain fills the husk (exists); the gull coming back does not
- B6 · **N** · `HAP PLACE` · tide takes marker stones
- B7 · **N** · `HAP COUNT MIND` · bottle washes back twice; suspicion
- B8 · **N** · `PLACE` · theft topples a shell pile
- B9 · **N** · `HAP ANIM BODY` · hot sand; crab shades itself
- B10 · **R** · damp wood: a new state axis with a band that makes the support fail later
- B11 · **R** · crab damages cord: animal act data; fishing is missing content
- B12 · **N** · `ANIM PLACE` · gull sleeps on his head
- B13 · **N** · `HAP PART2` · storm fells a palm into the spring
- B14 · **N** · `SPREAD NEW` · spark sets the thatch alight
- B15 · **N** · `ANIM PLACE` · bottle walks with a crab inside
- B16 · **N** · `ANIM` · animals cannot take fruit still hanging
- B17 · **N** · `HAP SPREAD` · smoke follows him
- B18 · **N** · `HAP NEW PART2` · glass focuses the sun on straw
- B19 · **N** · `ANIM` · animals cannot take what he holds (code, not data)
- B20 · **N** · `HAP SPREAD ANIM` · moonless night, animals drawn to the light
- B21 · **N** · `LATE HAP` · branch drifts and returns with barnacles
- B22 · **N** · `PLACE` · fish escapes through a torn net
- B23 · **N** · `ANIM PLACE` · crab walks around inside the hat
- B24 · **R** · rain already soaks wood; no ignition without fire content
- B25 · **J** · coconut falls, knocks him, pain; checking the sky later is learned caution
- B26 · **N** · `ANIM SPREAD` · smoke draws a gull that then guards a nest
- B27 · **N** · `ANIM PART2` · crab digging tilts the shelter
- B28 · **N** · `HAP ANIM` · wind blows a bird to the window
- B29 · **R** · hammer shatters a shell: add hurt to the doer on that rule
- B30 · **N** · `HAP PLACE` · tide floats the rope into a fishing line
- B31 · **N** · `ANIM PLACE MIND` · snake moves into the folded sail
- B32 · **N** · `HAP PLACE` · fish stranded and dried at low tide
- B33 · **J** · glass may survive a blow (toughness margin); his irritation is not appraised
- B34 · **N** · `ANIM PLACE` · crab moves into the bucket
- B35 · **N** · `SPREAD PLACE BODY` · rotten fruit fouls the fresh water
- B36 · **N** · `HAP MIND` · chases a rainbow
- B37 · **N** · `HAP PLACE` · over-cut palm falls in the next wind
- B38 · **N** · `ANIM` · gull drops a fish to crack it
- B39 · **N** · `SPREAD NEW` · fire runs through the straw and blocks a path
- B40 · **N** · `SPREAD MIND` · husk cracks by the fire into a bowl (become exists)
- B41 · **N** · `ANIM` · crab courts a coil of rope
- B42 · **R** · crab already eats loose food; bait on a hook is missing content
- B43 · **N** · `TRAIT` · sun stretches ropes and shrinks the sail
- B44 · **N** · `ANIM MIND` · the gull's absence is missed as a rain sign
- B45 · **N** · `TRAIT PART2` · wet sail weighs more and cracks the mast
- B46 · **N** · `ANIM PLACE` · crab refuses to trade shell houses
- B47 · **N** · `HAP ANIM LATE` · tide floats eggs; gull stays away a month
- B48 · **N** · `ANIM PLACE MIND` · fish eats the peel and "owes him"
- B49 · **R** · soaked cloth gives off a smell: add it to the moisture band
- B50 · **N** · `ANIM` · animals cannot reach hanging food
- B51 · **N** · `ANIM MIND` · bird sings at dawn on the boat
- B52 · **J** · exposed food gets rained on and rots sooner; sleeping outside is MIND
- B53 · **N** · `TRAIT MIND` · rust dulls the knife; sharpening
- B54 · **N** · `ANIM` · crab rides his foot
- B55 · **J** · drought stops the spring refilling; rationing is MIND
- B56 · **N** · `HAP NEW MIND` · tide erases tally marks
- B57 · **N** · `ANIM` · crab comes out on hearing a clink
- B58 · **N** · `ANIM SPREAD` · animal digging muddies the spring
- B59 · **N** · `HAP ANIM MIND` · crabs march under the full moon
- B60 · **N** · `BODY NEW` · fire dies at night, wakes cold
- B61 · **N** · `HAP PLACE` · log works loose, raft drifts off
- B62 · **N** · `ANIM PLACE` · gull stores a fish on the roof
- B63 · **N** · `BODY` · wet wood (exists); real cold does not
- B64 · **N** · `ANIM PLACE` · crab sleeps in the net
- B65 · **N** · `SPREAD` · sail scorched by being near the fire
- B66 · **N** · `ANIM` · gull eats another bird's eggs; friend leaves
- B67 · **N** · `HAP ANIM PLACE` · tide takes a sandal; crab sleeps in it
- B68 · **N** · `SPREAD BODY LATE` · leaf fouls the bucket, sick for days
- B69 · **N** · `HAP LATE MIND` · bottle returns with a reply
- B70 · **N** · `ANIM` · flips a crab; it follows him
- B71 · **J** · storm wears the awning until it falls (cumulative)
- B72 · **R** · sun cracks the husk (state and become); eating with it is MIND
- B73 · **N** · `TRAIT` · whetstone cracks in rain (splittable); blunt knife is not
- B74 · **N** · `ANIM HAP` · animal gnaws the raft rope at night
- B75 · **N** · `ANIM` · fish leaps onto his head
- B76 · **N** · `HAP ANIM` · storm strips the palm, crab relocates
- B77 · **N** · `HAP PLACE` · waves bring the tied stone back
- B78 · **R** · Gerald already takes installed parts; a gull act doing so is data
- B79 · **R** · a cyclone is a stronger weather and damage rate, both data
- B80 · **J** · gull eats loose food left in the sun

## 3. Smallest change to the rule format

### 3.1 Recommendation: "who and where", and the world as a cause

Today a rule is: one stimulus, one receiver (form, material, size, state, stock), effects on that receiver, body effects on whoever did the act. Change three things:

1. **A second participant by relation.** An optional clause such as `"with": {"relation": "on_top_of", "is": {...traits}}`, asked at delivery like `state` and `stock` are. Covers source, container, surface, holder.
2. **Effects that move a relation.** Carry out `relate`, and let `unrelate` undo more than `parts` (put on, take off, drop into, tie, carry away). `move` already exists for distance.
3. **Occurrences.** Weather or day phase sends a one-off stimulus to exposed things (gust, high water, dusk), delivered through the queue the reactor already saves.

Completes 19 N situations alone; 32 counting the world side of those that also need `MIND`. Almost all of that comes from `PLACE` and `HAP` (17 and 29); seeing a second thing beyond its relation (`PART2`) adds little.

**It asks to refactor:**

| Piece | Change |
|---|---|
| `interaction_rule_definition.gd` | parse and validate the clause; specificity counts it |
| `interaction_reactor.gd` | evaluate it beside `_in_state`; carry out the two operations through the World command port; deliver occurrences |
| `effect_definition.gd` | add `relate` to the carried-out list; widen the `unrelate` check |
| `stimulus_definition.gd` | a once stimulus that the world may send |
| `composition_content_rules.gd`, `interaction_matrix.gd` | validate and show the new condition as "may" |
| `DOMAIN_CATALOGS.md`, `DOMAIN_OPERATIONS.md` | canon for §18 and §15 |

Save: relations and waiting stimuli are already persisted; an occurrence with its own timer would need one field and a snapshot version.

### 3.2 Then: animals that react

A larger change, and it is not the rule format: let an actor act be set off by a stimulus or an event, not only by `every`, and let content say it may take held or hanging things. The shape in `actor_behavior_rule.gd` (stimulus, mode, destination, relationship) is a starting point. With 3.1 this completes 51 N situations (76 world side). Animals alone would reach 20 on the world side, places alone 14.

### 3.3 What can wait

| Later | Why |
|---|---|
| `SPREAD`, then `NEW` | Fire is the main user and is already planned (needs design §5.1: it does not spread). With `SPREAD`: 58 (88 world side) |
| `BODY`, `LATE`, `PART2` beyond relations | Few situations each |
| `COUNT`, `TRAIT`, `STOCK` | Fewest; several can be faked with a state axis |
| `MIND` | Belongs to A3, memory v2, goals and contemplation, not to rules |
| Blueprint priority, cooldown, provenance, general resolution pipeline | No situation here asked for them |

## 4. Open questions (the designs do not decide)

1. May an occurrence (gust, tide) take or break what Wilson built while nobody watches? The one-costly-mishap-a-day limit in the rules design covers only rare outcomes.
2. Are tide and wind weather states, or their own occurrences with their own clock?
3. Should animals answer the same rules as things, or keep a separate behaviour policy? `ANIMAL_BEHAVIOR_MODEL.md` asks for shared contracts but not one engine.
4. When something happens to Wilson that he did not do (a fish, a splash, a gust), may a rule's body effect reach him? Today only falls, blows and the rain exposure do.
5. Are a platform, a trap or a clothes line projects with slots, or free relations he may make?
6. Which rule specification is canon: the blueprint's many roles or the design's act and receiver?
7. How do memory v2 lines map onto the blueprint's memory families?
8. Which of the 160 are wanted? The list invites marking favourites and striking lines, and none is marked, so all weigh the same here.

## 5. Verified and assumed

**Verified by reading `main`:** the rule, effect and stimulus formats and the reactor; the 57 composition rules, stimuli, effects and affordances; actions, resolutions, event emissions, actors, projects, weather, renewals, growth, needs, emotions; what animals may take (`actor_act_service.gd`, `_may_take` and `_reach`); that Director and player services are composed nowhere outside tests and bootstrap or persistence.

**Assumed, or only partly read:**

- Nothing was executed; "J" means the path exists in code and data.
- That a building project offers a fallen part again (A10, A70, B71) is inferred from the project code, not seen.
- Several area states rest on file names and header comments, not the whole file.
- Blueprint and design documents were read in part: interaction, effect, rules and engine in full; the others by responsibility and rules, or by section.
- Counts assume each situation's codes are right; they are one reader's judgement.
