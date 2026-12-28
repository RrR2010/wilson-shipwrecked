Status: OPEN

# Interaction core and actor mind core: one specification

- **Date:** 2026-12-28. **Base:** `main` at `b08973f`; blueprint `docs/system-model-blueprint` (PR 273); [gap analysis](2026-12-27-interaction-gap-analysis.md) (PR 274).
- **Nature:** design only. No code, content or canonical file changed. Every number is a starting point; the numbers of section 4 come from a throwaway paper model, not from the game.
- **Rule of precedence:** the base is the format the game already has, extended. The blueprint is direction. Where this document and a 2026-12-27 design disagree, this document says so.
- **Reuses:** [interaction rules](2026-12-27-interaction-rules-design.md), [experience engine](2026-12-27-interaction-experience-memory-engine-design.md), [memory v2](2026-12-27-memory-v2-design.md), [needs, ambition and works](2026-12-27-needs-ambition-and-works-design.md), [contemplation](2026-12-27-contemplation-design.md).

<!-- PARA-O-OPERADOR -->

## 1. The whole in one page

```text
INTERACTION CORE (World)                         MIND CORE (one per being that has one)

acts ─┐                                          senses ─> evidence ─> memory (lines, episodes, places)
occurrences ─┤─> stimulus ─> rules ─> effects       │                        │
processes ───┘   (queue: depth,       │            body, needs, emotion, goals, attention
                  delay, origin)      │                        │  wants (derived, never stored)
                       ^              v                        v
                       └──── state bands, emits      planner (backwards from a want)
                                      │                        │ candidates with reasons
                            events + body facts ──> perception │
                                                     decision: today's two questions
                                                               │
                                                             act ──> back to the World
```

Three ideas hold it together.

1. **Anything that acts sends a stimulus.** A hand, a claw, a falling coconut, the tide and a burning log speak the same language, and one reactor answers all of them.
2. **Anything that can be acted on is a participant.** Things and beings alike are made of parts and materials, so a rule about soft, wet or heavy covers Wilson, a crab and a cloth.
3. **Anything that wants something states it the same way.** A need, a feeling, a doubt, a goal and an ambition each name a condition and what it is worth. One planner works backwards from that condition. Their state stays with separate owners.

### What exists on `main` and what this adds

| Piece | On `main` today | This spec |
|---|---|---|
| Rule | stimulus + one receiver (traits, state, stock), chance, rare; 57 rules | up to two more participants, effects on any of them |
| Stimulus | from acts, exposure, state bands; queue, 32 a step | origin, depth, delay, cycle limit |
| World causes | rain, dry air, passing time | wind gusts, tide, night, sun, lightning |
| Body | `wilson` effects on whoever did the act | every being has a body; lasting states on it |
| Animals | 4 actors, timed acts, flee | species as a set of mind pieces |
| Decision | terms, rungs, two questions, merge of reasons | same core; reasons come from one want projection and one planner |
| Goals | project record with requirements, goal pull | goals, ambitions, impatience, discovery |
| Memory | ledger, hunches, beliefs, episodes, habits | memory v2 lines as the planner's operators |

## 2. Interaction core

### 2.1 Participants and relations

| Participant | What it is | Example | Changes it go through |
|---|---|---|---|
| Thing | entity with parts | coconut, palm, husk, sail, spring, crate | World commands (today) |
| Being | entity or Wilson **with a body** | Wilson, crab, gull, Gerald | World commands on its body |
| Occurrence | a happening of the world, lives for one stimulus or a few seconds | gust, high water, dusk, lightning | none: it only sends |
| Process | a state of a thing that keeps sending | burning, rotting, smoking | state change (today) |

Occurrences and processes are **sources**, never receivers. There is no `World` participant: every stimulus names what sent it, so a cause can always be shown.

