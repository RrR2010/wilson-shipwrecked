extends SceneTree

## Region plus point: what he perceives by proximity, what he remembers of where a
## thing was, walking that takes time, and distance that costs effort.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const SubjectRelevance = preload("res://src/domain/cognition/subject_relevance.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/distance_island.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS space_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL space_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var rig = _rig()
	if rig == null:
		return
	_test_sight(rig)
	_test_memory_of_the_point(rig)
	_test_walking_takes_time()
	_test_effort_from_distance()
	_test_nearest_place()
	_test_acts_need_the_same_place()
	_test_spawned_things_keep_the_point()
	_test_points_survive_a_save()
	_test_content_without_points_is_untouched()
	_completed = true


func _test_sight(rig) -> void:
	var believed = BelievedWorld.new(rig.owners.beliefs)
	_check(believed.kind_of(_thing(&"stone_1")) == &"stone", "a thing 3 m away is seen")
	_check(believed.kind_of(_thing(&"coconut_1")) == &"coconut", "a thing 9 m away is seen")
	_check(believed.kind_of(_thing(&"bush_1")) == &"", "a thing 24 m away is not seen")
	_check(believed.kind_of(_thing(&"palm_1")) == &"tall_palm", "a landmark of a neighbouring region is seen")
	_check(believed.property_value(_thing(&"palm_1"), &"colour") == null, "from afar only what it is shows")
	_check(believed.kind_of(_thing(&"palm_2")) == &"", "a landmark two regions away is not seen")


func _test_memory_of_the_point(rig) -> void:
	var entry = rig.owners.beliefs.location_entry(_thing(&"coconut_1"))
	_check(entry != null and entry.point == Vector2(9, 0), "he remembers the point where he saw it")
	var palm = rig.owners.beliefs.location_entry(_thing(&"palm_1"))
	_check(palm != null and palm.point == Vector2(30, -3) and palm.proposition.claim.object.equals(
		RuntimeWorldRef.place(DomainId.place(&"grove"))), "and the region of a landmark seen afar")


func _test_walking_takes_time() -> void:
	var rig = _rig(false)
	var wilson = RuntimeWorldRef.wilson()
	rig.motion.request_move(wilson, _thing(&"coconut_1"))
	rig.motion.tick()
	_check(rig.motion.get_status(wilson) == MotionPort.MotionStatus.MOVING, "9 m is not walked in one step")
	_check(rig.motion.get_point(wilson) == Vector2(1.5, 0), "he walks 3 m/s: %s" % rig.motion.get_point(wilson))
	for index in range(5):
		rig.motion.tick()
	_check(rig.motion.get_status(wilson) == MotionPort.MotionStatus.ARRIVED, "9 m take six steps")
	rig.motion.request_move(wilson, _thing(&"bush_1"))
	for index in range(20):
		rig.motion.tick()
		rig.composition._follow()
	_check(rig.owners.wilson_world_state.point == Vector2(24, 0), "Wilson is where he walked")
	_check(rig.owners.wilson_world_state.place_id.value == &"grove", "and in the region of what he walked to")


func _test_effort_from_distance() -> void:
	var rig = _rig()
	var near := _effort(rig, &"coconut_1")
	var far := _effort(rig, &"palm_1")
	# The full walk is this island's 56 m.
	_check(is_equal_approx(near, 0.25 * 9.0 / 56.0), "9 m cost 9/56 of the effort term, got %f" % near)
	_check(is_equal_approx(far, 0.25 * Vector2(30, -3).length() / 56.0), "a farther walk still costs more, got %f" % far)


func _effort(rig, id: StringName) -> float:
	for candidate in rig.offers(rig.source.generate()):
		if candidate.intention_id.value == &"talk_to" and candidate.bindings.get_subject(&"target").equals(_thing(id)):
			for reason in candidate.reasons:
				if reason.term == DecisionRules.Term.EFFORT:
					return reason.value
			return 0.0
	_failures.append("no offer to talk to %s" % id)
	return -1.0


func _test_nearest_place() -> void:
	var present: Array = []
	for index in range(20):
		present.append(RuntimeWorldRef.entity(DomainId.entity(StringName("thing_%02d" % index))))
	var nearest: Array = [present[17], present[3]]
	var why: Dictionary = SubjectRelevance.choose(present, [], [], [], 0, [], nearest)
	_check(why.get(present[17].key()) == SubjectRelevance.NEAREST, "the nearest thing has its place")


func _test_acts_need_the_same_place() -> void:
	var rig = _rig(false)
	var content = rig.content
	for case in [[&"bush_1", false], [&"stone_1", true]]:
		var bindings = RoleBinding.new()
		bindings.bind(&"actor", RuntimeWorldRef.wilson())
		bindings.bind(&"target", _thing(case[0]))
		var result = rig.runtime.action_execution.start(
			StringName("try_%s" % case[0]), content.get_action_definition(DomainId.action(&"talk_to")),
			content.get_action_resolution_definition(&"talk_to_default"), bindings
		)
		_check((result != null) == case[1], "acting on %s from the beach: %s" % [case[0], case[1]])


func _test_spawned_things_keep_the_point() -> void:
	var rig = _rig(false)
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _thing(&"coconut_1"))
	var change_set = preload("res://src/domain/world/semantic_change_set.gd").new()
	# The composed service of the run, the one its commands use.
	var service = rig.runtime.world_commands._transformations
	var definition = service.find(_thing(&"coconut_1"), &"split")
	_check(definition != null, "the coconut splits")
	service.apply(_thing(&"coconut_1"), definition, change_set)
	for entity in rig.owners.entities.entities():
		if String(entity.id.value).begins_with("coconut_1"):
			_check(entity.point == Vector2(9, 0), "%s is where the coconut was" % entity.id.value)


func _test_points_survive_a_save() -> void:
	var rig = _rig()
	var copy = rig.restored_copy()
	_check(copy.owners.wilson_world_state.point == Vector2(0, 0), "Wilson's point is saved")
	_check(copy.owners.entities.get_entity(DomainId.entity(&"bush_1")).point == Vector2(24, 0), "a thing's point is saved")
	var entry = copy.owners.beliefs.location_entry(_thing(&"coconut_1"))
	_check(entry != null and entry.point == Vector2(9, 0), "the remembered point is saved")


func _test_content_without_points_is_untouched() -> void:
	var rig = _rig(true, "res://tests/headless/fixtures/experience_island.json")
	_check(rig.owners.wilson_world_state.point == null, "no point where content gives none")
	_check(rig.owners.beliefs.location_entry(_thing(&"stone_1")) == null, "and no location memory without others")


func _thing(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _rig(stepped: bool = true, path: String = FIXTURE):
	var text := FileAccess.get_file_as_string(path)
	var pack: Dictionary = JSON.parse_string(text)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	if not (content.ok and layout.ok):
		_failures.append("fixture does not load: %s %s" % [content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 1, content.value.get_wilson_profile_definition(&"explorer"))
	_check(failure.is_empty(), "rig starts: %s" % failure)
	if stepped:
		rig.step()
	return rig


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
