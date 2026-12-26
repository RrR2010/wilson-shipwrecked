extends "res://tests/headless/support/composition_case.gd"

## Block 2 of the composition design: states with bands, water, and effects that
## pass from one thing to the next.

const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")

const RAIN := {"rain": 1.0}
## The rules of the catalogue that let water in from, or out to, the weather.
const WEATHER_RULES := ["rain_wets", "air_dries"]
const OBJECTS := [
	["rag", "sheet", "cloth", "M"], ["sail", "sheet", "cloth", "L"], ["note", "sheet", "paper", "S"], ["stick", "rod", "wood", "M"],
	["jar", "bowl", "glass", "S"], ["bundle", "tuft", "fiber", "M"], ["cup", "bowl", "husk", "S"], ["net", "net", "fiber", "M"],
]
## A jar that spills when struck, onto what touches it: three links.
const SPILL := {
	"stimuli": [{"id": "knock", "channel": "contact", "unit": "once"}, {"id": "splash", "channel": "contact", "unit": "once"}],
	"effects": [
		{"id": "burst", "operation": "remove", "parameters": {}, "event": "burst_open", "event_traits": ["sudden", "destroys"], "perceived_by": ["look"], "emits": [{"stimulus": "splash", "strength": 1.0}]},
		{"id": "drench", "operation": "change_state", "parameters": {"axis": {"default": "moisture"}, "amount": {"default": 0.95, "min": 0.0, "max": 1.0}}}],
	"rules": [
		{"id": "knock_bursts", "stimulus": "knock", "receiver": {"material": {"breaks": "shatters"}}, "compare": {"strength": "stimulus.strength", "against": "receiver.toughness"}, "effects": [{"effect": "burst"}]},
		{"id": "splash_drenches", "stimulus": "splash", "receiver": {"material": {"absorbency": {"min": 0.05}}}, "effects": [{"effect": "drench"}]}],
}


func _run() -> void:
	_rain_soaks_and_air_dries()
	_what_covers_a_thing_keeps_the_rain_off()
	_only_what_is_closed_covers_what_is_in_it()
	_what_is_put_away_still_dries()
	_water_passes_between_things_and_none_is_lost()
	_only_active_things_give_the_same_result()
	_the_order_of_creation_changes_nothing()
	_a_chain_goes_one_link_a_step_and_survives_a_save()
	_what_does_not_fit_in_a_step_waits()
	_a_close_blow_is_drawn_and_repeats()
	_a_band_takes_an_affordance_away_and_gives_it_back()
	_a_band_does_not_flicker()
	_a_new_state_is_one_entry()
	_a_transformed_thing_keeps_its_state_by_the_axis()
	_water_is_shared_out_when_a_thing_comes_apart()
	_a_quiet_change_is_no_change()
	_nonsense_does_not_load()
	_completed = true


func _objects() -> Array:
	var objects: Array = OBJECTS.map(func(row): return thing(row[0], row[1], row[2], row[3]))
	for closed in [thing("chest", "box", "wood", "L"), thing("vial", "flask", "glass", "S")]:
		closed.parts[0]["closed"] = true
		objects.append(closed)
	return objects


func _placed(copies: int = 1) -> Dictionary:
	var result := {}
	for row in OBJECTS:
		for index in copies:
			result["%s_%d" % [row[0], index + 1]] = row[0]
	for index in copies:
		result["chest_%d" % (index + 1)] = "chest"
		result["vial_%d" % (index + 1)] = "vial"
	return result


## The catalogue without the rules named: nothing comes in or goes out.
func _without(rules: Array, composition: Dictionary = {}) -> Dictionary:
	var core: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/core_composition.json"))
	core.erase("schema_version")
	core["uses_core"] = false
	core["rules"] = core["rules"].filter(func(rule): return not rules.has(rule["id"]))
	for key in composition:
		core[key] = core.get(key, []) + composition[key]
	return core


func _spill_pack(objects: Array) -> Dictionary:
	var pack := pack_of(objects, SPILL)
	pack["events"] = [
		{"id": "burst_open", "perceptible_roles": ["target"], "modalities": ["vision"]},
		{"id": "struck", "perceptible_roles": ["target"], "modalities": ["vision"], "emits": [{"stimulus": "knock", "strength": 0.6, "to": "target"}]}]
	return pack


