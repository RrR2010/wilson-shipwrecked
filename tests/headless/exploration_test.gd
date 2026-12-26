extends SceneTree

## "Go look": the four motives, what an outing costs, the places he has been and
## the walk he can be pulled off.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/distance_island.json"
const GO := &"go_look"
const SEARCH := &"search_place"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS exploration_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL exploration_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_test_effort_scales_with_the_island()
	_test_need_with_nothing_known()
	_test_known_water_needs_no_look()
	_test_landmark_seen_afar()
	_test_bored_and_a_way_never_followed()
	_test_places_been_to()
	_test_an_outing_costs_more_in_bad_weather_to_the_cautious()
	_test_a_wanted_thing_that_is_gone()
	_test_walks_to_unknown_water()
	_completed = true


func _test_effort_scales_with_the_island() -> void:
	_check(is_equal_approx(Rules.effort_value(28.0, 0, 0.0, 56.0), 0.125), "half the island is half the walk")
	_check(is_equal_approx(Rules.effort_value(28.0, 0, 0.0), 0.25 * 28.0 / 30.0), "the default full walk is unchanged")
	var rig = _rig({})
	_check(is_equal_approx(rig.composition.explore.full_distance(), 56.0), "the full walk is the island's span")


func _test_need_with_nothing_known() -> void:
	var rig = _rig({&"thirst": 0.8})
	var found: Array = _looks(rig)
	_check(found.any(func(c): return _reason(c, Rules.Term.BODILY_NEED, &"thirst") > 0.0), "thirsty with no water known, he may go look")
	_check(found.all(func(c): return c.bindings.get_subject(&"place") != _place(&"beach")), "not where he stands")
	_check(found.all(func(c): return c.steps.size() == 1), "going to look is one walk")
	var calm = _rig({})
	_check(_looks(calm).all(func(c): return _reason(c, Rules.Term.BODILY_NEED, &"thirst") == 0.0), "no thirst, no such reason")


func _test_known_water_needs_no_look() -> void:
	var rig = _rig({&"thirst": 0.8}, [["spring_9", "spring", "beach", [2.0, 0.0]]])
	_check(_looks(rig).all(func(c): return _reason(c, Rules.Term.BODILY_NEED, &"thirst") == 0.0), "water in sight: nothing to look for")


func _test_landmark_seen_afar() -> void:
	var rig = _rig({})
	_check(_looks(rig).any(func(c): return _to(c, &"grove") and _reason(c, Rules.Term.CURIOSITY, &"landmark") > 0.0),
		"a tall thing seen afar draws him")


func _test_bored_and_a_way_never_followed() -> void:
	var rig = _rig({&"stimulation": 0.9}, [], false)
	_check(_looks(rig).any(func(c): return _to(c, &"grove") and _reason(c, Rules.Term.BOREDOM_RELIEF, &"way") > 0.0),
		"bored, he may follow a way he never took")


func _test_places_been_to() -> void:
	var rig = _rig({&"stimulation": 0.9}, [], false)
	_check(rig.composition.explore.been(&"beach"), "he has been where he stands")
	_check(not rig.composition.explore.been(&"grove"), "and not elsewhere")
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.wilson_world_state.move_to(DomainId.place(&"grove"), Vector2(28, 0))
	rig.composition.step([])
	_check(rig.composition.explore.been(&"grove"), "arriving counts")
	var copy = rig.restored_copy()
	_check(copy != null and copy.composition.explore.been(&"grove") and copy.composition.explore.been(&"beach"), "kept in a save")


func _test_an_outing_costs_more_in_bad_weather_to_the_cautious() -> void:
	var dry = _rig({&"thirst": 0.8}, [], true, "explorer")
	_check(_looks(dry).all(func(c): return _reason(c, Rules.Term.DANGER, &"exposure") == 0.0), "a clear day costs nothing extra")
	var costs: Array = []
	for name in ["explorer", "cautious"]:
		var rig = _rig({&"thirst": 0.8}, [], true, name)
		rig.owners.environment.set_weather(&"rain")
		var found: Array = _looks(rig)
		_check(not found.is_empty(), "there is still a look to weigh")
		costs.append(_reason(found[0], Rules.Term.DANGER, &"exposure"))
	_check(costs[0] > 0.0 and costs[1] > costs[0], "rain far from shelter weighs more on the cautious: %s" % [costs])


