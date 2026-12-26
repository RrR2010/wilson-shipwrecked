extends "res://tests/headless/support/composition_case.gd"

## What Wilson strikes on the study island gets the blow, whatever it is made of: the
## act's own data reaches the breaking rules, and a new thing that cracks is one entry.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ISLAND := "res://tools/decision_study/content/study_island.json"
const TRIES := 40


func _run() -> void:
	_what_cracks_cracks()
	_what_crumbles_crumbles()
	_what_is_joined_comes_apart()
	_what_is_inside_is_jolted()
	_what_bears_it_stays()
	_completed = true


func _struck(objects: Array, target: String, others: Dictionary = {}, inside: String = ""):
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ISLAND))
	pack["entities"].append_array(objects)
	for record in pack["entities"]:
		if record["id"] == "bottle":
			record["base_properties"].erase("rain_vessel_capacity")
	var placed := {"target": target, "tool": "round_stone"}
	placed.merge(others)
	var run = start(pack, placed)
	if run == null:
		return null
	if inside != "":
		relate(run, inside, "inside", "target")
	expect(can(run, "target", "receives_impact"), "%s can be struck" % target)
	expect(run.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), ref("tool"), RuntimeWorldRef.wilson())).ok, "he holds the stone")
	var acts = run.runtime.action_execution
	for index in TRIES:
		if String(run.owners.entities.get_entity(DomainId.entity(&"target")).type_id.value) != target:
			break
		var bindings = RoleBinding.new()
		bindings.bind(&"actor", RuntimeWorldRef.wilson())
		bindings.bind(&"target", ref("target"))
		bindings.bind(&"tool", ref("tool"))
		var id := StringName("strike_%d" % index)
		if acts.start(id, run.content.get_action_definition(DomainId.action(&"strike")), run.content.get_action_resolution_definition(&"strike_default"), bindings) == null:
			break
		var progress = acts.advance(id, 5.0)
		acts.forget(id)
		var committed = run.runtime.world_commands.apply_outcome(progress.new_outcome)
		expect(committed.ok, "the blow lands: %s" % [committed.diagnostics])
		run.runtime.world_advance.reactor.react(committed.events)
		advance(run, 2)
	return run


func _kinds(run) -> Array:
	return run.owners.entities.entities().filter(func(entity): return entity.lifecycle == entity.Lifecycle.ACTIVE) \
		.map(func(entity): return String(entity.type_id.value))


func _what_cracks_cracks() -> void:
	var run = _struck([thing("nut", "flask", "husk", "M")], "nut")
	expect(run != null and _kinds(run).has("bowl_of_husk_s"), "a nut nobody wrote a rule for cracks: %s" % [_kinds(run)])


func _what_crumbles_crumbles() -> void:
	var run = _struck([thing("lump", "chunk", "coral", "M")], "lump")
	expect(run != null and _kinds(run).has("heap_of_coral_s"), "coral crumbles: %s" % [_kinds(run)])


func _what_is_joined_comes_apart() -> void:
	var tied := {"id": "tied", "parts": [{"role": "head", "form": "bowl", "material": "iron", "size": "S", "joined_to": "tie"},
		{"role": "handle", "form": "rod", "material": "wood", "size": "M", "joined_to": "tie"},
		{"role": "tie", "form": "cord", "material": "leaf", "size": "S", "joins": ["head", "handle"]}]}
	var run = _struck([tied], "tied")
	expect(run != null and _kinds(run).has("rod_of_wood_m"), "what is tied comes apart: %s" % [_kinds(run)])


func _what_is_inside_is_jolted() -> void:
	var run = _struck([{"id": "strongbox", "parts": [{"role": "body", "form": "box", "material": "iron", "size": "M", "closed": true}]}],
		"strongbox", {"b": "bottle"}, "b")
	expect(run != null and _kinds(run).has("strongbox") and not _kinds(run).has("bottle"), "the bottle in a struck box breaks: %s" % [_kinds(run)])


func _what_bears_it_stays() -> void:
	var run = _struck([], "buoy")
	expect(run != null and _kinds(run).has("buoy"), "rubber bears it")
