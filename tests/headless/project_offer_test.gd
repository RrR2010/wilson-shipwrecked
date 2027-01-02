extends SceneTree

## Project system, PR 3 (#154): the project offers "fetch a part, go to the site and
## install it" to the decision core from Wilson's beliefs alone; a known urgent thirst
## stays above it; and comfort falls while he is dry or covered.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const ActivityPlanner = preload("res://src/domain/cognition/activity_planner.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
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

var _failures: Array[String] = []
var _finished := 0
var _completed := false
var _runs := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS project_offer_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL project_offer_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_comfort_falls_while_dry_or_covered()
	_offers_to_found_the_site_once_unlocked()
	_offers_the_first_stage_with_an_empty_slot()
	_reads_only_what_he_believes()
	_an_installed_part_is_not_offered_again_until_seen_loose()
	_one_active_project_and_its_lifecycle()
	_only_the_last_essential_part_answers_the_need()
	_a_known_urgent_thirst_stays_above_the_project()
	_a_plan_has_at_most_three_fetches()
	_wilson_builds_it_by_his_own_decisions_and_comes_back_after_drinking()
	_completed = _finished == 10


func _comfort_falls_while_dry_or_covered() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"comfort", 0.5)
	_wait(rig, 10)
	_expect(is_equal_approx(_comfort(rig), 0.48), "dry: falls 0.004 a second: %s" % _comfort(rig))
	_expect(rig.owners.drives.has_felt(&"comfort"), "what he felt stays felt")
	rig.owners.environment.set_weather(&"rain")
	_wait(rig, 10)
	_expect(is_equal_approx(_comfort(rig), 0.58), "uncovered in rain: rises, never both: %s" % _comfort(rig))
	_build(rig, ["post_a", "post_b", "cover"])
	rig.owners.drives.set_value(&"comfort", 0.58)
	_wait(rig, 10)
	_expect(is_equal_approx(_comfort(rig), 0.56), "covered in rain: falls: %s" % _comfort(rig))
	_wait(rig, 1000)
	_expect_equal(_comfort(rig), 0.0, "never below zero")
	for case in [["a recovery that does not fall", 0.0], ["a recovery that is no number", "slowly"]]:
		var pack := _pack()
		pack.exposures[0].recover_per_second = case[1]
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects %s" % case[0])
	var pack := _pack()
	pack.exposures[0]["x"] = 1
	_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects an unknown field")
	_finished += 1


func _offers_to_found_the_site_once_unlocked() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_expect_equal(_offers(rig), [], "the need never felt: nothing")
	rig.owners.drives.set_value(&"comfort", 0.5)
	rig.owners.drives.set_value(&"comfort", 0.0)
	_expect_equal(_offers(rig), ["raise pole_1", "raise pole_2"], "one offer per fitting part, one definition per site kind")
	var offer = _offer(rig, "raise", &"pole_1")
	if offer == null:
		return
	_expect_equal(offer.rung, DecisionRules.Rung.ROUTINE, "routine")
	_expect_equal(_value(offer, DecisionRules.Term.GOAL), 0.35, "0.35 x interest")
	_expect_equal(_value(offer, DecisionRules.Term.EFFORT), 0.05, "one fetch")
	_expect_equal(offer.steps.map(func(step): return step.kind), [ActivityStep.Kind.FETCH, ActivityStep.Kind.ACT], "fetch, then install")
	_hold(rig, &"pole_1")
	offer = _offer(rig, "raise", &"pole_1")
	_expect_equal(offer.steps.size(), 1, "already in hand: no fetch")
	_expect_equal(_value(offer, DecisionRules.Term.EFFORT), 0.0, "and no effort for it")
	_finished += 1


func _offers_the_first_stage_with_an_empty_slot() -> void:
	var rig = _rig()
	if rig == null:
		return
	_feel(rig)
	_build(rig, ["post_a"])
	_expect_equal(_offers(rig), ["fix pole_2"], "the other post first; the leaf waits")
	_expect(is_equal_approx(_value(_offer(rig, "fix", &"pole_2"), DecisionRules.Term.GOAL), 0.40), "half the stage stands")
	_expect_equal(_offer(rig, "fix", &"pole_2").steps[1].resolution_id, &"install/frame_assembly/post_b/add", "into the empty slot")
	_build(rig, ["post_b"])
	_expect_equal(_offers(rig), ["lay_over leaf_1"], "then the cover")
	_finished += 1