func _rain_soaks_and_air_dries() -> void:
	var run = start(pack_of(_objects(), {}, RAIN), _placed())
	if run == null:
		return
	relate(run, "bundle_1", "inside", "vial_1")
	advance(run, 200)
	expect_equal(band(run, "rag_1"), &"soaked", "cloth left in the rain soaks")
	expect(amount(run, "stick_1") > 0.0 and amount(run, "stick_1") < amount(run, "rag_1"), "wood takes water more slowly")
	expect_equal(amount(run, "bundle_1"), 0.0, "what is inside closed glass stays dry")
	expect(not run.runtime.world_query.validate_property_value(DomainId.property(&"moisture"), 2.0), "the state has bounds")
	expect_equal(band(run, "jar_1"), &"", "glass has no such state")
	var dry = start(pack_of(_objects()), _placed())
	set_amount(dry, "rag_1", 1.0)
	advance(dry, 1200)
	expect_equal(amount(dry, "rag_1"), 0.0, "and it dries in the air")
	expect_equal(band(dry, "rag_1"), &"dry", "to the band it began in")


func _what_covers_a_thing_keeps_the_rain_off() -> void:
	var objects := _objects()
	objects[4]["base_properties"] = {"coverage": 1.0, "rain_protection": 0.75}
	var pack := pack_of(objects, _without(["air_dries", "water_evens_out"]), RAIN)
	pack.properties = [{"id": "coverage", "family": "number", "min": 0.0, "max": 1.0}, {"id": "rain_protection", "family": "number", "min": 0.0, "max": 1.0}]
	pack.protection_rules = [{"id": "cover", "exposure_kind": "rain", "relation": "protects", "coverage_property": "coverage", "strength_property": "rain_protection"}]
	var open = start(pack, _placed())
	var run = start(pack, _placed())
	if open == null or run == null:
		return
	relate(run, "jar_1", "protects", "rag_1")
	relate(run, "stick_1", "inside", "chest_1")
	advance(open, 20)
	advance(run, 20)
	expect(amount(open, "rag_1") > 0.0 and absf(amount(run, "rag_1") - 0.25 * amount(open, "rag_1")) < 0.000001,
		"a cover lets through only its share: %s of %s" % [amount(run, "rag_1"), amount(open, "rag_1")])
	expect(amount(open, "stick_1") > 0.0 and amount(run, "stick_1") == 0.0, "no rain falls inside a chest")


func _only_what_is_closed_covers_what_is_in_it() -> void:
	var pack := pack_of(_objects(), _without(["air_dries", "water_evens_out"]), RAIN)
	var amounts := {}
	for holder in ["", "jar_1", "net_1", "vial_1", "chest_1"]:
		var run = start(pack.duplicate(true), _placed())
		if run == null:
			return
		if holder != "":
			relate(run, "rag_1", "inside", holder)
		advance(run, 40)
		amounts[holder] = amount(run, "rag_1")
	expect(amounts[""] > 0.0 and amounts["jar_1"] == amounts[""] and amounts["net_1"] == amounts[""], "rain falls into an open bowl and through a net: %s" % [amounts])
	expect(amounts["vial_1"] == 0.0 and amounts["chest_1"] == 0.0, "and not into what is closed: %s" % [amounts])
	var nested = start(pack.duplicate(true), _placed())
	relate(nested, "rag_1", "inside", "jar_1")
	relate(nested, "jar_1", "inside", "chest_1")
	advance(nested, 40)
	expect_equal(amount(nested, "rag_1"), 0.0, "an open bowl in a closed chest is out of the rain")
	# In the full rules a wooden chest is wet through and passes some of it on.
	var damp = start(pack_of(_objects(), {}, RAIN), _placed())
	relate(damp, "rag_1", "inside", "chest_1")
	advance(damp, 200)
	expect(amount(damp, "rag_1") > 0.0 and amount(damp, "rag_1") <= amount(damp, "chest_1"), "wood in the rain wets what lies against it: %s, chest %s" % [amount(damp, "rag_1"), amount(damp, "chest_1")])
	print("INFO in 100 s of rain: chest %.3f %s, cloth in it %.3f %s, cloth outside %s" % [amount(damp, "chest_1"), band(damp, "chest_1"), amount(damp, "rag_1"), band(damp, "rag_1"), "soaked"])


