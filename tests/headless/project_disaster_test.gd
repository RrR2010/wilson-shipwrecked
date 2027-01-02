extends "res://tests/headless/support/emotion_case.gd"

## Project system, PR 5 (#154): the world disturbs a work (proposal §7, tests 9 and
## 10). Weather wears a part loose, another actor takes loose things first and an
## installed part at most once in ten minutes, Wilson knows of a loss only when he sees
## it, and finishing after setbacks is celebrated.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")

const DISASTER_FIXTURE := "res://tests/headless/fixtures/project_disaster_island.json"
const SITE := "pole_1~frame_assembly~1"


func _fixture() -> String:
	return DISASTER_FIXTURE


func _run() -> void:
	_takes_loose_first_and_an_installed_part_once_in_ten_minutes()
	_a_thief_without_the_flag_never_takes_an_installed_part()
	_two_thieves_share_one_work_wait()
	_an_unseen_theft_is_known_only_when_he_looks()
	_a_seen_theft_angers_him_at_the_taker()
	_a_storm_loosens_a_part_and_he_may_shout_at_the_sky()
	_finishing_after_setbacks_is_celebrated()
	_it_is_the_same_after_a_load()
	_a_long_run_stays_bounded()
	_completed = true


func _takes_loose_first_and_an_installed_part_once_in_ten_minutes() -> void:
	var rig = _island("part_thief")
	if rig == null:
		return
	_assemble_tool(rig)
	var thief = _thief(rig)
	thief.act_cooldown = 0.0
	var takes := _watch(rig, 80)
	var loose: Array = takes.filter(func(take): return not take.installed).map(func(take): return take.thing)
	var installed: Array = takes.filter(func(take): return take.installed)
	_expect(loose.has("leaf_1") and loose.has("vine_1"), "it takes the loose things: %s" % [takes])
	_expect_equal(installed.size(), 1, "one installed part in forty seconds, not both: %s" % [takes])
	_expect(takes.size() == 3 and takes[2].installed, "loose first: %s" % [takes])
	var wait: float = rig.owners.actors.site_wait(_entity(SITE))
	_expect(wait > 500.0 and wait <= 600.0, "then the work waits: %s" % wait)
	_expect_equal(_holder(rig, "haft_part"), "", "a tool keeps its part")
	_expect_equal(_holder(rig, SITE), "", "the work itself is never carried off")
	var before: float = rig.owners.actors.site_wait(_entity(SITE))
	_watch(rig, 40)
	_expect(is_equal_approx(rig.owners.actors.site_wait(_entity(SITE)), before - 20.0), "the wait runs with time: %s" % rig.owners.actors.site_wait(_entity(SITE)))
	rig.owners.actors.set_site_wait(_entity(SITE), 0.0)
	_expect_equal(_watch(rig, 40).size(), 1, "after it, the other part goes")


func _a_thief_without_the_flag_never_takes_an_installed_part() -> void:
	var rig = _island("loose_thief")
	if rig == null:
		return
	_thief(rig).act_cooldown = 0.0
	var takes := _watch(rig, 80)
	_expect(takes.size() == 2 and takes.all(func(take): return not take.installed), "only loose things: %s" % [takes])
	_expect_equal(rig.runtime.world_query.assembly_parts(_entity(SITE)).size(), 2, "the work keeps its parts")


## The wait belongs to the work, so a second taker does not get its own.
func _two_thieves_share_one_work_wait() -> void:
	var rig = _island("part_thief", ["leaf_1", "vine_1"], 5, 2)
	if rig == null:
		return
	for thief in rig.owners.actors.states():
		thief.act_cooldown = 0.0
	var takes := _watch(rig, 80)
	_expect_equal(takes.size(), 1, "one installed part between the two: %s" % [takes])
	var copy = rig.restored_copy()
	if copy == null:
		_failures.append("restore failed")
		return
	_expect_equal(_watch(copy, 40).size(), 0, "nor after a load")


func _an_unseen_theft_is_known_only_when_he_looks() -> void:
	var rig = _island("part_thief", ["leaf_1", "vine_1"])
	if rig == null:
		return
	var project = rig.owners.projects.instances()[0]
	_go(rig, &"grove")
	_thief(rig).act_cooldown = 0.0
	_expect_equal(_watch(rig, 12).size(), 1, "taken while he is away")
	_expect_equal([project.interest, project.setbacks], [1.0, 0], "he does not know")
	_expect(rig.owners.suspicions.entries().is_empty() and rig.owners.emotions.active().is_empty(), "nor wonders, nor feels")
	_go(rig, &"beach")
	_look(rig)
	_expect(absf(project.interest - 0.9) < 0.01 and project.setbacks == 1, "he sees the gap: %s %s" % [project.interest, project.setbacks])
	var hunch = rig.owners.suspicions.get_entry(_entity(SITE))
	_expect(hunch != null and hunch.anomaly == SuspicionStore.LOSS and not hunch.confirmed, "and only guesses why")


