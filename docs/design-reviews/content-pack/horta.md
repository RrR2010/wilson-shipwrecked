# Content pack: Garden (kit `garden`)

Status: OPEN

12 objects, 3 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Actions not in the catalogue yet (designed waves): `feed_fire`, `strike_spark`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `cap:fuel`, `looks:earthy`, `looks:stony`.

## Objects

### Anchor (1)

```json
{"id": "black_soil", "name_pt": "monte de terra preta", "kit": "garden", "layer": "anchor", "parts": [{"role": "body", "form": "heap", "material": "earth", "size": "L"}], "properties": {"colour": "dark_brown", "texture": "crumbly"}, "arrives": [{"how": "placed", "from_day": 2, "places": ["spring_wood"]}], "changed_by": ["rain_wets", "air_dries"], "used_for": ["work:garden_bed", "act:look_closer"], "wanted_by": [], "at_once": 1, "situation_pt": "Deita de bruços na terra para saber se ela respira.", "model": {"new": "monte largo e escuro, topo remexido"}, "first_meeting_pt": "Um monte de terra escura no meio do verde. Ele cheira, enfia o dedo e decide que aquilo é uma promessa."}
```

### Role (4)

```json
{"id": "seed_heap", "name_pt": "punhado de sementes", "kit": "garden", "layer": "role", "parts": [{"role": "body", "form": "heap", "material": "husk", "size": "S"}], "properties": {"satiety": 0.1, "colour": "speckled"}, "adds": [{"capability": "edible", "reason": "sementes secas se comem, pouco"}, {"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "comes_from", "act": "split", "of": "dry_coconut"}, {"how": "placed", "from_day": 2, "places": ["grove"]}], "changed_by": ["rain_wets", "gull_pecks_food"], "used_for": ["need:hunger", "work:garden_bed"], "wanted_by": ["gull"], "at_once": 3, "situation_pt": "Prova uma semente, faz careta e planta o resto como castigo.", "model": {"new": "montinho pontilhado cor de areia"}, "cooked": {"satiety": 0.3, "colour": "golden", "name_pt": "sementes torradas"}}
{"id": "wrack_heap", "name_pt": "monte de algas", "kit": "garden", "layer": "role", "parts": [{"role": "body", "form": "heap", "material": "fiber", "size": "L"}], "properties": {"colour": "brown", "texture": "slimy"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["rain_wets"], "used_for": ["work:smudge_pit", "act:look_closer"], "wanted_by": [], "at_once": 3, "situation_pt": "Cheira a mar de três dias, e ele espalha no canteiro com orgulho de quem planta rosas.", "model": {"new": "monte marrom, úmido e brilhante"}}
{"id": "grub_log", "name_pt": "tora com larvas", "kit": "garden", "layer": "role", "parts": [{"role": "body", "form": "log", "material": "wood", "size": "M"}, {"role": "grub", "form": "chunk", "material": "meat", "size": "S", "within": "body"}], "properties": {"satiety": 0.2, "colour": "pale"}, "adds": [{"capability": "edible", "reason": "larvas saem dos furos"}], "arrives": [{"how": "grows_on", "on": "rotten_log"}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["need:hunger", "work:grub_nursery"], "wanted_by": ["gull"], "at_once": 2, "situation_pt": "Racha a tora atrás de lenha e encontra um almoço que se contorce.", "model": {"reuse": "driftwood", "surface": "cheia de furos claros"}, "cooked": {"satiety": 0.5, "colour": "golden", "name_pt": "larva assada"}}
{"id": "seed_bag", "name_pt": "saquinho de sementes", "kit": "garden", "layer": "role", "parts": [{"role": "body", "form": "sack", "material": "cloth", "size": "S"}], "properties": {"colour": "faded_red"}, "arrives": [{"how": "drift", "places": ["beach"]}, {"how": "comes_from", "act": "break", "of": "crate"}], "changed_by": ["rain_wets", "gerald_hides_thing"], "used_for": ["store", "work:pantry"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Guarda as sementes no saquinho e o saquinho some; reaparece dias depois, na caverna.", "model": {"new": "saco de pano amarrado na boca"}}
```

### Variation (7)

