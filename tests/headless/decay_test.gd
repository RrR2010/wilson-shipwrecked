extends "res://tests/headless/support/composition_case.gd"

## Block 3 of the composition design, time: food goes stale, rots and is gone, sooner
## when damp, and a green thing becomes a dry one while staying the same thing.

const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const ISLAND := "res://tools/decision_study/content/study_island.json"
## Steps of STEP_SECONDS until food that lies dry is in each band, a step or a tenth
## either way.
const STALE_BY := 1100
const ROTTEN_BY := 1900
const GONE_BY := 2700


func _run() -> void:
	_food_rots_and_is_gone()
	_only_the_food_goes()
	_only_what_dissolves_goes()
	_damp_food_rots_sooner()
	_what_is_no_food_does_not_rot()
	_what_is_shut_in_a_shell_keeps()
	_pieces_are_as_rotten_as_the_whole()
	_a_green_thing_becomes_a_dry_one()
	_what_it_becomes_keeps_what_it_can()
	_the_island_coconut_dries()
	_a_save_changes_nothing()
	_nonsense_does_not_load()
	_completed = true


func _steps_to(run: Dictionary, id: String, wanted: StringName, axis: String, most: int) -> int:
	for index in most:
		if band(run, id, axis) == wanted:
			return index
		advance(run)
	return most


func _alive(run: Dictionary, id: String) -> bool:
	return run.owners.entities.get_entity(DomainId.entity(StringName(id))).lifecycle == EntityInstance.Lifecycle.ACTIVE


func _type(run: Dictionary, id: String) -> String:
	return String(run.owners.entities.get_entity(DomainId.entity(StringName(id))).type_id.value)


func _food_rots_and_is_gone() -> void:
	var run = start(pack_of([thing("fruit", "chunk", "flesh", "S")]), {"f": "fruit"})
	if run == null:
		return
	expect_equal(band(run, "f", "decay"), &"fresh", "food starts fresh")
	expect(can(run, "f", "edible"), "and can be eaten")
	advance(run, STALE_BY)
	expect_equal(band(run, "f", "decay"), &"stale", "then it is stale")
	advance(run, ROTTEN_BY - STALE_BY)
	expect_equal(band(run, "f", "decay"), &"rotten", "then rotten")
	expect(can(run, "f", "edible"), "and still nobody is kept from eating it")
	var events := advance(run, GONE_BY - ROTTEN_BY)
	expect(not _alive(run, "f"), "then it is gone")
	expect_equal(events.map(func(event): return String(event.event_type.value)), ["rotted_away"], "and could be seen to go")


func _only_the_food_goes() -> void:
	var half := {"id": "half", "parts": [{"role": "shell", "form": "bowl", "material": "husk", "size": "S"},
		{"role": "pulp", "form": "chunk", "material": "flesh", "size": "S", "joined_to": "shell"}]}
	var run = start(pack_of([half, thing("bead", "sphere", "glass", "S"), thing("tray", "plate", "wood", "M")]), {"h": "half", "b": "bead", "t": "tray"})
	if run == null:
		return
	relate(run, "h", "on_top_of", "t")
	relate(run, "b", "inside", "h")
	set_amount(run, "h", 0.985, "decay")
	var events: Array = advance(run, 100)
	expect(events.any(func(event): return String(event.event_type.value) == "rotted_away"), "the pulp rots away")
	expect(_alive(run, "h"), "and the shell stays")
	expect(not can(run, "h", "edible") and can(run, "h", "liquid_container"), "a bowl and no food: %s" % _type(run, "h"))
	expect_equal(run.owners.relations.get_outgoing(ref("h")).size(), 1, "where it lay")
	expect_equal(run.owners.relations.get_outgoing(ref("b")).size(), 1, "with what was in it")
	var copy := reloaded(run)
	advance(run, 20)
	advance(copy, 20)
	expect(JSON.stringify(saved(run)) == JSON.stringify(saved(copy)), "and a load goes on the same")
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ISLAND))
	for type in ["coconut_half", "drained_half", "dry_coconut_half"]:
		var island = start(pack.duplicate(true), {"c": type})
		if island == null:
			return
		set_amount(island, "c", 0.985, "decay")
		advance(island, 100)
		expect(_alive(island, "c") and _type(island, "c") != type and can(island, "c", "liquid_container"), "the shell of a %s stays" % type)


