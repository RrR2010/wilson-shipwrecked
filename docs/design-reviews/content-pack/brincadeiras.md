# Content pack: Games (kit `play`)

Status: OPEN

11 objects, 6 works. Sheets follow sections 10.1 to 10.3 of `../2026-12-27-needs-ambition-and-works-design.md`. Index and decisions: [README.md](README.md).

## Not in the catalogue yet

- Sources with no transformation in the catalogue yet: `break bottle`.
- Slot conditions that depend on not-yet-built predicates or capabilities: `looks:shiny`, `looks:stony`.

## Objects

### Role (5)

```json
{"id": "shell_chime", "name_pt": "cordão de conchas", "kit": "play", "layer": "role", "parts": [{"role": "string", "form": "cord", "material": "fiber", "size": "M"}, {"role": "bits", "form": "shard", "material": "shell", "size": "S", "joined_to": "string"}], "properties": {"sound": "clatter", "colour": "white"}, "arrives": [{"how": "drift", "places": ["beach"]}], "changed_by": ["gerald_takes_thing", "worn_part_gives_way"], "used_for": ["need:stimulation", "act:take", "work:shell_chime_post"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Pendura para ouvir o vento; o que ouve é Gerald puxando uma concha por vez.", "model": {"new": "cordão com cascata de conchas"}}
{"id": "coconut_pin", "name_pt": "pino de coco", "kit": "play", "layer": "role", "parts": [{"role": "pin", "form": "rod", "material": "husk", "size": "S"}, {"role": "head", "form": "sphere", "material": "husk", "size": "S", "joined_to": "pin"}], "properties": {"colour": "brown"}, "adds": [{"capability": "receives_impact", "reason": "é para ser derrubado"}], "arrives": [{"how": "comes_from", "act": "split", "of": "dry_coconut"}, {"how": "drift", "places": ["beach"]}], "changed_by": ["hard_cracks"], "used_for": ["work:pin_lane", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 6, "situation_pt": "Arruma três, derruba dois e discute o terceiro com o caranguejo.", "model": {"new": "pino gordinho com cabeça redonda"}}
{"id": "clay_figure", "name_pt": "boneco de barro", "kit": "play", "layer": "role", "parts": [{"role": "body", "form": "chunk", "material": "clay", "size": "M"}, {"role": "head", "form": "sphere", "material": "clay", "size": "S", "joined_to": "body"}], "properties": {"colour": "ochre"}, "arrives": [{"how": "placed", "from_day": 1, "places": ["beach"]}], "changed_by": ["rain_wets", "soft_stone_crumbles"], "used_for": ["need:stimulation", "act:talk_to"], "wanted_by": [], "at_once": 2, "situation_pt": "Faz o boneco com um nariz enorme, a chuva leva o nariz e ele pede desculpas ao boneco.", "model": {"new": "figura de barro com cabeça redonda"}}
{"id": "bone_die", "name_pt": "dado de osso", "kit": "play", "layer": "role", "parts": [{"role": "body", "form": "block", "material": "bone", "size": "S"}], "properties": {"colour": "ivory"}, "arrives": [{"how": "drift", "from_day": 2, "places": ["beach"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["need:stimulation", "act:kick"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Joga o dado para decidir se vai trabalhar; joga até sair que não.", "model": {"new": "cubo de osso com furos"}}
{"id": "spinning_top", "name_pt": "pião", "kit": "play", "layer": "role", "parts": [{"role": "body", "form": "spike", "material": "wood", "size": "S"}, {"role": "disc", "form": "plate", "material": "wood", "size": "S", "joined_to": "body"}], "properties": {"colour": "red"}, "arrives": [{"how": "drift", "from_day": 3, "places": ["beach"]}], "changed_by": ["hard_cracks"], "used_for": ["need:stimulation", "act:look_closer"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "O pião roda, ele prende a respiração, o caranguejo atravessa a arena.", "model": {"new": "pião de madeira com disco"}}
```

### Variation (6)

