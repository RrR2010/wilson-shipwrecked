extends "res://tests/headless/support/composition_case.gd"

## The World answers what is done to it: what hangs comes down, light things fly, heavy
## ones hit back, and an animal hides things unseen. All of it from form, material and
## relations of things that exist only in this test.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const ActionAttemptabilityService = preload("res://src/domain/actions/action_attemptability_service.gd")
const RequirementPredicateEvaluator = preload("res://src/domain/actions/requirement_predicate_evaluator.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const ActionOutcomeSelector = preload("res://src/domain/actions/action_outcome_selector.gd")
const EffectivePropertyValueResolver = preload("res://src/domain/physical/effective_property_value_resolver.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")

const MAST := {"id": "mast", "parts": [{"role": "trunk", "form": "trunk", "material": "wood", "size": "L"}]}
const KNOCKS := {"event": "knocked", "chance": 1.0, "harm": 0.2, "most": 0.05, "light": 0.05}


func _run() -> void:
	_what_can_be_shaken_and_kicked_follows_from_the_parts()
	_shaking_brings_down_what_hangs()
	_what_hangs_is_out_of_reach_until_it_falls()
	_a_light_thing_flies_and_a_heavy_one_hits_back()
	_a_soft_thing_falls_without_hurting()
	_growth_hangs_first()
	_a_blow_in_waiting_survives_a_load()
	_being_hit_hurts_and_teaches()
	_the_thief_hides_things_and_he_still_believes_them_there()
	_the_thief_waits_until_nobody_is_near()
	_what_he_balances_may_fall()
	_a_fall_from_his_head_is_felt_and_learned()
	_nonsense_does_not_load()
	_completed = true


func _objects() -> Array:
	return [MAST, thing("weight", "chunk", "stone", "S"), thing("rag", "sheet", "leaf", "S"), thing("ball", "sphere", "leather", "S"),
		thing("slab", "chunk", "stone", "L"), thing("jar", "flask", "glass", "S"), thing("board", "plate", "wood", "M"), thing("bin", "box", "wood", "M")]


func _pack() -> Dictionary:
	var pack := pack_of(_objects())
	pack["places"] = [{"id": "beach", "point": [0, 0]}, {"id": "far", "point": [60, 0]}]
	pack["knocks"] = KNOCKS
	pack["events"] = [
		{"id": "shaken", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "shaking_out", "strength": 1.0, "to": "target"}]},
		{"id": "kicked", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "kicked", "strength": 1.0, "to": "target"}]},
		{"id": "knocked", "perceptible_roles": ["target", "source"], "modalities": ["vision"], "sudden": true},
		{"id": "came_down", "perceptible_roles": ["target", "source"], "modalities": ["vision"], "sudden": true}]
	pack.scenario["wilson_point"] = [0.5, 0]
	return pack


func _begin(placements: Array, pack: Dictionary = _pack()):
	pack.scenario.placements = placements
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	expect(boot.ok, "the run starts: %s" % [boot.diagnostics])
	return {"owners": boot.owners, "runtime": boot.runtime, "content": content.value, "clock": 0} if boot.ok else null


static func _at(id: String, type: String, x: float, hangs_from: String = "") -> Dictionary:
	var result := {"id": id, "type": type, "place": "beach", "point": [x, 0]}
	if hangs_from != "":
		result["related"] = {"relation": "hangs_from", "to": hangs_from}
	return result


func _do(run: Dictionary, event: String, target: String, turn: int = 0) -> Array:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", ref(target))
	return run.runtime.world_advance.react([WorldEvent.new(DomainId.event_definition(StringName(event)), null, bindings, StringName("done_%d" % turn))]).events


static func _of(events: Array, name: String) -> Array:
	return events.filter(func(event): return event.event_type.value == StringName(name))


static func _hangs(run: Dictionary, id: String) -> bool:
	return run.runtime.world_query.out_of_reach(ref(id))


func _shake_until_down(run: Dictionary, host: String, id: String) -> Array:
	for turn in 40:
		var events := _do(run, "shaken", host, turn)
		if not _hangs(run, id):
			return events
		advance(run)
	expect(false, "%s comes down in the end" % id)
	return []