**Relations** keep today's list (`held_by`, `carried_by`, `attached_to`, `inside`, `on_top_of`, `hangs_from`, `at_place`) plus one: **`tied_to`** (traits `bound`, `touches`, `seen_with_other_end`), which holds a thing against gust, tide and theft. A being may be the subject of `inside`, `on_top_of` and `hangs_from` (a gull in a basket, a crab on his foot, Wilson upside down in a failed swing).

| Item | Value |
|---|---|
| Owner | World: `EntityStore`, `WorldRelationStore` |
| In | World commands: create, move, relate, unrelate, change state |
| Out | read ports (`WorldQuery`), semantic change sets |
| Cost | relation lookups by subject and object are already indexed by the reactor |
| Save | relations are persisted; `tied_to` needs no new format |
| Code | `core_relations.json` +1; bodies for beings (2.6) |

### 2.2 Rules: today's format, extended

Every new key is optional, so the 57 rules stay valid and behave the same.

| Key | Today | Added |
|---|---|---|
| `stimulus`, `receiver`, `compare`, `group`, `chance`, `rare` | exist | unchanged |
| `with` | none | up to **two** other participants, each named by `as` |
| `effects[].on` | always the receiver | any name bound by the rule; default the receiver |
| `body` | `wilson` (the doer) | `[{on, effect, amount}]` on any being; `wilson` stays as short for `on: doer` |

A `with` clause is one of five, a closed list:

| Clause | Binds | Example |
|---|---|---|
| `{"as": "source", "is": {...}}` | what sent the stimulus | the tool, the falling stone, the fire |
| `{"as": "doer", "is": {...}}` | who acted | a crab's claw as against a hand |
| `{"as": "x", "related": "on_top_of", "end": "below"\|"above", "is": {...}}` | what the receiver is on, or what is on it | what a heavy stone presses |
| `{"as": "x", "none": "tied_to"}` | nothing: asks that no such relation exists | loose cloth |
| `{"as": "x", "near": 2.0, "is": {...}}` | the nearest match within metres | glass beside straw |

Binding is deterministic: candidates in stable key order, the first that fits. A clause that finds nothing means the rule does not fit.

```json
{"id": "gust_takes_loose_cloth", "stimulus": "gust",
 "receiver": {"form": {"axis": "flat"}, "derived": {"bend": {"min": 0.35}}},
 "with": [{"as": "knot", "none": "tied_to"}],
 "compare": {"strength": "stimulus.strength", "against": "receiver.density"},
 "effects": [{"effect": "unrelate", "relation": "hangs_from"}, {"effect": "blow_away"}]}

{"id": "weight_keeps_the_lid", "stimulus": "lift_lid",
 "receiver": {"form": {"id": "box"}},
 "with": [{"as": "load", "related": "on_top_of", "end": "above", "is": {"derived": {"weight": {"min": 4}}}}],
 "effects": [{"effect": "stay_shut"}], "body": [{"on": "doer", "effect": "startle", "amount": 0.1}]}

{"id": "stack_comes_down", "stimulus": "taken_from_under",
 "receiver": {"size": {"max": "M"}},
 "with": [{"as": "above", "related": "on_top_of", "end": "above"}],
 "effects": [{"effect": "unrelate", "on": "above", "relation": "on_top_of"}, {"effect": "drop", "on": "above"}]}

{"id": "sun_through_glass_lights_straw", "stimulus": "sunlight",
 "receiver": {"derived": {"tinder": true}, "state": {"moisture": ["dry"]}},
 "with": [{"as": "lens", "near": 0.3, "is": {"material": {"id": "glass"}}}],
 "chance": 0.02,
 "effects": [{"effect": "catch_fire"}]}

{"id": "coconut_on_a_crab", "stimulus": "fall",
 "receiver": {"material": {"id": "shell"}, "size": {"max": "S"}},
 "with": [{"as": "source", "is": {"derived": {"weight": {"min": 0.8}}}}],
 "body": [{"on": "receiver", "effect": "hurt", "amount": 0.1}, {"on": "receiver", "effect": "startle", "amount": 0.8}]}
```

