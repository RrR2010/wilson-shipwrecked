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
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS clamped_relief_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL clamped_relief_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_relief_cut_short_does_not_shrink_what_he_expects()
	_a_full_relief_replaces_the_expectation()
	_the_ledger_keeps_a_cut_relief_out_of_the_average()
	_completed = true


func _a_relief_cut_short_does_not_shrink_what_he_expects() -> void:
	var rig = _rig()
	if rig == null:
		return
	# Barely tired: resting can only take away what little there is.
	rig.owners.drives.set_value(&"energy", 0.06)
	_look(rig)
	_choose(rig, "rest")
	_run_until_free(rig)
	rig.owners.drives.set_value(&"energy", 0.9)
	# He knew resting helps by 0.3; feeling 0.06 before running out says nothing smaller.
	var share := DecisionRules.deficit_share(0.9, 0.3)
	_expect_share(rig, share, "after a cut relief he still expects what he knew")


func _a_full_relief_replaces_the_expectation() -> void:
	var rig = _rig(func(pack): pack.need_reliefs[0].amount = 0.2)
	if rig == null:
		return
	rig.owners.drives.set_value(&"energy", 0.06)
	_look(rig)
	_choose(rig, "rest")
	_run_until_free(rig)
	rig.owners.drives.set_value(&"energy", 0.9)
	_choose(rig, "rest")
	_run_until_free(rig)
	rig.owners.drives.set_value(&"energy", 0.9)
	rig.owners.drives.end_relief()
	_expect_share(rig, DecisionRules.deficit_share(0.9, 0.2), "the whole amount he felt, not averaged with the cut one")


func _the_ledger_keeps_a_cut_relief_out_of_the_average() -> void:
	var ledger = ExperienceLedger.new()
	ledger.record(&"rest", {}, &"rested", {&"energy": 0.06}, 0.0, [&"energy"])
	var entry = ledger.entry(&"rest", {})
	_expect(entry.relief.has(&"energy"), "he did feel it help")
	_expect_equal(entry.expected_drop(&"energy", 0.3), 0.3, "what he knew stands")
	_expect_equal(entry.expected_drop(&"energy", 0.0), 0.06, "with nothing else, at least what he felt")
	ledger.record(&"rest", {}, &"rested", {&"energy": 0.5})
	_expect_equal(entry.expected_drop(&"energy", 0.3), 0.5, "a whole relief is the measure")
	var restored = ExperienceLedger.new()
	restored.restore(JSON.parse_string(JSON.stringify(ledger.to_record())))
	_expect_equal(restored.entry(&"rest", {}).expected_drop(&"energy", 0.3), 0.5, "persisted")


func _expect_share(rig, share: float, label: String) -> void:
	var offered := _acts(rig)
	for reason in offered["rest"].reasons:
		if reason.term == DecisionRules.Term.BODILY_NEED:
			_expect(absf(reason.detail["share"] - share) < 0.0001, "%s: share %s, expected %s" % [label, reason.detail["share"], share])
			return
	_failures.append("%s: rest is expected to help" % label)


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