func _what_can_be_shaken_and_kicked_follows_from_the_parts() -> void:
	var run = start(_pack_without_points(), {"mast_1": "mast", "ball_1": "ball", "slab_1": "slab", "board_1": "board", "bin_1": "bin", "rag_1": "rag"})
	if run == null:
		return
	for found in [["mast_1", true, true], ["ball_1", true, true], ["slab_1", false, true], ["board_1", false, false], ["bin_1", true, false], ["rag_1", false, false]]:
		expect_equal(can(run, found[0], "shakeable"), found[1], "%s can be shaken" % found[0])
		expect_equal(can(run, found[0], "kickable"), found[2], "%s can be kicked" % found[0])
	for capability in ["graspable", "structural_member", "impact_surface", "receives_impact", "sittable"]:
		expect(not can(run, "mast_1", capability), "what stands rooted is not %s" % capability)


func _pack_without_points() -> Dictionary:
	var pack := pack_of(_objects())
	return pack


func _shaking_brings_down_what_hangs() -> void:
	var run = _begin([_at("mast_1", "mast", 0), _at("weight_1", "weight", 0, "mast_1")])
	if run == null:
		return
	var events := _shake_until_down(run, "mast_1", "weight_1")
	var down := _of(events, "shaken_down")
	expect_equal(down.size(), 1, "one thing came down")
	if down.size() == 1:
		expect(down[0].bindings.get_subject(&"source").equals(ref("mast_1")), "from what was shaken")
		expect_equal(down[0].details.get("material"), "stone", "and says what it is made of")
		expect_equal(down[0].details.get("onto"), "ground", "and what it landed on")
	var hits := _of(events, "knocked")
	expect(hits.size() == 1 and hits[0].bindings.get_subject(&"target").equals(RuntimeWorldRef.wilson()), "it hit who stood under it")
	expect(run.owners.entities.get_entity(DomainId.entity(&"weight_1")).point.distance_to(Vector2.ZERO) < 3.0, "it lies near by")


func _what_hangs_is_out_of_reach_until_it_falls() -> void:
	var run = _begin([_at("mast_1", "mast", 0), _at("weight_1", "weight", 0, "mast_1")])
	if run == null:
		return
	expect(_hangs(run, "weight_1"), "it hangs out of reach")
	_shake_until_down(run, "mast_1", "weight_1")
	expect(not _hangs(run, "weight_1"), "and not once it lies on the ground")


func _a_light_thing_flies_and_a_heavy_one_hits_back() -> void:
	var run = _begin([_at("ball_1", "ball", 1), _at("slab_1", "slab", -1), _at("weight_1", "weight", 2)])
	if run == null:
		return
	expect_equal(_of(_do(run, "kicked", "ball_1"), "rolled_off").size(), 1, "the ball rolls off")
	_do(run, "kicked", "weight_1", 1)
	var ball: float = run.owners.entities.get_entity(DomainId.entity(&"ball_1")).point.distance_to(Vector2(1, 0))
	var stone: float = run.owners.entities.get_entity(DomainId.entity(&"weight_1")).point.distance_to(Vector2(2, 0))
	expect(ball > 1.0 and ball < 3.0 and stone < ball, "a round light thing goes further: %.2f and %.2f" % [ball, stone])
	var events := _do(run, "kicked", "slab_1", 2)
	expect(_of(events, "rolled_off").is_empty() and _of(events, "knocked").size() == 1, "the slab stays and his toe hurts")


func _a_soft_thing_falls_without_hurting() -> void:
	var run = _begin([_at("mast_1", "mast", 0), _at("rag_1", "rag", 0, "mast_1")])
	if run == null:
		return
	expect(_of(_shake_until_down(run, "mast_1", "rag_1"), "knocked").is_empty(), "nobody feels a leaf")


func _growth_hangs_first() -> void:
	var pack := _pack()
	pack["properties"] = [{"id": "bears", "family": "boolean"}, {"id": "bud", "family": "number", "min": 0.0, "max": 1.0}, {"id": "buds", "family": "number", "min": 0.0}]
	pack.entities[0]["capabilities"] = ["growth_substrate"]
	pack.entities[0]["base_properties"] = {"bears": true}
	pack["growth"] = [{"id": "weights", "product": "weight", "required_capability": "growth_substrate",
		"requirement": {"kind": "property_compare", "role": "subject", "property": "bears", "op": "==", "value": true},
		"progress_property": "bud", "cycle_property": "buds", "seconds_per_attempt": 10, "chance": 1.0, "relation": "hangs_from",
		"max_per_host": 1, "max_per_place": 9, "falls": {"event": "came_down", "within": 2.0, "hangs": 2}}]
	var run = _begin([_at("mast_1", "mast", 0)], pack)
	if run == null:
		return
	var fallen := 0
	for step in 45:
		fallen += _of(advance(run), "came_down").size()
	expect_equal(fallen, 0, "the first two hang")
	for step in 60:
		fallen += _of(advance(run), "came_down").size()
	expect_equal(fallen, 1, "a third sends the oldest down, and then the ground has enough")


