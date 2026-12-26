extends "res://tests/headless/support/composition_case.gd"

## Block 3 of the composition design, smell: what gives off a smell is worked out from
## its state, it carries so far and no further, a shut lid holds most of it in, and
## Wilson minds rot from birth until living with it teaches him otherwise.

const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const AreaSense = preload("res://src/domain/world/area_sense.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const SMELL: StringName = &"smell"
const INNATE := {"action": "eat", "role": "target", "quality": "rotten", "confidence": 0.8, "harm": 0.5}


func _run() -> void:
	_what_rots_smells_of_it()
	_a_smell_carries_so_far()
	_a_lid_holds_it_in()
	_he_notices_what_he_knows_of()
	_he_minds_rot_from_birth()
	_living_with_it_teaches_him_otherwise()
	_what_he_neither_sees_nor_hears_changes_nothing()
	_a_new_smell_is_data()
	_nonsense_does_not_load()
	_completed = true


func _objects() -> Array:
	return [thing("fruit", "chunk", "flesh", "S"), thing("stick", "rod", "wood", "M"), thing("tub", "bowl", "wood", "M"),
		{"id": "chest", "parts": [{"role": "body", "form": "box", "material": "wood", "size": "M", "closed": true}]},
		thing("vase", "bowl", "glass", "S")]


func _reaching(run: Dictionary, observer: String) -> Dictionary:
	var result := {}
	var sense = AreaSense.new(run.owners.entities, run.runtime.world_query, run.content)
	for found in sense.reaching(ref(observer), SMELL):
		result[String(found.subject.id.value)] = found.qualities
	return result


func _what_rots_smells_of_it() -> void:
	var run = start(pack_of(_objects()), {"f": "fruit", "s": "stick", "s2": "stick"})
	if run == null:
		return
	var fresh := _reaching(run, "s")
	expect(fresh.has("f") and fresh.f.has(&"food") and not fresh.f.has(&"rotten"), "fresh food smells of food: %s" % [fresh])
	expect(not fresh.has("s2"), "a stick of nothing")
	set_amount(run, "f", 0.8, "decay")
	var rotten := _reaching(run, "s")
	expect(rotten.f.has(&"food") and rotten.f.has(&"rotten"), "rotten food of both: %s" % [rotten])
	expect(rotten.f[&"food"] > fresh.f[&"food"], "and more")


func _a_smell_carries_so_far() -> void:
	var run = start(pack_of(_objects()), {"f": "fruit", "s": "stick"})
	if run == null:
		return
	set_amount(run, "f", 0.8, "decay")
	var beach = DomainId.place(&"beach")
	run.owners.entities.set_place(DomainId.entity(&"f"), beach, Vector2.ZERO)
	var last := INF
	for metres in [0.0, 3.0, 6.0]:
		run.owners.entities.set_place(DomainId.entity(&"s"), beach, Vector2(metres, 0))
		var strength: float = _reaching(run, "s").f[&"rotten"]
		expect(strength < last, "fainter at %s m: %s" % [metres, strength])
		last = strength
	run.owners.entities.set_place(DomainId.entity(&"s"), beach, Vector2(200, 0))
	expect(_reaching(run, "s").is_empty(), "and nothing far off")


func _a_lid_holds_it_in() -> void:
	var run = start(pack_of(_objects()), {"f": "fruit", "s": "stick", "t": "tub", "c": "chest"})
	if run == null:
		return
	set_amount(run, "f", 0.8, "decay")
	var open: float = _reaching(run, "s").f[&"rotten"]
	relate(run, "f", "inside", "t")
	expect_equal(_reaching(run, "s").f[&"rotten"], open, "an open tub holds nothing in")
	run.owners.relations.remove_relation(run.owners.relations.get_outgoing(ref("f"))[0])
	relate(run, "f", "inside", "c")
	var shut: Dictionary = _reaching(run, "s")
	expect(not shut.has("f") or shut.f[&"rotten"] < open * 0.5, "a shut chest most of it: %s of %s" % [shut, open])


func _pack(knowledge: Array = [INNATE]) -> Dictionary:
	var pack := pack_of(_objects())
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	pack["events"] = [{"id": "ate", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]}]
	pack["actions"] = [{"id": "eat", "roles": ["actor", "target"], "requirements": {"kind": "has_capability", "role": "target", "capability": "edible"}}]
	pack["resolutions"] = [{"id": "eat_default", "action": "eat", "duration": 1.0, "commit_fraction": 0.5, "event": "ate", "effects": []}]
	pack.scenario.placements = [{"id": "f", "type": "fruit", "place": "beach"}, {"id": "g", "type": "fruit", "place": "beach"}, {"id": "far", "type": "vase", "place": "cave"}]
	pack.scenario["knowledge"] = knowledge
	return pack


func _rig(pack: Dictionary):
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"))
	expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig if failure.is_empty() else null


func _rot(rig, id: String) -> void:
	rig.owners.entities.set_state(DomainId.entity(StringName(id)), rig.content.composition.axis(&"decay"), 0.8)


func _he_notices_what_he_knows_of() -> void:
	var rig = _rig(_pack())
	if rig == null:
		return
	_rot(rig, "f")
	rig.step()
	rig.step()
	var name: StringName = rig.content.composition.quality(&"rotten").property_id.value
	expect_equal(rig.believed().property_value(ref("f"), name), true, "he smells that it is rotten")
	expect(rig.believed().property_value(ref("g"), name) != true, "and that the other is not")