func _reads_only_what_he_believes() -> void:
	var rig = _rig()
	if rig == null:
		return
	_feel(rig)
	_build(rig, ["post_a"])
	var before := _offers(rig)
	# Gone and emptied without his seeing it.
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.wilson_world_state.move_to(DomainId.place(&"grove"))
	_destroy(rig, &"pole_2")
	_destroy(rig, &"pole_1")
	_look(rig)
	_expect_equal(_offers(rig), before, "what he has not seen changes nothing")
	rig.owners.wilson_world_state.move_to(DomainId.place(&"beach"))
	_look(rig)
	_expect_equal(_offers(rig), [], "he looks: the slot is empty and no pole is left")
	_finished += 1


func _an_installed_part_is_not_offered_again_until_seen_loose() -> void:
	var rig = _rig()
	if rig == null:
		return
	_feel(rig)
	_build(rig, ["post_a"])
	_expect(not _offers(rig).has("fix pole_1"), "the post in place is not fetched again")
	var tugs: Array = rig.offers(rig.source.generate()).filter(func(candidate): return String(candidate.intention_id.value) == "take") \
		.map(func(candidate): return String(candidate.bindings.get_subject(&"target").id.value))
	_expect(tugs.has("pole_2") and not tugs.has("pole_1"), "and nothing else tries to take it: %s" % str(tugs))
	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect_equal(_offers(restored), _offers(rig), "the same after a load")
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(&"pole_1"))
	_expect(rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"loosen", DomainId.action(&"take"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DETACH, &"target", DomainId.relation_type(&"attached_to"))],
		DomainId.event_definition(&"slipped")
	)).ok, "the post comes loose")
	_look(rig)
	_expect(_offers(rig).has("fix pole_1"), "seen loose, it serves again: %s" % str(_offers(rig)))
	_finished += 1


func _one_active_project_and_its_lifecycle() -> void:
	# A third post, so a second site could be founded.
	var rig = _rig(func(pack): pack.scenario.placements.append({"id": "pole_3", "type": "pole_wood", "place": "beach"}))
	if rig == null:
		return
	_feel(rig)
	_expect_equal(rig.owners.projects.instances(), [], "no instance before the first part")
	_build(rig, ["post_a"])
	var instances: Array = rig.owners.projects.instances()
	_expect_equal(instances.size(), 1, "founding the site starts the project")
	if instances.is_empty():
		return
	var instance = instances[0]
	_expect_equal([String(instance.definition_id.value), instance.lifecycle, instance.interest],
		["rain_frame", ProjectInstance.Lifecycle.ACTIVE, 1.0], "the first definition, active")
	_expect_equal(instance.subject_bindings.get_subject(&"site").sort_key(), _ref(SITE).sort_key(), "bound to its site")
	_expect(_offers(rig).all(func(offer): return not offer.begins_with("raise")), "one active: no second site: %s" % str(_offers(rig)))

	rig.owners.projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.PAUSED)
	var shelved = _offer(rig, "fix", &"pole_2")
	_expect(shelved != null and is_equal_approx(_value(shelved, DecisionRules.Term.GOAL), 0.20), "shelved: half the value")
	rig.owners.projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ABANDONED)
	_expect(_offers(rig).all(func(offer): return not offer.begins_with("fix")), "abandoned: no work")
	rig.owners.projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE)

	_build(rig, ["post_b", "cover"])
	_expect_equal(instance.lifecycle, ProjectInstance.Lifecycle.COMPLETED, "every essential slot full: completed")
	_expect(_offers(rig).has("knot_on vine_1"), "the optional stage is still offered")
	_destroy(rig, &"leaf_1")
	_look(rig)
	_expect_equal(instance.lifecycle, ProjectInstance.Lifecycle.COMPLETED, "repair does not take the active post")
	_expect(_offers(rig).has("raise pole_3"), "so another can be founded: %s" % str(_offers(rig)))
	_finished += 1