func _a_blow_in_waiting_survives_a_load() -> void:
	var run = _begin([_at("mast_1", "mast", 0), _at("jar_1", "jar", 0, "mast_1")])
	if run == null:
		return
	_shake_until_down(run, "mast_1", "jar_1")
	var copy := reloaded(run)
	expect_equal(saved(copy), saved(run), "saved as it was")
	expect(not _of(advance(copy), "thing_shattered").is_empty(), "the jar still breaks as it lands")


## A whole Wilson over the island's own words and feelings.
func _rig(placements: Array, own: Dictionary = {}, knowledge: Array = []):
	var pack: Dictionary = ContentPackLoader.read("res://content/first_island.json")
	pack.entities.append_array(_objects())
	pack.merge(own, true)
	pack.scenario.placements = placements
	pack.scenario.knowledge.append_array(knowledge)
	pack.scenario["wilson_point"] = [0.5, 0]
	pack.scenario["wilson_place"] = "beach"
	for place in pack.places:
		place["point"] = {"beach": [0, 0], "grove": [60, 0], "spring_wood": [120, 0], "rocky_coast": [180, 0], "cave_mouth": [240, 0]}[place.id]
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the island loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"))
	expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig if failure.is_empty() else null


func _being_hit_hurts_and_teaches() -> void:
	var rig = _rig([_at("slab_1", "slab", 1), _at("spring_1", "spring", 3).merged({"quantity": 5}), _at("food_1", "root_patch", -3).merged({"quantity": 4})])
	if rig == null:
		return
	var hit := false
	var before := 1.0
	for step in 2400:
		before = rig.owners.wilson_body_state.vitality
		var trace = rig.step()
		if not _of(trace.stage_results.get(&"committed_events", []), "knocked").is_empty():
			hit = true
			break
	expect(hit, "sooner or later he kicks the only thing there is")
	if not hit:
		return
	expect(rig.owners.emotions.active().any(func(state): return state.emotion == &"pain"), "it hurts")
	var lost: float = before - rig.owners.wilson_body_state.vitality
	expect(lost > 0.0 and lost < 0.06, "a little: %.3f" % lost)
	expect(rig.owners.experience.chance(&"kick", {&"target": &"slab"}, ExperienceLedger.HURTS, ["act"]) > 0.0, "and he expects it next time")


func _thief(placements: Array):
	return _rig(placements + [{"id": "thief", "type": "gerald", "place": "beach", "point": [20, 0], "actor": "gerald_trickster"},
		{"id": "slab_far", "type": "slab", "place": "grove", "point": [60, 5]}])


func _acts(rig):
	return ActorActService.new(rig.owners.actors, rig.owners.entities, rig.runtime.world_query, rig.content,
		rig.runtime.action_execution, rig.runtime.world_commands, rig.owners.run_random.run_seed)


func _the_thief_hides_things_and_he_still_believes_them_there() -> void:
	var rig = _thief([_at("weight_1", "weight", 14)])
	if rig == null:
		return
	rig.step()
	var before = rig.owners.beliefs.location_entry(ref("weight_1"))
	expect(before != null, "he saw it")
	var acts = _acts(rig)
	var names: Array = []
	for step in 400:
		names.append_array(acts.advance(STEP_SECONDS).events.map(func(event): return String(event.event_type.value)))
	expect_equal(names.slice(0, 2), ["snatched", "laid_down"], "it takes it and leaves it somewhere")
	var entity = rig.owners.entities.get_entity(DomainId.entity(&"weight_1"))
	expect_equal(String(entity.place_id.value), "grove", "in another place")
	expect(entity.point.distance_to(Vector2(60, 5)) <= 1.01, "behind something big")
	var after = rig.owners.beliefs.location_entry(ref("weight_1"))
	expect(after == before and not after.missing, "he still believes it is where it was")


