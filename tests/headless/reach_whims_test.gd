extends SceneTree

# Build step 7 (#146): reach opens rungs, expressive actions are whims until
# tried, a player suggestion opens one rung for its own option, and effort has
# one formula.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const PlayerRunState = preload("res://src/domain/player/player_run_state.gd")
const PlayerSuggestion = preload("res://src/domain/player/player_suggestion.gd")
const SuggestedWorthSource = preload("res://src/domain/player/suggested_worth_source.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"


class FixedSource:
	extends RefCounted
	var offered: Array

	func _init(p_offered: Array) -> void:
		offered = p_offered

	func generate() -> Array:
		return offered


var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS reach_whims_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL reach_whims_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_expressive_actions_need_a_pose()
	_whims_need_curiosity_and_restlessness()
	_expressive_is_a_whim_until_tried()
	_a_suggestion_opens_one_rung_for_its_own_option()
	_a_suggestion_only_adds_to_an_offered_option()
	_effort_has_one_formula()
	_a_curious_restless_wilson_does_something()
	_completed = true


func _expressive_actions_need_a_pose() -> void:
	var action := {"id": "hum", "roles": ["actor"], "requirements": {"kind": "all_of"}, "expressive": true}
	var pack := {"schema_version": 1, "actions": [action]}
	var refused = ContentPackLoader.new().load_dictionary(pack)
	_expect(not refused.ok and refused.code == &"expressive_without_pose", "no pose, no load: %s" % refused.code)
	action["pose"] = "sway"
	var loaded = ContentPackLoader.new().load_dictionary(pack)
	_expect(loaded.ok, "loads with a pose: %s" % [loaded.diagnostics])
	if loaded.ok:
		var definition = loaded.value.get_action_definition(DomainId.action(&"hum"))
		_expect(definition.expressive and definition.pose == &"sway", "flag and pose are kept")


func _whims_need_curiosity_and_restlessness() -> void:
	var whim = _candidate(&"hum", Rules.Rung.WHIM, [_curious(0.3)])
	_expect(_chosen(whim, DecisionMind.derive({&"stimulation": 1.0}, 0.85, 0.0, [])), "curious and bored")
	_expect(_chosen(whim, DecisionMind.derive({}, 0.85, 1.0, [])), "curious, nothing new for long")
	_expect(not _chosen(whim, DecisionMind.derive({}, 0.85, 0.0, [])), "curious but not restless")
	_expect(not _chosen(whim, DecisionMind.derive({&"stimulation": 1.0}, 0.55, 1.0, [])), "restless but not curious")
	_expect(not _chosen(whim, DecisionMind.derive({&"hunger": 1.0}, 0.55, 0.0, [&"hunger"])), "desperation never opens whims")


func _expressive_is_a_whim_until_tried() -> void:
	var rig = _rig(func(pack):
		pack.scenario.placements = pack.scenario.placements.filter(func(p): return p.type in ["spring", "coconut"])
	)
	if rig == null:
		return
	_look(rig)
	var offered := _acts(rig)
	for act in ["talk_to spring_1", "talk_to coconut_1"]:
		_expect(offered.has(act) and offered[act].rung == Rules.Rung.WHIM, "%s is a whim: %s" % [act, offered.keys()])
	rig.owners.experience.record(&"talk_to", {&"target": &"coconut"}, &"talked")
	offered = _acts(rig)
	if not offered.has("talk_to spring_1") or not offered.has("talk_to coconut_1"):
		return
	_expect_equal(offered["talk_to coconut_1"].rung, Rules.Rung.FAMILIAR, "done once with this kind")
	_expect_equal(offered["talk_to spring_1"].rung, Rules.Rung.WHIM, "another kind stays a whim, however alike")


func _a_suggestion_opens_one_rung_for_its_own_option() -> void:
	# No curiosity: only routine and familiar are open.
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var similar = _candidate(&"a_similar", Rules.Rung.SIMILAR, [_suggested()])
	var other = _candidate(&"b_other", Rules.Rung.SIMILAR, [_curious(0.3)])
	var far = _candidate(&"c_new", Rules.Rung.NEW, [_suggested()])
	var record = Core.new().what_now([similar, other, far], mind, RunRandomState.new(1))
	_expect_equal(record.entry(similar.stable_key()).exclusion, &"", "one rung opens")
	_expect_equal(record.entry(other.stable_key()).exclusion, &"closed_rung", "for that option alone")
	_expect_equal(record.entry(far.stable_key()).exclusion, &"closed_rung", "never two rungs")
	_expect(record.entry(similar.stable_key()).opened_by_suggestion, "the trace says why it was open")

	var risky = _candidate(&"a_similar", Rules.Rung.SIMILAR, [_suggested(), WorthReason.new(Rules.Term.DANGER, 0.05, &"ledger", &"harm")])
	record = Core.new().what_now([risky], mind, RunRandomState.new(1))
	_expect_equal(record.entry(risky.stable_key()).exclusion, &"closed_rung", "not if he sees danger in it")

	var bias = WorthReason.new(Rules.Term.SUGGESTION, 0.2, &"director", &"director")
	var directed = _candidate(&"a_similar", Rules.Rung.SIMILAR, [bias])
	record = Core.new().what_now([directed], mind, RunRandomState.new(1))
	_expect_equal(record.entry(directed.stable_key()).exclusion, &"closed_rung", "only a player suggestion opens a rung")

	var current = _candidate(&"z_work", Rules.Rung.ROUTINE, [])
	record = Core.new().worth_stopping([similar], current, 0.0, mind, true)
	_expect_equal(record.winner.stable_key(), similar.stable_key(), "it can also interrupt")
	var whim = _candidate(&"d_whim", Rules.Rung.WHIM, [_suggested()])
	record = Core.new().worth_stopping([whim], current, 0.0, DecisionMind.derive({}, 0.6, 0.6, []), true)
	_expect_equal(record.entry(whim.stable_key()).exclusion, &"whim_while_busy", "whims still wait until he is free")


func _a_suggestion_only_adds_to_an_offered_option() -> void:
	var offered = _candidate(&"a_act", Rules.Rung.NEW, [_curious(0.2)])
	var other = _candidate(&"b_act", Rules.Rung.NEW, [_curious(0.2)])
	var state = PlayerRunState.new()
	var source = SuggestedWorthSource.new([FixedSource.new([offered, other])], state, 0.5, 1.0)
	_expect_equal(source.generate(), [offered, other], "nothing suggested, nothing changes")
	state.set_suggestion(PlayerSuggestion.new(offered.intention_id, offered.bindings))
	var result: Array = source.generate()
	_expect_equal(result.size(), 2, "no extra candidate")
	_expect_equal(_term(result[0], Rules.Term.SUGGESTION), Rules.suggestion_value(0.5, 1.0), "the named reason")
	_expect_equal(_term(result[1], Rules.Term.SUGGESTION), 0.0, "others are untouched")
	_expect_equal(_term(offered, Rules.Term.SUGGESTION), 0.0, "the source's candidate is not mutated")
	state.set_suggestion(PlayerSuggestion.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"unoffered"), RoleBinding.new()))
	_expect_equal(source.generate().size(), 2, "an option nobody offers is not invented")


