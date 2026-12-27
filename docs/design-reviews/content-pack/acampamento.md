# Content pack: Camp (kit `camp`)

Status: OPEN

13 objects, 5 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `break wreck_hull`, `chop rotten_log`, `shake frond_palm`, `shake rotten_log`.
- Actions not in the catalogue yet (designed waves): `feed_fire`, `put_in`, `strike_spark`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `cap:fuel`, `looks:shiny`, `looks:stony`.

## Objects

### Anchor (1)

```json
{"id": "coir_tuft", "name_pt": "tufo de fibra de coco", "kit": "camp", "layer": "anchor", "parts": [{"role": "body", "form": "tuft", "material": "fiber", "size": "S"}], "properties": {"colour": "brown", "texture": "fibrous"}, "adds": [{"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "comes_from", "act": "split", "of": "dry_coconut"}, {"how": "drift", "places": ["beach"]}], "changed_by": ["rain_wets", "air_dries"], "used_for": ["act:strike_spark", "work:campfire"], "wanted_by": ["gerald"], "at_once": 6, "situation_pt": "Sopra o tufo com tanta força que a fibra entra no nariz e espirra três vezes, sem fogo nenhum.", "model": {"new": "tufo marrom cabeludo"}, "first_meeting_pt": "Cheira, cutuca, joga longe. No dia em que sai a primeira faísca, sai correndo para achar de novo."}
```

### Role (3)

```json
{"id": "woven_basket", "name_pt": "cesto trançado", "kit": "camp", "layer": "role", "parts": [{"role": "body", "form": "bowl", "material": "fiber", "size": "S"}], "properties": {"colour": "tan", "texture": "woven"}, "arrives": [{"how": "made_by", "work": "weaving_frame"}, {"how": "drift", "places": ["beach"]}], "changed_by": ["rain_wets", "gerald_takes_thing"], "used_for": ["store", "work:pantry"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Gerald usa o cesto de chapéu e sai marchando.", "model": {"new": "cesto de trama grossa"}}
{"id": "torch", "name_pt": "tocha", "kit": "camp", "layer": "role", "parts": [{"role": "body", "form": "rod", "material": "wood", "size": "M"}, {"role": "head", "form": "tuft", "material": "fiber", "size": "S", "joined_to": "body"}], "properties": {"colour": "charred"}, "arrives": [{"how": "made_by", "work": "campfire"}, {"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["rain_wets"], "used_for": ["act:take", "work:signal_pyre"], "wanted_by": [], "at_once": 2, "situation_pt": "Ergue a tocha como herói e queima a própria franja.", "model": {"new": "vara com cabeça de fibra chamuscada"}}
{"id": "chopping_block", "name_pt": "cepo", "kit": "camp", "layer": "role", "parts": [{"role": "body", "form": "block", "material": "wood", "size": "M"}], "properties": {"colour": "pale"}, "arrives": [{"how": "comes_from", "act": "chop", "of": "rotten_log"}, {"how": "drift", "from_day": 3, "places": ["beach"]}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["work:bench", "work:knapping_bench"], "wanted_by": [], "at_once": 2, "situation_pt": "Declara o cepo mesa, banco e travesseiro, nessa ordem, no mesmo dia.", "model": {"new": "toco cortado reto"}}
```

### Variation (9)

