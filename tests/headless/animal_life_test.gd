extends "res://tests/headless/support/composition_case.gd"

## Block 3 of the composition design, animals: one that lives by what it smells and
## fears, all of it data. The food, and a second animal, exist only in this test.

const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EATS := {"id": "eats", "resolution": "nibble_default", "drawn_by": ["food"], "every": 5.0}
const CRAB := {"id": "scuttler", "default_mode": "idle", "size": "S", "wary_within": 4.0, "home": "hole", "walk_speed": 2.0, "acts": [EATS]}
const RAT := {"id": "gnawer", "default_mode": "idle", "size": "M", "wary_within": 3.0, "acts": [
	{"id": "gnaws", "resolution": "nibble_default", "drawn_by": ["rotten"], "least_smell": 0.2, "every": 5.0}]}


func _run() -> void:
	_it_walks_to_food_it_smells_and_eats_it()
	_what_does_not_smell_is_nothing_to_it()
	_the_stronger_smell_draws_it()
	_it_runs_from_what_is_bigger()
	_it_leaves_a_meal_for_a_fright()
	_a_second_animal_is_data()
	_a_walk_home_survives_a_load()
	_nonsense_does_not_load()
	_completed = true


func _pack(placements: Array, actors: Array = [CRAB, RAT]) -> Dictionary:
	var pack := pack_of([thing("moon_fruit", "chunk", "flesh", "S"), thing("stick", "rod", "wood", "M"),
		{"id": "crab", "categories": ["animal"]}, {"id": "rat", "categories": ["animal"]}])
	pack["places"] = [{"id": "beach", "point": [0, 0]}, {"id": "hole", "point": [40, 0]}]
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	pack["events"] = [{"id": "nibbled", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]}]
	pack["actions"] = [{"id": "nibble", "roles": ["actor", "target"], "requirements": {"kind": "has_category", "role": "actor", "category": "animal"}}]
	pack["resolutions"] = [{"id": "nibble_default", "action": "nibble", "duration": 2.0, "commit_fraction": 0.5, "event": "nibbled",
		"effects": [{"kind": "destroy", "subject_role": "target"}]}]
	pack["actors"] = actors
	pack.scenario["wilson_point"] = [-60, 0]
	pack.scenario.placements = placements
	return pack


static func _at(id: String, type: String, x: float, actor: String = "") -> Dictionary:
	var result := {"id": id, "type": type, "place": "beach", "point": [x, 0]}
	if actor != "":
		result["actor"] = actor
	return result


func _rig(placements: Array):
	var pack := _pack(placements)
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"))
	expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig if failure.is_empty() else null


func _acts(rig):
	return ActorActService.new(rig.owners.actors, rig.owners.entities, rig.runtime.world_query, rig.content,
		rig.runtime.action_execution, rig.runtime.world_commands, rig.owners.run_random.run_seed)


func _entity(rig, id: String):
	return rig.owners.entities.get_entity(DomainId.entity(StringName(id)))


func _gone(rig, id: String) -> bool:
	return _entity(rig, id).lifecycle != EntityInstance.Lifecycle.ACTIVE


func _it_walks_to_food_it_smells_and_eats_it() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("fruit_1", "moon_fruit", 8)])
	if rig == null:
		return
	var acts = _acts(rig)
	var steps := 0
	while not _gone(rig, "fruit_1") and steps < 60:
		var before: Vector2 = _entity(rig, "crab_1").point
		acts.advance(STEP_SECONDS)
		expect(before.distance_to(_entity(rig, "crab_1").point) <= 1.001, "it goes no faster than it walks")
		steps += 1
	expect(_gone(rig, "fruit_1"), "it ate the fruit")
	expect(steps >= 8 and _entity(rig, "crab_1").point == Vector2(8, 0), "where the fruit lay: %d steps" % steps)


func _what_does_not_smell_is_nothing_to_it() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("stick_1", "stick", 3), _at("fruit_1", "moon_fruit", 39)])
	if rig == null:
		return
	var acts = _acts(rig)
	for index in 60:
		acts.advance(STEP_SECONDS)
	expect_equal(_entity(rig, "crab_1").point, Vector2.ZERO, "it stays where it is")
	expect(not _gone(rig, "stick_1") and not _gone(rig, "fruit_1"), "the stick is no food and the fruit is too far")