func _effort_has_one_formula() -> void:
	_expect_close(Rules.effort_value(0.0, 0, 0.0), 0.0, "nothing")
	_expect_close(Rules.effort_value(15.0, 0, 0.0), 0.125, "distance")
	_expect_close(Rules.effort_value(0.0, 2, 0.0), 0.10, "fetches")
	_expect_close(Rules.effort_value(0.0, 0, 1.0), 0.10, "tiredness")
	_expect_close(Rules.effort_value(6.0, 1, 0.5), 0.15, "they add")
	_expect_close(Rules.effort_value(INF, 0, 0.0), 0.25, "unknown distance is the maximum")
	_expect_close(Rules.effort_value(30.0, 3, 1.0), 0.25, "bounded")


func _a_curious_restless_wilson_does_something() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	rig.owners.drives.set_value(&"stimulation", 1.0)
	var record = null
	# Two periodic reviews.
	for index in range(20):
		rig.step()
		record = rig.router.last_record if rig.router.last_record != null else record
		if rig.owners.current_intention.current() != null:
			break
	_expect(rig.owners.current_intention.current() != null, "he does not sit bored: %s" % [record.to_dictionary() if record != null else {}])


func _candidate(id: StringName, rung: int, reasons: Array):
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, id), RoleBinding.new(), rung, reasons)


func _curious(value: float):
	return WorthReason.new(Rules.Term.CURIOSITY, value, &"curiosity", &"unknown")


func _suggested():
	return WorthReason.new(Rules.Term.SUGGESTION, 0.2, Rules.PLAYER_SUGGESTION_SOURCE, &"player")


## Whether a draw among this and idling ever picks it, over several seeds.
func _chosen(candidate, mind) -> bool:
	for run_seed in range(20):
		if Core.new().what_now([candidate], mind, RunRandomState.new(run_seed)).winner.stable_key() == candidate.stable_key():
			return true
	return false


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


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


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


func _expect_close(actual: float, expected: float, label: String) -> void:
	if absf(actual - expected) > 0.000001:
		_failures.append("%s | expected=%f actual=%f" % [label, expected, actual])