```json
{"id": "sea_salt", "name_pt": "sal do mar", "kit": "camp", "layer": "variation", "like": "black_soil", "parts": [{"role": "body", "form": "heap", "material": "salt", "size": "S"}], "properties": {"colour": "white", "texture": "gritty"}, "adds": [{"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "grows_on", "on": "sea_rock"}, {"how": "placed", "places": ["rocky_coast"]}], "changed_by": ["rain_wets"], "used_for": ["act:take", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Salga a primeira comida assada com entusiasmo e passa a tarde procurando água.", "model": {"new": "montinho branco em crosta"}}
{"id": "big_basket", "name_pt": "cesto grande", "kit": "camp", "layer": "variation", "like": "woven_basket", "parts": [{"role": "body", "form": "bowl", "material": "fiber", "size": "L"}], "properties": {}, "arrives": [{"how": "made_by", "work": "weaving_frame"}], "changed_by": ["rain_wets"], "used_for": ["store", "work:pantry"], "wanted_by": [], "at_once": 2, "situation_pt": "Entra no cesto para ver se cabe; cabe; não sai.", "model": {"reuse": "woven_basket", "surface": "grande, trama aberta"}}
{"id": "leaf_tinder", "name_pt": "maço de folha seca", "kit": "camp", "layer": "variation", "like": "coir_tuft", "parts": [{"role": "body", "form": "tuft", "material": "leaf", "size": "S"}], "properties": {"colour": "gold"}, "adds": [{"capability": "graspable", "reason": "um punhado cabe na mão"}], "arrives": [{"how": "comes_from", "act": "shake", "of": "frond_palm"}, {"how": "placed", "places": ["grove"]}], "changed_by": ["rain_wets", "air_dries"], "used_for": ["act:strike_spark", "work:campfire"], "wanted_by": ["gerald"], "at_once": 6, "situation_pt": "Junta um maço perfeito e o maço perfeito vai embora com o primeiro chute.", "model": {"reuse": "thatch_bundle", "surface": "dourado e quebradiço"}}
{"id": "frond_torch", "name_pt": "tocha de palha", "kit": "camp", "layer": "variation", "like": "torch", "parts": [{"role": "body", "form": "rod", "material": "husk", "size": "M"}, {"role": "head", "form": "tuft", "material": "leaf", "size": "S", "joined_to": "body"}], "properties": {}, "arrives": [{"how": "made_by", "work": "campfire"}], "changed_by": ["rain_wets"], "used_for": ["act:take", "work:signal_pyre"], "wanted_by": [], "at_once": 2, "situation_pt": "Faz tanta fumaça que pede socorro sem querer.", "model": {"reuse": "torch", "surface": "talo verde"}}
{"id": "carapace_bowl", "name_pt": "carapaça-tigela", "kit": "camp", "layer": "variation", "like": "shell_bowl", "parts": [{"role": "body", "form": "bowl", "material": "shell", "size": "M"}], "properties": {"colour": "orange"}, "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["brittle_shatters"], "used_for": ["store", "work:drip_basin"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Serve água nela enquanto o caranguejo observa; ninguém comenta.", "model": {"reuse": "shell_bowl", "surface": "laranja lustrosa"}}
{"id": "kindling", "name_pt": "graveto seco", "kit": "camp", "layer": "variation", "like": "pole", "parts": [{"role": "body", "form": "rod", "material": "wood", "size": "S"}], "properties": {}, "arrives": [{"how": "comes_from", "act": "break", "of": "crate"}, {"how": "comes_from", "act": "shake", "of": "rotten_log"}], "changed_by": ["rain_wets", "hard_cracks"], "used_for": ["work:campfire", "work:smudge_pit"], "wanted_by": ["gerald"], "at_once": 8, "situation_pt": "Arruma os gravetos por tamanho, admira e não quer mais queimar.", "model": {"reuse": "stake", "surface": "fino e curto"}}
{"id": "wax_stick", "name_pt": "vela de cera", "kit": "camp", "layer": "variation", "like": "pole", "parts": [{"role": "body", "form": "rod", "material": "wax", "size": "S"}], "properties": {"colour": "beige"}, "arrives": [{"how": "drift", "from_day": 4, "places": ["beach"]}, {"how": "comes_from", "act": "break", "of": "crate"}], "changed_by": ["soft_stone_crumbles"], "used_for": ["work:campfire", "work:signal_pyre"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Guarda a vela para uma ocasião especial e inventa ocasiões especiais.", "model": {"reuse": "stake", "surface": "bege, torta"}}
{"id": "iron_pan", "name_pt": "chapa de ferro", "kit": "camp", "layer": "variation", "like": "flat_stone", "parts": [{"role": "body", "form": "plate", "material": "iron", "size": "M"}], "properties": {"sound": "clang", "colour": "rust"}, "arrives": [{"how": "comes_from", "act": "break", "of": "wreck_hull"}], "changed_by": ["gerald_hides_thing"], "used_for": ["tool:strike", "work:drum_circle"], "wanted_by": [], "at_once": 1, "situation_pt": "Bate na chapa para anunciar o jantar; só o caranguejo aparece.", "model": {"reuse": "flat_stone", "surface": "ferro escuro"}}
{"id": "fiber_mat", "name_pt": "esteira de fibra", "kit": "camp", "layer": "variation", "like": "palm_frond", "parts": [{"role": "body", "form": "sheet", "material": "fiber", "size": "M"}], "properties": {"colour": "tan", "texture": "woven"}, "arrives": [{"how": "made_by", "work": "weaving_frame"}, {"how": "placed", "from_day": 3, "places": ["grove"]}], "changed_by": ["rain_wets"], "used_for": ["work:hammock", "work:bench"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Deita na esteira nova, suspira fundo e descobre que ela está em cima de um formigueiro imaginário: ele coça meia hora.", "model": {"reuse": "thatch_bundle", "surface": "trançada em quadrado"}}
```

## Works

### campfire: fogueira (wave B-fire)

Unlocks: Cozinhar, tocha, calor à noite; toda a onda do fogo. (next: `woodpile`)
Essential parts: 5. Candidates per slot: stones 16, fuel 71.

```json
{"id": "campfire", "name_pt": "fogueira", "kit": "camp", "scale": "minor", "function": [{"does": "burns", "room": 4}], "meaning": "safety", "answers": "comfort", "structure": "heap", "site": {"near": "camp"}, "slots": [{"id": "stones", "role": "support", "count": 3, "needs": {"looks": "stony"}}, {"id": "fuel", "role": "fuel", "count": 2, "needs": {"capability": "fuel"}}], "stages": [["stones"], ["fuel"]], "knows": [{"action": "strike_spark", "event": "sparked"}, {"action": "feed_fire", "event": "fed"}], "idea_from": ["sparked"], "undone_by": ["rain_wets", "storm_tears_cover"], "next": "woodpile", "situation_pt": "Acende, comemora, dança em volta, e dança tanto que apaga.", "model": {"template": "heap", "new": "roda de pedras com lenha"}}
```