func _what_is_put_away_still_dries() -> void:
	var lost := {}
	for holder in ["", "jar_1", "vial_1"]:
		var run = start(pack_of(_objects()), _placed())
		if run == null:
			return
		if holder != "":
			relate(run, "rag_1", "inside", holder)
		set_amount(run, "rag_1", 1.0)
		advance(run, 100)
		lost[holder] = 1.0 - amount(run, "rag_1")
		advance(run, 2000)
		expect_equal(band(run, "rag_1"), &"dry", "a wet cloth dries in the end, also in '%s'" % holder)
	expect(lost["jar_1"] == lost[""] and lost["vial_1"] > 0.0 and lost["vial_1"] < lost[""], "slower where it is closed: %s" % [lost])


func _water_passes_between_things_and_none_is_lost() -> void:
	var pack := pack_of(_objects(), _without(WEATHER_RULES))
	var run = start(pack, _placed())
	if run == null:
		return
	for pair in [["note_1", "on_top_of", "rag_1"], ["rag_1", "on_top_of", "sail_1"], ["stick_1", "attached_to", "sail_1"], ["jar_1", "on_top_of", "sail_1"], ["bundle_1", "on_top_of", "jar_1"]]:
		relate(run, pair[0], pair[1], pair[2])
	set_amount(run, "rag_1", 1.0)
	set_amount(run, "note_1", 0.4)
	var before := _water(run)
	advance(run, 3000)
	expect(absf(_water(run) - before) < 0.000001, "no water is made or lost: %.9f then %.9f" % [before, _water(run)])
	expect(absf(amount(run, "rag_1") - amount(run, "sail_1")) < 0.01 and absf(amount(run, "stick_1") - amount(run, "note_1")) < 0.02, "what touches ends equally wet")
	expect(amount(run, "sail_1") > 0.0, "the water moved")
	expect_equal(amount(run, "bundle_1"), 0.0, "glass passes nothing on")


func _water(run: Dictionary) -> float:
	var total := 0.0
	for entity in run.owners.entities.entities():
		var composition = run.content.get_entity_definition(entity.type_id).composition
		var axis = run.content.composition.axis(&"moisture")
		if composition != null and composition.has_axis(axis):
			total += amount(run, String(entity.id.value)) * composition.capacity_of(axis)
	return total


func _mixed_run(order: Array = []):
	var pack := pack_of(_objects(), {}, RAIN)
	pack.weather = [
		{"id": "clear", "min_duration": 20, "max_duration": 40, "conditions": {"rain": 0.0}},
		{"id": "wet", "min_duration": 20, "max_duration": 40, "conditions": {"rain": 1.0}}]
	pack.weather_transitions = [{"from": "clear", "to": "wet", "weight": 1.0}, {"from": "wet", "to": "clear", "weight": 1.0}]
	var run = start(pack, _placed(3), order)
	if run != null:
		for pair in [["note_1", "on_top_of", "rag_1"], ["rag_1", "attached_to", "chest_1"], ["stick_2", "inside", "chest_1"], ["bundle_2", "on_top_of", "sail_2"]]:
			relate(run, pair[0], pair[1], pair[2])
	return run


func _only_active_things_give_the_same_result() -> void:
	var worked := {}
	var ends := {}
	for active_only in [true, false]:
		RecomputeShortcuts.enabled = active_only
		var run = _mixed_run()
		WorkMeter.start()
		advance(run, 700)
		worked[active_only] = WorkMeter.stop().get(&"state_updates", 0)
		ends[active_only] = JSON.stringify(saved(run), "", true, true)
	RecomputeShortcuts.enabled = true
	expect(ends[true] == ends[false], "leaving settled things out changes nothing")
	expect(worked[true] < worked[false], "and is less work: %s" % [worked])


func _the_order_of_creation_changes_nothing() -> void:
	var backwards: Array = _placed(3).keys()
	backwards.reverse()
	var one = _mixed_run()
	var other = _mixed_run(backwards)
	advance(one, 400)
	advance(other, 400)
	expect(JSON.stringify(saved(one)) == JSON.stringify(saved(other)), "things made in another order end the same")


## The jar has a paper on it; paper that soaks falls apart.
func _chain():
	var run = start(_spill_pack(_objects()), _placed())
	if run != null:
		relate(run, "note_1", "on_top_of", "jar_1")
	return run


func _knock(run: Dictionary, id: String, strength: float = 0.6) -> void:
	run.owners.stimuli.wait({"stimulus": &"knock", "strength": strength, "source": null, "target": ref(id)})


