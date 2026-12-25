extends SceneTree

## Project system, PR 2 (#154): a project is authored content, rain on an uncovered
## Wilson raises a need, and a project unlocks once every interaction it requires is
## known to him and he has felt the need it serves.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectUnlock = preload("res://src/domain/projects/project_unlock.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/project_unlock_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _finished := 0
var _completed := false
var _runs := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS project_unlock_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL project_unlock_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_loader_reads_projects_and_rejects_bad_ones()
	_rain_raises_comfort_only_while_uncovered()
	_unlocks_with_every_interaction_and_the_need_felt()
	_strong_starting_knowledge_counts()
	_a_project_and_a_felt_need_survive_saving()
	_completed = _finished == 5


func _loader_reads_projects_and_rejects_bad_ones() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(_pack())
	_expect(loaded.ok, "the fixture loads: %s" % str(loaded.diagnostics))
	if not loaded.ok:
		return
	var definitions: Array = loaded.value.site_project_definitions()
	_expect_equal(definitions.map(func(d): return String(d.id.value)), ["odd_marker", "rain_frame"], "both projects, in stable order")
	var frame = definitions[1]
	_expect_equal(frame.serves, &"comfort", "serves")
	_expect_equal(frame.stages.size(), 3, "stages")
	var cases: Array = [
		["unknown outcome", func(p): p.projects[0].outcome = "glory"],
		["serves an unknown need", func(p): p.projects[0].serves = "vanity"],
		["unknown field", func(p): p.projects[0]["x"] = 1],
		["no required interaction", func(p): p.projects[0].requires_known = []],
		["requires an unknown action", func(p): p.projects[0].requires_known[0].action = "nothing"],
		["requires an unknown event", func(p): p.projects[0].requires_known[0].event = "nothing"],
		["requires the install act itself", func(p): p.projects[0].requires_known[0].action = "fix"],
		["an assembly that is no site", func(p): p.projects[0].assembly = "nothing"],
		["a slot in no stage", func(p): p.projects[0].stages = [["post_a"], ["cover"]]],
		["a slot in two stages", func(p): p.projects[0].stages = [["post_a"], ["cover", "post_a"], ["tie"]]],
		["a stage naming no slot", func(p): p.projects[0].stages = [["post_a", "roof"], ["cover"], ["tie"]]],
		["two projects with one id", func(p): p.projects[1].id = "rain_frame"],
		["exposure of an unknown need", func(p): p.exposures[0].need = "vanity"],
		["exposure to a condition no weather has", func(p): p.exposures[0].condition = "snow"],
		["exposure that does not rise", func(p): p.exposures[0].per_second = 0.0],
		["exposure avoided by an unknown capability", func(p): p.exposures[0].unless_capability = "flying"],
		["two slot kinds sharing an install action", func(p): p.assemblies[0].slots[1].erase("install")],
		["a slot override missing its add act", func(p): p.assemblies[0].slots[1].install.erase("add")],
		["a slot override naming a wrong act", func(p): p.assemblies[0].slots[1].install.add = "spread"],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	_finished += 1


func _rain_raises_comfort_only_while_uncovered() -> void:
	var rig = _rig()
	if rig == null:
		return
	_wait(rig, 10)
	_expect_equal(_comfort(rig), 0.0, "clear weather does nothing")
	rig.owners.environment.set_weather(&"rain")
	_wait(rig, 10)
	_expect(is_equal_approx(_comfort(rig), 0.1), "rain on him: %s after 5 s, with loose leaves lying by" % _comfort(rig))
	# A frame with a post only covers nothing; with its cover it keeps him dry.
	_install(rig, "install/frame_assembly/post_a/found", &"pole_1", &"")
	var before := _comfort(rig)
	_wait(rig, 4)
	_expect(_comfort(rig) > before, "an unfinished frame does not cover")
	_install(rig, "install/frame_assembly/cover/add", &"leaf_1", &"pole_1~frame_assembly~1")
	before = _comfort(rig)
	_wait(rig, 10)
	_expect_equal(_comfort(rig), before, "under the finished frame it stops rising")
	rig.owners.wilson_world_state.move_to(DomainId.place(&"grove"))
	_wait(rig, 4)
	_expect(_comfort(rig) > before, "and rises again away from it")
	_finished += 1


func _unlocks_with_every_interaction_and_the_need_felt() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_expect_equal(_unlocked(rig), [], "knowing nothing")
	_do(rig, "drive_in_default", &"pole_1")
	_do(rig, "spread_default", &"leaf_2")
	rig.owners.environment.set_weather(&"rain")
	_wait(rig, 60)
	rig.owners.environment.set_weather(&"clear")
	_expect(rig.owners.drives.has_felt(&"comfort"), "the rain was felt")
	_expect_equal(_unlocked(rig), [], "one interaction is still missing")
	print("after drive_in, spread and rain: comfort %.2f, unlocked %s" % [_comfort(rig), _unlocked(rig)])
	_do(rig, "lash_default", &"vine_1")
	_expect_equal(_unlocked(rig), ["rain_frame"], "all known and the need felt; a project serving no need waits for an idea")
	print("after lash: unlocked %s" % [_unlocked(rig)])
	rig.owners.drives.set_value(&"comfort", 0.0)
	_expect_equal(_unlocked(rig), ["rain_frame"], "having felt it once is enough")

	rig = _rig()
	if rig == null:
		return
	_look(rig)
	_do(rig, "drive_in_default", &"pole_1")
	_do(rig, "spread_default", &"leaf_2")
	_do(rig, "lash_default", &"vine_1")
	rig.owners.drives.set_value(&"comfort", 0.45)
	_expect_equal(_unlocked(rig), [], "all known, the need never felt above 0.45")
	rig.owners.drives.set_value(&"comfort", 0.46)
	_expect_equal(_unlocked(rig), ["rain_frame"], "felt")
	_finished += 1


func _strong_starting_knowledge_counts() -> void:
	for case in [[0.4, []], [0.5, ["rain_frame"]]]:
		var rig = _rig(func(pack): pack.scenario["knowledge"] = ["drive_in", "spread", "lash"].map(func(action):
			return {"action": action, "need": "stimulation", "confidence": case[0], "expected_relief": 0.2}))
		if rig == null:
			return
		rig.owners.drives.set_value(&"comfort", 0.6)
		_expect_equal(_unlocked(rig), case[1], "starting knowledge of %s" % case[0])
	_finished += 1


func _a_project_and_a_felt_need_survive_saving() -> void:
	var rig = _rig()
	if rig == null:
		return
	_install(rig, "install/frame_assembly/post_a/found", &"pole_1", &"")
	rig.owners.drives.set_value(&"comfort", 0.6)
	rig.owners.drives.set_value(&"comfort", 0.1)
	var bindings = RoleBinding.new()
	bindings.bind(&"site", _ref(&"pole_1~frame_assembly~1"))
	var definition_id = DomainId.new(DomainId.Kind.PROJECT_DEFINITION, &"rain_frame")
	var instance = ProjectInstance.new(DomainId.new(DomainId.Kind.PROJECT_INSTANCE, &"rain_frame_1"), definition_id, bindings)
	instance.interest = 0.65
	instance.idle_seconds = 120.0
	instance.revive_wait = 30.0
	_expect(rig.owners.projects.add(instance), "one instance")
	_expect(not rig.owners.projects.add(ProjectInstance.new(
		DomainId.new(DomainId.Kind.PROJECT_INSTANCE, &"rain_frame_2"), definition_id, bindings
	)), "never two of one definition")

	# Mid-stage and mid-act.
	_hold(rig, &"leaf_1")
	var act = RoleBinding.new()
	act.bind(&"actor", RuntimeWorldRef.wilson())
	act.bind(&"component", _ref(&"leaf_1"))
	act.bind(&"target", _ref(&"pole_1~frame_assembly~1"))
	var resolution = rig.content.get_action_resolution_definition(&"install/frame_assembly/cover/add")
	_expect(rig.runtime.action_execution.start(&"mid", rig.content.get_action_definition(resolution.action_id), resolution, act) != null, "starts")
	rig.runtime.action_execution.advance(&"mid", 0.3)

	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	var held = restored.owners.projects.get_instance(instance.id)
	_expect(held != null, "the project is there")
	if held == null:
		return
	_expect_equal([held.lifecycle, held.interest, held.idle_seconds, held.revive_wait],
		[ProjectInstance.Lifecycle.ACTIVE, 0.65, 120.0, 30.0], "its state")
	_expect_equal(held.subject_bindings.get_subject(&"site").sort_key(), _ref(&"pole_1~frame_assembly~1").sort_key(), "its site")
	_expect(restored.owners.drives.has_felt(&"comfort") and not restored.owners.drives.has_felt(&"hunger"), "what he has felt")
	var progress = restored.runtime.action_execution.advance(&"mid", 1.0)
	_expect(progress.new_outcome != null and restored.runtime.world_commands.apply_outcome(progress.new_outcome).ok, "the act resumes and commits")
	_expect_equal(restored.runtime.world_query.assembly_parts(_ref(&"pole_1~frame_assembly~1")).size(), 2, "two parts")
	_finished += 1


# --- helpers ------------------------------------------------------------------

func _pack() -> Dictionary:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	return pack


func _rig(change_pack: Callable = Callable()):
	var pack := _pack()
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


func _ref(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _comfort(rig) -> float:
	return rig.owners.drives.value(&"comfort")


func _unlocked(rig) -> Array:
	return ProjectUnlock.unlocked(rig.content.site_project_definitions(), rig.owners.experience, rig.owners.drives) \
		.map(func(definition): return String(definition.id.value))


## Lets the needs run without Wilson deciding anything, half a second a step.
func _wait(rig, steps: int) -> void:
	for index in range(steps):
		rig.needs.advance(0.5)


func _look(rig) -> void:
	rig.clock = 1
	rig.step()


## Fetches the thing and does the act through the real loop, so he learns of it.
func _do(rig, resolution_id: String, thing: StringName) -> void:
	var resolution = rig.content.get_action_resolution_definition(StringName(resolution_id))
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(thing))
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, resolution.action_id.value), bindings, DecisionRules.Rung.ROUTINE
	)
	candidate.steps = [
		ActivityStep.fetch(&"target", &"take_default"),
		ActivityStep.act(resolution.definition_id, &""),
	]
	_look(rig)
	rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(60):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled: %s" % resolution_id)


func _hold(rig, id: StringName) -> void:
	if rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(id)).is_empty():
		_act(rig, "take_default", {&"target": id})


func _install(rig, resolution_id: String, part: StringName, site: StringName) -> void:
	_hold(rig, part)
	var targets := {&"component": part}
	if site != &"":
		targets[&"target"] = site
	_act(rig, resolution_id, targets)


func _act(rig, resolution_id: String, targets: Dictionary) -> void:
	_runs += 1
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	for role in targets:
		bindings.bind(role, _ref(targets[role]))
	var resolution = rig.content.get_action_resolution_definition(StringName(resolution_id))
	var id := StringName("run_%d" % _runs)
	if rig.runtime.action_execution.start(id, rig.content.get_action_definition(resolution.action_id), resolution, bindings) == null:
		_failures.append("cannot start %s" % resolution_id)
		return
	var result = rig.runtime.world_commands.apply_outcome(rig.runtime.action_execution.advance(id, 5.0).new_outcome)
	_expect(result.ok, "%s commits: %s" % [resolution_id, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