### woodpile: lenheiro (wave B5)

Unlocks: Lenha seca: o fogo de toda noite. (next: `signal_pyre`)
Essential parts: 6. Candidates per slot: rails 16, posts 16, roof 9, tie 14.

```json
{"id": "woodpile", "name_pt": "lenheiro", "kit": "camp", "scale": "major", "function": [{"does": "keeps", "room": 30}, {"does": "dries", "factor": 0.5}], "meaning": "plenty", "answers": "stock", "structure": "platform", "site": {"near": "camp"}, "slots": [{"id": "rails", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "roof", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "tie", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}}], "stages": [["rails"], ["posts", "tie"], ["roof"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}, {"action": "put_in", "event": "stored"}], "idea_from": ["sparked"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "next": "signal_pyre", "situation_pt": "Empilha a lenha com tanto capricho que se recusa a queimar a de cima.", "model": {"template": "platform", "new": "estrado com lenha e telhado"}}
```

### weaving_frame: tear de cipó (wave C7)

Unlocks: Cestos (portáteis e grandes) para o estoque. (next: `pantry`)
Essential parts: 4. Candidates per slot: frame 16, warp 14.

```json
{"id": "weaving_frame", "name_pt": "tear de cipó", "kit": "camp", "scale": "minor", "function": [{"does": "eases", "factor": 0.2}], "meaning": "mastery", "structure": "lashing", "site": {"near": "camp"}, "slots": [{"id": "frame", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "warp", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}], "stages": [["frame"], ["warp"]], "knows": [{"action": "lash", "event": "lashed_on"}], "idea_from": ["lashed_on"], "undone_by": ["worn_part_gives_way", "storm_tears_cover"], "next": "pantry", "situation_pt": "Tece a primeira cesta tão torta que ela roda sozinha.", "model": {"template": "lashing", "new": "dois paus e fios esticados"}}
```

### bench: banco da praia (wave A3)

Unlocks: Sentar com vista; a sala do capitão. (next: `captain_lounge`)
Essential parts: 4. Candidates per slot: legs 16, seat 16, cushion 9, charm 24.

```json
{"id": "bench", "name_pt": "banco da praia", "kit": "camp", "scale": "minor", "function": [{"does": "seats"}], "meaning": "safety", "answers": "comfort", "structure": "platform", "site": {"near": "shore"}, "slots": [{"id": "legs", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "seat", "role": "support", "count": 1, "needs": {"capability": "sittable"}}, {"id": "cushion", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "charm", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["legs"], ["seat"], ["cushion"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "spread", "event": "spread_out"}], "idea_from": ["sat_down"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "captain_lounge", "situation_pt": "Senta para ver o pôr do sol, o banco tomba para trás e ele vê o céu inteiro.", "model": {"template": "platform", "new": "prancha sobre dois pés"}}
```

### signal_pyre: pira de sinal (wave B-fire)

Unlocks: Segunda via de partir: ser visto. (next: `raft`)
Essential parts: 8. Candidates per slot: base 16, fuel 71, binding 14, cap 15.

```json
{"id": "signal_pyre", "name_pt": "pira de sinal", "kit": "camp", "scale": "major", "function": [{"does": "burns", "room": 6}, {"does": "marks"}], "meaning": "leaving", "structure": "heap", "site": {"near": "high"}, "slots": [{"id": "base", "role": "support", "count": 3, "needs": {"capability": "structural_member"}}, {"id": "fuel", "role": "fuel", "count": 3, "needs": {"capability": "fuel"}}, {"id": "binding", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}}, {"id": "cap", "role": "covering", "count": 1, "needs": {"capability": "keeps_off"}}], "stages": [["base"], ["fuel", "binding"], ["cap"]], "knows": [{"action": "strike_spark", "event": "sparked"}, {"action": "feed_fire", "event": "fed"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["sparked", "took_it_in"], "undone_by": ["rain_wets", "storm_tears_cover"], "next": "raft", "situation_pt": "Acende o sinal no meio do cochilo do Gerald; o navio não vem, o Gerald vem tirar satisfação.", "model": {"template": "heap", "new": "pilha alta em cone"}}
```

## Feats

```json
{"id": "master_spark", "type": "master", "about": {"action": "strike_spark"}, "slots": [], "meaning": "mastery"}
```

## Problem and surprise

- **Problem.** Fibre is disputed: tinder, lashing, baskets and fuel all want the same dry fibre. Balanced by arrival rates, no new rule.
- **Surprise.** Gerald sleeps on the warm ring stone: deferred, it needs heat stored in stone.
