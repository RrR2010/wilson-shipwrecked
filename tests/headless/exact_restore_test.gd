extends SceneTree

## A run saved as text at any step and loaded goes on exactly as the run that was
## never saved: the same state, to the bit, and the same choices. The study pack,
## every profile, several seeds; each loaded run is saved and loaded again as it
## goes.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")

const SaveTextCodec = preload("res://src/infrastructure/persistence/save_text_codec.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const PROFILES := "res://content/wilson_profiles.json"
## A seed for each profile.
const SEEDS := {&"explorer": 1, &"cautious": 2, &"stubborn": 3}
const STEPS := 300
## Saved and loaded again every so many steps. Odd to the review period (10), so
## the loads fall at every phase of it, in walks and in acts.
const LOAD_EVERY := 47
const COMPARE_EVERY := 25

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS exact_restore_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL exact_restore_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_the_text_gives_back_every_value()
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "the pack loads: %s" % [content.diagnostics])
	if not content.ok:
		return
	for profile in pack.profiles:
		var name := StringName(profile.id)
		_expect(SEEDS.has(name), "a seed for the profile %s" % name)
		_goes_on_the_same(content.value, pack, name, SEEDS.get(name, 1))
	_completed = true


func _the_text_gives_back_every_value() -> void:
	var numbers: Array = [0.0, 1.0, -3.0, 0.1 + 0.2, 1.0 / 3.0, 1e-300, 4.9e-324, 1e15, 9007199254740993.0, 1.7976931348623157e308, INF, -INF, NAN,
		_double("0000000000000080"), 0, -1, 9223372036854775807, -9223372036854775807 - 1]
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for index in 2000:
		var bytes := PackedByteArray()
		bytes.resize(8)
		bytes.encode_u32(0, random.randi())
		bytes.encode_u32(4, random.randi())
		numbers.append(bytes.decode_double(0))
		numbers.append(random.randf())
	var value := {
		"z": numbers, "a": [null, true, false, "", "plain", "f:00", "i:1", "n:x", "s:s:", "é \" \\ \n", &"name", &"i:2"],
		"10": {"b": {}, "a": []},
	}
	var back = SaveTextCodec.decode(SaveTextCodec.encode(value))
	var difference := _difference(value, back, "value")
	_expect(difference.is_empty(), difference)


func _double(hex: String) -> float:
	return hex.hex_decode().decode_double(0)


func _goes_on_the_same(content, pack: Dictionary, profile: StringName, run_seed: int) -> void:
	var live = ExperienceRig.new()
	var failure: String = live.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, run_seed, content.get_wilson_profile_definition(profile), {})
	_expect(failure.is_empty(), "the run starts: %s" % failure)
	if not failure.is_empty():
		return
	var loaded = null
	var loaded_at := 0
	for index in STEPS:
		if index % LOAD_EVERY == LOAD_EVERY - 1:
			loaded = (live if loaded == null else loaded).restored_copy()
			loaded_at = index
			if loaded == null:
				_expect(false, "%s %d: loads at step %d" % [profile, run_seed, index])
				return
		live.step()
		if loaded == null:
			continue
		loaded.step()
		var where := "%s seed %d step %d (loaded at %d)" % [profile, run_seed, index, loaded_at]
		if _choice(live) != _choice(loaded):
			_expect(false, "%s: chose %s, loaded run %s" % [where, _choice(live), _choice(loaded)])
			return
		if index % COMPARE_EVERY == 0 or index == STEPS - 1 or index == loaded_at:
			var difference := _difference(_state(live), _state(loaded), "")
			if not difference.is_empty():
				_expect(false, "%s: %s" % [where, difference])
				return


func _choice(rig) -> String:
	var record = rig.router.last_record
	var current = rig.owners.current_intention.current()
	return "%s / %s" % [
		"-" if record == null or record.winner == null else record.winner.stable_key(),
		"-" if current == null else "%s %s %d" % [current.intention_id.value, current.selected_step_id, current.steps.size()],
	]


## Every section of the snapshot, and the executions.
func _state(rig) -> Dictionary:
	var state: Dictionary = SimulationSnapshotService.new().capture_owners(rig.owners)
	state["action_executions"] = ActionExecutionSnapshotService.new().capture(rig.runtime.action_execution)
	return state


## The first place two values are not the same to the bit and in order; "" if none.
func _difference(a: Variant, b: Variant, path: String) -> String:
	if var_to_bytes(a) == var_to_bytes(b):
		return ""
	if a is Dictionary and b is Dictionary:
		if a.keys() != b.keys():
			return "%s has keys %s, loaded %s" % [path, a.keys(), b.keys()]
		for key in a:
			var found := _difference(a[key], b[key], "%s.%s" % [path, key])
			if not found.is_empty():
				return found
	elif a is Array and b is Array and a.size() == b.size():
		for index in a.size():
			var found := _difference(a[index], b[index], "%s[%d]" % [path, index])
			if not found.is_empty():
				return found
	return "%s is %s (type %d), loaded %s (type %d)" % [path, var_to_str(a), typeof(a), var_to_str(b), typeof(b)]


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