func _a_seen_theft_angers_him_at_the_taker() -> void:
	var rig = _island("part_thief", ["leaf_1", "vine_1"])
	if rig == null:
		return
	var project = rig.owners.projects.instances()[0]
	_thief(rig).act_cooldown = 0.0
	_expect_equal(_watch(rig, 6).size(), 1, "taken before his eyes")
	_expect(absf(project.interest - 0.9) < 0.01, "the loss counts: %s" % project.interest)
	var felt: Array = rig.owners.emotions.active().filter(func(state): return state.emotion == &"anger")
	_expect(felt.size() == 1 and felt[0].subject.equals(_entity("gull_1")) and felt[0].appraisal != &"suspected_of_taking",
		"anger at the one he saw: %s" % [felt.map(func(state): return state.appraisal)])
	var offered := _acts(rig)
	_expect(offered.has("chase gull_1") and offered.has("shout_at gull_1"), "he may chase or shout: %s" % [offered.keys()])
	_expect_equal(rig.owners.suspicions.get_entry(_entity(SITE)), null, "nothing left to wonder about")
	print("trace: seen theft    anger %.2f at %s, interest %.2f" % [felt[0].intensity() if not felt.is_empty() else 0.0,
		felt[0].subject.id.value if not felt.is_empty() else &"-", project.interest])


func _a_storm_loosens_a_part_and_he_may_shout_at_the_sky() -> void:
	var causes := {}
	var shouted := false
	for seed in range(1, 40):
		if shouted and causes.has(SuspicionStore.UNKNOWN):
			break
		var rig = _island("", [], seed)
		if rig == null:
			return
		_build(rig, ["cover"])
		var project = rig.owners.projects.instances()[0]
		_go(rig, &"grove")
		_storm(rig)
		_expect(_slot(rig, "cover") == "", "the rain wore it loose")
		_expect_equal([project.setbacks, rig.owners.emotions.active().filter(func(state): return state.appraisal == &"suspected_of_taking").size()],
			[0, 0], "he is away: nothing yet")
		var before: float = project.interest
		_go(rig, &"beach")
		_look(rig)
		_expect(project.interest < before - 0.05 and project.setbacks == 1, "he sees it gone: %s" % project.interest)
		var hunch = rig.owners.suspicions.get_entry(_entity(SITE))
		if hunch == null:
			_failures.append("a loss raises a guess")
			return
		causes[hunch.cause] = true
		var felt: Array = rig.owners.emotions.active().filter(func(state): return state.appraisal == &"suspected_of_taking")
		_expect_equal(felt.size(), 1 if hunch.cause == SuspicionStore.NATURE else 0, "%s" % hunch.cause)
		if hunch.cause != SuspicionStore.NATURE or shouted:
			continue
		shouted = true
		_expect(felt[0].subject == null and felt[0].kind == SuspicionStore.NATURE, "about nothing with a body")
		_expect(_acts(rig).has("shout_at_sky"), "he shouts at the sky: %s" % [_acts(rig).keys()])
		print("trace: storm         cause %s, anger %.2f, shout_at_sky offered, interest %.2f" % [hunch.cause, felt[0].intensity(), project.interest])
		# The worn part does not stay up again: a failure he sees, not an endless repair.
		var interest: float = project.interest
		_finish(rig)
		# Angry, he takes the next free step to shout: let the shout end, or it refuses the install set up here.
		rig.owners.emotions.clear()
		_finish(rig)
		_go(rig, &"beach")
		_build(rig, ["cover"])
		# He tries again by himself at once, so more than one try may be counted by now.
		_expect(_slot(rig, "cover") == "" and project.interest < interest and project.setbacks >= 2,
			"worn: it did not stay: %s %s" % [project.interest, project.setbacks])
		for index in range(200):
			rig.clock = 1
			rig.step()
		print("trace: storm         setbacks %d after 200 steps more" % project.setbacks)
		# The loss and three tries, then the work is blocked.
		_expect(_slot(rig, "cover") == "" and project.setbacks <= 4, "not an endless repair: %d" % project.setbacks)
	_expect(shouted and causes.has(SuspicionStore.UNKNOWN), "both blaming the weather and not knowing happen: %s" % [causes.keys()])