func _harm(rig, id: String) -> float:
	var cues: Array = preload("res://src/domain/cognition/feature_cues.gd").labels(&"target", rig.believed().features_of(ref(id)), rig.content)
	return rig.owners.experience.predict(&"eat", ExperienceLedger.HURTS, ["act"] + cues)


func _he_minds_rot_from_birth() -> void:
	var rig = _rig(_pack())
	if rig == null:
		return
	_rot(rig, "f")
	rig.step()
	rig.step()
	expect(_harm(rig, "f") > 0.5, "he expects harm of what smells rotten, never having eaten it: %s" % _harm(rig, "f"))
	expect(_harm(rig, "g") < 0.1, "and none of what does not: %s" % _harm(rig, "g"))
	var other = _rig(_pack([]))
	_rot(other, "f")
	other.step()
	other.step()
	expect_equal(_harm(other, "f"), 0.0, "it comes from the data")


func _living_with_it_teaches_him_otherwise() -> void:
	var rig = _rig(_pack())
	if rig == null:
		return
	_rot(rig, "f")
	rig.step()
	rig.step()
	var before := _harm(rig, "f")
	var cues: Array = preload("res://src/domain/cognition/feature_cues.gd").labels(&"target", rig.believed().features_of(ref("f")), rig.content)
	for index in 12:
		rig.owners.experience.teach(&"eat", {&"target": &"fruit"}, ["act"] + cues, {"harm": 0.0})
	expect(_harm(rig, "f") < before * 0.5, "eating it safely often enough outweighs it: %s to %s" % [before, _harm(rig, "f")])


func _what_he_neither_sees_nor_hears_changes_nothing() -> void:
	var minds: Array = []
	for breaks in [false, true]:
		var rig = _rig(_pack())
		if rig == null:
			return
		if breaks:
			rig.owners.stimuli.wait({"stimulus": &"impact", "strength": 1.0, "source": null, "target": ref("far")})
		for index in 6:
			rig.step()
		expect((String(rig.owners.entities.get_entity(DomainId.entity(&"far")).type_id.value) == "vase") != breaks, "the vase in the cave broke or did not")
		var saved_run: Dictionary = SimulationSnapshotService.new().capture_owners(rig.owners)
		minds.append(JSON.stringify([saved_run.beliefs, saved_run.emotions, saved_run.experience]))
	expect(minds[0] == minds[1], "what broke out of sight and hearing is nothing to him")


func _a_new_smell_is_data() -> void:
	var amber := {"id": "amber", "family": "mineral", "traits": {"density": 0.4, "hardness": 0.4, "toughness": 0.3, "flexibility": 0.0,
		"absorbency": 0.0, "watertight": 1.0, "breaks": "cracks", "shine": 0.6}}
	var run = start(pack_of([thing("bead", "sphere", "amber", "S"), thing("stick", "rod", "wood", "M")], {"materials": [amber],
		"qualities": [{"id": "resin", "sense": "smell"}],
		"state_axes": [{"id": "warmth", "min": 0, "max": 1, "initial": 0, "applies_when": {"material": {"id": "amber"}},
			"bands": [{"id": "cold", "from": 0}, {"id": "warm", "from": 0.5, "gives_off": [{"stimulus": "smell", "strength": 0.5, "qualities": ["resin"]}]}],
			"perceived_by": ["handle"], "on_split": "copy", "changes_over_time": false}]}), {"b": "bead", "s": "stick"})
	if run == null:
		return
	expect(_reaching(run, "s").is_empty(), "cold it smells of nothing")
	set_amount(run, "b", 0.9, "warmth")
	expect_equal(_reaching(run, "s"), {"b": {&"resin": 0.5}}, "warm it smells of resin")


func _nonsense_does_not_load() -> void:
	var axis := func(given: Dictionary): return {"id": "x", "min": 0, "max": 1, "initial": 0, "applies_when": {"material": {"food": true}},
		"bands": [{"id": "a", "from": 0, "gives_off": [given]}], "perceived_by": ["look"], "on_split": "copy", "changes_over_time": false}
	refused(pack_of([], {"state_axes": [axis.call({"stimulus": "smell", "strength": 0.5, "qualities": ["sulphur"]})]}), "sulphur", "an unknown quality")
	refused(pack_of([], {"state_axes": [axis.call({"stimulus": "impact", "strength": 0.5, "qualities": ["food"]})]}), "impact", "giving off a blow")
	refused(pack_of([], {"state_axes": [axis.call({"stimulus": "smell", "strength": 0.5})]}), "qualities", "a smell of nothing")
	refused(pack_of([], {"stimuli": [{"id": "hum", "channel": "area", "unit": "per_second", "into_closed": 0.5}]}), "reach", "an area without a reach")
	refused(pack_of([], {"qualities": [{"id": "loud", "sense": "sonar"}]}), "sense", "an unknown sense")
	expect(not ScenarioLayoutLoader.new().load_dictionary(_pack([INNATE.merged({"harm": 7}, true)])).ok, "a harm out of bounds is refused")
	var content = load_pack(_pack([INNATE.merged({"quality": "sulphur"}, true)]))
	var layout = ScenarioLayoutLoader.new().load_dictionary(_pack([INNATE.merged({"quality": "sulphur"}, true)]))
	expect(content.ok and layout.ok and not DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value).ok, "minding an unknown quality is refused")
