extends SceneTree

# Readable trace of Wilson choosing and trying things, from the real services (#145).
#
#   godot --headless --path . --script tools/experience_trace/experience_trace.gd -- --pack=res://path/pack.json [--seed=1] [--profile=explorer] [--seconds=300]
#
# The pack holds content and a "scenario" section. Profiles are read from
# content/wilson_profiles.json. Exit 2 for usage errors, 3 when it cannot start.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PROFILES_PATH := "res://content/wilson_profiles.json"
## Needs at the start, so the first minutes show choices that matter.
const START_NEEDS := {&"hunger": 0.6, &"thirst": 0.7, &"stimulation": 0.6}


func _init() -> void:
	var options := {"pack": "", "seed": "1", "profile": "explorer", "seconds": "300"}
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = parts[1]
	if options.pack.is_empty():
		print("USAGE: -- --pack=<content JSON with a scenario> [--seed=N] [--profile=NAME] [--seconds=N]")
		quit(2)
		return
	var text := FileAccess.get_file_as_string(options.pack)
	var pack = JSON.parse_string(text)
	var profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILES_PATH))
	if not (pack is Dictionary) or not (profiles is Dictionary):
		print("ERROR cannot read the pack or the profiles")
		quit(3)
		return
	pack["profiles"] = profiles["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	if not content.ok or not layout.ok:
		print("ERROR does not load: %s %s" % [content.diagnostics, layout.diagnostics])
		quit(3)
		return
	var profile = content.value.get_wilson_profile_definition(StringName(options.profile))
	if profile == null:
		print("ERROR unknown profile %s" % options.profile)
		quit(3)
		return
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, int(options.seed), profile, START_NEEDS)
	if not failure.is_empty():
		print("ERROR %s" % failure)
		quit(3)
		return

	print("seed=%d profile=%s needs=%s" % [int(options.seed), options.profile, _needs(rig)])
	var last_choice := ""
	for index in range(int(float(options.seconds) / ExperienceRig.STEP_SECONDS)):
		var trace = rig.step()
		var at := "%6.1fs" % (rig.clock * ExperienceRig.STEP_SECONDS)
		_print_agenda(rig, at)
		for learned in rig.recorder.last_recorded:
			print("%s   %s %s -> %s%s%s" % [
				at, learned.action, _kinds(learned.kinds), learned.outcome,
				" (new to him)" if learned.new else "", _relief(learned.relief, learned.cut),
			])
		var commit = trace.stage_results.get(&"intention_commit")
		if commit != null and commit.ok and commit.code != &"current_intention_continued":
			var record = rig.router.last_record
			var key: String = record.winner.stable_key()
			var entry = record.entry(key)
			var choice := "%s %s" % [record.winner.intention_id.value, _targets(rig, record.winner.bindings)]
			print("%s %s %s [%s] worth %.2f: %s%s" % [
				at, "switches to" if record.question == &"worth_stopping" else "chooses", choice,
				Rules.RUNG_NAMES[entry.rung], entry.worth, _why(record, key),
				_fetches(record.winner.steps),
			])
			last_choice = choice
		var progress = trace.stage_results.get(&"intention_execution_progression")
		if progress != null and progress.trigger >= 0 and progress.reason != &"activity_completed":
			print("%s   gave up on %s: %s" % [at, last_choice, progress.reason])
	print("needs=%s" % _needs(rig))
	print("LEARNED")
	for entry in rig.owners.experience.entries():
		var outcomes: Array = []
		for outcome in entry.outcomes:
			outcomes.append("%s x%d" % [outcome, entry.outcomes[outcome]])
		print("  %s %s: %s%s" % [entry.action, _kinds(entry.kinds), ", ".join(outcomes), _felt(entry.relief)])
	quit(0)


## Wants added, promoted, cleared or expired, and activities jumped from.
func _print_agenda(rig, at: String) -> void:
	for event in rig.owners.current_intention.drain_events():
		var verb := ""
		match event.change:
			&"want_added":
				verb = "wants"
			&"want_dropped":
				verb = "returns to" if event.reason == &"chosen" else "drops"
			&"current_left":
				if event.reason != &"jumped":
					continue
				verb = "leaves"
			_:
				continue
		print("%s   %s %s %s (%s)" % [at, verb, event.intention, _targets(rig, event.bindings), event.reason])


func _why(record, key: String) -> String:
	var parts: Array = []
	for name in record.leading_terms(key, 2):
		parts.append(name)
	return "nothing pulls" if parts.is_empty() else " + ".join(parts)


func _fetches(steps: Array) -> String:
	return "" if steps.size() < 2 else " (first fetches %d)" % (steps.size() - 1)


func _targets(rig, bindings) -> String:
	var believed = rig.believed()
	var kinds := {}
	for role in bindings.role_names():
		kinds[role] = believed.kind_of(bindings.get_subject(role))
	return _kinds(kinds)


func _kinds(kinds: Dictionary) -> String:
	var roles: Array = kinds.keys()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	return "[%s]" % ", ".join(roles.map(func(role): return "%s=%s" % [role, kinds[role]]))


func _relief(relief: Dictionary, cut: Array) -> String:
	var parts: Array = []
	for need_id in relief:
		parts.append("%s -%.2f%s" % [need_id, relief[need_id], " (ran out)" if cut.has(need_id) else ""])
	return "" if parts.is_empty() else "; felt %s" % ", ".join(parts)


func _felt(relief: Dictionary) -> String:
	var parts: Array = []
	for need_id in relief:
		# Whole drops; a need that only ever ran out shows the most he felt.
		var held: Array = relief[need_id]
		parts.append("%s -%.2f" % [need_id, maxf(held[1] / held[2] if held[2] > 0 else 0.0, held[3])])
	return "" if parts.is_empty() else " | helps %s" % ", ".join(parts)


func _needs(rig) -> String:
	var parts: Array = []
	for need_id in rig.owners.drives.need_ids():
		parts.append("%s %.2f" % [need_id, rig.owners.drives.value(need_id)])
	return "{%s}" % ", ".join(parts)