## The same for whatever takes away one of a thing's materials.
func _only_what_dissolves_goes() -> void:
	var labelled := {"id": "labelled", "parts": [{"role": "body", "form": "rod", "material": "wood", "size": "M"},
		{"role": "label", "form": "sheet", "material": "paper", "size": "S", "joined_to": "body"},
		{"role": "tie", "form": "cord", "material": "fiber", "size": "S", "joined_to": "body"}]}
	var run = start(pack_of([labelled]), {"l": "labelled"})
	if run == null:
		return
	run.owners.stimuli.wait({"stimulus": &"soaked_through", "strength": 1.0, "source": null, "target": ref("l")})
	advance(run)
	var left: Array = run.content.get_entity_definition(run.owners.entities.get_entity(DomainId.entity(&"l")).type_id).composition.parts
	expect_equal(left.map(func(part): return String(part.role)), ["body", "tie"], "the stick keeps its tie and loses its label")


func _damp_food_rots_sooner() -> void:
	var pack := pack_of([thing("fruit", "chunk", "flesh", "S")], {}, {"rain": 1.0})
	var wet = start(pack, {"f": "fruit"})
	var steps := _steps_to(wet, "f", &"rotten", "decay", ROTTEN_BY)
	expect(steps < ROTTEN_BY * 0.7, "in the rain it is rotten much sooner: %d steps" % steps)


func _what_is_no_food_does_not_rot() -> void:
	var run = start(pack_of([thing("stick", "rod", "wood", "M")]), {"s": "stick"})
	expect(not run.owners.entities.get_entity(DomainId.entity(&"s")).state_overrides().has(DomainId.property(&"decay").key()), "a stick has no decay")
	advance(run, GONE_BY)
	expect(_alive(run, "s"), "a stick stays")


func _what_is_shut_in_a_shell_keeps() -> void:
	var nut := {"id": "nut", "parts": [
		{"role": "shell", "form": "flask", "material": "husk", "size": "S", "closed": true},
		{"role": "pulp", "form": "chunk", "material": "flesh", "size": "S", "within": "shell"}]}
	var run = start(pack_of([nut]), {"n": "nut"})
	advance(run, GONE_BY)
	expect(_alive(run, "n"), "what is sealed in does not rot the whole")
	expect(not can(run, "n", "edible"), "nor can it be eaten")
	run.owners.stimuli.wait({"stimulus": &"impact", "strength": 1.0, "source": null, "target": ref("n")})
	advance(run)
	var pulp: Array = run.owners.entities.entities().filter(func(entity): return String(entity.type_id.value) == "chunk_of_flesh_s")
	expect(pulp.size() == 1 and band(run, String(pulp[0].id.value), "decay") == &"fresh", "broken open, the pulp is fresh")


func _pieces_are_as_rotten_as_the_whole() -> void:
	var pack := pack_of([thing("loaf", "chunk", "flesh", "M"), thing("slice", "chunk", "flesh", "S")])
	pack["transformations"] = [{"id": "cut", "source": "loaf", "trigger": "split", "result": "slice", "quantity": "copy", "properties": {}, "relations": {},
		"by_products": [{"result": "slice", "quantity": "copy", "properties": {}}]}]
	var run = start(pack, {"l": "loaf"})
	set_amount(run, "l", 0.75, "decay")
	run.runtime.world_commands.split_subject(ref("l"), [], true, &"cutting", preload("res://src/domain/world/semantic_change_set.gd").new())
	for entity in run.owners.entities.entities():
		expect_equal(band(run, String(entity.id.value), "decay"), &"rotten", "%s is as rotten" % entity.id.value)


func _green() -> Dictionary:
	return pack_of([
		thing("green_cup", "bowl", "green_husk", "S").merged({"base_properties": {"stock_mark": 1, "greenness": 1}}),
		thing("brown_cup", "bowl", "husk", "S").merged({"canonical": true, "base_properties": {"stock_mark": 0}}),
		thing("coin", "plate", "brass", "S")]).merged({"properties": [{"id": "stock_mark", "family": "number"}, {"id": "greenness", "family": "number"}]})


