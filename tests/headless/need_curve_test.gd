extends SceneTree

## Need curves as data and traits, and the bands of need: the more a band
## presses, the less the bands above it weigh.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/distance_island.json"
const GO := &"go_look"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS need_curve_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL need_curve_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_test_thirst_presses_more_than_hunger()
	_test_a_trait_bends_the_curve()
	_test_a_pressing_body_outweighs_safety()
	_test_pressure_below_mutes_what_is_above()
	_test_very_thirsty_he_goes_out_in_bad_weather()
	_completed = true


func _test_thirst_presses_more_than_hunger() -> void:
	var drives = DriveState.new({&"hunger": 0.7, &"thirst": 0.7})
	_check(drives.pressure(&"thirst") > drives.pressure(&"hunger"), "thirst presses more at the same value")
	_check(is_equal_approx(drives.pressure(&"hunger"), pow(drives.urgency(&"hunger"), 1.5)), "hunger keeps the old curve")


func _test_a_trait_bends_the_curve() -> void:
	var plain = DriveState.new({&"thirst": 0.7})
	var results := {}
	for exponent in [1.0, 3.0]:
		var traits = TraitProfile.new(&"p", 0.5, 0.5, 0.5, 0.0, 1.0, {&"thirst": exponent})
		var copy = TraitProfile.from_record(JSON.parse_string(JSON.stringify(traits.to_record())))
		var drives = DriveState.new({&"thirst": 0.7})
		drives.set_curves(copy.need_curves)
		results[exponent] = drives.pressure(&"thirst")
	_check(results[3.0] < plain.pressure(&"thirst"), "a resistant trait rises later")
	_check(results[1.0] > plain.pressure(&"thirst"), "a sensitive one rises earlier")
	for bad in [{"thirst": 9.0}, {"hurry": 2.0}]:
		_check(not _loads_with_curves(bad), "a profile curve out of range or of no need is refused: %s" % bad)
	var rig = _rig({&"thirst": 0.7}, [], true, "explorer", false, {"thirst": 3.0})
	_check(is_equal_approx(rig.owners.drives.pressure(&"thirst"), pow(rig.owners.drives.urgency(&"thirst"), 3.0)), "a profile's curve reaches the run")
	var saved = rig.restored_copy()
	_check(saved != null and is_equal_approx(saved.owners.drives.pressure(&"thirst"), rig.owners.drives.pressure(&"thirst")), "and its save")


func _loads_with_curves(curves: Dictionary) -> bool:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json")).profiles
	pack["profiles"][0]["need_curves"] = curves
	return ContentPackLoader.new().load_dictionary(pack).ok


func _test_a_pressing_body_outweighs_safety() -> void:
	var calm = _mind({&"thirst": 0.0, &"comfort": 0.8})
	var parched = _mind({&"thirst": 0.9, &"comfort": 0.8})
	var outing := [WorthReason.new(Rules.Term.DANGER, 0.3, &"test", &"exposure"), WorthReason.new(Rules.Term.BODILY_NEED, 0.3, &"test", &"comfort")]
	var before: Dictionary = _terms(outing, calm)
	var after: Dictionary = _terms(outing, parched)
	_check(is_equal_approx(before[Rules.Term.DANGER], 0.3) and is_equal_approx(before[Rules.Term.BODILY_NEED], 0.3), "calm, safety weighs in full")
	_check(after[Rules.Term.DANGER] < 0.15 and after[Rules.Term.DANGER] > 0.0, "parched, danger weighs less but never nothing")
	_check(after[Rules.Term.BODILY_NEED] < 0.2, "and so does comfort")
	var harm: float = _terms([WorthReason.new(Rules.Term.DANGER, 0.3, &"test", &"harm")], parched)[Rules.Term.DANGER]
	_check(harm > after[Rules.Term.DANGER] and harm < 0.3, "what an act may do to him is muted less than an outing")
	var thirst := [WorthReason.new(Rules.Term.BODILY_NEED, 0.3, &"test", &"thirst")]
	_check(is_equal_approx(_terms(thirst, parched)[Rules.Term.BODILY_NEED], 0.3), "the body's own need is never muted")


