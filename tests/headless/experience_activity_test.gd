extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS experience_activity_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL experience_activity_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_offers_only_what_he_perceived()
	_what_can_never_fit_takes_no_place()
	_learns_from_what_happens_and_extends_it_to_a_new_object()
	_gathers_at_most_three_things()
	_learns_from_a_refused_start()
	_execution_ids_survive_loading()
	_completed = true


func _offers_only_what_he_perceived() -> void:
	# A second spring lies inside the closed coconut: the World knows, Wilson not.
	var rig = _rig(func(pack): pack.scenario.placements.append({"id": "spring_hidden", "type": "spring", "place": "beach"}), func(definition):
		definition.simulation.relation_seeds.append(RelationBootstrapSeed.new(
			DomainId.relation_type(&"inside"), _ref(&"spring_hidden"), _ref(&"coconut_1")
		))
	)
	if rig == null:
		return
	_expect_equal(rig.offers(rig.source.generate()), [], "nothing is offered before he has perceived anything")
	_look(rig)
	var offered := _acts(rig)
	var ordinary := ["drink spring_1", "eat bush_1", "strike coconut_1 stone_1", "take stone_1", "tap coconut_1"]
	var whims := ["balance_on_head stone_1", "lick stone_1", "talk_to bush_1", "talk_to coconut_1", "talk_to spring_1", "talk_to stone_1"]
	var expected: Array = ordinary + whims
	expected.sort()
	_expect_equal(offered.keys(), expected, "what his senses support")
	for act in offered:
		var rung: int = DecisionRules.Rung.WHIM if whims.has(act) else DecisionRules.Rung.NEW
		_expect_equal(offered[act].rung, rung, "nothing has been tried: %s" % act)
	for candidate in offered.values():
		_expect(candidate.reasons.all(func(reason): return reason.term == DecisionRules.Term.CURIOSITY or reason.term == DecisionRules.Term.EFFORT), "no relief is believed before it is felt")
	var strike = offered["strike coconut_1 stone_1"]
	_expect_equal(strike.steps.map(func(step): return step.kind), [ActivityStep.Kind.FETCH, ActivityStep.Kind.ACT], "he picks up the tool first")


## A decision counter of the test's own, to walk the whole rotation of the caps.
class Turn:
	extends RefCounted
	var decision_number := 0


## He does not know whether a spring takes a blow, so no plan can strike or tap
## one: springs must not use up the places the caps leave for what he can.
func _what_can_never_fit_takes_no_place() -> void:
	var rig = _rig(func(pack):
		for index in range(2, 8):
			pack.scenario.placements.append({"id": "spring_%d" % index, "type": "spring", "place": "beach"})
	)
	if rig == null:
		return
	_look(rig)
	var turn := Turn.new()
	var source = ExperienceCandidateSource.new(
		rig.owners.beliefs, rig.owners.experience, rig.owners.drives, rig.content,
		rig.source._self_state, turn, rig.owners.traits.curiosity, rig.owners.traits.risk_tolerance
	)
	for number in range(12):
		turn.decision_number = number
		var offered: Array = source.generate().map(func(candidate): return "%s %s" % [
			candidate.intention_id.value, candidate.bindings.get_subject(&"target").id.value,
		])
		for act in ["tap coconut_1", "strike coconut_1"]:
			_expect(offered.has(act), "turn %d offers %s: %s" % [number, act, offered])


func _learns_from_what_happens_and_extends_it_to_a_new_object() -> void:
	# "cistern" is content only: no code names it.
	var rig = _rig(func(pack):
		pack.entities.append({
			"id": "cistern", "capabilities": ["drinkable"], "base_properties": {"hydration_relief": 0.4},
			"perceivable": [{"capability": "drinkable", "how": "look"}],
		})
		pack.scenario.placements.append({"id": "cistern_1", "type": "cistern", "place": "beach"})
		# Only the spring is near at first.
		pack.scenario.placements = pack.scenario.placements.filter(func(p): return p.type in ["spring", "cistern"])
	)
	if rig == null:
		return
	_look(rig)
	_choose(rig, "drink spring_1")
	_run_until_free(rig)
	var entry = rig.owners.experience.entry(&"drink", {&"target": &"spring"})
	_expect(entry != null and entry.outcomes == {&"drank": 1}, "the perceived outcome is in the ledger")
	_expect(entry != null and entry.relief.has(&"thirst"), "so is the relief he felt")
	rig.owners.drives.set_value(&"thirst", 0.9)
	var offered := _acts(rig)
	var own = offered["drink spring_1"]
	var borrowed = offered["drink cistern_1"]
	_expect_equal(own.rung, DecisionRules.Rung.FAMILIAR, "his own experience")
	_expect_equal(borrowed.rung, DecisionRules.Rung.SIMILAR, "same tags, another kind")
	_expect(_term(own, DecisionRules.Term.BODILY_NEED) > 0.0, "he believes the spring quenches")
	_expect(_term(borrowed, DecisionRules.Term.BODILY_NEED) > 0.0, "and expects the same of the new thing")
	_choose(rig, "drink cistern_1")
	_run_until_free(rig)
	_expect(rig.owners.experience.entry(&"drink", {&"target": &"cistern"}) != null, "the second object works end to end")