```json
{"id": "glass_chime", "name_pt": "cordão de vidro", "kit": "play", "layer": "variation", "like": "shell_chime", "parts": [{"role": "string", "form": "cord", "material": "fiber", "size": "M"}, {"role": "bits", "form": "shard", "material": "glass", "size": "S", "joined_to": "string"}], "properties": {"sound": "tinkle"}, "arrives": [{"how": "comes_from", "act": "break", "of": "bottle"}], "changed_by": ["gerald_takes_thing", "worn_part_gives_way"], "used_for": ["need:stimulation", "act:take", "work:shell_chime_post"], "wanted_by": ["gerald"], "at_once": 2, "situation_pt": "Os cacos tilintam tão bonito que ele passa a quebrar garrafa com cara de artista.", "model": {"reuse": "shell_chime", "surface": "cacos verdes"}}
{"id": "stone_pin", "name_pt": "pino de pedra", "kit": "play", "layer": "variation", "like": "coconut_pin", "parts": [{"role": "pin", "form": "rod", "material": "stone", "size": "S"}, {"role": "head", "form": "sphere", "material": "stone", "size": "S", "joined_to": "pin"}], "properties": {"colour": "grey"}, "adds": [{"capability": "receives_impact", "reason": "é para ser derrubado"}], "arrives": [{"how": "drift", "places": ["rocky_coast"]}], "changed_by": ["hard_cracks"], "used_for": ["work:pin_lane", "act:take"], "wanted_by": [], "at_once": 3, "situation_pt": "Não cai nunca. Ele declara o pino campeão.", "model": {"reuse": "coconut_pin", "surface": "cinza"}}
{"id": "wood_pin", "name_pt": "pino de madeira", "kit": "play", "layer": "variation", "like": "coconut_pin", "parts": [{"role": "pin", "form": "rod", "material": "wood", "size": "S"}, {"role": "head", "form": "sphere", "material": "wood", "size": "S", "joined_to": "pin"}], "properties": {}, "adds": [{"capability": "receives_impact", "reason": "é para ser derrubado"}], "arrives": [{"how": "comes_from", "act": "break", "of": "crate"}], "changed_by": ["hard_cracks", "rain_wets"], "used_for": ["work:pin_lane", "act:take"], "wanted_by": [], "at_once": 6, "situation_pt": "Conta quantos sobraram e finge que sobraram mais.", "model": {"reuse": "coconut_pin", "surface": "madeira clara"}}
{"id": "fired_figure", "name_pt": "boneco de louça", "kit": "play", "layer": "variation", "like": "clay_figure", "parts": [{"role": "body", "form": "chunk", "material": "ceramic", "size": "M"}, {"role": "head", "form": "sphere", "material": "ceramic", "size": "S", "joined_to": "body"}], "properties": {"colour": "glazed"}, "arrives": [{"how": "drift", "from_day": 6, "places": ["beach"]}], "changed_by": ["brittle_shatters"], "used_for": ["need:stimulation", "act:talk_to"], "wanted_by": [], "at_once": 1, "situation_pt": "Desconfia que o boneco novo está julgando e o vira de costas.", "model": {"reuse": "clay_figure", "surface": "vidrado"}}
{"id": "husk_ball", "name_pt": "bola de casca", "kit": "play", "layer": "variation", "like": "leather_ball", "parts": [{"role": "body", "form": "sphere", "material": "husk", "size": "S"}], "properties": {}, "arrives": [{"how": "comes_from", "act": "split", "of": "dry_coconut"}], "changed_by": ["dropped_round_things_roll", "light_things_go_flying"], "used_for": ["work:pin_lane", "act:kick", "need:stimulation"], "wanted_by": ["gerald"], "at_once": 3, "situation_pt": "Chuta a bola na pedra e a bola, leal, volta direto na cara dele.", "model": {"reuse": "leather_ball", "surface": "fibrosa"}}
{"id": "skipping_stone", "name_pt": "pedra de quicar", "kit": "play", "layer": "variation", "like": "flat_stone", "parts": [{"role": "body", "form": "plate", "material": "stone", "size": "S"}], "properties": {}, "arrives": [{"how": "placed", "places": ["beach"]}], "changed_by": ["gerald_takes_thing"], "used_for": ["tool:strike", "act:take"], "wanted_by": ["gerald"], "at_once": 6, "situation_pt": "Três quiques! Olha em volta para ver se alguém viu. Ninguém viu.", "model": {"reuse": "flat_stone", "surface": "pequena e lisa"}}
```