func _there(run: Dictionary, id: String) -> bool:
	return run.runtime.world_query.is_live_subject(ref(id))


func _a_chain_goes_one_link_a_step_and_survives_a_save() -> void:
	var run = _chain()
	if run == null:
		return
	_knock(run, "jar_1")
	var first := advance(run)
	expect(not _there(run, "jar_1") and _there(run, "note_1") and band(run, "note_1") == &"dry", "first the jar bursts, and only that")
	expect_equal(first.map(func(event): return event.event_type.value), [&"burst_open"], "it is something to see")
	var copy := reloaded(run)
	for played in [run, copy]:
		advance(played)
		expect(_there(played, "note_1") and band(played, "note_1") == &"soaked", "then the paper soaks")
	var later := reloaded(run)
	for played in [run, copy, later]:
		var last := advance(played)
		expect(not _there(played, "note_1"), "then it falls apart")
		expect_equal(last.map(func(event): return event.event_type.value), [&"fell_apart"], "seen too")
		advance(played, 25)
	expect(JSON.stringify(saved(run)) == JSON.stringify(saved(copy)) and JSON.stringify(saved(run)) == JSON.stringify(saved(later)), "a save between two links changes nothing")
	var acted = _chain()
	acted.runtime.world_advance.react([load("res://src/domain/actions/world_event.gd").new(DomainId.event_definition(&"struck"), null, _target("jar_1"), &"blow")])
	expect(not _there(acted, "jar_1"), "what an act sets off happens in its own step")


func _target(id: String):
	var bindings = load("res://src/domain/actions/role_binding.gd").new()
	bindings.bind(&"target", ref(id))
	return bindings


func _what_does_not_fit_in_a_step_waits() -> void:
	var placed := {}
	for index in 80:
		placed["jar_%02d" % index] = "jar"
	var run = start(_spill_pack(_objects()), placed)
	if run == null:
		return
	for id in placed:
		_knock(run, id)
	var left: Array = []
	for step in 3:
		advance(run)
		left.append(placed.keys().filter(func(id): return _there(run, id)).size())
	expect_equal(left, [48, 16, 0], "32 a step, and none is forgotten")


func _a_close_blow_is_drawn_and_repeats() -> void:
	var results := {}
	for strength in [0.0, 0.1, 0.2]:
		for attempt in 2:
			var placed := {}
			for index in 30:
				placed["jar_%02d" % index] = "jar"
			var run = start(_spill_pack(_objects()), placed)
			for id in placed:
				_knock(run, id, strength)
			advance(run)
			results.get_or_add(strength, []).append(placed.keys().filter(func(id): return not _there(run, id)))
	expect_equal(results[0.0][0].size(), 0, "well below what it bears, never")
	expect_equal(results[0.2][0].size(), 30, "well above, always")
	expect(results[0.1][0].size() > 3 and results[0.1][0].size() < 27, "at the limit, sometimes: %d" % results[0.1][0].size())
	expect(results[0.1][0] == results[0.1][1], "and the same ones again")


func _a_band_takes_an_affordance_away_and_gives_it_back() -> void:
	var run = start(pack_of(_objects() + [thing("bench", "log", "wood", "L")]), _placed().merged({"bench_1": "bench"}))
	if run == null:
		return
	expect(can(run, "rag_1", "absorbent") and can(run, "bench_1", "sittable"), "dry, they serve")
	set_amount(run, "rag_1", 0.9)
	set_amount(run, "bench_1", 0.9)
	expect(not can(run, "rag_1", "absorbent"), "a soaked cloth takes up no more")
	expect(not can(run, "bench_1", "sittable") and can(run, "bench_1", "structural_member"), "a soaked log is no seat and still a beam")
	expect_equal(run.runtime.world_query.capability_quality(ref("bench_1"), DomainId.capability(&"sittable")), 0.0, "of no quality")
	set_amount(run, "rag_1", 0.1)
	expect(can(run, "rag_1", "absorbent"), "dry again, it serves again")


func _a_band_does_not_flicker() -> void:
	var run = start(pack_of(_objects()), _placed())
	if run == null:
		return
	var seen: Array = []
	for value in [0.29, 0.31, 0.29, 0.31, 0.28, 0.269, 0.29]:
		set_amount(run, "rag_1", value)
		seen.append(band(run, "rag_1"))
	expect_equal(seen, [&"dry", &"damp", &"damp", &"damp", &"damp", &"dry", &"dry"], "it leaves a band only past the slack")