func _finishing_after_setbacks_is_celebrated() -> void:
	var rig = _island("", [])
	if rig == null:
		return
	var project = rig.owners.projects.instances()[0]
	_fail_install(rig, &"vine_1")
	_fail_install(rig, &"vine_1")
	_build(rig, ["cover"])
	_expect_equal([project.lifecycle, project.setbacks], [ProjectInstance.Lifecycle.COMPLETED, 0], "whole, and the setbacks are spent")
	var felt: Array = rig.owners.emotions.active().filter(func(state): return state.emotion == &"joy")
	_expect(felt.size() == 1 and felt[0].appraisal == &"goal_reached_after_effort" and felt[0].subject.equals(_entity(SITE)),
		"joy at finishing after effort: %d" % felt.size())
	_expect(not felt.is_empty() and (felt[0].answered or _acts(rig).has("dance_at %s" % SITE)), "he celebrates: %s" % [_acts(rig).keys()])
	print("trace: completion    joy %.2f after 2 failures" % (felt[0].intensity() if not felt.is_empty() else 0.0))

	var smooth = _island("", [])
	_build(smooth, ["cover"])
	var glad: Array = smooth.owners.emotions.active().filter(func(state): return state.appraisal == &"goal_reached_after_effort")
	_expect(glad.size() == 1, "glad without setbacks too: three parts are effort enough")


func _it_is_the_same_after_a_load() -> void:
	var rig = _island("part_thief", ["leaf_1", "vine_1"])
	if rig == null:
		return
	_go(rig, &"grove")
	_thief(rig).act_cooldown = 0.0
	_watch(rig, 6)
	_go(rig, &"beach")
	_look(rig)
	var copy = rig.restored_copy()
	if copy == null:
		_failures.append("restore failed")
		return
	_expect_equal([copy.owners.actors.site_wait(_entity(SITE)), copy.owners.projects.instances()[0].setbacks],
		[rig.owners.actors.site_wait(_entity(SITE)), 1], "the wait and the setbacks are saved")
	var hunch = copy.owners.suspicions.get_entry(_entity(SITE))
	_expect(hunch != null and hunch.anomaly == SuspicionStore.LOSS, "and the guess")


## Twenty minutes in which he puts back at once whatever is taken: the other actor
## still gets only a few installed parts, so the work is not endless.
func _a_long_run_stays_bounded() -> void:
	var rig = _island("part_thief", ["leaf_1", "vine_1"])
	if rig == null:
		return
	_thief(rig).act_cooldown = 0.0
	var acts = ActorActService.new(rig.owners.actors, rig.owners.entities, rig.runtime.world_query, rig.content,
		rig.runtime.action_execution, rig.runtime.world_commands, rig.owners.run_random.run_seed)
	var project = rig.owners.projects.instances()[0]
	var seconds := 1200.0
	var installed := 0
	var restored := 0
	for index in range(int(seconds / 2.0)):
		for event in acts.advance(2.0)["events"]:
			if event.event_type.value == &"snatched" and event.bindings.has(&"source"):
				installed += 1
		if index % 10 != 9:
			continue
		_drop(rig)
		for slot in {"post_a": "pole_1", "post_b": "pole_2"}.keys():
			if _slot(rig, slot) == "":
				_set_part(rig, "pole_1" if slot == "post_a" else "pole_2", slot)
				restored += 1
		_look(rig)
		if rig.owners.suspicions.entries().size() > SuspicionStore.MAX_ENTRIES or rig.owners.emotions.active().size() > 4 \
				or rig.owners.projects.instances().size() != 1 or project.setbacks > 3 or project.met.size() > 4:
			_failures.append("unbounded at %d" % index)
			return
	_expect(installed >= 2 and installed <= 1 + int(seconds / 600.0),
		"an installed part at most once in ten minutes: %d in %d s" % [installed, seconds])
	_expect(restored >= installed, "each was put back: %d" % restored)
	print("trace: long run      %d installed parts taken and %d put back in %d s" % [installed, restored, seconds])


# --- helpers ------------------------------------------------------------------