func _test_a_wanted_thing_that_is_gone() -> void:
	var rig = _rig({&"hunger": 0.8}, [["bush_9", "berry_bush", "beach", [5.0, 0.0]]])
	_check(_offers(rig).all(func(c): return c.intention_id.value != SEARCH), "nothing is lost yet")
	rig.owners.entities.set_place(DomainId.entity(&"bush_9"), DomainId.place(&"spring_wood"), Vector2(56, 2))
	for index in range(3):
		rig.composition.step([])
	var lost: Array = _offers(rig).filter(func(c): return c.intention_id.value == SEARCH)
	_check(not lost.is_empty() and lost[0].bindings.get_subject(&"target").equals(_thing(&"bush_9")),
		"food he counted on is gone: he may search for it")
	_check(not lost.is_empty() and lost[0].steps.size() == 1, "searching is a walk")


func _test_walks_to_unknown_water() -> void:
	var rig = _rig({&"thirst": 0.8}, [], true, "explorer", true)
	var water = _thing(&"spring_1")
	_check(rig.believed().kind_of(water) == &"", "the water is unknown at the start")
	var looked := false
	for index in range(900):
		rig.step()
		var current = rig.owners.current_intention.current()
		looked = looked or current != null and current.intention_id.value == GO
		if rig.believed().kind_of(water) != &"":
			break
	_check(looked, "he set out to look")
	_check(rig.believed().kind_of(water) == &"spring", "and found the water")


## The fixture with `extra` placements; `landmarks` false takes the tall things
## out; `far_water` puts the only spring two places away.
func _rig(drive_values: Dictionary, extra: Array = [], landmarks: bool = true, profile_name: String = "explorer", far_water: bool = false):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var placements: Array = pack.scenario.placements
	if not landmarks:
		placements = placements.filter(func(p): return p.type != "tall_palm")
	if far_water:
		placements = placements.filter(func(p): return p.id != "bush_1")
		for placement in placements:
			if placement.id == "spring_1":
				placement.place = "spring_wood"
				placement.point = [56.0, 3.0]
	for added in extra:
		placements.append({"id": added[0], "type": added[1], "place": added[2], "point": added[3]})
	pack.scenario.placements = placements
	pack["exposures"] = [{"need": "comfort", "condition": "rain", "per_second": 0.01, "unless_capability": "covering"}]
	pack["weather"] = [
		{"id": "clear", "min_duration": 9000, "max_duration": 9000, "conditions": {"rain": 0.0}},
		{"id": "rain", "min_duration": 9000, "max_duration": 9000, "conditions": {"rain": 1.0}},
	]
	pack["weather_transitions"] = [{"from": "clear", "to": "rain", "weight": 1.0}, {"from": "rain", "to": "clear", "weight": 1.0}]
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json")).profiles
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	if not content.ok or not layout.ok:
		_failures.append("fixture: %s %s" % [content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 7,
		content.value.get_wilson_profile_definition(StringName(profile_name)), drive_values)
	_check(failure.is_empty(), failure)
	rig.composition.step([])
	return rig


func _offers(rig) -> Array:
	return rig.composition.explore.generate()


func _looks(rig) -> Array:
	return _offers(rig).filter(func(c): return c.intention_id.value == GO)


func _to(candidate, place: StringName) -> bool:
	return candidate.bindings.get_subject(&"place").equals(_place(place))


func _reason(candidate, term: int, key: StringName) -> float:
	for reason in candidate.reasons:
		if reason.term == term and reason.key == key:
			return reason.value
	return 0.0


func _thing(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _place(id: StringName):
	return RuntimeWorldRef.place(DomainId.place(id))


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