```json
{"id": "clay_soil", "name_pt": "monte de barro", "kit": "garden", "layer": "variation", "like": "black_soil", "parts": [{"role": "body", "form": "heap", "material": "clay", "size": "L"}], "properties": {"colour": "grey", "texture": "sticky"}, "arrives": [{"how": "placed", "from_day": 3, "places": ["spring_wood"]}], "changed_by": ["rain_wets", "air_dries"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": [], "at_once": 1, "situation_pt": "O barro gruda no pé; ele passa a tarde negociando a própria liberdade.", "model": {"reuse": "black_soil", "surface": "cinza e brilhante"}}
{"id": "soil_mound", "name_pt": "vasinho de terra", "kit": "garden", "layer": "variation", "like": "black_soil", "parts": [{"role": "body", "form": "heap", "material": "earth", "size": "S"}], "properties": {"colour": "dark_brown"}, "adds": [{"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "placed", "from_day": 3, "places": ["grove"]}], "changed_by": ["rain_wets"], "used_for": ["work:garden_bed", "act:look_closer"], "wanted_by": [], "at_once": 3, "situation_pt": "Espeta um galho num montinho e apresenta a todos como seu jardim.", "model": {"reuse": "black_soil", "surface": "pequeno e redondo"}}
{"id": "ash_heap", "name_pt": "monte de cinza", "kit": "garden", "layer": "variation", "like": "black_soil", "parts": [{"role": "body", "form": "heap", "material": "ash", "size": "S"}], "properties": {"colour": "grey"}, "adds": [{"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "made_by", "work": "campfire"}], "changed_by": ["rain_wets"], "used_for": ["work:garden_bed", "act:look_closer"], "wanted_by": [], "at_once": 3, "situation_pt": "Sopra a cinza para ver se sobrou brasa e vira um fantasma até a hora do banho.", "model": {"reuse": "black_soil", "surface": "cinza claro"}}
{"id": "green_seeds", "name_pt": "sementes verdes", "kit": "garden", "layer": "variation", "like": "seed_heap", "parts": [{"role": "body", "form": "heap", "material": "green_husk", "size": "S"}], "properties": {"colour": "green", "satiety": 0.05}, "adds": [{"capability": "edible", "reason": "comem-se verdes, mal"}, {"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "comes_from", "act": "split", "of": "green_coconut"}], "changed_by": ["green_things_ripen", "rain_wets"], "used_for": ["work:garden_bed", "need:hunger"], "wanted_by": ["gull"], "at_once": 2, "situation_pt": "Cheira para ver se já amadureceu; cheira de novo dez minutos depois, por desconfiança.", "model": {"reuse": "seed_heap", "surface": "verde e gordo"}}
{"id": "grub_twig", "name_pt": "graveto com larva", "kit": "garden", "layer": "variation", "like": "grub_log", "parts": [{"role": "body", "form": "log", "material": "wood", "size": "S"}, {"role": "grub", "form": "chunk", "material": "meat", "size": "S", "within": "body"}], "properties": {"satiety": 0.1}, "adds": [{"capability": "edible", "reason": "uma larva por graveto"}], "arrives": [{"how": "grows_on", "on": "rotten_log"}], "changed_by": ["hard_cracks"], "used_for": ["need:hunger", "work:grub_nursery"], "wanted_by": ["gull"], "at_once": 4, "situation_pt": "O graveto pula na mão dele e os dois gritam.", "model": {"reuse": "driftwood", "surface": "curto, com um furo"}}
{"id": "gourd_pail", "name_pt": "cabaça-balde", "kit": "garden", "layer": "variation", "like": "gourd", "parts": [{"role": "body", "form": "flask", "material": "husk", "size": "M"}], "properties": {"colour": "ochre", "hydration_relief": 0.3}, "adds": [{"capability": "drinkable", "reason": "guarda água de beber"}], "arrives": [{"how": "grows_on", "on": "big_palm"}, {"how": "placed", "places": ["spring_wood"]}], "changed_by": ["flask_cracks", "gerald_takes_thing"], "used_for": ["need:thirst", "store", "work:gourd_trellis"], "wanted_by": [], "at_once": 2, "situation_pt": "Enche na nascente, tropeça e volta com metade da água e toda a areia.", "model": {"reuse": "gourd", "surface": "maior, ocre"}}
{"id": "dibber", "name_pt": "furador de plantar", "kit": "garden", "layer": "variation", "like": "pole", "parts": [{"role": "body", "form": "rod", "material": "wood", "size": "S"}], "properties": {}, "arrives": [{"how": "comes_from", "act": "break", "of": "crate"}, {"how": "placed", "places": ["grove"]}], "changed_by": ["hard_cracks"], "used_for": ["act:take", "work:smudge_pit"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Faz uma fileira perfeita de buracos e esquece em quais já pôs semente.", "model": {"reuse": "stake", "surface": "curto e sujo de terra"}}
```