**Several rules** follow today's order: different groups all apply; one group, the most specific (each `with` clause counts as one check); effects that end or transform the thing run last.

| Item | Value |
|---|---|
| Owner | content (immutable); `InteractionReactor` reads it |
| In | a stimulus + read ports |
| Out | effect proposals, body facts, events |
| Cost | rules are indexed by stimulus today. `related` and `none` are one indexed lookup; `near` is a spatial query, allowed only on stimuli marked `once` |
| Save | nothing |
| Code | `interaction_rule_definition.gd` (parse, validate, specificity), `interaction_reactor.gd` (bind before `_in_state`), `composition_content_rules.gd`, `interaction_matrix.gd` |

**Options for the format.** (A) `with` clauses on today's rule: one format, 57 rules untouched. (B) a second rule kind for two-thing interactions: simpler parser, two places to look. (C) the blueprint's full role system with priority and cooldown: most general, rewrites every rule. **Recommended: A.** None of the 160 situations needs more than two extra participants.

### 2.3 Effects

| Operation | Today | Change |
|---|---|---|
| `change_state`, `transfer`, `emit`, `remove`, `split`, `become`, `let_fall`, `move`, `strike_back` | carried out | `move` also sends `impact` to what it runs into (thing against thing) |
| `unrelate` | only `parts` | any relation of the list |
| `relate` | declared, not carried out | carried out: `{relation, to: <name>}` |
| `create` | declared, not carried out | carried out: `{object, count, at: beside\|in\|hand}` |
| `change_body` | declared, not carried out | replaced by `body` entries (2.2) and state axes on bodies (2.6) |

```json
{"id": "tie_around", "operation": "relate", "parameters": {"relation": "tied_to", "to": "with.post"}}
{"id": "spit_an_ember", "operation": "create", "parameters": {"object": "ember", "count": 1, "at": "beside"}, "event": "ember_flew", "perceived_by": ["look", "hear"]}
{"id": "blow_away", "operation": "move", "parameters": {"distance": 6.0}, "event": "blown_away", "event_traits": ["sudden"], "perceived_by": ["look"]}
```

**`create` is bounded:** only a catalogue object; only from a rule whose receiver gives something up (a state, a part, stock); at most `at_once` of that object on the island (the sheet field of the needs design), counted by the World.

| Item | Value |
|---|---|
| Owner | the owner of what changes; only World effects here |
| In | proposal from the reactor |
| Out | commit, events with `perceived_by`, change set |
| Cost | constant per effect |
| Save | created things are entities; `created_ordinal` for stable ids |
| Code | `effect_definition.gd` (carry out three operations), `default_world_command_port.gd` (relate, create), `coming_down.gd` (collision on the way) |

### 2.4 Stimuli, chains, delay and the limit against cycles

A stimulus today is `{stimulus, strength, source, target, doer, bindings}`. It gains three fields:

| Field | Meaning |
|---|---|
| `origin` | id of the first cause: an act execution, an occurrence, or the entry into a state band |
| `depth` | 0 for the first; a child is its parent + 1 |
| `due` | simulation time from which it may be delivered |

| Limit | Value | What happens at it |
|---|---|---|
| Links per step | one (today) | the next waits a step, so a chain can be seen |
| Stimuli per step | 32 (today) | the rest wait |
| Depth of a chain | 6 | dropped and logged |
| The same rule on the same target within one origin | once | refused: this is what breaks A → B → A |
| Waiting with `due` | 128 | the oldest harmless one is dropped and logged |

**Two kinds of "later".** Seconds: `emits` takes `after` (the branch cracks, then falls 2 s later). Hours and days: a **state axis** that changes with `passing_time` and emits on entering a band, as decay does today. Rot in a post, a wound that festers and a rope that weakens in the sun are axes, not timers. Delivery reads conditions then, so a consequence whose cause was removed does not happen.

**Counting is a state.** "The third blow" is `strain += 0.34`; the band `broken` emits. No rule counts.

