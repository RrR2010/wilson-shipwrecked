extends SceneTree

## Project system, PR 4 (#154): interest in a site project grows with each part, fades
## after a while without one, shelves and abandons it, and comes back when Wilson sees
## the site and a part that serves again (proposal §6 and test 8).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/project_offer_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const SITE := &"pole_1~frame_assembly~1"
const ACTIVE := ProjectInstance.Lifecycle.ACTIVE
const PAUSED := ProjectInstance.Lifecycle.PAUSED
const COMPLETED := ProjectInstance.Lifecycle.COMPLETED
const ABANDONED := ProjectInstance.Lifecycle.ABANDONED

var _failures: Array[String] = []
var _finished := 0
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS project_interest_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL project_interest_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_interest_fades_after_the_grace_and_shelves_then_abandons()
	_one_long_step_gives_the_same_curve_as_many_short_ones()
	_parts_and_failures_move_interest()
	_a_lost_part_counts_only_when_he_sees_it()
	_coming_back_to_the_site_and_a_part_revives_it()
	_never_two_active_nor_three_shelved()
	_the_shelved_one_he_chooses_becomes_the_active_one()
	_an_earlier_site_is_adopted_by_his_next_install()
	_it_is_the_same_after_a_load()
	_completed = _finished == 9


func _interest_fades_after_the_grace_and_shelves_then_abandons() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	_expect_state(project, 1.0, ACTIVE, "founded")
	rig.progress.advance_interest(300.0)
	_expect_state(project, 1.0, ACTIVE, "five minutes of grace")
	rig.progress.advance_interest(600.0)
	_expect_state(project, 0.5, ACTIVE, "a straight line: all of it in twenty minutes")
	rig.progress.advance_interest(299.0)
	_expect_equal(project.lifecycle, ACTIVE, "still above a quarter")
	rig.progress.advance_interest(2.0)
	_expect_equal(project.lifecycle, PAUSED, "below a quarter: shelved")
	rig.progress.advance_interest(298.0)
	_expect_equal(project.lifecycle, PAUSED, "shelved ones keep fading")
	rig.progress.advance_interest(2.0)
	_expect_state(project, 0.0, ABANDONED, "nothing left: abandoned")
	rig.progress.advance_interest(1.0e9)
	_expect_state(project, 0.0, ABANDONED, "never below zero")
	_expect(project.idle_seconds <= 300.0 and project.revive_wait >= 0.0, "bounded: %s %s" % [project.idle_seconds, project.revive_wait])
	_expect_equal(_offers(rig).filter(func(offer): return offer.begins_with("fix")), [], "abandoned: no work")
	_finished += 1


func _one_long_step_gives_the_same_curve_as_many_short_ones() -> void:
	for seconds in [450.0, 1300.0, 1700.0]:
		var long = _rig()
		var short = _rig()
		if long == null or short == null:
			return
		var one = _founded(long)
		var many = _founded(short)
		if one == null or many == null:
			return
		long.progress.advance_interest(seconds)
		for index in range(int(seconds / 2.5)):
			short.progress.advance_interest(2.5)
		_expect(is_equal_approx(one.interest, many.interest) and one.lifecycle == many.lifecycle
			and is_equal_approx(one.idle_seconds, many.idle_seconds) and one.interest >= 0.0 and one.interest <= 1.0,
			"%s s: %s/%s against %s/%s" % [seconds, one.interest, one.lifecycle, many.interest, many.lifecycle])
	_finished += 1


func _parts_and_failures_move_interest() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	rig.progress.advance_interest(900.0)
	_build(rig, ["post_b"])
	_expect(absf(project.interest - 0.85) < 0.01, "a part set: +0.35, from about half: %s" % project.interest)
	_expect(project.idle_seconds < 30.0, "and the grace starts again: %s" % project.idle_seconds)
	var before: float = project.interest
	_fail_install(rig, &"vine_1")
	_expect(is_equal_approx(project.interest, before - 0.10), "it did not stay: -0.10: %s" % project.interest)
	for index in range(20):
		_fail_install(rig, &"vine_1")
	_expect_state(project, 0.0, ABANDONED, "blow after blow he gives up, never below zero")
	var high = _rig()
	if high == null:
		return
	var fresh = _founded(high)
	_build(high, ["post_b"])
	_expect_equal(fresh.interest, 1.0, "never above one")
	_finished += 1