## A founded work with both posts, the other actor resting until woken. `gone` are
## things removed beforehand.
func _island(profile: String, gone: Array = [], seed: int = 5, thieves: int = 1):
	var pack := _pack()
	if profile != "":
		for index in range(thieves):
			pack.scenario.placements.append({"id": "gull_%d" % (index + 1), "type": "gull", "place": "beach", "actor": profile})
	var rig = _rig_from(pack, seed)
	if rig == null:
		return null
	if profile != "":
		for thief in rig.owners.actors.states():
			thief.act_cooldown = 1.0e6
	rig.owners.drives.set_value(&"comfort", 0.5)
	rig.owners.drives.set_value(&"comfort", 0.0)
	_look(rig)
	_build(rig, ["post_a", "post_b"])
	for id in gone:
		_apply(rig, id, [ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")])
	_look(rig)
	rig.owners.current_intention.clear(&"test")
	rig.owners.emotions.clear()
	return rig


func _thief(rig):
	return rig.owners.actors.states()[0]


## [{thing, installed}] taken over `count` steps in which he decides nothing.
func _watch(rig, count: int) -> Array:
	var taken: Array = []
	for index in range(count):
		# He only watches: what he would do about it is asked of the offers.
		rig.owners.current_intention.clear(&"test")
		rig.motion.cancel_move(RuntimeWorldRef.wilson())
		rig.clock = 1
		var trace = rig.step()
		for event in trace.stage_results.get(&"committed_events", []):
			if event.event_type.value == &"snatched":
				taken.append({"thing": String(event.bindings.get_subject(&"target").id.value), "installed": event.bindings.has(&"source")})
	return taken


func _storm(rig) -> void:
	# Past the clear spell and well into the rain.
	var result = rig.runtime.world_advance.advance(150.0, SimulationStepContext.new(&"storm", 150.0, 150.0, null, [], []))
	rig.runtime.derived_invalidator.apply(result.change_set)


func _slot(rig, slot_id: String) -> String:
	for held in rig.runtime.world_query.assembly_parts(_entity(SITE)):
		if String(held.slot_id.value) == slot_id:
			return String(held.part.id.value)
	return ""


func _entity(id: String) -> RefCounted:
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _holder(rig, id: String) -> String:
	for relation in rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _entity(id)):
		return "wilson" if relation.object.equals(RuntimeWorldRef.wilson()) else String(relation.object.id.value)
	return ""


func _go(rig, place: StringName) -> void:
	rig.owners.current_intention.clear(&"test")
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.wilson_world_state.move_to(DomainId.place(place))


func _apply(rig, id: String, effects: Array) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _entity(id))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"setup", DomainId.action(&"take"), bindings, effects, DomainId.event_definition(&"slipped")))
	_expect(result.ok, "setup on %s: %s" % [id, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)


func _drop(rig) -> void:
	_apply(rig, "gull_1", [ActionEffect.new(ActionEffect.Kind.RELEASE_HELD, &"target")])


## A tool with one part beside the work.
func _assemble_tool(rig) -> void:
	rig.owners.entities.add_entity(preload("res://src/domain/world/entity_instance.gd").new(
		DomainId.entity(&"haft_part"), DomainId.entity_type(&"pole_wood"), DomainId.place(&"beach")))
	var bindings = RoleBinding.new()
	bindings.bind(&"component", _entity("haft_part"))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"setup_tool", DomainId.action(&"take"), bindings,
		[ActionEffect.assemble(DomainId.assembly_definition(&"haft_assembly"), &"component", {&"shaft": [&"component"]})],
		DomainId.event_definition(&"slipped")))
	_expect(result.ok, "tool assembled: %s" % [result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)


func _build(rig, slots: Array) -> void:
	var parts := {"post_a": &"pole_1", "post_b": &"pole_2", "cover": &"leaf_1"}
	for slot in slots:
		var founding: bool = slot == "post_a"
		var resolution = rig.content.get_action_resolution_definition(
			StringName("install/frame_assembly/%s/%s" % [slot, "found" if founding else "add"]))
		var bindings = RoleBinding.new()
		bindings.bind(&"component", _entity(String(parts[slot])))
		if not founding:
			bindings.bind(&"target", _entity(SITE))
		var candidate = WorthCandidate.new(
			DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, resolution.action_id.value), bindings, DecisionRules.Rung.ROUTINE)
		var steps: Array = []
		if _holder(rig, String(parts[slot])) == "":
			steps.append(ActivityStep.fetch(&"component", &"take_default"))
		steps.append(ActivityStep.act(resolution.definition_id, &"" if founding else &"target"))
		candidate.steps = steps
		_look(rig)
		rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
		_finish(rig)
	_look(rig)


## His own install, without walking him through it.
func _set_part(rig, part: String, slot: String) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"component", _entity(part))
	bindings.bind(&"target", _entity(SITE))
	var outcome = ActionOutcome.new(&"reset", DomainId.action(&"fix"), bindings, [ActionEffect.new(
		ActionEffect.Kind.CREATE_RELATION, &"component", DomainId.relation_type(&"attached_to"),
		DomainId.assembly_slot(StringName(slot)), &"target")], DomainId.event_definition(&"part_set"))
	var commit = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(commit.ok, "put back: %s" % str(commit.diagnostics))
	rig.runtime.derived_invalidator.apply(commit.change_set)
	rig.progress.apply_grounded(outcome, commit)


## His own install act at the site that visibly did not stay up.
func _fail_install(rig, part: StringName) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"component", _entity(String(part)))
	bindings.bind(&"target", _entity(SITE))
	var outcome = ActionOutcome.new(&"failed", DomainId.action(&"knot_on"), bindings, [], DomainId.event_definition(&"did_not_stay"))
	var commit = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(commit.ok, "failed act commits: %s" % str(commit.diagnostics))
	rig.progress.apply_grounded(outcome, commit)