func _the_thief_waits_until_nobody_is_near() -> void:
	var rig = _thief([_at("weight_1", "weight", 3)])
	if rig == null:
		return
	var acts = _acts(rig)
	var events: Array = []
	for step in 100:
		events.append_array(acts.advance(STEP_SECONDS).events)
	expect(_of(events, "snatched").is_empty(), "not under his nose")


func _what_he_balances_may_fall() -> void:
	var rig = _rig([_at("ball_1", "ball", 1), _at("board_1", "board", 1), _at("rag_1", "rag", 1), _at("rag_2", "rag", 1)])
	if rig == null:
		return
	rig.owners.entities.get_entity(DomainId.entity(&"rag_2")).set_property_override(DomainId.property(&"moisture"), 1.0)
	var falls := {}
	for id in ["ball_1", "board_1", "rag_1", "rag_2"]:
		falls[id] = _falls(rig, id)
		expect_equal(falls[id], _falls(rig, id), "the same seed drops %s as often" % id)
	expect(falls.ball_1 > 140, "a ball hardly ever stays up: %s of 200" % falls.ball_1)
	expect(falls.board_1 < 60 and falls.rag_1 < 60, "a flat or a limp thing mostly does: %s" % falls)
	expect(falls.rag_2 > falls.rag_1 + 40, "a wet one slips more: %s" % falls)
	var run = _begin([_at("ball_1", "ball", 1), _at("weight_1", "weight", 1), _at("jar_1", "jar", 1)], _dropping())
	if run == null:
		return
	expect_equal(_of(_do(run, "slipped_off", "ball_1"), "rolled_off").size(), 1, "the ball rolls away")
	expect_equal(_of(_do(run, "slipped_off", "weight_1", 1), "knocked").size(), 1, "the stone finds his toe")
	expect_equal(_of(_do(run, "slipped_off", "jar_1", 2), "thing_shattered").size(), 1, "the jar breaks")


func _dropping() -> Dictionary:
	var pack := _pack()
	pack.events.append({"id": "slipped_off", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "sudden": true, "mishap": true,
		"emits": [{"stimulus": "dropped", "strength": 1.0, "to": "target"}, {"stimulus": "fall", "strength": 0.4, "to": "target"}]})
	return pack


func _falls(rig, id: String) -> int:
	var query = rig.runtime.world_query
	var values = EffectivePropertyValueResolver.new(query)
	var selector = ActionOutcomeSelector.new(RequirementPredicateEvaluator.new(query, query, values), values, rig.owners.run_random)
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", ref(id))
	var outcomes: Array = rig.content._action_resolution_definitions[&"balance_on_head_default"].outcomes
	return range(200).filter(func(index): return selector.select(outcomes, bindings, StringName("try_%d" % index)).event_type.value == &"slipped_off").size()


func _a_fall_from_his_head_is_felt_and_learned() -> void:
	var rig = _rig([_at("ball_1", "ball", 1), _at("spring_1", "spring", 3).merged({"quantity": 5}), _at("food_1", "root_patch", -3).merged({"quantity": 4})], {},
		[{"action": "balance_on_head", "need": "stimulation", "confidence": 0.9, "expected_relief": 0.6}])
	if rig == null:
		return
	for step in 3000:
		# Only what this step raised: a mild embarrassment is otherwise pushed out by four stronger feelings.
		rig.owners.emotions.clear()
		var trace = rig.step()
		if not _of(trace.stage_results.get(&"committed_events", []), "slipped_off").is_empty():
			expect(rig.owners.emotions.active().any(func(state): return state.emotion == &"embarrassment"), "he is embarrassed")
			expect(not rig.owners.emotions.active().any(func(state): return state.emotion == &"pride" and state.age == 0.0), "and the fall makes him no prouder")
			expect(rig.owners.experience.entry(&"balance_on_head", {&"target": &"ball"}).outcomes.has(&"slipped_off"), "and remembers how it went")
			expect(rig.runtime.world_query.get_outgoing_relations(ref("ball_1"), DomainId.relation_type(&"held_by")).is_empty(), "it is out of his hands")
			return
	expect(false, "sooner or later he drops the ball")


func _nonsense_does_not_load() -> void:
	var pack := _pack()
	pack["knocks"] = {"event": "knocked"}
	refused(pack, "knocks requires", "half a blow")
	pack = _pack()
	pack["knocks"] = KNOCKS.merged({"event": "nothing"}, true)
	refused(pack, "known event", "a blow without its event")
