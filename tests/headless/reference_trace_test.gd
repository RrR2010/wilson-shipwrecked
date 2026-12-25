extends SceneTree

## Reference traces of the autonomous composition: the decisions, acts and end
## state of a few seeded runs, committed under tests/traces/. Any difference
## fails and prints the first line that diverges. When behaviour changes on
## purpose, regenerate them and review the diff:
##
##   godot --headless --path . --script tests/headless/reference_trace_test.gd -- --regenerate

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURES := "res://tests/headless/fixtures/"
const TRACES := "res://tests/traces/"
const PROFILES := "res://content/wilson_profiles.json"
## Just under the urgency bands, so some are crossed during a run.
const NEEDS := {&"hunger": 0.52, &"thirst": 0.77, &"stimulation": 0.5}
const RUNS := [
	{"pack": "experience_island", "profile": &"cautious", "seed": 11, "steps": 60},
	{"pack": "emotion_island", "profile": &"stubborn", "seed": 3, "steps": 60},
	{"pack": "runtime_island", "profile": &"explorer", "seed": 7, "steps": 60},
	{"pack": "theft_island", "profile": &"explorer", "seed": 5, "steps": 60},
	# More things than one decision considers: `crowd` adds copies of one of them.
	{"pack": "experience_island", "profile": &"explorer", "seed": 9, "steps": 60, "crowd": {"type": "stone", "count": 20}},
	# Things with points, three regions apart.
	{"pack": "distance_island", "profile": &"explorer", "seed": 4, "steps": 160},
]

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS reference_trace_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL reference_trace_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var regenerate := OS.get_cmdline_user_args().has("--regenerate")
	for spec in RUNS:
		var name := "%s_%s_%d" % [spec.pack, spec.profile, spec.seed]
		if spec.has("crowd"):
			name += "_crowded"
		var lines := _trace(spec)
		if lines.is_empty():
			continue
		var path := TRACES + name + ".txt"
		if regenerate:
			DirAccess.make_dir_recursive_absolute(TRACES)
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string("\n".join(lines) + "\n")
			file.close()
			print("wrote %s" % path)
		else:
			_compare(name, FileAccess.get_file_as_string(path).replace("\r", "").strip_edges(false, true).split("\n"), lines)
	_completed = true


func _compare(name: String, expected: PackedStringArray, actual: Array) -> void:
	for index in range(maxi(expected.size(), actual.size())):
		var was: String = expected[index] if index < expected.size() else "<end>"
		var now: String = actual[index] if index < actual.size() else "<end>"
		if was != now:
			_failures.append("%s diverges at line %d\n  reference: %s\n  this run:  %s" % [name, index + 1, was, now])
			return


func _trace(spec: Dictionary) -> Array:
	var text := FileAccess.get_file_as_string(FIXTURES + spec.pack + ".json")
	var pack: Dictionary = JSON.parse_string(text)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	if spec.has("crowd"):
		for index in range(spec.crowd.count):
			pack.scenario.placements.append({
				"id": "%s_crowd_%d" % [spec.crowd.type, index], "type": spec.crowd.type, "place": pack.scenario.wilson_place,
			})
		text = JSON.stringify(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	if not (content.ok and layout.ok):
		_failures.append("%s does not load: %s %s" % [spec.pack, content.diagnostics, layout.diagnostics])
		return []
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, spec.seed, content.value.get_wilson_profile_definition(spec.profile), NEEDS)
	if not failure.is_empty():
		_failures.append("%s does not start: %s" % [spec.pack, failure])
		return []
	var lines: Array = [
		"run %s profile=%s seed=%d steps=%d" % [spec.pack, spec.profile, spec.seed, spec.steps],
		"start needs %s" % _needs(rig),
	]
	for index in range(spec.steps):
		var trace = rig.step()
		for learned in rig.recorder.last_recorded:
			var roles: Array = learned.kinds.keys()
			roles.sort_custom(func(a, b): return String(a) < String(b))
			lines.append("%d did %s %s -> %s" % [
				rig.clock, learned.action,
				" ".join(roles.map(func(role): return "%s=%s" % [role, learned.kinds[role]])), learned.outcome,
			])
		var decision = trace.stage_results.get(&"decision")
		if decision == null:
			continue
		var triggers: Array = trace.stage_results[&"reconsideration_triggers"].map(
			func(trigger): return String(ReconsiderationGate.Trigger.find_key(trigger)).to_lower()
		)
		var chosen: String = "-" if decision.selected_candidate == null else decision.selected_candidate.stable_key()
		var commit = trace.stage_results.get(&"intention_commit")
		lines.append("%d [%s] %s %s%s" % [
			rig.clock, ",".join(triggers), decision.regime, chosen,
			"" if commit == null else " => %s" % commit.code,
		])
	lines.append("end needs %s" % _needs(rig))
	lines.append("end vitality %.4f" % rig.owners.wilson_body_state.vitality)
	var current = rig.owners.current_intention.current()
	lines.append("end intention %s" % ("-" if current == null else "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]))
	for entry in rig.owners.experience.entries():
		var kinds: Array = entry.kinds.keys()
		kinds.sort_custom(func(a, b): return String(a) < String(b))
		var outcomes: Array = entry.outcomes.keys()
		outcomes.sort_custom(func(a, b): return String(a) < String(b))
		lines.append("end learned %s %s: %s" % [
			entry.action, " ".join(kinds.map(func(role): return "%s=%s" % [role, entry.kinds[role]])),
			", ".join(outcomes.map(func(outcome): return "%s x%d" % [outcome, entry.outcomes[outcome]])),
		])
	# Catches differences in anything saved that the lines above do not show.
	lines.append("end saved sha256 %s" % JSON.stringify(SimulationSnapshotService.new().capture_owners(rig.owners)).sha256_text())
	return lines


func _needs(rig) -> String:
	return " ".join(rig.owners.drives.need_ids().map(func(need_id): return "%s=%.4f" % [need_id, rig.owners.drives.value(need_id)]))