func _a_lost_part_counts_only_when_he_sees_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	_build(rig, ["post_b"])
	_go(rig, &"grove")
	_destroy(rig, &"pole_2")
	_look(rig)
	_expect_equal(project.interest, 1.0, "gone while he was away: he does not know")
	_go(rig, &"beach")
	_look(rig)
	_expect(absf(project.interest - 0.9) < 0.01, "he sees the empty slot: -0.10: %s" % project.interest)
	_look(rig)
	_expect(absf(project.interest - 0.9) < 0.01, "once for one loss: %s" % project.interest)
	_finished += 1


func _coming_back_to_the_site_and_a_part_revives_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	_look(rig)
	rig.progress.advance_interest(1201.0)
	_expect_equal(project.lifecycle, PAUSED, "shelved")
	print("trace: shelved      interest %.3f" % project.interest)
	rig.progress.advance_interest(1.0)
	_expect(project.lifecycle == PAUSED and project.interest < 0.25, "staying beside it does not revive it")
	_go(rig, &"grove")
	rig.progress.advance_interest(1.0)
	_go(rig, &"beach")
	rig.progress.advance_interest(1.0)
	_expect_equal(project.lifecycle, ACTIVE, "back, with a post in view: his again")
	_expect(absf(project.interest - 0.5) < 0.01, "at one half: %s" % project.interest)
	print("trace: reanimated   interest %.3f on seeing the site and a part that serves" % project.interest)
	rig.progress.advance_interest(200.0)
	_go(rig, &"grove")
	rig.progress.advance_interest(1.0)
	_go(rig, &"beach")
	rig.progress.advance_interest(1.0)
	_expect(project.interest < 0.4, "at most once in ten minutes: %s" % project.interest)
	rig.progress.advance_interest(500.0)
	_expect_state(project, 0.0, ABANDONED, "left alone again, abandoned")
	print("trace: abandoned    interest %.3f" % project.interest)
	_go(rig, &"grove")
	rig.progress.advance_interest(1.0)
	_go(rig, &"beach")
	rig.progress.advance_interest(1.0)
	_expect_state(project, 0.5, ACTIVE, "even an abandoned one comes back")

	# A loss seen while he stays beside it is a blow, not a return.
	var near = _rig(func(pack): pack.scenario.placements.append({"id": "pole_3", "type": "pole_wood", "place": "beach"}))
	if near == null:
		return
	var beside = _founded(near)
	_build(near, ["post_b"])
	beside.interest = 0.4
	_destroy(near, &"pole_2")
	_look(near)
	_expect(beside.interest < 0.31, "blow, no revival: %s" % beside.interest)

	# Without a part that serves, the sight of the site is not enough.
	var bare = _rig()
	if bare == null:
		return
	var other = _founded(bare)
	_destroy(bare, &"pole_2")
	_look(bare)
	bare.progress.advance_interest(1201.0)
	_go(bare, &"grove")
	bare.progress.advance_interest(1.0)
	_go(bare, &"beach")
	_look(bare)
	_expect(other.lifecycle == PAUSED and other.interest < 0.25, "no post in view: stays shelved")
	_finished += 1