## Works

### pin_lane: pista de pinos (wave C7)

Unlocks: Jogo com Gerald; feito de maestria do chute. (next: `drum_circle`)
Essential parts: 6. Candidates per slot: marks 16, pins 39, ball 31, flag 24.

```json
{"id": "pin_lane", "name_pt": "pista de pinos", "kit": "play", "scale": "expressive", "function": [{"does": "attracts", "radius": 4, "whom": ["gerald"]}], "meaning": "company", "answers": "company", "structure": "stake", "site": {"near": "shore"}, "slots": [{"id": "marks", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "pins", "role": "target", "count": 3, "needs": {"capability": "receives_impact"}}, {"id": "ball", "role": "ball", "count": 1, "needs": {"capability": "rolls"}}, {"id": "flag", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["marks"], ["pins"], ["ball"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "kick", "event": "kicked"}], "idea_from": ["kicked", "knocked"], "undone_by": ["gerald_takes_thing", "storm_tears_cover"], "next": "drum_circle", "situation_pt": "Faz um strike, comemora de braços abertos, e Gerald já está indo embora com um pino.", "model": {"template": "stake", "new": "duas estacas, pinos e bola"}}
```

### drum_circle: roda de batuque (wave C7)

Unlocks: Barulho e companhia à noite. (next: `gerald_table`)
Essential parts: 5. Candidates per slot: drum 39, seats 16, sticks 16, charm 24.

```json
{"id": "drum_circle", "name_pt": "roda de batuque", "kit": "play", "scale": "expressive", "function": [{"does": "attracts", "radius": 6, "whom": ["crab", "gerald"]}], "meaning": "company", "answers": "company", "structure": "heap", "site": {"near": "camp"}, "slots": [{"id": "drum", "role": "instrument", "count": 1, "needs": {"capability": "receives_impact"}}, {"id": "seats", "role": "seat", "count": 2, "needs": {"capability": "sittable"}}, {"id": "sticks", "role": "stick", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "charm", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}, "improves": true}], "stages": [["drum"], ["seats", "sticks"]], "knows": [{"action": "strike", "event": "struck"}, {"action": "tap", "event": "tapped"}], "idea_from": ["tapped"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "gerald_table", "situation_pt": "Toca para uma plateia de um caranguejo, que sai no meio; ele muda o repertório.", "model": {"template": "heap", "new": "tronco, assentos e varetas"}}
```

### balance_beam: trave de equilíbrio (wave C7)

Unlocks: O domínio do equilíbrio: a ambição de maestria.
Essential parts: 12. Candidates per slot: beam 16, posts 16, ties 14, landing 9.

```json
{"id": "balance_beam", "name_pt": "trave de equilíbrio", "kit": "play", "scale": "dream", "function": [{"does": "eases", "factor": 0.15}], "meaning": "mastery", "structure": "platform", "site": {"near": "shore"}, "slots": [{"id": "beam", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "posts", "role": "support", "count": 4, "needs": {"capability": "structural_member"}}, {"id": "ties", "role": "binding", "count": 4, "needs": {"capability": "binding_component"}}, {"id": "landing", "role": "covering", "count": 2, "needs": {"capability": "covering"}}], "stages": [["posts"], ["beam", "ties"], ["landing"]], "knows": [{"action": "lash", "event": "lashed_on"}, {"action": "balance_on_head", "event": "balanced"}], "idea_from": ["balanced", "slipped_off"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "situation_pt": "Atravessa de braços abertos, a um passo do fim olha para ver se alguém está vendo.", "model": {"template": "platform", "new": "traves altas sobre postes, folhas embaixo"}}
```

### practice_post: alvo de pontaria (wave C7)

Unlocks: Pontaria melhora; feito de maestria. (next: `balance_beam`)
Essential parts: 4. Candidates per slot: post 16, tie 14, target 39, rim 24.