## Works

### garden_bed: canteiro (wave A3)

Unlocks: Comida que renasce perto do acampamento; a treliça. (next: `gourd_trellis`)
Essential parts: 7. Candidates per slot: soil 12, edge 16, mulch 15, seed 22, pot 21.

```json
{"id": "garden_bed", "name_pt": "canteiro", "kit": "garden", "scale": "major", "function": [{"does": "grows", "hosts": "seed_heap"}, {"does": "fences", "radius": 1, "whom": ["crab"]}], "meaning": "plenty", "answers": "hunger", "structure": "frame", "site": {"near": "camp"}, "slots": [{"id": "soil", "role": "fill", "count": 2, "needs": {"looks": "earthy"}}, {"id": "edge", "role": "support", "count": 3, "needs": {"capability": "structural_member"}}, {"id": "mulch", "role": "covering", "count": 1, "needs": {"capability": "keeps_off"}}, {"id": "seed", "role": "plant", "count": 1, "needs": {"capability": "edible"}}, {"id": "pot", "role": "vessel", "count": 1, "needs": {"capability": "liquid_container"}, "improves": true}], "stages": [["edge"], ["soil", "mulch"], ["seed"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "set_out", "event": "set_out_done"}], "idea_from": ["ate"], "undone_by": ["storm_tears_cover", "crab_eats"], "next": "gourd_trellis", "situation_pt": "Cerca o canteiro contra o caranguejo e percebe, do lado de dentro, o caranguejo.", "model": {"template": "frame", "new": "moldura baixa com terra escura"}}
```

### smudge_pit: braseiro de fumaça (wave B-fire)

Unlocks: Protege o canteiro e a despensa enquanto queima. (next: `pantry`)
Essential parts: 4. Candidates per slot: ring 16, fuel 71.

```json
{"id": "smudge_pit", "name_pt": "braseiro de fumaça", "kit": "garden", "scale": "minor", "function": [{"does": "burns", "room": 2}, {"does": "repels", "radius": 4, "whom": ["gull", "gerald", "crab"]}], "meaning": "safety", "answers": "stock", "structure": "pit", "site": {"near": "camp"}, "slots": [{"id": "ring", "role": "support", "count": 2, "needs": {"looks": "stony"}}, {"id": "fuel", "role": "fuel", "count": 2, "needs": {"capability": "fuel"}}], "stages": [["ring"], ["fuel"]], "knows": [{"action": "strike_spark", "event": "sparked"}, {"action": "feed_fire", "event": "fed"}], "idea_from": ["sparked", "snatched"], "undone_by": ["rain_wets", "storm_tears_cover"], "next": "pantry", "situation_pt": "Sopra a fumaça para o lado dos bichos; o vento devolve e quem foge é ele.", "model": {"template": "pit", "new": "buraco raso com pedras e fumaça"}}
```

### gourd_trellis: treliça de cabaça (wave A3)

Unlocks: Cabaças novas (mais vasilhas de água). (next: `monument`)
Essential parts: 6. Candidates per slot: posts 16, bars 16, ties 14, pot 21.

```json
{"id": "gourd_trellis", "name_pt": "treliça de cabaça", "kit": "garden", "scale": "expressive", "function": [{"does": "grows", "hosts": "gourd_pail"}, {"does": "marks"}], "meaning": "beauty", "answers": "expression", "structure": "lashing", "site": {"near": "camp"}, "slots": [{"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "bars", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "pot", "role": "decoration", "count": 1, "needs": {"capability": "liquid_container"}}], "stages": [["posts"], ["bars", "ties"], ["pot"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "drive_in", "event": "driven_in"}], "idea_from": ["ate", "admired"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "monument", "situation_pt": "A cabaça sobe a treliça e ele posa ao lado, orgulhoso como se tivesse subido junto.", "model": {"template": "lashing", "new": "grade amarrada com frutos pendurados"}}
```

## Feats

```json
{"id": "know_seeds", "type": "know", "about": {"object": "seed_heap"}, "slots": [], "meaning": "plenty"}
```

## Problem and surprise

- **Problem.** Grubs in the bed: `grub_log` and `grub_twig` near the bed invite gulls and crabs; `garden_bed` (fences) and `smudge_pit` (repels) are the answers. No new rule.
- **Surprise.** The crab sowed: seeds the crab drags away sprout after rain where Wilson did not plant them. Needs the deferred sprouting rule.
