extends SceneTree

## The day clock, a night of sleep and a meal that goes on until he has had enough.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const DayDefinition = preload("res://src/domain/content/day_definition.gd")
const DayClock = preload("res://src/domain/world/day_clock.gd")
const EnvironmentState = preload("res://src/domain/world/environment_state.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PACK := "res://content/first_island.json"

var _failures: Array[String] = []
var _completed := false
var _pack: Dictionary


func _init() -> void:
	_pack = ContentPackLoader.read(PACK)
	_long_step_equals_short_steps()
	_a_bad_day_is_refused()
	_a_sitting_asks_until_satisfied()
	_a_meal_goes_on()
	_a_night_of_sleep()
	_completed = true
	if not _completed:
		_failures.append("Test body did not complete")
	if _failures.is_empty():
		print("PASS day_and_meals_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL day_and_meals_test: %d failure(s)" % _failures.size())
	quit(1)


func _long_step_equals_short_steps() -> void:
	var day = DayDefinition.new(_pack["day"])
	for total in [100.0, 700.5, 770.0, 959.5, 2500.0]:
		var once = EnvironmentState.new()
		var often = EnvironmentState.new()
		DayClock.new(once, day).advance(total)
		var clock = DayClock.new(often, day)
		for _step in range(int(total * 2.0)):
			clock.advance(0.5)
		_expect(is_equal_approx(once.day_elapsed, often.day_elapsed) and once.daylight_phase == often.daylight_phase,
			"%s s in one step or many: %s and %s" % [total, once.daylight_phase, often.daylight_phase])
	_expect(day.phase_at(0.0) == &"day" and day.phase_at(day.seconds * 0.85) == &"night" and day.phase_at(day.seconds) == &"day", "night comes and goes")
	_expect(day.number_at(0.0) == 1 and day.number_at(day.seconds * 2.5) == 3, "days are counted from the first")


func _a_bad_day_is_refused() -> void:
	for change in [{"seconds": 0}, {"body_rate": "fast"}, {"phases": []}, {"phases": [{"id": "day", "from": 0.2, "dark": 0.0}]}, {"moon": 1}]:
		_expect(DayDefinition.problem(_pack["day"].merged(change, true)) != "", "refused: %s" % change)


func _a_sitting_asks_until_satisfied() -> void:
	var drives = DriveState.new({&"hunger": 0.4, &"thirst": 0.4, &"comfort": 0.4})
	_expect(drives.pressure(&"hunger") == 0.0, "before he eats, that little hunger asks nothing")
	drives.take_up_relief(&"hunger")
	drives.take_up_relief(&"hunger")
	_expect(drives.pressure(&"hunger") > 0.0 and drives.pressure(&"thirst") == 0.0, "eating, he goes on, and only with that")
	_expect(drives.relief_acts() == 2, "each act of the sitting counts")
	drives.set_value(&"hunger", 0.15)
	_expect(drives.pressure(&"hunger") == 0.0, "satisfied, he stops")
	drives.take_up_relief(&"comfort")
	_expect(drives.relief_need() == &"", "a need no sitting satisfies opens none")


func _a_meal_goes_on() -> void:
	var rig = _rig({&"hunger": 0.75})
	if rig == null:
		return
	var eaten := 0
	var least := 1.0
	var restored = null
	for _step in range(300):
		var trace = rig.step()
		for event in trace.stage_results.get(&"committed_events", []):
			eaten += int(event.event_type.value == &"ate")
		least = minf(least, rig.owners.drives.value(&"hunger"))
		if restored == null and rig.owners.drives.relief_need() == &"hunger":
			restored = rig.restored_copy()
			_expect(restored != null and restored.owners.drives.relief_need() == &"hunger" \
					and restored.owners.drives.relief_acts() == rig.owners.drives.relief_acts() \
					and is_equal_approx(restored.owners.environment.day_elapsed, rig.owners.environment.day_elapsed), "a save keeps the sitting and the time of day")
	_expect(eaten >= 2 and least < 0.35, "he eats more than one thing and leaves well fed: %d, down to %.2f" % [eaten, least])


func _a_night_of_sleep() -> void:
	var rig = _rig({&"energy": 0.8, &"hunger": 0.2, &"thirst": 0.2})
	if rig == null:
		return
	rig.owners.environment.pass_time(rig.content.day.seconds * 0.80)
	var asleep := 0
	var hunger_from := -1.0
	var hunger_to := 0.0
	for _step in range(440):
		rig.step()
		if rig.runtime.action_execution.active_states().any(func(state): return state.action_definition.asleep):
			asleep += 1
			if hunger_from < 0.0:
				hunger_from = rig.owners.drives.value(&"hunger")
			hunger_to = rig.owners.drives.value(&"hunger")
	var seconds: float = asleep * ExperienceRig.STEP_SECONDS
	_expect(seconds > 90.0, "tired at night, he sleeps a good while: %.0f s" % seconds)
	_expect(rig.owners.drives.value(&"energy") < 0.5, "and it rests him: %.2f" % rig.owners.drives.value(&"energy"))
	if seconds > 0.0:
		_expect((hunger_to - hunger_from) / seconds < 0.0013, "asleep, hunger rises half as fast")


func _rig(drive_values: Dictionary):
	var content = ContentPackLoader.new().load_dictionary(_pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(_pack)
	if not content.ok or not layout.ok:
		_failures.append("pack: %s %s" % [content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"cautious"), drive_values)
	_expect(failure.is_empty(), failure)
	return rig


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