func _test_pressure_below_mutes_what_is_above() -> void:
	# [what presses, distress, weight of bands 1 to 4]
	for case in [
		[{}, 0.0, [1.0, 1.0, 1.0, 1.0]],
		[{&"hunger": 0.8}, 0.0, [1.0, 0.4, 0.4, 0.4]],
		[{&"comfort": 0.8}, 0.0, [1.0, 1.0, 0.4, 0.4]],
		[{&"stimulation": 1.0}, 0.0, [1.0, 1.0, 0.8125, 0.8125]],
		[{}, 0.8, [1.0, 1.0, 0.4, 0.4]],
		[{&"thirst": 0.5, &"comfort": 0.8}, 0.0, [1.0, 0.625, 0.4, 0.4]],
	]:
		var urgencies := {}
		var curves: Dictionary = NeedSet.core().curves()
		for need_id in case[0]:
			urgencies[need_id] = pow(case[0][need_id], 1.0 / curves[need_id]["exponent"])
		var mind = DecisionMind.derive(urgencies, 0.5, 0.0, [], 0.0, null, curves, case[1])
		for band in range(1, 5):
			_check(is_equal_approx(mind.band_weight(band), case[2][band - 1]),
				"%s, distress %s: band %d weighs %s" % [case[0], case[1], band, mind.band_weight(band)])
	# A reason that names its own band is weighed by it.
	var dream = WorthReason.new(Rules.Term.LIKING, 0.3, &"test", &"dream")
	dream.band = 4
	var wet = _mind({&"comfort": 1.0})
	var play = WorthReason.new(Rules.Term.LIKING, 0.3, &"test", &"play")
	_check(is_equal_approx(_worth_of([play], wet), 0.3) and is_equal_approx(_worth_of([dream], wet), 0.3 * 0.25), "wet, he plays as before and dreams less")


func _worth_of(reasons: Array, mind) -> float:
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"act"), RoleBinding.new(), Rules.Rung.ROUTINE, reasons)
	return DecisionCore.new().what_now([candidate], mind, RunRandomState.new(1)).entry(candidate.stable_key()).worth


func _test_very_thirsty_he_goes_out_in_bad_weather() -> void:
	for bad in ["rain", "night"]:
		_check(_chance_to_look(0.9, "") > 0.5, "very thirsty, he goes to look in clear weather")
		_check(_chance_to_look(0.9, bad) > 0.5, "very thirsty with no water known, he goes to look in %s" % bad)
		_check(_chance_to_look(0.8, "") > 0.5, "thirsty, he goes in clear weather")
		_check(_chance_to_look(0.8, bad) == 0.0, "mildly thirsty, he stays under cover in %s" % bad)


## The chance of "go look" against idling, for a cautious Wilson with no water known.
func _chance_to_look(thirst: float, bad: String) -> float:
	var rig = _rig({&"thirst": thirst}, [], false, "cautious", true)
	if bad == "night":
		rig.owners.environment.daylight_phase = &"night"
	elif bad != "":
		rig.owners.environment.set_weather(StringName(bad))
	var urgencies := {}
	for need_id in rig.owners.drives.need_ids():
		urgencies[need_id] = rig.owners.drives.urgency(need_id)
	var mind = DecisionMind.derive(urgencies, 0.6, 0.0, [&"thirst"], 0.0, null, rig.owners.drives.curves())
	var record = DecisionCore.new().what_now(_looks(rig), mind, RunRandomState.new(1))
	var total := 0.0
	var probabilities: Dictionary = DecisionCore.probabilities(record)
	for entry in record.entries:
		if entry.candidate.intention_id.value == GO:
			total += probabilities[entry.key]
	return total


func _mind(values: Dictionary):
	var drives = DriveState.new(values)
	var urgencies := {}
	for need_id in drives.need_ids():
		urgencies[need_id] = drives.urgency(need_id)
	return DecisionMind.derive(urgencies, 0.5, 0.0, [], 0.0, null, drives.curves())


func _terms(reasons: Array, mind) -> Dictionary:
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"act"), RoleBinding.new(), Rules.Rung.ROUTINE, reasons)
	var record = DecisionCore.new().what_now([candidate], mind, RunRandomState.new(1))
	for entry in record.entries:
		if entry.candidate.intention_id.value == &"act":
			return entry.terms
	return {}


## The fixture with `extra` placements; `landmarks` false takes the tall things
## out; `far_water` puts the only spring two places away.
func _rig(drive_values: Dictionary, extra: Array = [], landmarks: bool = true, profile_name: String = "explorer", far_water: bool = false, curves: Dictionary = {}):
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
	for profile in pack["profiles"]:
		if not curves.is_empty():
			profile["need_curves"] = curves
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


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
