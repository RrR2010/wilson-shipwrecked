# Content pack: Forest (kit `forest`)

Status: OPEN

13 objects, 3 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `chop rotten_log`, `chop young_palm`, `eat wild_guava`, `shake berry_bush`, `shake big_palm`, `shake hollow_log`, `split grub_log`.
- Actions not in the catalogue yet (designed waves): `put_in`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:shiny`.

## Objects

### Anchor (1)

```json
{"id": "hollow_log", "name_pt": "tronco oco", "kit": "forest", "layer": "anchor", "parts": [{"role": "body", "form": "tube", "material": "wood", "size": "L"}], "properties": {"sound": "deep", "colour": "mossy"}, "adds": [{"capability": "container", "reason": "junta chuva e tralha no oco"}], "arrives": [{"how": "placed", "places": ["grove"]}], "changed_by": ["rain_wets"], "used_for": ["act:tap", "need:stimulation", "work:drum_circle"], "wanted_by": [], "at_once": 1, "situation_pt": "Grita dentro do tronco para ouvir o eco e o eco vem com um besouro.", "model": {"new": "tronco deitado, oco nas duas pontas, com musgo"}, "first_meeting_pt": "Bate com o nó do dedo e o tronco responde grave. Bate de novo, faz um ritmo e, quando vê, escureceu."}
```

### Role (2)

```json
{"id": "wild_guava", "name_pt": "goiaba-do-mato", "kit": "forest", "layer": "role", "parts": [{"role": "body", "form": "sphere", "material": "flesh", "size": "S"}], "properties": {"satiety": 0.25, "hydration_relief": 0.1, "colour": "yellow_green"}, "arrives": [{"how": "grows_on", "on": "berry_bush"}, {"how": "comes_from", "act": "shake", "of": "berry_bush"}], "changed_by": ["food_rots", "dropped_round_things_roll"], "used_for": ["need:hunger", "act:eat", "work:grub_nursery"], "wanted_by": ["gull", "gerald", "crab"], "at_once": 6, "situation_pt": "A goiaba cai, rola, ele corre atrás, a gaivota corre atrás dele.", "model": {"new": "fruta redonda verde-amarela"}}
{"id": "orchid", "name_pt": "orquídea do tronco", "kit": "forest", "layer": "role", "parts": [{"role": "bloom", "form": "tuft", "material": "fiber", "size": "S"}, {"role": "stem", "form": "cord", "material": "fiber", "size": "S", "joined_to": "bloom"}], "properties": {"colour": "lilac", "texture": "soft"}, "arrives": [{"how": "grows_on", "on": "hollow_log"}, {"how": "grows_on", "on": "coconut_palm"}], "changed_by": ["rain_wets", "gerald_takes_thing"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Cumprimenta a flor toda manhã; um dia ela está atrás da orelha de Gerald.", "model": {"new": "tufo com uma flor lilás"}}
```

### Variation (10)

```json
{"id": "resin_lump", "name_pt": "resina", "kit": "forest", "layer": "variation", "like": "round_stone", "parts": [{"role": "body", "form": "chunk", "material": "wax", "size": "S"}], "properties": {"colour": "amber", "texture": "sticky"}, "adds": [{"capability": "binding_component", "reason": "gruda junta e nó"}], "arrives": [{"how": "grows_on", "on": "hollow_log"}], "changed_by": ["gerald_takes_thing"], "used_for": ["work:raft", "act:take"], "wanted_by": ["gerald"], "at_once": 6, "situation_pt": "Cola o dedo na testa sem querer e passa um tempo muito pensativo.", "model": {"new": "gota âmbar achatada com escorridos"}}
{"id": "wood_grub", "name_pt": "larva da madeira", "kit": "forest", "layer": "variation", "like": "palm_heart", "parts": [{"role": "body", "form": "chunk", "material": "meat", "size": "S"}], "properties": {"satiety": 0.3, "colour": "cream", "toxicity": 0.05}, "arrives": [{"how": "comes_from", "act": "split", "of": "grub_log"}, {"how": "grows_on", "on": "hollow_log"}], "changed_by": ["food_rots"], "used_for": ["need:hunger", "work:grub_nursery"], "wanted_by": ["gull", "crab"], "at_once": 8, "situation_pt": "A larva se enrola no dedo e ele faz cara de quem foi traído.", "model": {"new": "larva gorducha e pálida"}, "cooked": {"satiety": 0.6, "colour": "golden", "name_pt": "larva assada"}}
{"id": "bark_plate", "name_pt": "casca de tronco", "kit": "forest", "layer": "variation", "like": "plank", "parts": [{"role": "body", "form": "plate", "material": "wood", "size": "M"}], "properties": {"colour": "brown", "texture": "rough"}, "arrives": [{"how": "comes_from", "act": "chop", "of": "rotten_log"}, {"how": "placed", "places": ["grove"]}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["work:woodpile", "work:grub_nursery"], "wanted_by": [], "at_once": 4, "situation_pt": "Põe a casca na cabeça como chapéu de chuva; chove por dentro.", "model": {"reuse": "plank", "surface": "casca rugosa"}}
{"id": "husk_slab", "name_pt": "placa de fibra dura", "kit": "forest", "layer": "variation", "like": "plank", "parts": [{"role": "body", "form": "plate", "material": "husk", "size": "M"}], "properties": {"colour": "dark_brown", "texture": "fibrous"}, "arrives": [{"how": "comes_from", "act": "chop", "of": "young_palm"}, {"how": "placed", "places": ["grove"]}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["work:woodpile", "work:garden_bed"], "wanted_by": [], "at_once": 4, "situation_pt": "Usa a placa como escudo contra a gaivota; a gaivota ataca por trás.", "model": {"reuse": "plank", "surface": "fibrosa e escura"}}
{"id": "dark_resin", "name_pt": "resina escura", "kit": "forest", "layer": "variation", "like": "resin_lump", "parts": [{"role": "body", "form": "chunk", "material": "wax", "size": "M"}], "properties": {"colour": "dark_amber"}, "adds": [{"capability": "binding_component", "reason": "gruda junta e nó"}], "arrives": [{"how": "grows_on", "on": "hollow_log"}], "changed_by": ["gerald_takes_thing"], "used_for": ["work:raft", "work:signal_pyre"], "wanted_by": [], "at_once": 2, "situation_pt": "Cheira, aperta, gruda; dali em diante segura tudo com a mesma mão, querendo ou não.", "model": {"reuse": "resin_lump", "surface": "maior, castanha"}}
{"id": "fat_grub", "name_pt": "larva gorda", "kit": "forest", "layer": "variation", "like": "wood_grub", "parts": [{"role": "body", "form": "chunk", "material": "meat", "size": "M"}], "properties": {"satiety": 0.45, "colour": "cream"}, "arrives": [{"how": "comes_from", "act": "split", "of": "grub_log"}], "changed_by": ["food_rots"], "used_for": ["need:hunger", "work:grub_nursery"], "wanted_by": ["crab"], "at_once": 2, "situation_pt": "Sente pena antes de comer; a pena dura até a segunda mordida.", "model": {"reuse": "wood_grub", "surface": "do tamanho de um polegar"}, "cooked": {"satiety": 0.7, "colour": "golden", "name_pt": "larvão assado"}}
{"id": "sour_guava", "name_pt": "goiaba azeda", "kit": "forest", "layer": "variation", "like": "wild_guava", "parts": [{"role": "body", "form": "sphere", "material": "flesh", "size": "S"}], "properties": {"satiety": 0.15, "colour": "green"}, "arrives": [{"how": "grows_on", "on": "berry_bush"}], "changed_by": ["food_rots"], "used_for": ["need:hunger", "act:eat"], "wanted_by": ["gull"], "at_once": 4, "situation_pt": "Morde, faz a cara e, por teimosia, morde de novo.", "model": {"reuse": "wild_guava", "surface": "verde e dura"}}
{"id": "guava_seed", "name_pt": "caroço duro", "kit": "forest", "layer": "variation", "like": "wild_guava", "parts": [{"role": "body", "form": "sphere", "material": "stone", "size": "S"}], "properties": {"colour": "brown"}, "arrives": [{"how": "comes_from", "act": "eat", "of": "wild_guava"}], "changed_by": ["dropped_round_things_roll"], "used_for": ["work:pin_lane", "tool:strike"], "wanted_by": [], "at_once": 6, "situation_pt": "Cospe o caroço longe, mede a distância em passos e tenta bater o recorde.", "model": {"reuse": "round_stone", "surface": "sulcado"}}
{"id": "giant_leaf", "name_pt": "folhona", "kit": "forest", "layer": "variation", "like": "palm_frond", "parts": [{"role": "body", "form": "sheet", "material": "leaf", "size": "L"}], "properties": {"colour": "deep_green"}, "arrives": [{"how": "comes_from", "act": "shake", "of": "big_palm"}, {"how": "placed", "places": ["spring_wood"]}], "changed_by": ["storm_tears_cover"], "used_for": ["work:pantry", "work:hammock"], "wanted_by": [], "at_once": 3, "situation_pt": "Anda debaixo da folha como se fosse um guarda-chuva e tromba em tudo.", "model": {"reuse": "palm_frond", "surface": "muito larga"}}
{"id": "vine_coil", "name_pt": "cipó longo", "kit": "forest", "layer": "variation", "like": "fiber_vine", "parts": [{"role": "body", "form": "cord", "material": "fiber", "size": "L"}], "properties": {}, "arrives": [{"how": "comes_from", "act": "shake", "of": "hollow_log"}, {"how": "placed", "places": ["spring_wood"]}], "changed_by": ["rain_wets", "worn_part_gives_way"], "used_for": ["work:cliff_ladder", "work:hammock"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Puxa o cipó para ver onde termina; termina em cima dele.", "model": {"reuse": "fiber_vine", "surface": "longo e retorcido"}}
```

## Works

### cistern: cisterna de tronco (wave B5)

Unlocks: Água para dias de seca. (next: `garden_bed`)
Essential parts: 7. Candidates per slot: walls 16, liner 15, lid 9, vessels 21.

```json
{"id": "cistern", "name_pt": "cisterna de tronco", "kit": "forest", "scale": "major", "function": [{"does": "keeps", "room": 30}, {"does": "collects"}], "meaning": "plenty", "answers": "thirst", "structure": "pit", "site": {"near": "camp"}, "slots": [{"id": "walls", "role": "support", "count": 3, "needs": {"capability": "structural_member"}}, {"id": "liner", "role": "covering", "count": 1, "needs": {"capability": "keeps_off"}}, {"id": "lid", "role": "covering", "count": 1, "needs": {"capability": "covering"}}, {"id": "vessels", "role": "vessel", "count": 2, "needs": {"capability": "liquid_container"}}], "stages": [["walls"], ["liner", "vessels"], ["lid"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "spread", "event": "spread_out"}, {"action": "put_in", "event": "stored"}], "idea_from": ["drank"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "garden_bed", "situation_pt": "Cava um buraco perfeito, a chuva enche, e o caranguejo se muda antes do primeiro copo.", "model": {"template": "pit", "new": "poço forrado com tampa de folhas"}}
```

### grub_nursery: berçário de larvas (wave A3)

Unlocks: Comida de reserva; ligação com o canteiro. (next: `garden_bed`)
Essential parts: 4. Candidates per slot: wood 16, lining 15, bait 22.

```json
{"id": "grub_nursery", "name_pt": "berçário de larvas", "kit": "forest", "scale": "minor", "function": [{"does": "grows", "hosts": "wood_grub"}], "meaning": "plenty", "answers": "hunger", "structure": "heap", "site": {"near": "any"}, "slots": [{"id": "wood", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "lining", "role": "covering", "count": 1, "needs": {"capability": "keeps_off"}}, {"id": "bait", "role": "food", "count": 1, "needs": {"capability": "edible"}}], "stages": [["wood"], ["lining", "bait"]], "knows": [{"action": "set_down", "event": "part_set"}], "idea_from": ["ate", "split_open"], "undone_by": ["storm_tears_cover", "gull_pecks_food", "crab_eats"], "next": "garden_bed", "situation_pt": "Cria larvas como quem cria galinhas e comete o erro de dar nome à primeira.", "model": {"template": "heap", "new": "pilha de madeira com folha"}}
```

### view_frame: moldura da vista (wave A3)

Unlocks: Alvo de admirar; a ambição de beleza. (next: `ochre_mural`)
Essential parts: 5. Candidates per slot: posts 16, beam 16, ties 14, charm 24.

```json
{"id": "view_frame", "name_pt": "moldura da vista", "kit": "forest", "scale": "expressive", "function": [{"does": "marks"}], "meaning": "beauty", "answers": "expression", "structure": "frame", "site": {"near": "camp"}, "slots": [{"id": "posts", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "beam", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "ties", "role": "binding", "count": 2, "needs": {"capability": "binding_component"}}, {"id": "charm", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["posts"], ["beam", "ties"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "drive_in", "event": "driven_in"}], "idea_from": ["looked_closer"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "ochre_mural", "situation_pt": "Enquadra o mar com todo o cuidado; Gerald se posta exatamente no meio do quadro.", "model": {"template": "frame", "new": "moldura de paus em pé, virada para o mar"}}
```

## Feats

```json
{"id": "roam_grove", "type": "roam", "about": {"place": "grove"}, "slots": [], "meaning": "mastery"}
```

## Problem and surprise

- **Problem.** The guava race: whatever falls is wanted by gull, Gerald and crab at once, so fruit is food only if he gets there first. No new rule.
- **Surprise.** The orchid on the hollow log: the one thing here that feeds expression without being food, work or danger.
