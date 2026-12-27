# Content pack: Coast (kit `coast`)

Status: OPEN

13 objects, 3 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `break bottle`, `break wreck_hull`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:shiny`, `looks:stony`.

## Objects

### Anchor (1)

```json
{"id": "sand_castle", "name_pt": "castelo de areia", "kit": "coast", "layer": "anchor", "parts": [{"role": "body", "form": "heap", "material": "sand", "size": "M"}], "properties": {"colour": "pale", "texture": "grainy"}, "arrives": [{"how": "placed", "places": ["beach"]}], "changed_by": ["rain_wets", "air_dries", "kick"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": [], "at_once": 2, "situation_pt": "Capricha numa torre com janela de concha; o primeiro chute desfaz metade e ele finge que era o plano.", "model": {"new": "torre troncuda de areia com três janelas, uma torta"}, "first_meeting_pt": "Aperta areia molhada e a forma fica. Cutuca, sopra, refaz, sem saber por que aquilo é bom."}
```

### Role (3)

```json
{"id": "drift_net", "name_pt": "rede da maré", "kit": "coast", "layer": "role", "parts": [{"role": "body", "form": "net", "material": "fiber", "size": "M"}, {"role": "edge", "form": "cord", "material": "fiber", "size": "S", "joined_to": "body"}], "properties": {"colour": "grey_green", "texture": "knotted"}, "arrives": [{"how": "drift", "places": ["beach"]}, {"how": "comes_from", "act": "break", "of": "wreck_hull"}], "changed_by": ["rain_wets", "worn_part_gives_way"], "used_for": ["act:lash", "work:gull_perch"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "Joga a rede na poça e tira uma bota, um caranguejo ofendido e a certeza de que pescar é ciência.", "model": {"new": "malha frouxa de fibra com borda de corda"}}
{"id": "limpets", "name_pt": "lapas", "kit": "coast", "layer": "role", "parts": [{"role": "shell", "form": "shard", "material": "shell", "size": "S"}, {"role": "meat", "form": "chunk", "material": "flesh", "size": "S", "within": "shell"}], "properties": {"satiety": 0.2, "colour": "grey"}, "adds": [{"capability": "edible", "reason": "a carne sai da casca com o dedo"}], "arrives": [{"how": "grows_on", "on": "sea_rock"}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["brittle_shatters"], "used_for": ["need:hunger", "act:eat"], "wanted_by": [], "at_once": 6, "situation_pt": "Tenta arrancar uma lapa com o dedo e é a lapa que não solta mais o dedo.", "model": {"new": "cone baixo e riscado, em cacho"}, "cooked": {"satiety": 0.4, "colour": "cream", "name_pt": "lapa assada"}}
{"id": "sealed_note", "name_pt": "bilhete na garrafa", "kit": "coast", "layer": "role", "parts": [{"role": "body", "form": "flask", "material": "glass", "size": "S", "closed": true}, {"role": "note", "form": "sheet", "material": "paper", "size": "S", "within": "body"}], "properties": {"colour": "amber"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "No bilhete há um barco desenhado, um pássaro de capitão e uma seta para a caverna; quem desenhou parece muito confiante.", "model": {"reuse": "bottle", "surface": "vidro com rolo de papel dentro"}}
```

### Variation (9)

```json
{"id": "glass_float", "name_pt": "bóia de vidro", "kit": "coast", "layer": "variation", "like": "buoy", "parts": [{"role": "body", "form": "sphere", "material": "glass", "size": "M", "closed": true}], "properties": {"colour": "green"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["work:drum_circle", "need:stimulation"], "wanted_by": [], "at_once": 2, "situation_pt": "Empurra a bóia para o fundo de um balde para provar que ela afunda; ela volta e bate no queixo dele.", "model": {"reuse": "buoy", "surface": "vidro verde fosco"}}
{"id": "dried_kelp", "name_pt": "alga seca", "kit": "coast", "layer": "variation", "like": "fiber_vine", "parts": [{"role": "body", "form": "cord", "material": "fiber", "size": "M"}], "properties": {"colour": "olive"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["rain_wets", "air_dries", "gull_pecks_food"], "used_for": ["act:lash", "work:smudge_pit"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Amarra a cerca com alga; ao secar ela aperta tanto que nem ele consegue desamarrar.", "model": {"reuse": "rope", "surface": "marrom-oliva, ressecada"}}
{"id": "coral_chunk", "name_pt": "pedaço de coral", "kit": "coast", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "coral", "size": "M"}], "properties": {"colour": "pink_white", "texture": "porous"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["soft_stone_crumbles"], "used_for": ["work:pin_lane", "act:take"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Bate pedra no coral à espera de uma faísca; sai um caranguejo indignado.", "model": {"reuse": "round_stone", "surface": "branco-rosado e furado"}}
{"id": "coral_stick", "name_pt": "galho de coral", "kit": "coast", "layer": "variation", "like": "stake", "parts": [{"role": "body", "form": "rod", "material": "coral", "size": "M"}], "properties": {"colour": "pink"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["soft_stone_crumbles"], "used_for": ["act:take", "work:practice_post"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Cutuca a areia com o galho; o caranguejo lê aquilo como declaração de guerra.", "model": {"reuse": "stake", "surface": "coral rosa com nós"}}
{"id": "sea_glass", "name_pt": "vidro do mar", "kit": "coast", "layer": "variation", "like": "broken_mirror", "parts": [{"role": "body", "form": "shard", "material": "glass", "size": "S"}], "properties": {"colour": "green", "texture": "frosted"}, "arrives": [{"how": "drift", "places": ["beach"]}, {"how": "comes_from", "act": "break", "of": "bottle"}], "changed_by": ["brittle_shatters", "gerald_takes_thing"], "used_for": ["work:shell_chime_post", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 8, "situation_pt": "Acha um caco verde e anuncia um tesouro; no terceiro dia tem doze tesouros e nenhum bolso.", "model": {"reuse": "broken_mirror", "surface": "verde fosco"}}
{"id": "scraper_shell", "name_pt": "concha de raspar", "kit": "coast", "layer": "variation", "like": "broken_mirror", "parts": [{"role": "body", "form": "shard", "material": "shell", "size": "M"}], "properties": {"colour": "white"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["work:shell_chime_post", "act:take"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Usa a concha como faca para abrir um coco: corta o dedo, o coco fica inteiro.", "model": {"reuse": "shell_bowl", "surface": "lasca branca de borda fina"}}
{"id": "cuttlebone", "name_pt": "osso de siba", "kit": "coast", "layer": "variation", "like": "flat_stone", "parts": [{"role": "body", "form": "plate", "material": "bone", "size": "S"}], "properties": {"colour": "white", "texture": "porous"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["hard_cracks", "gull_pecks_food"], "used_for": ["act:take", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Risca um peixe na pedra com o osso; Gerald tenta comer o desenho.", "model": {"reuse": "flat_stone", "surface": "branco leve e poroso"}}
{"id": "hermit_shell", "name_pt": "búzio comprido", "kit": "coast", "layer": "variation", "like": "pipe_salvage", "parts": [{"role": "body", "form": "tube", "material": "shell", "size": "M"}], "properties": {"colour": "ochre", "sound": "deep"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["brittle_shatters"], "used_for": ["work:shell_chime_post", "act:shout_at"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Fala dentro do búzio para ouvir a própria voz grave, gosta demais e passa a dar ordens ao caranguejo.", "model": {"reuse": "conch", "surface": "tubo ocre com marcas de pata"}}
{"id": "red_buoy", "name_pt": "bóia vermelha", "kit": "coast", "layer": "variation", "like": "buoy", "parts": [{"role": "body", "form": "sphere", "material": "rubber", "size": "M"}], "properties": {"colour": "red"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["act:take", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Prende a bóia como marco; Gerald pousa nela e passa a dar as ordens dali.", "model": {"reuse": "buoy", "surface": "vermelho descascado"}}
```

## Works

### raft: jangada (wave C8)

Unlocks: A tentativa de partir (ambição de partir). Depois do retorno, refazer ou desmontar.
Essential parts: 13. Candidates per slot: logs 16, floats 21, lashing 14, oar 16, sail 9, figurehead 24.

```json
{"id": "raft", "name_pt": "jangada", "kit": "coast", "scale": "dream", "function": [{"does": "floats"}], "meaning": "leaving", "structure": "platform", "site": {"near": "shore"}, "slots": [{"id": "logs", "role": "support", "count": 4, "needs": {"capability": "structural_member"}}, {"id": "floats", "role": "buoyancy", "count": 3, "needs": {"capability": "liquid_container"}}, {"id": "lashing", "role": "binding", "count": 4, "needs": {"capability": "binding_component"}}, {"id": "oar", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "sail", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "figurehead", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["logs"], ["floats", "lashing"], ["oar", "sail"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "knot_on", "event": "lashed_on"}], "idea_from": ["floats", "took_it_in"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "situation_pt": "Empurra a jangada com um discurso de despedida; o mar o devolve antes de ele terminar a frase.", "model": {"template": "platform", "new": "mastro curto, vela remendada"}}
```

### stone_wall: muro de pedrinhas (wave A3)

Unlocks: Um estoque atrás dele perde menos. (next: `garden_bed`)
Essential parts: 4. Candidates per slot: base 16, top 9, charm 24.

```json
{"id": "stone_wall", "name_pt": "muro de pedrinhas", "kit": "coast", "scale": "minor", "function": [{"does": "fences", "radius": 2, "whom": ["gull", "gerald"]}], "meaning": "safety", "answers": "stock", "structure": "heap", "site": {"near": "store"}, "slots": [{"id": "base", "role": "support", "count": 3, "needs": {"looks": "stony"}}, {"id": "top", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "charm", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["base"], ["top"]], "knows": [{"action": "put_down", "event": "laid_down"}], "idea_from": ["snatched"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "next": "garden_bed", "situation_pt": "Ergue o muro contra a gaivota; a gaivota passa por cima, que é o que gaivotas fazem, e ele fica muito magoado.", "model": {"template": "heap", "new": "monte de pedra em meia-lua"}}
```

### shell_chime_post: poste de carrilhões (wave A3)

Unlocks: Vira alvo de admirar; ideia de monumento. (next: `monument`)
Essential parts: 6. Candidates per slot: post 16, ties 14, shines 24.

```json
{"id": "shell_chime_post", "name_pt": "poste de carrilhões", "kit": "coast", "scale": "expressive", "function": [{"does": "marks"}], "meaning": "beauty", "answers": "expression", "structure": "stake", "site": {"near": "shore"}, "slots": [{"id": "post", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "shines", "role": "decoration", "count": 3, "needs": {"looks": "shiny"}}], "stages": [["post"], ["ties"], ["shines"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "hang_on", "event": "lashed_on"}], "idea_from": ["shaken", "snatched"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "next": "monument", "situation_pt": "Pendura a última concha, fecha os olhos para ouvir e, quando abre, falta uma concha.", "model": {"template": "stake", "new": "estaca com cascata de brilhos"}}
```

## Feats

```json
{"id": "beach_treasures", "type": "collect", "about": {"looks": "shiny"}, "slots": [{"id": "shiny", "role": "treasure", "count": 6, "needs": {"looks": "shiny"}}], "meaning": "beauty"}
```

## Problem and surprise

- **Problem.** Spring tide: the sea reaches further than usual, soaks what is near the line and takes the sand castle. Needs a tide cycle (deferred, see README); until then a storm does the job.
- **Surprise.** The sealed note: a drawing of a boat, a bird as captain and an arrow to the cave. It connects the coast to `drawn_stone` in the cave and hints at leaving.