func _the_stronger_smell_draws_it() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("fruit_1", "moon_fruit", 4), _at("fruit_2", "moon_fruit", -4)])
	if rig == null:
		return
	rig.owners.entities.set_state(DomainId.entity(&"fruit_2"), rig.content.composition.axis(&"decay"), 0.8)
	var acts = _acts(rig)
	for index in 9:
		acts.advance(STEP_SECONDS)
	expect(_gone(rig, "fruit_2") and not _gone(rig, "fruit_1"), "the rotten one first")


func _it_runs_from_what_is_bigger() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("rat_1", "rat", 2, "gnawer")])
	if rig == null:
		return
	var acts = _acts(rig)
	for index in 100:
		acts.advance(STEP_SECONDS)
	expect_equal(_entity(rig, "crab_1").point, Vector2(40, 0), "the small one runs to its hole")
	expect_equal(String(_entity(rig, "crab_1").place_id.value), "hole", "and is there")
	expect_equal(_entity(rig, "rat_1").point, Vector2(2, 0), "the bigger one does not mind it")
	# Wilson is bigger than either, and the one without a home just gets away.
	rig.owners.wilson_world_state.move_to(DomainId.place(&"beach"), Vector2(1, 0))
	for index in 20:
		acts.advance(STEP_SECONDS)
	expect(_entity(rig, "rat_1").point.x > 4.0, "it runs away from him: %s" % _entity(rig, "rat_1").point)


func _it_leaves_a_meal_for_a_fright() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("fruit_1", "moon_fruit", 1)])
	if rig == null:
		return
	var acts = _acts(rig)
	for index in 2:
		acts.advance(STEP_SECONDS)
	rig.owners.wilson_world_state.move_to(DomainId.place(&"beach"), Vector2(-1, 0))
	for index in 6:
		acts.advance(STEP_SECONDS)
	expect(not _gone(rig, "fruit_1") and _entity(rig, "crab_1").point.x > 1.5, "it leaves the fruit and runs: %s" % _entity(rig, "crab_1").point)


func _a_second_animal_is_data() -> void:
	var rig = _rig([_at("rat_1", "rat", 0, "gnawer"), _at("fruit_1", "moon_fruit", 2), _at("fruit_2", "moon_fruit", 6)])
	if rig == null:
		return
	rig.owners.entities.set_state(DomainId.entity(&"fruit_2"), rig.content.composition.axis(&"decay"), 0.8)
	var acts = _acts(rig)
	for index in 40:
		acts.advance(STEP_SECONDS)
	expect(_gone(rig, "fruit_2") and not _gone(rig, "fruit_1"), "this one eats only what is rotten")


func _a_walk_home_survives_a_load() -> void:
	var rig = _rig([_at("crab_1", "crab", 0, "scuttler"), _at("rat_1", "rat", 2, "gnawer"), _at("fruit_1", "moon_fruit", 1)])
	if rig == null:
		return
	var acts = _acts(rig)
	for index in 5:
		acts.advance(STEP_SECONDS)
	expect(rig.owners.actors.states().any(func(state): return state.walk_to != null), "it is on its way")
	var copy = rig.restored_copy()
	var others = _acts(copy)
	for index in 60:
		acts.advance(STEP_SECONDS)
		others.advance(STEP_SECONDS)
	expect(JSON.stringify(SimulationSnapshotService.new().capture_owners(rig.owners)) == JSON.stringify(SimulationSnapshotService.new().capture_owners(copy.owners)), "and goes on the same after a load")


func _nonsense_does_not_load() -> void:
	refused(_pack([], [CRAB.merged({"acts": [EATS.merged({"drawn_by": ["sulphur"]}, true)]}, true)]), "sulphur", "being drawn by an unknown smell")
	refused(_pack([], [CRAB.merged({"size": "XL"}, true)]), "size", "an unknown size")
	refused(_pack([], [CRAB.merged({"wary_within": -1}, true)]), "wary_within", "a negative distance")
	refused(_pack([], [CRAB.merged({"home": "moon"}, true)]), "home", "a home that is no place")
	refused(_pack([], [CRAB.merged({"claws": 2})]), "claws", "an unknown field")
	refused(_pack([], [CRAB.merged({"acts": [{"id": "x", "resolution": "nibble_default", "every": 5.0}]}, true)]), "wants", "an act on nothing in particular")
