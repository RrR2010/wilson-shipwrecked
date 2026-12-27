# Content pack: Cave (kit `cave`)

Status: OPEN

12 objects, 3 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `break crystal_geode`.
- Actions not in the catalogue yet (designed waves): `strike_spark`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:pigment`, `looks:shiny`, `looks:stony`.

## Objects

### Anchor (1)

```json
{"id": "crystal_geode", "name_pt": "pedra de cristal", "kit": "cave", "layer": "anchor", "parts": [{"role": "body", "form": "chunk", "material": "stone", "size": "S"}, {"role": "heart", "form": "shard", "material": "glass", "size": "S", "joined_to": "body"}], "properties": {"colour": "violet", "texture": "rough"}, "arrives": [{"how": "placed", "places": ["cave_mouth"]}], "changed_by": ["hard_cracks"], "used_for": ["need:stimulation", "act:look_closer", "work:ochre_mural"], "wanted_by": ["gerald"], "at_once": 1, "situation_pt": "Gerald vê o brilho, puxa, não aguenta o peso e finge que só estava olhando.", "model": {"reuse": "round_stone", "surface": "cinza por fora, violeta por dentro"}, "first_meeting_pt": "Uma pedra sem graça com uma fresta violeta. Cheira, lambe, bate de novo para ver se tem mais."}
```

### Role (1)

```json
{"id": "drip_spike", "name_pt": "ponta que goteja", "kit": "cave", "layer": "role", "parts": [{"role": "body", "form": "spike", "material": "stone", "size": "L"}], "properties": {"colour": "cream", "hydration_relief": 0.1}, "adds": [{"capability": "drinkable", "reason": "a água escorre por ela"}], "arrives": [{"how": "placed", "places": ["cave_mouth"]}], "changed_by": ["hard_cracks"], "used_for": ["need:thirst", "act:drink", "work:drip_basin"], "wanted_by": [], "at_once": 2, "situation_pt": "Espera a gota de boca aberta; a gota cai na cabeça do Gerald.", "model": {"new": "estalagmite creme com topo molhado"}}
```

### Variation (10)

```json
{"id": "clay_pot", "name_pt": "pote de barro", "kit": "cave", "layer": "variation", "like": "gourd", "parts": [{"role": "body", "form": "flask", "material": "clay", "size": "M"}], "properties": {"colour": "ochre", "texture": "rough", "hydration_relief": 0.3}, "adds": [{"capability": "drinkable", "reason": "guarda água de beber"}], "arrives": [{"how": "placed", "from_day": 2, "places": ["cave_mouth"]}, {"how": "drift", "from_day": 2, "places": ["beach"]}], "changed_by": ["soft_stone_crumbles", "soft_vessel_spills", "rain_wets"], "used_for": ["store", "need:thirst", "work:drip_basin"], "wanted_by": [], "at_once": 2, "situation_pt": "Enche o pote, comemora o primeiro gole limpo e derruba o pote comemorando.", "model": {"new": "jarro bojudo de barro ocre"}}
{"id": "glow_fungus", "name_pt": "fungo que brilha", "kit": "cave", "layer": "variation", "like": "mushroom", "parts": [{"role": "body", "form": "sheet", "material": "fungus", "size": "S"}], "properties": {"colour": "pale_green", "texture": "soft", "toxicity": 0.3}, "arrives": [{"how": "placed", "from_day": 3, "places": ["cave_mouth"]}], "changed_by": ["food_rots"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": [], "at_once": 3, "situation_pt": "Leva o fungo no bolso e, à noite, procura o fungo pelo bolso que brilha na cintura de um desconhecido: ele mesmo.", "model": {"reuse": "mushroom", "surface": "verde pálido"}}
{"id": "drawn_stone", "name_pt": "pedra desenhada", "kit": "cave", "layer": "variation", "like": "flat_stone", "parts": [{"role": "body", "form": "plate", "material": "stone", "size": "M"}], "properties": {"colour": "grey_ochre"}, "arrives": [{"how": "placed", "from_day": 4, "places": ["cave_mouth"]}], "changed_by": ["gerald_hides_thing"], "used_for": ["need:stimulation", "act:look_closer", "work:ochre_mural"], "wanted_by": [], "at_once": 1, "situation_pt": "Um desenho antigo: um barco, um boneco acenando e, ao lado, outro de braços cruzados.", "model": {"reuse": "flat_stone", "surface": "traços de ocre"}}
{"id": "small_pot", "name_pt": "potinho de barro", "kit": "cave", "layer": "variation", "like": "clay_pot", "parts": [{"role": "body", "form": "flask", "material": "clay", "size": "S"}], "properties": {"colour": "sand", "hydration_relief": 0.15}, "adds": [{"capability": "drinkable", "reason": "um gole"}], "arrives": [{"how": "placed", "places": ["cave_mouth"]}], "changed_by": ["soft_stone_crumbles"], "used_for": ["store", "need:thirst", "work:drip_basin"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Cabe tão pouco que ele vai e volta da nascente cinco vezes, orgulhoso de cada viagem.", "model": {"reuse": "gourd", "surface": "barro claro"}}
{"id": "glazed_pot", "name_pt": "jarro vidrado", "kit": "cave", "layer": "variation", "like": "clay_pot", "parts": [{"role": "body", "form": "flask", "material": "ceramic", "size": "M"}], "properties": {"colour": "black", "hydration_relief": 0.3}, "adds": [{"capability": "drinkable", "reason": "guarda água de beber"}], "arrives": [{"how": "drift", "from_day": 4, "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["store", "need:thirst"], "wanted_by": [], "at_once": 1, "situation_pt": "Admira o próprio reflexo no jarro e ajeita o cabelo antes de beber.", "model": {"reuse": "bottle", "surface": "louça preta brilhante"}}
{"id": "crystal_chip", "name_pt": "lasca de cristal", "kit": "cave", "layer": "variation", "like": "broken_mirror", "parts": [{"role": "body", "form": "shard", "material": "glass", "size": "S"}], "properties": {"colour": "violet"}, "arrives": [{"how": "comes_from", "act": "break", "of": "crystal_geode"}], "changed_by": ["brittle_shatters", "gerald_takes_thing"], "used_for": ["work:ochre_mural", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 4, "situation_pt": "Levanta a lasca contra o sol para admirar e Gerald a colhe da mão dele como uma fruta.", "model": {"reuse": "broken_mirror", "surface": "violeta"}}
{"id": "ochre_stone", "name_pt": "pedra de ocre", "kit": "cave", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "stone", "size": "S"}], "properties": {"colour": "ochre", "texture": "powdery"}, "arrives": [{"how": "placed", "places": ["cave_mouth"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["work:ochre_mural", "act:take"], "wanted_by": ["gerald"], "at_once": 5, "situation_pt": "Lambe o ocre achando que é sal e sorri vermelho o dia todo sem saber.", "model": {"reuse": "round_stone", "surface": "ocre, esfarela na mão"}}
{"id": "clay_lump", "name_pt": "torrão de barro", "kit": "cave", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "clay", "size": "S"}], "properties": {"colour": "ochre"}, "arrives": [{"how": "placed", "places": ["spring_wood"]}], "changed_by": ["rain_wets", "soft_stone_crumbles"], "used_for": ["work:ochre_mural", "need:stimulation"], "wanted_by": [], "at_once": 5, "situation_pt": "Modela um bichinho; fica tão feio que ele promete cuidar dele assim mesmo.", "model": {"reuse": "round_stone", "surface": "barro ocre"}}
{"id": "clay_lamp", "name_pt": "lamparina de barro", "kit": "cave", "layer": "variation", "like": "shell_bowl", "parts": [{"role": "body", "form": "bowl", "material": "clay", "size": "S"}], "properties": {"colour": "soot"}, "arrives": [{"how": "drift", "from_day": 5, "places": ["beach"]}, {"how": "placed", "from_day": 3, "places": ["cave_mouth"]}], "changed_by": ["soft_stone_crumbles"], "used_for": ["store", "work:captain_lounge"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Guarda uma única conta azul na lamparina e a chama de cofre.", "model": {"reuse": "shell_bowl", "surface": "barro com fuligem"}}
{"id": "flint_nodule", "name_pt": "pedra de fogo", "kit": "cave", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "flint", "size": "S"}], "properties": {"colour": "black"}, "arrives": [{"how": "placed", "places": ["cave_mouth"]}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["brittle_shatters"], "used_for": ["act:strike_spark", "act:take"], "wanted_by": [], "at_once": 4, "situation_pt": "Bate duas pedras, uma faísca pula e ele pede desculpa à pedra.", "model": {"reuse": "sharp_flint", "surface": "bloco escuro, não lascado"}}
```

## Works

### drip_basin: bacia do gotejo (wave A3)

Unlocks: Água ao lado da caverna; a cisterna. (next: `cistern`)
Essential parts: 3. Candidates per slot: bowl 21, stones 16.

```json
{"id": "drip_basin", "name_pt": "bacia do gotejo", "kit": "cave", "scale": "minor", "function": [{"does": "collects"}], "meaning": "plenty", "answers": "thirst", "structure": "heap", "site": {"near": "source"}, "slots": [{"id": "bowl", "role": "vessel", "count": 1, "needs": {"capability": "liquid_container"}}, {"id": "stones", "role": "support", "count": 2, "needs": {"looks": "stony"}}], "stages": [["bowl"], ["stones"]], "knows": [{"action": "set_out", "event": "set_out_done"}], "idea_from": ["drank"], "undone_by": ["gerald_takes_thing", "storm_tears_cover"], "next": "cistern", "situation_pt": "Espera a bacia encher gota a gota, vira as costas um instante e acha Gerald tomando banho.", "model": {"template": "heap", "new": "vasilha presa entre pedras"}}
```

### ochre_mural: mural de ocre (wave A3)

Unlocks: Alvo de admirar; a ambição de beleza. (next: `monument`)
Essential parts: 5. Candidates per slot: panel 13, frame 16, pigment 3, shine 24.

```json
{"id": "ochre_mural", "name_pt": "mural de ocre", "kit": "cave", "scale": "expressive", "function": [{"does": "marks"}], "meaning": "beauty", "answers": "expression", "structure": "frame", "site": {"near": "high"}, "slots": [{"id": "panel", "role": "support", "count": 1, "needs": {"capability": "work_surface"}}, {"id": "frame", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "pigment", "role": "decoration", "count": 2, "needs": {"looks": "pigment"}}, {"id": "shine", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["panel"], ["frame"], ["pigment"]], "knows": [{"action": "tap", "event": "tapped"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["looked_closer", "admired"], "undone_by": ["rain_wears_cover", "storm_tears_cover"], "next": "monument", "situation_pt": "Pinta um autorretrato; fica com três braços e ele defende cada um.", "model": {"template": "frame", "new": "laje em pé, moldura de paus, manchas de ocre"}}
```

### knapping_bench: bancada de lascar (wave C7)

Unlocks: Lascar e quebrar dá mais certo; feito de maestria. (next: `weaving_frame`)
Essential parts: 4. Candidates per slot: anvil 34, table 13, pad 9.

```json
{"id": "knapping_bench", "name_pt": "bancada de lascar", "kit": "cave", "scale": "minor", "function": [{"does": "eases", "factor": 0.2}], "meaning": "mastery", "structure": "heap", "site": {"near": "any"}, "slots": [{"id": "anvil", "role": "support", "count": 2, "needs": {"capability": "impact_surface"}}, {"id": "table", "role": "surface", "count": 1, "needs": {"capability": "work_surface"}}, {"id": "pad", "role": "covering", "count": 1, "needs": {"capability": "covering"}}], "stages": [["anvil"], ["table", "pad"]], "knows": [{"action": "strike", "event": "struck"}], "idea_from": ["split_open", "struck_hard"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "next": "weaving_frame", "situation_pt": "Arruma as pedras como um mestre, bate no próprio dedo como um aprendiz.", "model": {"template": "heap", "new": "pedras e laje com couro"}}
```

## Feats

```json
{"id": "unravel_drawing", "type": "unravel", "about": {"object": "drawn_stone"}, "slots": [], "meaning": "mastery"}
```

## Problem and surprise

- **Problem.** Dark and dripping: a full pot left at the mouth is found by Gerald, who bathes in it. `gerald_bell` protects it.
- **Surprise.** The drawing made before him (`drawn_stone`): a boat, a figure waving, another with arms crossed. Someone else was here.