func _never_two_active_nor_three_shelved() -> void:
	var rig = _rig(func(pack):
		for name in ["third_frame", "yet_another_frame"]:
			var copy: Dictionary = pack.projects[1].duplicate(true)
			copy.id = name
			pack.projects.append(copy))
	if rig == null:
		return
	var first = _founded(rig)
	if first == null:
		return
	var second = _add(rig, "second_frame", PAUSED, 0.6, &"spring_1")
	var third = _add(rig, "third_frame", PAUSED, 0.4, &"vine_1")
	first.interest = 0.26
	first.idle_seconds = 300.0
	rig.progress.advance_interest(24.0)
	_expect_equal([first.lifecycle, second.lifecycle, third.lifecycle], [ABANDONED, PAUSED, PAUSED],
		"a third shelved one: the least interesting is abandoned")
	var fourth = _add(rig, "yet_another_frame", ACTIVE, 1.0, &"leaf_1")
	_expect_limits(rig, "a fourth live one")
	# Working on the abandoned one again shelves the fourth, and one shelved one goes.
	_build(rig, ["post_b"])
	_expect_equal([first.lifecycle, fourth.lifecycle, third.lifecycle], [ACTIVE, PAUSED, ABANDONED],
		"his own install takes it up; the others make room")
	_expect_limits(rig, "after taking one up")
	_finished += 1


func _expect_limits(rig, label: String) -> void:
	var held: Array = rig.owners.projects.instances()
	_expect(held.filter(func(item): return item.lifecycle == ACTIVE).size() <= 1, "never two active: %s" % label)
	_expect(held.filter(func(item): return item.lifecycle == PAUSED).size() <= 2, "never three shelved: %s" % label)


func _the_shelved_one_he_chooses_becomes_the_active_one() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	rig.owners.projects.set_lifecycle(project.id, PAUSED)
	var other = _add(rig, "second_frame", ACTIVE, 0.9)
	var offer = null
	for candidate in rig.project_source.generate():
		if candidate.intention_id.value == &"fix":
			offer = candidate
	_expect(offer != null, "shelved work is still offered")
	if offer == null:
		return
	rig.commit.apply(DecisionSelectionResult.new(offer, &"test"), &"chosen")
	rig.progress.take_up_selected(rig.owners.current_intention.current())
	_expect_equal([project.lifecycle, other.lifecycle], [ACTIVE, PAUSED], "it wins the draw: active, the previous shelved")
	_finished += 1


func _an_earlier_site_is_adopted_by_his_next_install() -> void:
	var rig = _rig()
	if rig == null:
		return
	_build(rig, ["post_a"])
	_expect_equal(rig.owners.projects.instances(), [], "before he thought of it: only parts at a site")
	_feel(rig)
	_build(rig, ["post_b"])
	var held: Array = rig.owners.projects.instances()
	_expect_equal(held.size(), 1, "his next install there makes it his project")
	if held.is_empty():
		return
	_expect_equal([held[0].lifecycle, held[0].subject_bindings.get_subject(&"site").sort_key()], [ACTIVE, _ref(SITE).sort_key()], "that very site")
	_finished += 1


func _it_is_the_same_after_a_load() -> void:
	var rig = _rig()
	if rig == null:
		return
	var project = _founded(rig)
	if project == null:
		return
	_build(rig, ["post_b"])
	_go(rig, &"grove")
	rig.progress.advance_interest(1000.0)
	_destroy(rig, &"pole_2")
	var copy = rig.restored_copy()
	if copy == null:
		_failures.append("restore failed")
		return
	for both in [rig, copy]:
		both.progress.advance_interest(200.0)
		_go(both, &"beach")
		_look(both)
	var restored = copy.owners.projects.instances()[0]
	_expect(is_equal_approx(restored.interest, project.interest) and restored.lifecycle == project.lifecycle
		and restored.idle_seconds == project.idle_seconds and restored.met == project.met and restored.parts_set == project.parts_set,
		"same curve, same loss, after a load: %s/%s against %s/%s" % [restored.interest, restored.lifecycle, project.interest, project.lifecycle])
	_expect(project.interest < 0.4, "the loss seen after the load still counts: %s" % project.interest)
	_finished += 1


# --- helpers ------------------------------------------------------------------

func _rig(change_pack: Callable = Callable()):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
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