func _gathers_at_most_three_things() -> void:
	for parts in [3, 4]:
		var rig = _rig(func(pack):
			var roles := ["actor", "target"]
			var needs: Array = [{"kind": "has_capability", "role": "target", "capability": "receives_impact"}]
			pack.scenario.placements = pack.scenario.placements.filter(func(p): return p.type == "coconut")
			for index in range(parts):
				var role := "part_%d" % index
				roles.append(role)
				pack.entities.append({
					"id": "piece_%d" % index, "capabilities": ["graspable"],
					"perceivable": [{"capability": "graspable", "how": "look"}],
				})
				pack.scenario.placements.append({"id": "piece_%d_1" % index, "type": "piece_%d" % index, "place": "beach"})
				needs.append({"kind": "has_relation", "subject_role": role, "relation": "held_by", "object_role": "actor"})
			pack.events.append({"id": "assembled", "perceptible_roles": roles, "modalities": ["vision"]})
			pack.actions.append({"id": "assemble", "roles": roles, "requirements": {"kind": "all_of", "children": needs}})
			pack.resolutions.append({"id": "assemble_default", "action": "assemble", "duration": 1.0, "commit_fraction": 0.5, "event": "assembled", "effects": []})
		)
		if rig == null:
			return
		_look(rig)
		var assembling: Array = rig.offers(rig.source.generate()).filter(func(candidate): return candidate.intention_id.value == &"assemble")
		if parts == 4:
			_expect(assembling.is_empty(), "four fetches are not a plan")
			continue
		_expect(not assembling.is_empty(), "three fetches are")
		if assembling.is_empty():
			continue
		_expect_equal(assembling[0].steps.size(), 4, "three fetches and one act")
		rig.commit.apply(DecisionSelectionResult.new(assembling[0], &"test"), &"step")
		_run_until_free(rig)
		var recorded = rig.owners.experience.entries().filter(func(entry): return entry.action == &"assemble")
		_expect_equal(recorded.size(), 1, "the act happened after gathering")


func _learns_from_a_refused_start() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	# Striking with a stone he does not hold: the World refuses the start.
	var strike = _acts(rig)["strike coconut_1 stone_1"]
	strike.steps = [strike.steps.back()]
	rig.commit.apply(DecisionSelectionResult.new(strike, &"test"), &"step")
	var trace = _run_until_free(rig)
	_expect_equal(trace.stage_results[&"intention_execution_progression"].reason, &"action_start_rejected", "the start is refused")
	var observed: Array = trace.stage_results[&"perception"].observed_events
	_expect_equal(observed.map(func(event): return event.event_type.value), [&"attempt_rejected"], "he perceives that it came to nothing")
	_expect(rig.owners.beliefs.entries().any(func(entry): return str(entry.proposition.claim.semantic_id.value) == "attempt_rejected"), "it reaches his beliefs")
	var entry = rig.owners.experience.entry(&"strike", {&"target": &"coconut", &"tool": &"stone"})
	_expect(entry != null and entry.outcomes == {&"attempt_rejected": 1}, "and his ledger, with no reason why")


func _execution_ids_survive_loading() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_choose(rig, "drink spring_1")
	var first: StringName = rig.owners.current_intention.current().selected_step_id
	_run_until_free(rig)
	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect_equal(JSON.stringify(restored.owners.experience.to_record()), JSON.stringify(rig.owners.experience.to_record()), "the ledger is persisted")
	# The host counts steps from zero again after a load.
	_choose(restored, "drink spring_1")
	var second: StringName = restored.owners.current_intention.current().selected_step_id
	_expect(first != second, "the same act after a load is another execution: %s %s" % [first, second])
	_run_until_free(restored)
	_expect_equal(restored.owners.experience.entry(&"drink", {&"target": &"spring"}).total(), 2, "it really happens again")


func _rig(change_pack: Callable = Callable(), change_definition: Callable = Callable()):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	# A blank Wilson: these cover what he learns with no starting knowledge
	# (starting_knowledge_test covers the fixture's).
	pack.scenario.erase("knowledge")
	pack.actions = pack.actions.filter(func(action): return action.id != "rest")
	pack.resolutions = pack.resolutions.filter(func(resolution): return resolution.action != "rest")
	pack.need_reliefs = pack.need_reliefs.filter(func(relief): return relief.action != "rest")
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	if change_definition.is_valid():
		change_definition.call(layout.value)
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"), {&"thirst": 0.8})
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _ref(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


## Offered acts by "action target tool", in that order.
func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	var sorted := {}
	var keys: Array = found.keys()
	keys.sort()
	for key in keys:
		sorted[key] = found[key]
	return sorted


func _choose(rig, act: String) -> void:
	var offered := _acts(rig)
	_expect(offered.has(act), "%s is offered: %s" % [act, offered.keys()])
	if offered.has(act):
		rig.commit.apply(DecisionSelectionResult.new(offered[act], &"test"), &"step")


## Runs the committed activity to its end; returns the step's trace that ended it.
## Periodic reviews are kept out by repeating one step number between them.
func _run_until_free(rig):
	var trace = null
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(40):
		# On completion he may choose again in the same step; that is another activity.
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return trace
		rig.clock = 1
		trace = rig.step()
	_failures.append("activity stalled")
	return trace


func _term(candidate, term: int) -> float:
	var total := 0.0
	for reason in candidate.reasons:
		if reason.term == term:
			total += reason.value
	return total


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