```json
{"id": "practice_post", "name_pt": "alvo de pontaria", "kit": "play", "scale": "minor", "function": [{"does": "eases", "factor": 0.2}], "meaning": "mastery", "structure": "stake", "site": {"near": "shore"}, "slots": [{"id": "post", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "tie", "role": "binding", "count": 1, "needs": {"capability": "binding_component"}}, {"id": "target", "role": "target", "count": 1, "needs": {"capability": "receives_impact"}}, {"id": "rim", "role": "decoration", "count": 1, "needs": {"looks": "shiny"}}], "stages": [["post"], ["tie", "target", "rim"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "lash", "event": "lashed_on"}], "idea_from": ["struck", "attempt_missed"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "next": "balance_beam", "situation_pt": "Erra nove vezes, acerta a décima de olhos fechados e nunca mais abre mão da técnica.", "model": {"template": "stake", "new": "estaca com alvo pendurado"}}
```

### monument: monumento torto (wave A3)

Unlocks: A ambição de monumento; se cair, ambição de reparo.
Essential parts: 6. Candidates per slot: base 16, spire 16, face 24.

```json
{"id": "monument", "name_pt": "monumento torto", "kit": "play", "scale": "expressive", "function": [{"does": "marks"}], "meaning": "beauty", "answers": "expression", "structure": "heap", "site": {"near": "high"}, "slots": [{"id": "base", "role": "support", "count": 3, "needs": {"looks": "stony"}}, {"id": "spire", "role": "support", "count": 1, "needs": {"capability": "structural_member"}}, {"id": "face", "role": "decoration", "count": 2, "needs": {"looks": "shiny"}}], "stages": [["base"], ["spire"], ["face"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "put_down", "event": "laid_down"}], "idea_from": ["admired"], "undone_by": ["storm_tears_cover", "gerald_takes_thing"], "situation_pt": "Ergue um monumento a si mesmo; Gerald o adota como poleiro e, na prática, o monumento passa a ser dele.", "model": {"template": "heap", "new": "pilha de pedras com haste e brilhos"}}
```

### gerald_table: mesa do Gerald (wave C7)

Unlocks: Gerald deixa de ser só ladrão: feito know_gerald.
Essential parts: 6. Candidates per slot: top 13, legs 16, stool 16, offer 24.

```json
{"id": "gerald_table", "name_pt": "mesa do Gerald", "kit": "play", "scale": "expressive", "function": [{"does": "attracts", "radius": 5, "whom": ["gerald"]}, {"does": "seats"}], "meaning": "company", "answers": "company", "structure": "platform", "site": {"near": "animal:gerald"}, "slots": [{"id": "top", "role": "surface", "count": 1, "needs": {"capability": "work_surface"}}, {"id": "legs", "role": "support", "count": 2, "needs": {"capability": "structural_member"}}, {"id": "stool", "role": "seat", "count": 1, "needs": {"capability": "sittable"}}, {"id": "offer", "role": "decoration", "count": 2, "needs": {"looks": "shiny"}}], "stages": [["legs", "top"], ["stool"], ["offer"]], "knows": [{"action": "drive_in", "event": "driven_in"}, {"action": "put_down", "event": "laid_down"}], "idea_from": ["snatched"], "undone_by": ["storm_tears_cover", "worn_part_gives_way"], "situation_pt": "Serve o jantar para dois; o convidado come os dois pratos e leva a colher.", "model": {"template": "platform", "new": "mesa baixa com banquinho"}}
```

## Feats

```json
{"id": "master_kick", "type": "master", "about": {"action": "kick"}, "slots": [], "meaning": "mastery"}
{"id": "know_gerald", "type": "know", "about": {"actor": "gerald"}, "slots": [], "meaning": "company"}
{"id": "collect_pins", "type": "collect", "about": {"looks": "round"}, "slots": [{"id": "balls", "role": "treasure", "count": 4, "needs": {"looks": "round"}}], "meaning": "mastery"}
```

## Problem and surprise

- **Problem.** Playing alone does not work: every game needs a second player and the only candidates take pieces away. That is the joke, not a defect.
- **Surprise.** The log answers back: a crab inside `hollow_log` repeats his rhythm. Deferred, it needs actors inside objects.