**A state may change traits.** A band may override derived numbers, which covers wet rope that tightens, wet sail that weighs more and a rusty blade that cuts less:

```json
{"id": "rust", "applies_when": {"material": {"id": "iron"}}, "bands": [{"id": "bright", "from": 0}, {"id": "rusty", "from": 0.5, "adds": {"derived.sharp": -0.4}}]}
```

| Item | Value |
|---|---|
| Owner | World: `StimulusStore` |
| In | acts, occurrences, band entries, effects |
| Out | delivery in (due, stable key) order |
| Cost | bounded by the two caps; slow states keep today's 10 groups |
| Save | the queue is persisted today; + `origin`, `depth`, `due` and the fired set of origins still waiting. One snapshot version |
| Code | `stimulus_store.gd`, `interaction_reactor.gd` (`_deliver`, `_entered`), `state_axis_definition.gd` (`adds`) |

### 2.5 Processes: states that reach others

`gives_off` on a band already sends smell to an area. It gains a reach:

| `to` | Reaches | Example |
|---|---|---|
| `area` (today) | what is within the stimulus's reach, downwind when wind has a direction | smell, smoke, warmth of a fire |
| `touching` | what touches it | heat of a flame, wet cloth |
| `holder` | what contains it | a rotten fruit fouling a spring or a bucket |

```json
{"id": "fire", "bands": [
  {"id": "out", "from": 0},
  {"id": "embers", "from": 0.1, "gives_off": [{"stimulus": "heat", "to": "touching", "strength": 0.2}]},
  {"id": "burning", "from": 0.4, "gives_off": [{"stimulus": "heat", "to": "touching", "strength": 0.6}, {"stimulus": "smoke", "to": "area", "strength": 0.5}]}]}
{"id": "taint", "applies_when": {"capability": "liquid_container"}, "bands": [{"id": "clean", "from": 0}, {"id": "foul", "from": 0.5}]}
{"id": "fruit_fouls_water", "stimulus": "foulness", "receiver": {"form": {"cavity": {"min": 0.4}}, "stock": true}, "effects": [{"effect": "taint", "amount": 0.1}]}
```

**Open choice: does fire spread?** The operator accepted "fire never spreads" (needs design 5.1).

| Option | What it gives | Price |
|---|---|---|
| A. No spread (**recommended for now**) | A12, B14, B39 do not happen; the rest of fire works | none |
| B. Only to dry tinder touching it, at most one new fire per origin | the roof scare, the blocked path | a new way to lose a work; needs the guards of 2.7 |
| C. Free spread with a cap | dramatic | can wipe a camp while nobody looks |

B needs no new mechanism: one rule on `heat` with `"chance"` does it, so it can be turned on by data later.

### 2.6 Bodies

A being has a body made like a thing, so the same rules reach it.

```json
{"id": "wilson", "body": {"parts": [{"role": "body", "form": "body", "material": "skin", "size": "L"}]}}
{"id": "crab", "body": {"parts": [{"role": "shell", "form": "chunk", "material": "shell", "size": "S"}], "moves": ["walk", "dig"]}}
{"id": "gull", "body": {"parts": [{"role": "body", "form": "chunk", "material": "feather", "size": "S"}], "moves": ["walk", "fly"]}}
```

| Kind of body fact | Examples | Stored |
|---|---|---|
| Instant (today) | hurt, startle, throw_down, taste, wet touch | not stored: felt, then over |
| Lasting state | `wound`, `chill`, `sick`, `moisture` | state axes on the body, changed by `passing_time` |

```json
{"id": "wound", "applies_when": {"being": true}, "bands": [{"id": "none", "from": 0}, {"id": "cut", "from": 0.2}, {"id": "festering", "from": 0.6, "emits": [{"stimulus": "fever", "strength": 1.0}]}]}
{"id": "aloe_soothes", "stimulus": "dressed", "receiver": {"being": true}, "with": [{"as": "source", "is": {"material": {"id": "aloe"}}}], "effects": [{"effect": "heal", "amount": -0.3}]}
```