func _only_the_last_essential_part_answers_the_need() -> void:
	var rig = _rig()
	if rig == null:
		return
	_feel(rig)
	_build(rig, ["post_a"])
	rig.owners.drives.set_value(&"comfort", 0.8)
	_expect_equal(_value(_offer(rig, "fix", &"pole_2"), DecisionRules.Term.BODILY_NEED), 0.0, "two essential parts missing")
	_build(rig, ["post_b"])
	var pressure := DecisionRules.pressure(rig.owners.drives.urgency(&"comfort"))
	var last = _offer(rig, "lay_over", &"leaf_1")
	_expect(is_equal_approx(_value(last, DecisionRules.Term.BODILY_NEED), 0.8 * pressure), "just one more")
	rig.owners.drives.set_value(&"comfort", 0.1)
	_expect_equal(_value(_offer(rig, "lay_over", &"leaf_1"), DecisionRules.Term.BODILY_NEED), 0.0, "comfortable: no such reason")
	_finished += 1


## Test 6 of the proposal. The last-part reason is need relief (GUARDS §11.6): it is
## checked here with comfort pressing less than thirst.
func _a_known_urgent_thirst_stays_above_the_project() -> void:
	for slots in [[], ["post_a"], ["post_a", "post_b"]]:
		for comfort in [0.0, 0.5, 0.7]:
			var rig = _rig()
			if rig == null:
				return
			_feel(rig)
			_build(rig, slots)
			rig.owners.drives.set_value(&"comfort", comfort)
			for thirst in [0.8, 0.9, 1.0]:
				rig.owners.drives.set_value(&"thirst", thirst)
				var record = _what_now(rig)
				var drink := _worth(record, "drink")
				var work := 0.0
				for name in ["raise", "fix", "lay_over"]:
					work = maxf(work, _worth(record, name))
				_expect(drink > 0.0 and work > -1.0 and drink > work,
					"thirst %s comfort %s with %s: drink %.3f, project %.3f" % [thirst, comfort, slots, drink, work])
	_finished += 1


func _a_plan_has_at_most_three_fetches() -> void:
	for count in [3, 4]:
		var roles: Array = ["a", "b", "c", "d"].slice(0, count)
		var rig = _rig(func(pack):
			pack.actions.append({"id": "bundle", "roles": ["actor"] + roles, "requirements": {"kind": "all_of",
				"children": roles.map(func(role): return {"kind": "has_relation", "subject_role": role, "relation": "held_by", "object_role": "actor"})}})
			pack.resolutions.append({"id": "bundle_default", "action": "bundle", "duration": 1.0, "commit_fraction": 0.5, "event": "lashed_on", "effects": []}))
		if rig == null:
			return
		_look(rig)
		var hands = ExperienceRig.Hands.new(rig.runtime.world_query)
		var planner = ActivityPlanner.new(rig.content, rig.owners.beliefs, hands)
		var bindings = RoleBinding.new()
		var things: Array = [&"pole_1", &"pole_2", &"leaf_1", &"vine_1"]
		for index in range(count):
			bindings.bind(StringName(roles[index]), _ref(things[index]))
		var resolution = rig.content.get_action_resolution_definition(&"bundle_default")
		var steps = planner.steps_for(rig.content.get_action_definition(resolution.action_id), resolution, bindings,
			Evaluator.new(rig.believed(), hands))
		if count == 3:
			_expect(steps != null and steps.size() == 4, "three fetches and the act")
		else:
			_expect(steps == null, "four fetches: no plan")
	_finished += 1