func _a_new_state_is_one_entry() -> void:
	var run = start(pack_of(_objects(), {
		"state_axes": [{"id": "dust", "min": 0, "max": 1, "initial": 0, "applies_when": {"form": {"flatness": {"min": 0.5}}},
			"bands": [{"id": "clean", "from": 0}, {"id": "dusty", "from": 0.5}], "perceived_by": ["look"], "on_split": "copy", "changes_over_time": true}],
		"stimuli": [{"id": "blown_dust", "channel": "exposure", "unit": "per_second", "conditions": [], "into_closed": 0}],
		"effects": [{"id": "settle", "operation": "change_state", "parameters": {"axis": {"default": "dust"}, "amount": {"default": 0.01, "min": 0.0, "max": 0.1}}}],
		"rules": [{"id": "dust_settles", "stimulus": "blown_dust", "receiver": {"form": {"flatness": {"min": 0.5}}}, "effects": [{"effect": "settle", "amount": 0.02}]}],
	}), _placed())
	if run == null:
		return
	advance(run, 100)
	expect_equal(band(run, "rag_1", "dust"), &"dusty", "a state made only in data changes")
	expect_equal(band(run, "stick_1", "dust"), &"", "where it applies")


func _a_transformed_thing_keeps_its_state_by_the_axis() -> void:
	var pack := pack_of(_objects() + [thing("strip", "cord", "cloth", "S")])
	pack["events"] = [{"id": "torn", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]}]
	pack["actions"] = [{"id": "tear", "roles": ["actor", "target"], "requirements": {"kind": "has_capability", "role": "target", "capability": "covering"}}]
	pack["resolutions"] = [{"id": "tear_default", "action": "tear", "event": "torn", "effects": [{"kind": "transform", "subject_role": "target", "trigger": "torn"}]}]
	pack["transformations"] = [
		{"id": "tear_rag", "source": "rag", "trigger": "torn", "result": "strip", "quantity": "copy", "properties": {}, "relations": {}},
		{"id": "vitrify", "source": "sail", "trigger": "torn", "result": "jar", "quantity": "copy", "properties": {}, "relations": {}}]
	var run = start(pack, _placed())
	if run == null:
		return
	set_amount(run, "rag_1", 0.9)
	set_amount(run, "sail_1", 0.9)
	var service = load("res://src/domain/world/transformation_service.gd").new(run.owners.entities, run.owners.relations, run.content, run.runtime.requirement_evaluator, run.runtime.effective_physical_profiles)
	for id in ["rag_1", "sail_1"]:
		service.apply(ref(id), service.find(ref(id), &"torn"), load("res://src/domain/world/semantic_change_set.gd").new())
	expect_equal(amount(run, "rag_1"), 1.0, "a small strip of a wet cloth is as wet as it can be; the rest runs off")
	expect_equal(band(run, "rag_1"), &"soaked", "in the same band")
	expect_equal(run.owners.entities.get_entity(DomainId.entity(&"sail_1")).state_overrides(), {}, "what has no such state carries none")


## Water is what a thing can hold times how full it is, and pieces share it.
func _water_is_shared_out_when_a_thing_comes_apart() -> void:
	var pack := pack_of(_objects() + [thing("strip", "cord", "cloth", "S"), thing("tarp", "sheet", "cloth", "L")])
	var piece := {"result": "rag", "quantity": "reset", "properties": {}}
	pack["events"] = [{"id": "torn", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]}]
	pack["actions"] = [{"id": "tear", "roles": ["actor", "target"], "requirements": {"kind": "has_capability", "role": "target", "capability": "covering"}}]
	pack["resolutions"] = [{"id": "tear_default", "action": "tear", "event": "torn", "effects": [{"kind": "transform", "subject_role": "target", "trigger": "torn"}]}]
	pack["transformations"] = [
		{"id": "in_two", "source": "rag", "trigger": "torn", "result": "rag", "quantity": "copy", "properties": {}, "relations": {}, "by_products": [piece]},
		{"id": "in_scraps", "source": "sail", "trigger": "torn", "result": "strip", "quantity": "copy", "properties": {}, "relations": {}, "by_products": [piece, piece]},
		{"id": "sewn", "source": "note", "trigger": "torn", "result": "tarp", "quantity": "copy", "properties": {}, "relations": {}}]
	for case in [["rag_1", 0.8, 0.4], ["sail_1", 0.45, 0.8], ["note_1", 0.72, 0.05]]:
		var run = start(pack.duplicate(true), {case[0]: String(case[0]).trim_suffix("_1")})
		if run == null:
			return
		set_amount(run, case[0], case[1])
		var before := _water(run)
		var service = load("res://src/domain/world/transformation_service.gd").new(run.owners.entities, run.owners.relations, run.content, run.runtime.requirement_evaluator, run.runtime.effective_physical_profiles)
		service.apply(ref(case[0]), service.find(ref(case[0]), &"torn"), load("res://src/domain/world/semantic_change_set.gd").new())
		expect(absf(_water(run) - before) < 0.000001, "%s: %.6f of water, then %.6f" % [case[0], before, _water(run)])
		for entity in run.owners.entities.entities():
			expect(absf(amount(run, String(entity.id.value)) - case[2]) < 0.000001, "%s: every piece is as full: %s" % [case[0], amount(run, String(entity.id.value))])