| Item | Value |
|---|---|
| Owner | World: `WilsonBodyState` for him, `ActorRuntimeState` for animals |
| In | body entries and state effects |
| Out | felt facts to the mind of that being; perceptible bands to observers |
| Cost | a handful of beings; same slow groups |
| Save | new axes on bodies; one snapshot version |
| Code | `wilson_body_state.gd`, `actor_runtime_state.gd`, `interaction_reactor.gd` (`_composition_of` accepts beings; `_feel` no longer requires the doer to be Wilson) |

Death stays where it is: only the existing lifecycle decides it, and no new effect here lowers vitality below today's limits.

### 2.7 Occurrences: wind and tide, pulled by the weather

```json
{"id": "gust", "sends": "gust", "strength": [0.3, 0.9],
 "per_day": {"clear": 0.3, "rain": 1.0, "storm": 6.0, "drought": 0.3},
 "warning": {"seconds": 8, "sign": "leaves_rustle"}, "reaches": "exposed", "picks": 3, "direction": true}

{"id": "high_water", "sends": "sea", "at_day_fraction": [0.15, 0.65],
 "height": {"clear": 0.3, "rain": 0.4, "storm": 0.8, "drought": 0.2},
 "warning": {"seconds": 20, "sign": "water_line"}, "reaches": "below_height"}

{"id": "lightning", "sends": "strike", "per_day": {"storm": 0.2}, "warning": {"seconds": 3, "sign": "flash"}, "reaches": "tallest", "picks": 1}
{"id": "sunshine", "sends": "sunlight", "while": {"weather": "clear", "phase": "day"}, "every": 30, "reaches": "exposed"}
{"id": "nightfall", "sends": "cold", "while": {"phase": "night"}, "every": 30, "reaches": "uncovered"}
```

- **Draws** are keyed by (run seed, day, occurrence, ordinal), so restore and time acceleration give the same weather and the same gusts.
- **Tide** needs a height on each ground point. Points under the water line receive `sea`; a flooded point is slow to cross.
- **Direction.** A gust or a day carries one of eight directions, used only for where smoke, smell and drifting things go.

**Guards for what he built** (operator decision: rarely, in part, with a visible cause):

| Guard | Value |
|---|---|
| Parts of a work one occurrence may break or take | 1 |
| Costly losses a game day, all causes together | 1 (the existing `costly_at`) |
| Warning before it | at least the `warning` above, on screen and audible |
| Which part | only one that is loose, worn or exposed; a part well set, tied, covered or stored holds |
| Game closed | nothing is lost |

| Item | Value |
|---|---|
| Owner | World: new `OccurrenceStore` (name avoids today's `HappeningStore`, which times how an event unfolds) |
| In | weather, day clock, run seed |
| Out | stimuli with `origin` = the occurrence; a warning event |
| Cost | a scan of exposed loose things only when one fires; `picks` bounds it |
| Save | next due time per occurrence and the one under way. One snapshot version |
| Code | new `occurrence_service.gd`, `occurrence_definition.gd`; `environment_state.gd` (direction); ground content (heights) |

### 2.8 Events: what the world tells the minds

Effects already name an event and the senses that can catch it. Two additions:

- **Cause chain.** An event keeps `origin`. Diagnostics and the presentation read it. A mind never does: it gets only what it perceived.
- **Visible cause.** Perception marks an event `cause_seen` when the same observer also perceived the source within 2 s. Blame (memory) and comedy (3.9) use it.

| Item | Value |
|---|---|
| Owner | World emits; Perception builds evidence |
| In | commits |
| Out | `WorldEvent` → `PerceptualEvidence`, per observer |
| Cost | only beings within a sense's range |
| Save | nothing new (pending events resolve within the step) |
| Code | `world_event.gd` (`origin`), `perception_access_resolver.gd` (hearing) |

