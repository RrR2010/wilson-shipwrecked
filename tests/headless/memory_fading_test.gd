extends SceneTree

## Memory of places fades: weight that decays with time out of view, never an
## expiry, and not for landmarks.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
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
		print("PASS memory_fading_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL memory_fading_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var rig = _rig()
	if rig == null:
		return
	var memory = LocationMemory.new(rig.owners.beliefs)
	var coconut = _thing(&"coconut_1")
	var stone = _thing(&"stone_1")
	_check(is_equal_approx(memory.firmness(coconut), 1.0), "just seen is firm")
	var fresh: float = _worth(rig, coconut)

	# Walk away and let time pass.
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.current_intention.clear(&"test")
	rig.owners.wilson_world_state.move_to(DomainId.place(&"spring_wood"), Vector2(56, 0))
	rig.owners.beliefs.advance(600.0, {})
	var later: float = memory.firmness(coconut)
	_check(later < 0.8 and later > 0.5, "ten minutes on he is less sure: %s" % later)
	rig.owners.beliefs.advance(30000.0, {})
	_check(memory.firmness(coconut) >= LocationMemory.FIRMNESS_FLOOR and memory.firmness(coconut) < later, "and less, but never gone")
	var stale: float = _worth(rig, coconut)
	_check(stale > 0.0 and stale < fresh, "what he half remembers draws him less, and still does: %s / %s" % [stale, fresh])
	_check(rig.composition.source.firmness_of(_thing(&"palm_1")) == 1.0, "a landmark stays")
	_check(rig.composition.source.known_answers(ExploreCandidateSource.HOPE).get(&"hunger", 0.0) < 1.0, "so he doubts where to eat")

	# What is in view does not age.
	var near = _rig()
	for index in range(40):
		near.composition.step([])
	var held = near.owners.beliefs.location_entry(stone)
	_check(held.observed_age == 0.0, "a thing in view stays fresh: %s" % held.observed_age)
	_completed = true


## The boredom-free worth of the reward reasons of an act on the thing.
func _worth(rig, subject) -> float:
	var best := 0.0
	for candidate in rig.composition.source.generate():
		var bindings = candidate.bindings
		if not bindings.role_names().any(func(role): return bindings.get_subject(role).equals(subject)):
			continue
		var sum := 0.0
		for reason in candidate.reasons:
			if reason.term == Rules.Term.BODILY_NEED or reason.term == Rules.Term.CURIOSITY:
				sum += reason.value
		best = maxf(best, sum)
	return best


func _rig():
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json")).profiles
	for entity in pack.entities:
		if entity.id == "tall_palm":
			entity["landmark"] = true
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 7,
		content.value.get_wilson_profile_definition(&"explorer"), {&"hunger": 0.8})
	_check(failure.is_empty(), failure)
	rig.composition.step([])
	return rig


func _thing(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