func _a_quiet_change_is_no_change() -> void:
	var run = start(pack_of(_objects(), {}, RAIN), _placed())
	if run == null:
		return
	var rag = DomainId.entity(&"rag_1")
	var first: int = run.owners.entities.revision_of(rag)
	advance(run, 300)
	expect_equal(run.owners.entities.revision_of(rag) - first, 2, "a cloth that went from dry to soaked changed twice")


func _nonsense_does_not_load() -> void:
	var axis := {"id": "dust", "min": 0, "max": 1, "initial": 0, "applies_when": {"form": {"flatness": {"min": 0.5}}},
		"bands": [{"id": "clean", "from": 0}, {"id": "dusty", "from": 0.5}], "perceived_by": ["look"], "on_split": "copy", "changes_over_time": true}
	for key in axis:
		var short := axis.duplicate(true)
		short.erase(key)
		refused(pack_of([], {"state_axes": [short]}), String(key), "a state without %s" % key)
	refused(pack_of([], {"state_axes": [axis.merged({"perceived_by": []}, true)]}), "perceived_by", "a state no one could notice")
	refused(pack_of([], {"state_axes": [axis.merged({"bands": [{"id": "clean", "from": 0.2}]}, true)]}), "bands", "bands that leave a gap")
	refused(pack_of([], {"state_axes": [axis.merged({"on_split": "share"}, true)]}), "capacity", "a state shared out that nothing holds")
	var open_air := {"id": "x", "channel": "exposure", "unit": "per_second", "conditions": [{"condition": "rain", "without": 0, "with": 1}], "protection": "rain", "into_closed": 0}
	expect(load_pack(pack_of([], {"stimuli": [open_air]})).ok, "a pack may add an exposure")
	refused(pack_of([], {"stimuli": [open_air.merged({"conditions": [{"condition": "rian", "without": 0, "with": 1}]}, true)]}), "rian", "an unknown weather condition")
	refused(pack_of([], {"stimuli": [open_air.merged({"protection": "rian"}, true)]}), "rian", "an unknown protection")
	var closed_unsaid := open_air.duplicate()
	closed_unsaid.erase("into_closed")
	refused(pack_of([], {"stimuli": [closed_unsaid]}), "into_closed", "an exposure that does not say what reaches a closed thing")
	refused(pack_of([], {"stimuli": [{"id": "x", "channel": "telepathy", "unit": "once"}]}), "telepathy", "an unknown channel")
	var wet := {"id": "x", "stimulus": "rain_water", "receiver": {"material": {"absorbency": {"min": 0.05}}}, "effects": [{"effect": "soak"}]}
	expect(load_pack(pack_of([], {"rules": [wet]})).ok, "the base of these cases loads")
	refused(pack_of([], {"rules": [wet.merged({"stimulus": "rainn"}, true)]}), "rainn", "an unknown stimulus")
	refused(pack_of([], {"rules": [wet.merged({"effects": [{"effect": "soack"}]}, true)]}), "soack", "an unknown effect")
	refused(pack_of([], {"rules": [wet.merged({"effects": [{"effect": "soak", "amount": 40}]}, true)]}), "amount", "a parameter out of its bounds")
	refused(pack_of([], {"rules": [wet.merged({"effects": [{"effect": "soak", "force": 1}]}, true)]}), "force", "an unknown parameter")
	refused(pack_of([], {"rules": [wet.merged({"receiver": {"material": {"absorbent": true}}}, true)]}), "absorbent", "an unknown trait")
	for receiver in [[{"material": {"id": "clothh"}}, "clothh"], [{"material": {"family": "clothes"}}, "clothes"], [{"form": {"family": "hollows"}}, "hollows"], [{"form": {"id": ["bowl", "bowll"]}}, "bowll"]]:
		refused(pack_of([], {"rules": [wet.merged({"receiver": receiver[0]}, true)]}), receiver[1], "an unknown name in a receiver")
		refused(pack_of([], {"affordances": [{"id": "x", "when": receiver[0]}]}), receiver[1], "an unknown name in an affordance")
	refused(pack_of([], {"rules": [wet.merged({"receiver": {"material": {"absorbency": {"min": 0.91, "max": 0.99}}}}, true)]}), "nothing", "a receiver nothing can be")
	refused(pack_of([], {"rules": [wet.merged({"receiver": {"material": {"absorbency": {"min": 7}}}}, true)]}), "absorbency", "a bound outside the trait")
	refused(pack_of([], {"affordances": [{"id": "x", "when": {"material": {"absorbency": {"min": 0.91, "max": 0.99}}}}]}), "nothing", "an affordance nothing can have")
	var misspelt := pack_of([])
	misspelt["compositon"] = misspelt.composition
	misspelt.erase("composition")
	refused(misspelt, "compositon", "an unknown section of a pack")
	refused(pack_of([thing("rock", "chunk", "stone", "S").merged({"properties": {"x": 1}})]), "properties", "an unknown field of an object of parts")
	var solid := thing("rock", "chunk", "stone", "S")
	solid.parts[0]["closed"] = true
	refused(pack_of([solid]), "closed", "a closed thing with no hollow")
	refused(pack_of([], {"rules": [wet.merged({"compare": {"strength": "stimulus.strength", "against": "receiver.toughness"}}, true)]}), "compare", "a blow that lasts")
	refused(pack_of([], {"effects": [{"id": "x", "operation": "vanish", "parameters": {}}]}), "vanish", "an operation that does not exist")
	refused(pack_of([], {"effects": [{"id": "x", "operation": "change_state", "parameters": {"axis": {"default": "moisture"}}}]}), "amount", "an effect without what its operation needs")
	refused(pack_of([], {"effects": [{"id": "x", "operation": "change_state", "parameters": {"axis": {"default": "wetness"}, "amount": {"default": 0.1, "min": 0, "max": 1}}}]}), "wetness", "an effect on an unknown state")
	var once := {"id": "x", "stimulus": "shaking_out", "receiver": {"material": {"breaks": "shatters"}}, "effects": [{"effect": "shatter"}]}
	refused(pack_of([], {"rules": [once]}), "split", "an operation nothing carries out yet")
	refused(pack_of([], {"rules": [once.merged({"effects": [{"effect": "smell_out"}]}, true)],
		"effects": [{"id": "smell_out", "operation": "emit", "parameters": {}, "emits": [{"stimulus": "shaking_out", "strength": 1.0}]}]}), "shaking_out", "a chain that feeds itself")
	var tied := wet.merged({"group": "wetting"})
	refused(pack_of([], {"rules": [tied, tied.merged({"id": "y"}, true)]}), "wetting", "two rules that tie in a group")
	expect(load_pack(pack_of([], {"rules": [tied, tied.merged({"id": "y", "receiver": {"material": {"absorbency": {"min": 0.05}, "flexibility": {"min": 0.5}}}}, true)]})).ok, "the more specific one wins")
	var pack := pack_of(_objects())
	pack["dynamic_processes"] = [{"id": "x", "property": "moisture", "target_property": "moisture", "rate": 0.1, "duration": 1.0}]
	pack["environmental_responses"] = [{"id": "x", "condition": "rain", "target_property": "moisture", "rate": 0.1}]
	pack.erase("dynamic_processes")
	refused(pack, "moisture", "a second writer of a state")
	refused(_event_pack("knok", "target"), "knok", "an event that sets off an unknown stimulus")
	refused(_event_pack("knock", "victim"), "victim", "an event that aims at no role of its own")


func _event_pack(stimulus: String, role: String) -> Dictionary:
	var pack := _spill_pack(_objects())
	pack.events[1].emits = [{"stimulus": stimulus, "strength": 1.0, "to": role}]
	return pack