func _a_green_thing_becomes_a_dry_one() -> void:
	var run = start(_green(), {"g": "green_cup", "c": "coin"})
	if run == null:
		return
	relate(run, "c", "inside", "g")
	set_amount(run, "g", 0.985, "ripeness")
	set_amount(run, "g", 0.5)
	advance(run, 40)
	expect_equal(_type(run, "g"), "brown_cup", "it dried")
	expect(_alive(run, "g") and run.owners.entities.entities().size() == 2, "and is the same thing")
	expect_equal(run.owners.relations.get_outgoing(ref("c")).size(), 1, "with what was in it")
	expect_equal(band(run, "g"), &"damp", "as damp as it was")


func _what_it_becomes_keeps_what_it_can() -> void:
	var run = start(_green(), {"g": "green_cup"})
	if run == null:
		return
	var id = DomainId.entity(&"g")
	run.owners.entities.set_property_override(id, DomainId.property(&"stock_mark"), 7.0)
	run.owners.entities.set_property_override(id, DomainId.property(&"greenness"), 5.0)
	set_amount(run, "g", 0.985, "ripeness")
	advance(run, 40)
	var held: Dictionary = run.owners.entities.get_entity(id).state_overrides()
	expect_equal(held.get(DomainId.property(&"stock_mark").key()), 7.0, "what the dry one has too is carried over")
	expect(not held.has(DomainId.property(&"greenness").key()) and not held.has(DomainId.property(&"ripeness").key()), "the rest is not")


func _the_island_coconut_dries() -> void:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(ISLAND))
	var content = load_pack(pack)
	expect(content.ok, "the island loads: %s" % [content.diagnostics])
	if not content.ok:
		return
	var green = content.value.get_entity_definition(DomainId.entity_type(&"green_coconut"))
	var dry = content.value.get_entity_definition(DomainId.entity_type(&"dry_coconut"))
	expect(dry != null and dry.canonical, "the dry coconut is an object of its own")
	var results: Array = green.composition.reactions[&"ripened"][0].effects[0].results
	expect(results.size() == 1 and results[0].type.equals(dry.id), "and is what the green one becomes")
	var half := func(id: String): return content.value.get_entity_definition(DomainId.entity_type(StringName(id)))
	var read := func(id: String, property: String): return half.call(id).get_base_property(DomainId.property(StringName(property)))
	expect(half.call("coconut_half").has_capability(DomainId.capability(&"drinkable")), "a green half has water")
	expect(not half.call("dry_coconut_half").has_capability(DomainId.capability(&"drinkable")) and read.call("dry_coconut_half", "hydration_relief") == null, "a dry one has none")
	expect(read.call("dry_coconut_half", "satiety") > read.call("drained_half", "satiety"), "and more pulp")
	for transformation in pack.transformations:
		if ["green_coconut", "dry_coconut"].has(transformation.source):
			expect_equal(transformation.by_products.map(func(by_product): return by_product.result), [transformation.result], "%s opens into two halves" % transformation.source)


func _a_save_changes_nothing() -> void:
	var run = start(_green(), {"g": "green_cup"})
	set_amount(run, "g", 0.98, "ripeness")
	advance(run, 7)
	var copy := reloaded(run)
	for played in [run, copy]:
		advance(played, 60)
	expect(JSON.stringify(saved(run)) == JSON.stringify(saved(copy)), "a load while it dries goes on the same")


func _nonsense_does_not_load() -> void:
	var rule := {"id": "x", "stimulus": "impact", "receiver": {"material": {"breaks": "bends"}}, "effects": [{"effect": "turn"}]}
	var turn := func(form: String, material: String): return {"id": "turn", "operation": "become", "parameters": {"form": {"default": form}, "material": {"default": material}}}
	refused(pack_of([], {"effects": [turn.call("same", "moonstone")], "rules": [rule]}), "moonstone", "becoming an unknown material")
	refused(pack_of([], {"effects": [turn.call("cord", "same")], "rules": [rule]}), "cannot take the form", "becoming what it cannot be")
