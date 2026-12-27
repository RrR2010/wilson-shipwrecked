# Content pack: Wreck (kit `wreck`)

Status: OPEN

13 objects, 4 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `break wreck_hull`.
- Actions not in the catalogue yet (designed waves): `put_in`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:shiny`.

## Objects

### Anchor (1)

```json
{"id": "ship_lantern", "name_pt": "lanterna de navio", "kit": "wreck", "layer": "anchor", "parts": [{"role": "body", "form": "box", "material": "brass", "size": "M"}, {"role": "glass", "form": "sphere", "material": "glass", "size": "S", "joined_to": "body"}, {"role": "wick", "form": "cord", "material": "fiber", "size": "S", "within": "body"}], "properties": {"colour": "verdigris"}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}, {"how": "drift", "from_day": 3, "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["need:stimulation", "act:look_closer", "work:lookout_mast"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "Passa um tempo fazendo caretas no vidro, até a careta de um pássaro aparecer atrás da dele.", "model": {"new": "gaiola redonda de latão com globo de vidro e alça"}, "first_meeting_pt": "Um latão esverdeado meio enterrado. Sacode, não ouve nada, encosta o rosto no vidro e se assusta com o próprio nariz."}
```

### Role (5)

```json
{"id": "ship_kettle", "name_pt": "caldeirão de bordo", "kit": "wreck", "layer": "role", "parts": [{"role": "body", "form": "bowl", "material": "iron", "size": "M"}, {"role": "handle", "form": "hook", "material": "iron", "size": "S", "joined_to": "body"}], "properties": {"colour": "rust", "sound": "gong"}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}, {"how": "drift", "from_day": 4, "places": ["beach"]}], "changed_by": ["gerald_hides_thing"], "used_for": ["store", "act:set_out"], "wanted_by": [], "at_once": 1, "situation_pt": "Gerald toma banho no caldeirão antes de ele ser estreado.", "model": {"new": "panela funda de ferro com alça de gancho"}}
{"id": "salvage_trunk", "name_pt": "baú de salvados", "kit": "wreck", "layer": "role", "parts": [{"role": "body", "form": "box", "material": "wood", "size": "L"}, {"role": "lid", "form": "plate", "material": "wood", "size": "M", "joined_to": "body"}, {"role": "hasp", "form": "hook", "material": "iron", "size": "S", "joined_to": "body"}], "properties": {"colour": "faded_blue"}, "arrives": [{"how": "drift", "from_day": 2, "places": ["beach"]}], "changed_by": ["box_cracks", "rain_wets"], "used_for": ["store", "work:pantry"], "wanted_by": [], "at_once": 1, "situation_pt": "Guarda o jantar no baú, fecha com pompa e senta em cima para o caso de o jantar tentar fugir.", "model": {"new": "baú azul desbotado com fecho de ferro"}}
{"id": "buoyant_cask", "name_pt": "barril estanque", "kit": "wreck", "layer": "role", "parts": [{"role": "body", "form": "tube", "material": "wood", "size": "M", "closed": true}], "properties": {"colour": "black", "sound": "hollow"}, "arrives": [{"how": "drift", "from_day": 3, "places": ["beach"]}], "changed_by": ["rain_wets", "gerald_hides_thing"], "used_for": ["work:captain_lounge", "need:stimulation"], "wanted_by": [], "at_once": 3, "situation_pt": "Sobe no barril para mostrar equilíbrio a ninguém; ninguém viu a queda, exceto o caranguejo.", "model": {"new": "barrilzinho com dois aros"}}
{"id": "iron_hook", "name_pt": "gancho de ferro", "kit": "wreck", "layer": "role", "parts": [{"role": "body", "form": "hook", "material": "iron", "size": "S"}], "properties": {"colour": "rust"}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}], "changed_by": ["gerald_takes_thing"], "used_for": ["act:take", "tool:strike"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Pendura o gancho no cinto, se sente um capitão e passa o dia preso em tudo.", "model": {"new": "gancho curvo enferrujado"}}
{"id": "rattling_crate", "name_pt": "caixote que chocalha", "kit": "wreck", "layer": "role", "parts": [{"role": "body", "form": "box", "material": "wood", "size": "M", "closed": true}, {"role": "charm", "form": "sphere", "material": "brass", "size": "S", "within": "body"}], "properties": {"colour": "dark", "sound": "rattle"}, "arrives": [{"how": "drift", "from_day": 5, "places": ["beach"]}], "changed_by": ["box_cracks"], "used_for": ["need:stimulation", "work:gerald_table"], "wanted_by": [], "at_once": 1, "situation_pt": "Passa o dia imaginando ouro; quando quebra, é um guizo. Ele guarda o guizo como se fosse ouro.", "model": {"reuse": "crate", "surface": "mais escuro, com marca pintada"}}
```

### Variation (7)

```json
{"id": "waxed_rag", "name_pt": "trapo encerado", "kit": "wreck", "layer": "variation", "like": "blanket_scrap", "parts": [{"role": "body", "form": "sheet", "material": "cloth", "size": "S"}], "properties": {"colour": "faded_yellow", "texture": "waxed"}, "arrives": [{"how": "comes_from", "act": "break", "of": "crate"}, {"how": "drift", "places": ["beach"]}], "changed_by": ["rain_wets", "air_dries"], "used_for": ["work:campfire", "work:signal_pyre"], "wanted_by": ["gerald"], "at_once": 5, "situation_pt": "Guarda o trapo no bolso para o dia do fogo; o dia do fogo chega e ele está assoando o nariz com ele.", "model": {"reuse": "blanket_scrap", "surface": "amarelado, lustroso"}}
{"id": "torn_sail", "name_pt": "vela rasgada", "kit": "wreck", "layer": "variation", "like": "sailcloth", "parts": [{"role": "body", "form": "sheet", "material": "cloth", "size": "M"}], "properties": {"colour": "bleached"}, "arrives": [{"how": "drift", "from_day": 4, "places": ["beach"]}], "changed_by": ["rain_wets", "storm_tears_cover"], "used_for": ["work:hammock", "work:raft"], "wanted_by": [], "at_once": 3, "situation_pt": "Estende a vela como toldo, o vento a enche e ele atravessa a praia agarrado a ela.", "model": {"reuse": "sailcloth", "surface": "desbotada, bordas em franja"}}
{"id": "rubber_boot", "name_pt": "bota de borracha", "kit": "wreck", "layer": "variation", "like": "old_boot", "parts": [{"role": "body", "form": "bowl", "material": "rubber", "size": "M"}], "properties": {"colour": "black"}, "arrives": [{"how": "drift", "from_day": 2, "places": ["beach"]}], "changed_by": ["light_things_go_flying"], "used_for": ["store", "work:drip_basin"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Usa a bota de balde; Gerald usa a bota de casa.", "model": {"reuse": "old_boot", "surface": "borracha preta"}}
{"id": "brass_buckle", "name_pt": "fivela de latão", "kit": "wreck", "layer": "variation", "like": "old_coin", "parts": [{"role": "body", "form": "plate", "material": "brass", "size": "S"}], "properties": {"colour": "gold"}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}, {"how": "placed", "from_day": 4, "places": ["beach"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["work:lookout_mast", "work:raft"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Prega a fivela no mastro com cerimônia; Gerald assiste, espera o fim e leva.", "model": {"reuse": "old_coin", "surface": "oval com pino"}}
{"id": "glass_marble", "name_pt": "bolinha de gude", "kit": "wreck", "layer": "variation", "like": "leather_ball", "parts": [{"role": "body", "form": "sphere", "material": "glass", "size": "S"}], "properties": {"colour": "sea_green"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["brittle_shatters", "dropped_round_things_roll"], "used_for": ["work:pin_lane", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Rola a bolinha para o caranguejo, o caranguejo devolve, e a partida dura até escurecer.", "model": {"reuse": "leather_ball", "surface": "vidro verde-mar"}}
{"id": "brass_cup", "name_pt": "caneca de latão", "kit": "wreck", "layer": "variation", "like": "husk_cup", "parts": [{"role": "body", "form": "bowl", "material": "brass", "size": "S"}], "properties": {"colour": "bronze", "hydration_relief": 0.15}, "adds": [{"capability": "drinkable", "reason": "caneca de beber"}], "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}], "changed_by": ["gerald_takes_thing"], "used_for": ["need:thirst", "work:captain_lounge"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Levanta o dedo mindinho para beber água de chuva.", "model": {"reuse": "husk_cup", "surface": "latão amassado"}}
{"id": "rope_coil", "name_pt": "rolo de cabo", "kit": "wreck", "layer": "variation", "like": "rope", "parts": [{"role": "body", "form": "cord", "material": "fiber", "size": "L"}], "properties": {}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}, {"how": "drift", "from_day": 2, "places": ["beach"]}], "changed_by": ["rain_wets", "worn_part_gives_way"], "used_for": ["work:raft", "work:cliff_ladder"], "wanted_by": [], "at_once": 2, "situation_pt": "Tenta desenrolar o cabo e termina enrolado nele, pedindo calma a si mesmo.", "model": {"reuse": "rope", "surface": "grosso, em rolo"}}
```

## Works

### pantry: despensa de salvados (wave B5)

Unlocks: Estoque de 30; acaba com o medo da fome. (next: `cistern`)
Essential parts: 8. Candidates per slot: posts 16, walls 16, roof 9, latch 14, bin 33, sign 24.

```json
{"id": "pantry", "name_pt": "despensa de salvados", "kit": "wreck", "scale": "major", "function": [{"does": "keeps", "room": 30}, {"does": "covers"}], "meaning": "plenty", "answers": "stock", "structure": "frame", "site": {"near": "camp"}, "slots": [{"id": "posts", "role": "support", "count": 3, "needs": {"capability": "structural_member"}}, {"id": "walls", "role": "wall", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "roof", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "latch", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}}, {"id": "bin", "role": "vessel", "count": 1, "needs": {"capability": "container"}}, {"id": "sign", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["posts"], ["walls", "roof"], ["latch", "bin"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}, {"action": "put_in", "event": "stored"}], "idea_from": ["snatched"], "undone_by": ["storm_tears_cover", "gerald_takes_thing", "gull_pecks_food"], "next": "cistern", "situation_pt": "Fecha a despensa, confere a tranca, confere de novo, e a gaivota assiste anotando.", "model": {"template": "frame", "new": "caixote alto com telhado de vela"}}
```

### lookout_mast: mastro de vigia (wave A3)

Unlocks: Sinal para o mar (caminho de partir); passo antes da jangada. (next: `raft`)
Essential parts: 6. Candidates per slot: pole 16, rigging 14, flag 9, shine 24.

```json
{"id": "lookout_mast", "name_pt": "mastro de vigia", "kit": "wreck", "scale": "major", "function": [{"does": "marks"}], "meaning": "leaving", "structure": "stake", "site": {"near": "shore"}, "slots": [{"id": "pole", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "rigging", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "flag", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "shine", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}}], "stages": [["pole"], ["rigging"], ["flag", "shine"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["took_it_in"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "raft", "situation_pt": "Hasteia o trapo para o horizonte; a única resposta é um pássaro que pousa no topo e assume o posto.", "model": {"template": "stake", "new": "mastro alto com trapo e brilho"}}
```

### captain_lounge: sala do capitão (wave A3)

Unlocks: O luxo (banda 4); a ambição de viver bem.
Essential parts: 15. Candidates per slot: floor 16, posts 16, roof 9, ties 14, seat 16, cups 33, finery 24.

```json
{"id": "captain_lounge", "name_pt": "sala do capitão", "kit": "wreck", "scale": "dream", "function": [{"does": "seats"}, {"does": "covers"}, {"does": "rests", "factor": 0.3}], "meaning": "safety", "band": 4, "answers": "comfort", "structure": "platform", "site": {"near": "camp"}, "slots": [{"id": "floor", "role": "support", "count": 4, "needs": {"capability": "structural_member"}}, {"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "roof", "role": "covering", "count": 2, "needs": {"capability": "covering"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "seat", "role": "seat", "count": 1, "needs": {"capability": "sittable"}}, {"id": "cups", "role": "vessel", "count": 2, "needs": {"capability": "container"}}, {"id": "finery", "role": "decoration", "count": 2, "needs": {"looks": "shiny"}}], "stages": [["floor"], ["posts", "roof", "ties"], ["seat", "cups"], ["finery"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}, {"action": "spread", "event": "spread_out"}], "idea_from": ["rested", "admired"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "situation_pt": "Senta na poltrona, cruza as pernas, levanta a caneca para visitas imaginárias, e uma visita de verdade caga no telhado.", "model": {"template": "platform", "new": "estrado coberto com poltrona e brilhos"}}
```

### hammock: rede de dormir (wave A2)

Unlocks: Sono melhor; sobra mais dia para o resto. (next: `captain_lounge`)
Essential parts: 5. Candidates per slot: posts 16, bed 9, ties 14.

```json
{"id": "hammock", "name_pt": "rede de dormir", "kit": "wreck", "scale": "minor", "function": [{"does": "rests", "factor": 0.25}], "meaning": "safety", "answers": "energy", "structure": "lashing", "site": {"near": "camp"}, "slots": [{"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "bed", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}], "stages": [["posts"], ["bed", "ties"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "spread", "event": "spread_out"}], "idea_from": ["rested", "rain_wets"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "captain_lounge", "situation_pt": "Deita com um suspiro de rei, a rede vira e ele acorda de bruços olhando o caranguejo.", "model": {"template": "lashing", "new": "pano pendurado entre duas estacas"}}
```

## Feats

```json
{"id": "unravel_crate", "type": "unravel", "about": {"object": "rattling_crate"}, "slots": [], "meaning": "mastery"}
```

## Problem and surprise

- **Problem.** Salt spray in the pantry: a pantry near the shore saves walking but wets the food (`damp_food_rots_sooner`); near camp it keeps longer. No new rule, only site choice.
- **Surprise.** The rattling crate (`rattling_crate`): he imagines gold for days; inside there is one brass jingle.