func _wilson_builds_it_by_his_own_decisions_and_comes_back_after_drinking() -> void:
	# He knows the three interactions already; without their acts here, what he does
	# is the project, drinking and his own curiosity about picking things up.
	var rig = _rig(func(pack):
		pack.projects = pack.projects.slice(0, 1)
		pack.resolutions = pack.resolutions.filter(
			func(resolution): return not ["drive_in", "spread", "lash"].has(resolution.action)))
	if rig == null:
		return
	_feel(rig)
	var thirsty := false
	var left := ""
	var drank := false
	var returned := false
	var last := ""
	var parts := 0
	for index in range(400):
		rig.step()
		var current = rig.owners.current_intention.current()
		var now := "" if current == null else "%s %s" % [current.intention_id.value,
			", ".join(current.bindings.role_names().map(func(role): return String(current.bindings.get_subject(role).id.value)))]
		if now != last:
			print("t=%5.1f thirst %.2f comfort %.2f | %s" % [(index + 1) * 0.5, rig.owners.drives.value(&"thirst"), _comfort(rig), "free" if now == "" else now])
			drank = drank or (thirsty and now.begins_with("drink"))
			returned = returned or (drank and now == left)
			last = now
		var instances: Array = rig.owners.projects.instances()
		var held: Array = [] if instances.is_empty() else _slots(rig, instances[0].subject_bindings.get_subject(&"site"))
		if held.size() != parts:
			print("t=%5.1f   site holds %s" % [(index + 1) * 0.5, ", ".join(held)])
			parts = held.size()
		# Thirst strikes while he is on his way to fetch the next part.
		if not thirsty and parts >= 1 and current != null and current.intention_id.value != &"drink" and current.steps.size() == 2:
			rig.owners.drives.set_value(&"thirst", 0.95)
			thirsty = true
			left = now
			# A periodic review is due on the next step.
			rig.clock = 10
			print("t=%5.1f   thirst rises while fetching" % [(index + 1) * 0.5])
		if parts >= 3 and returned:
			break
	_expect(thirsty and drank, "he left the work to drink")
	_expect(returned, "and came back to the very part he had left")
	_expect(parts >= 3 and rig.owners.projects.instances()[0].lifecycle == ProjectInstance.Lifecycle.COMPLETED,
		"the frame covers him: %d parts" % parts)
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


## He knows the three interactions from the fixture; this makes him have felt the need
## and look around.
func _feel(rig) -> void:
	rig.owners.drives.set_value(&"comfort", 0.5)
	rig.owners.drives.set_value(&"comfort", 0.0)
	_look(rig)


func _wait(rig, steps: int) -> void:
	for index in range(steps):
		rig.needs.advance(0.5)


## Perceives where he is; the step decides nothing when no review is due.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


## "action part" for every offer, in order.
func _offers(rig) -> Array:
	var result: Array = rig.offers(rig.project_source.generate()).map(func(candidate): return "%s %s" % [
		candidate.intention_id.value, candidate.bindings.get_subject(&"component").id.value])
	result.sort()
	return result


func _offer(rig, action: String, part: StringName):
	for candidate in rig.offers(rig.project_source.generate()):
		if String(candidate.intention_id.value) == action and candidate.bindings.get_subject(&"component").id.value == part:
			return candidate
	_failures.append("no offer %s %s in %s" % [action, part, _offers(rig)])
	return null


func _value(candidate, term: int) -> float:
	if candidate == null:
		return -1.0
	var total := 0.0
	for reason in candidate.reasons:
		if reason.term == term:
			total += reason.value
	return total


func _what_now(rig):
	var candidates: Array = rig.source.generate()
	candidates.append_array(rig.project_source.generate())
	rig.router.resolve(candidates)
	return rig.router.last_record


func _worth(record, action: String) -> float:
	var best := -1.0 if action == "drink" else 0.0
	for entry in record.entries:
		if String(entry.candidate.intention_id.value) == action:
			best = maxf(best, entry.worth)
	return best


## Installs the slots by his own acts, so he learns of them as from the loop.
func _build(rig, slots: Array) -> void:
	var parts := {"post_a": &"pole_1", "post_b": &"pole_2", "cover": &"leaf_1", "tie": &"vine_1"}
	for slot in slots:
		var founding: bool = slot == "post_a" and rig.owners.projects.instances().is_empty()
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
		_run_activity(rig, candidate)
	_look(rig)


func _hold(rig, id: StringName) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(id))
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"take"), bindings, DecisionRules.Rung.ROUTINE
	)
	candidate.steps = [ActivityStep.act(&"take_default", &"target")]
	_run_activity(rig, candidate)


func _run_activity(rig, candidate) -> void:
	_look(rig)
	rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(60):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled: %s" % candidate.stable_key())


func _slots(rig, site) -> Array:
	return rig.runtime.world_query.assembly_parts(site).map(func(part): return "%s=%s" % [part.slot_id.value, part.part.id.value])


func _destroy(rig, id: StringName) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(id))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"destroy", DomainId.action(&"take"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")], DomainId.event_definition(&"slipped")
	))
	_expect(result.ok, "destroyed %s: %s" % [id, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