## The rain_frame project, founded by his own act.
func _founded(rig):
	_feel(rig)
	_build(rig, ["post_a"])
	var held: Array = rig.owners.projects.instances()
	_expect(held.size() == 1, "founded one project: %d" % held.size())
	if held.is_empty():
		return null
	# The steps of the founding already count: the curves start from a clean moment.
	held[0].idle_seconds = 0.0
	return held[0]


## A further project with its own made-up site, for the limits.
func _add(rig, name: String, lifecycle: int, interest: float, site: StringName = SITE):
	var bindings = RoleBinding.new()
	bindings.bind(&"site", _ref(site))
	var instance = ProjectInstance.new(
		DomainId.new(DomainId.Kind.PROJECT_INSTANCE, StringName(name)),
		DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(name)), bindings, lifecycle)
	instance.interest = interest
	_expect(rig.owners.projects.add(instance), "added %s: %s" % [name,
		rig.owners.projects.instances().map(func(item): return "%s=%s" % [item.id.sort_key(), item.definition_id.sort_key()])])
	return instance


func _ref(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _feel(rig) -> void:
	rig.owners.drives.set_value(&"comfort", 0.5)
	rig.owners.drives.set_value(&"comfort", 0.0)
	_look(rig)


## Perceives where he is, with nothing else under way.
func _look(rig) -> void:
	rig.owners.current_intention.clear(&"test")
	rig.clock = 1
	rig.step()


func _go(rig, place: StringName) -> void:
	rig.owners.current_intention.clear(&"test")
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.wilson_world_state.move_to(DomainId.place(place))


func _offers(rig) -> Array:
	return rig.project_source.generate().map(func(candidate): return "%s %s" % [
		candidate.intention_id.value, candidate.bindings.get_subject(&"component").id.value])


func _build(rig, slots: Array) -> void:
	var parts := {"post_a": &"pole_1", "post_b": &"pole_2", "cover": &"leaf_1"}
	for slot in slots:
		var founding: bool = slot == "post_a"
		var resolution = rig.content.get_action_resolution_definition(
			StringName("install/frame_assembly/%s/%s" % [slot, "found" if founding else "add"]))
		var bindings = RoleBinding.new()
		bindings.bind(&"component", _ref(parts[slot]))
		if not founding:
			bindings.bind(&"target", _ref(SITE))
		var candidate = WorthCandidate.new(
			DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, resolution.action_id.value), bindings, DecisionRules.Rung.ROUTINE
		)
		var steps: Array = []
		if rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(parts[slot])).is_empty():
			steps.append(ActivityStep.fetch(&"component", &"take_default"))
		steps.append(ActivityStep.act(resolution.definition_id, &"" if founding else &"target"))
		candidate.steps = steps
		_look(rig)
		rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
		var commitment = rig.owners.current_intention.current().selected_step_id
		var done := false
		for index in range(60):
			var current = rig.owners.current_intention.current()
			if current == null or current.selected_step_id != commitment:
				done = true
				break
			rig.clock = 1
			rig.step()
		_expect(done, "activity finished: %s" % candidate.stable_key())
	_look(rig)


## His own install act at the site that visibly did not stay up.
func _fail_install(rig, part: StringName) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"component", _ref(part))
	bindings.bind(&"target", _ref(SITE))
	var outcome = ActionOutcome.new(&"failed", DomainId.action(&"knot_on"), bindings, [], DomainId.event_definition(&"did_not_stay"))
	var commit = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(commit.ok, "failed act commits: %s" % str(commit.diagnostics))
	rig.progress.apply_grounded(outcome, commit)


func _destroy(rig, id: StringName) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(id))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"destroy", DomainId.action(&"take"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")], DomainId.event_definition(&"slipped")
	))
	_expect(result.ok, "destroyed %s: %s" % [id, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)


func _expect_state(project, interest: float, lifecycle: int, label: String) -> void:
	_expect(absf(project.interest - interest) < 0.01 and project.lifecycle == lifecycle,
		"%s | expected %s/%s, got %s/%s" % [label, interest, lifecycle, project.interest, project.lifecycle])


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
