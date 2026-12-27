# Content pack: Nesting cliff (kit `nest`)

Status: OPEN

12 objects, 3 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `gull_pecks_food food`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:shiny`.

## Objects

### Anchor (1)

```json
{"id": "cliff_nest", "name_pt": "ninho do penhasco", "kit": "nest", "layer": "anchor", "parts": [{"role": "body", "form": "bowl", "material": "fiber", "size": "L"}, {"role": "lining", "form": "sheet", "material": "feather", "size": "S", "within": "body"}, {"role": "rim", "form": "heap", "material": "earth", "size": "S", "joined_to": "body"}], "properties": {"colour": "grey_white"}, "adds": [{"capability": "edible", "reason": "os ovos estão lá dentro"}], "arrives": [{"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["storm_tears_cover"], "used_for": ["need:hunger", "act:look_closer"], "wanted_by": [], "at_once": 1, "situation_pt": "Ergue a cabeça por cima da borda para olhar e dá de cara com a dona.", "model": {"new": "tigela alta de fibra, forro de penas, pedra respingada de branco"}, "first_meeting_pt": "Sente o cheiro, vê o branco na pedra, adivinha um ninho, estica a mão e leva uma bicada."}
```

### Role (3)

```json
{"id": "nest_ladder", "name_pt": "escada de cipó", "kit": "nest", "layer": "role", "parts": [{"role": "rail", "form": "cord", "material": "fiber", "size": "L"}, {"role": "rung", "form": "rod", "material": "wood", "size": "S", "joined_to": "rail"}], "properties": {"texture": "rough"}, "arrives": [{"how": "made_by", "work": "cliff_ladder"}, {"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["rain_wets", "worn_part_gives_way"], "used_for": ["work:cliff_ladder", "act:take"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "Sobe até a metade, o degrau range e Gerald vem conferir se a escada é dele.", "model": {"new": "cordão pendente com nós e dois degraus"}}
{"id": "gull_egg", "name_pt": "ovo de gaivota", "kit": "nest", "layer": "role", "parts": [{"role": "shell", "form": "sphere", "material": "shell", "size": "S"}, {"role": "yolk", "form": "chunk", "material": "meat", "size": "S", "within": "shell"}], "properties": {"satiety": 0.35, "colour": "speckled"}, "adds": [{"capability": "edible", "reason": "quebra-se e come-se"}], "arrives": [{"how": "grows_on", "on": "cliff_nest"}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["brittle_shatters", "gerald_hides_thing"], "used_for": ["need:hunger", "act:eat"], "wanted_by": ["gerald", "gull"], "at_once": 4, "situation_pt": "Carrega dois ovos com todo o cuidado do mundo e tropeça no único coco da praia.", "model": {"reuse": "round_stone", "surface": "casca manchada"}, "cooked": {"satiety": 0.55, "colour": "white", "name_pt": "ovo cozido"}}
{"id": "bone_whistle", "name_pt": "apito de osso", "kit": "nest", "layer": "role", "parts": [{"role": "body", "form": "tube", "material": "bone", "size": "S"}, {"role": "strap", "form": "sheet", "material": "leather", "size": "S", "joined_to": "body"}], "properties": {"sound": "thin_whistle"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["hard_cracks", "gerald_takes_thing"], "used_for": ["need:stimulation", "act:take"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Ele apita, Gerald responde, ele apita mais alto; meia hora depois os dois estão roucos.", "model": {"new": "osso branco com furos e alça de couro"}}
```

### Variation (8)

```json
{"id": "gull_guano", "name_pt": "montinho de guano", "kit": "nest", "layer": "variation", "like": "black_soil", "parts": [{"role": "body", "form": "heap", "material": "earth", "size": "S"}], "properties": {"colour": "white", "texture": "sticky"}, "adds": [{"capability": "graspable", "reason": "uma pelota dura cabe na mão"}], "arrives": [{"how": "placed", "places": ["rocky_coast"]}, {"how": "comes_from", "act": "gull_pecks_food", "of": "food"}], "changed_by": ["rain_wets"], "used_for": ["work:garden_bed", "act:look_closer"], "wanted_by": [], "at_once": 5, "situation_pt": "Cai na cabeça dele no exato momento em que ele diz que está tudo sob controle.", "model": {"new": "monte branco baixo"}}
{"id": "gull_feather", "name_pt": "pena cinza", "kit": "nest", "layer": "variation", "like": "feather", "parts": [{"role": "body", "form": "sheet", "material": "feather", "size": "S"}], "properties": {"colour": "grey"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["gerald_takes_thing", "gull_pecks_food"], "used_for": ["need:stimulation", "act:take"], "wanted_by": ["gerald"], "at_once": 8, "situation_pt": "Põe a pena atrás da orelha e passa a falar com mais autoridade.", "model": {"reuse": "feather", "surface": "cinza-claro"}}
{"id": "blue_egg", "name_pt": "ovo azulado", "kit": "nest", "layer": "variation", "like": "gull_egg", "parts": [{"role": "shell", "form": "sphere", "material": "shell", "size": "S"}, {"role": "yolk", "form": "chunk", "material": "meat", "size": "S", "within": "shell"}], "properties": {"satiety": 0.35, "colour": "blue"}, "adds": [{"capability": "edible", "reason": "quebra-se e come-se"}], "arrives": [{"how": "grows_on", "on": "cliff_nest"}], "changed_by": ["brittle_shatters"], "used_for": ["need:hunger", "act:eat"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Bonito demais para comer. Admira o ovo a tarde toda e o come no jantar.", "model": {"reuse": "round_stone", "surface": "azul manchado"}}
{"id": "short_ladder", "name_pt": "escada curta", "kit": "nest", "layer": "variation", "like": "nest_ladder", "parts": [{"role": "rail", "form": "cord", "material": "fiber", "size": "M"}, {"role": "rung", "form": "rod", "material": "wood", "size": "S", "joined_to": "rail"}], "properties": {}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["rain_wets", "worn_part_gives_way"], "used_for": ["work:cliff_ladder", "act:take"], "wanted_by": [], "at_once": 2, "situation_pt": "Sobe numa pedra com a escada curta, consegue, e descobre que descer é outro assunto.", "model": {"reuse": "nest_ladder", "surface": "curta e crua"}}
{"id": "bone_flute", "name_pt": "flauta de osso", "kit": "nest", "layer": "variation", "like": "bone_whistle", "parts": [{"role": "body", "form": "tube", "material": "bone", "size": "M"}, {"role": "strap", "form": "sheet", "material": "leather", "size": "S", "joined_to": "body"}], "properties": {"sound": "three_notes"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["hard_cracks"], "used_for": ["need:stimulation", "act:take", "work:drum_circle"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "Tenta uma melodia; o único que reconhece a música é Gerald, que a estraga de propósito.", "model": {"reuse": "bone_whistle", "surface": "mais longa"}}
{"id": "ringed_pebble", "name_pt": "seixo com anel", "kit": "nest", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "stone", "size": "S"}], "properties": {"colour": "grey_ring"}, "arrives": [{"how": "drift", "places": ["beach"]}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["act:take", "tool:strike"], "wanted_by": ["gerald"], "at_once": 5, "situation_pt": "Gerald senta em cima para chocar.", "model": {"reuse": "round_stone", "surface": "cinza com anel branco"}}
{"id": "blue_bead", "name_pt": "conta azul", "kit": "nest", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "glass", "size": "S"}], "properties": {"colour": "blue"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["brittle_shatters", "gerald_takes_thing"], "used_for": ["work:gerald_table", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Gerald leva a conta e deixa no lugar um botão. O botão era da camisa dele.", "model": {"reuse": "round_stone", "surface": "vidro azul"}}
{"id": "forked_branch", "name_pt": "forquilha", "kit": "nest", "layer": "variation", "like": "stake", "parts": [{"role": "body", "form": "rod", "material": "wood", "size": "M"}], "properties": {"colour": "pale"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["work:gull_perch", "work:cliff_ladder"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Acha a forquilha perfeita e passa dez minutos usando como espada antes de usar como poste.", "model": {"reuse": "stake", "surface": "com bifurcação clara"}}
```

## Works

### gull_perch: poleiro do ninhal (wave C7)

Unlocks: A gaivota por perto: feito know_gull. (next: `gerald_table`)
Essential parts: 6. Candidates per slot: posts 16, bar 16, ties 14, lure 24.

```json
{"id": "gull_perch", "name_pt": "poleiro do ninhal", "kit": "nest", "scale": "expressive", "function": [{"does": "attracts", "radius": 6, "whom": ["gull"]}], "meaning": "company", "answers": "company", "structure": "frame", "site": {"near": "high"}, "slots": [{"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "bar", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "lure", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}}], "stages": [["posts"], ["bar", "ties"], ["lure"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["snatched"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "next": "gerald_table", "situation_pt": "Monta o poleiro para a gaivota; Gerald chega primeiro e não divide.", "model": {"template": "frame", "new": "cavalete com enfeite"}}
```

### gerald_bell: sino do ladrão (wave A3)

Unlocks: O estoque perde menos para Gerald. (next: `pantry`)
Essential parts: 3. Candidates per slot: post 16, tie 14, bell 39.

```json
{"id": "gerald_bell", "name_pt": "sino do ladrão", "kit": "nest", "scale": "minor", "function": [{"does": "repels", "radius": 3, "whom": ["gerald"]}], "meaning": "safety", "answers": "stock", "structure": "stake", "site": {"near": "store"}, "slots": [{"id": "post", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "tie", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}}, {"id": "bell", "role": "striker", "count": 1, "needs": {"capability": "receives_impact"}}], "stages": [["post"], ["tie", "bell"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["snatched"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "pantry", "situation_pt": "Gerald rouba e o sino toca; Gerald descobre que gosta do sino.", "model": {"template": "stake", "new": "estaca com vasilha pendurada"}}
```

### cliff_ladder: escada do penhasco (wave C7)

Unlocks: Alcançar os ovos sem cair. (next: `gull_perch`)
Essential parts: 7. Candidates per slot: anchors 16, rails 14, rungs 16.

```json
{"id": "cliff_ladder", "name_pt": "escada do penhasco", "kit": "nest", "scale": "major", "function": [{"does": "eases", "factor": 0.2}], "meaning": "plenty", "answers": "hunger", "structure": "lashing", "site": {"near": "high"}, "slots": [{"id": "anchors", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "rails", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "rungs", "role": "support", "count": 3, "needs": {"capability": "structural_member"}}], "stages": [["anchors"], ["rails", "rungs"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "drive_in", "event": "driven_in"}], "idea_from": ["ate"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "gull_perch", "situation_pt": "Sobe com um ovo na boca; a escada range e ele descobre que não sabe gritar de boca cheia.", "model": {"template": "lashing", "new": "escada de cipó com degraus"}}
```

## Feats

```json
{"id": "know_gull", "type": "know", "about": {"actor": "gull"}, "slots": [], "meaning": "company"}
```

## Problem and surprise

- **Problem.** One ledge: only one reachable nest, Gerald robs it and the gull defends it. `gerald_bell` and `cliff_ladder` are the answers.
- **Surprise.** A chick in camp: deferred, it needs egg hatching and animal growth.
