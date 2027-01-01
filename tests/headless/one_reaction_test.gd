extends "res://tests/headless/support/emotion_case.gd"

## One happening has one reaction, the weightiest, sized by how big a thing it is; only a
## feeling that has him go against someone or keep away follows it. What he does in anger
## comes after the anger has shown, his hands are free to eat, and he looks at the sea
## and at what stands far off from where they are well seen.

const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const HandRoom = preload("res://src/domain/world/hand_room.gd")
const Leisure = preload("res://src/domain/cognition/leisure_candidate_source.gd")
const SCENE := "res://content/scenarios/coconut_scene.json"

var _loaded: Array = []


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_the_weightiest_alone(pack)
	_what_drives_him_follows(pack)
	_what_he_counted_on_is_small(pack)
	_anger_shows_before_the_blow(pack)
	_anger_leaves_no_wish_to_look(pack)
	_he_eats_with_free_hands(pack)
	_he_looks_from_near(pack)
	_completed = true


func _the_weightiest_alone(pack: Dictionary) -> void:
	for case in [
		[[["joy", 0.55, "a"], ["delight", 0.46, "a"]], ["joy"], "a good bite is enjoyed once"],
		[[["surprise", 0.75, "a"], ["surprise", 0.74, "b"]], ["surprise"], "two things fall: one start"],
		[[["surprise", 0.75, "a"], ["wonder", 0.46, "a"]], ["surprise"], "a big discovery startles him"],
		[[["surprise", 0.35, "a"], ["wonder", 0.46, "a"]], ["wonder"], "a small one does not"],
		[[["surprise", 0.40, "a"]], ["wonder"], "nor does a small surprise"],
	]:
		var rig = _scene(pack)
		_feels(rig, case[0])
		_expect_equal(_after(rig), case[1], case[2])
		_expect_equal(_after(rig), [], "%s, and not again" % case[2])


func _what_drives_him_follows(pack: Dictionary) -> void:
	var rig = _scene(pack)
	_feels(rig, [["anger", 0.77, "a"], ["surprise", 0.75, "a"], ["surprise", 0.74, "b"]])
	rig.emotions.raise(&"pain", &"hurt", 1.0, 40.0, _thing("a"), &"fruit")
	_expect_equal(_after(rig), ["pain", "anger"], "it hurts, and it makes him angry")


## What he shakes down falls as he thought it would; only what he did not reckon with startles.
func _what_he_counted_on_is_small(pack: Dictionary) -> void:
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hungry"), 3)
	for index in range(200):
		rig.step()
		if rig.owners.emotions.active().any(func(state): return state.emotion == &"surprise"):
			break
	var of := {}
	for state in rig.owners.emotions.active():
		if state.emotion == &"surprise":
			of[String(state.subject.id.value)] = state.peak
	_expect_equal(of.values().filter(func(peak): return peak >= 0.3).size(), 1, "only the one that hit him, not the one that fell beside him: %s" % of)


func _anger_shows_before_the_blow(pack: Dictionary) -> void:
	var rig = _scene(pack)
	_look(rig)
	var stone = _ref(rig, "stone_1")
	_feels(rig, [["anger", 0.9, stone]])
	rig.emotions.advance(5.0)
	var showed := false
	var hit := false
	for index in range(240):
		rig.step()
		var moment = rig.owners.attention.moment()
		showed = showed or moment != null and moment.kind == &"anger"
		var current = rig.owners.current_intention.current()
		if rig.executor.is_acting() and current != null and rig.owners.attention.intent.purpose == "emotion:anger":
			hit = true
			break
	_expect(hit and showed, "he was seen to be angry before he acted on it: acted %s, seen %s" % [hit, showed])


func _anger_leaves_no_wish_to_look(pack: Dictionary) -> void:
	var worth: Array = []
	for angry in [false, true]:
		var rig = _scene(pack)
		_look(rig)
		var stone = _ref(rig, "stone_1")
		_feels(rig, [["surprise", 0.7, stone]] + ([["anger", 0.8, stone]] if angry else []))
		worth.append(_term(_acts(rig)["look_closer stone_1"], Rules.Term.EMOTION))
	_expect(worth[0] > 0.3 and worth[1] < worth[0] * 0.6, "angry, he cares less to look at it: %s" % [worth])


func _he_eats_with_free_hands(pack: Dictionary) -> void:
	var content = _content(pack)
	for act in ["eat", "drink", "sleep"]:
		_expect(content.get_action_definition_by_name(StringName(act)).empty_handed, "%s wants free hands" % act)
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hungry"), 3)
	var ate := false
	for index in range(400):
		rig.step()
		for state in rig.runtime.action_execution.active_states():
			if state.action_definition.id.value == &"eat":
				ate = true
				var held: Array = HandRoom.held(rig.runtime.world_query, RuntimeWorldRef.wilson()).filter(
					func(subject): return not state.bindings.get_subject(&"target").equals(subject))
				_expect(held.is_empty(), "he holds nothing else as he eats: %s" % [held.map(func(one): return one.sort_key())])
	_expect(ate, "he ate")
	_expect(rig.owners.attention.has_met("faced|coconut_palm"), "the palm he shook is nothing to stop and wonder at")


func _he_looks_from_near(pack: Dictionary) -> void:
	var content = _content(pack)
	var sea = content.get_action_definition_by_name(&"look_at_sea")
	var admire = content.get_action_definition_by_name(&"admire")
	_expect(admire.reads_from > 0.0 and sea.overlooks != &"", "both say from where")
	var rig = _scene(pack)
	_look(rig)
	rig.owners.attention.leisure_age = 3600.0
	_expect(not _leisure(rig).has(&"look_at_sea"), "he has not been where the sea is seen")
	var beach = RuntimeWorldRef.place(DomainId.place(&"beach"))
	rig.owners.beliefs.apply_evidence(BeliefEvidence.new(BeliefProposition.new(
		EpistemicClaim.property_claim(beach, DomainId.property(BeliefStore.VISITED_PROPERTY), true)), true, 1.0, &"visit", &"vision"))
	var offered := _leisure(rig)
	_expect(offered.has(&"look_at_sea") and offered[&"look_at_sea"].steps.size() == 2, "he would walk to the shore first")
	if not offered.has(&"look_at_sea"):
		return
	for act in [&"look_at_sea", &"admire"]:
		if not _leisure(rig).has(act):
			_expect(act != &"look_at_sea", "offered")
			continue
		rig.owners.attention.drop_moments()
		rig.commit.apply(DecisionSelectionResult.new(_leisure(rig)[act], &"test"), &"step_%s" % act)
		for index in range(200):
			rig.clock = 1
			rig.step()
			var found: Array = rig.runtime.action_execution.active_states().filter(func(state): return state.action_definition.id.value == act)
			if not found.is_empty():
				var at: Vector2 = rig.runtime.world_query.get_runtime_point(RuntimeWorldRef.wilson())
				var target = found[0].bindings.get_subject(&"target") if act == &"admire" else beach
				var far: float = at.distance_to(rig.runtime.world_query.get_runtime_point(target))
				_expect(far <= (admire.reads_from if act == &"admire" else 2.0) + 0.01, "%s from %.1f m" % [act, far])
				break
			_expect(index < 199, "%s begins" % act)


func _leisure(rig) -> Dictionary:
	var result := {}
	var source = Leisure.new(rig.owners.beliefs, rig.owners.drives, _loaded[0], ExperienceRig.Hands.new(rig.runtime.world_query), rig.owners.run_random, rig.owners.attention, 0.5)
	for candidate in source.generate():
		result[candidate.intention_id.value] = candidate
	return result


func _content(pack: Dictionary):
	_load(pack)
	return _loaded[0]


func _load(pack: Dictionary) -> void:
	if _loaded.is_empty():
		_loaded = [ContentPackLoader.new().load_dictionary(pack).value, ScenarioLayoutLoader.new().load_dictionary(pack).value]


func _scene(pack: Dictionary):
	_load(pack)
	var rig = ExperienceRig.new()
	_expect_equal(rig.start(_loaded[0], _loaded[1], 5, _loaded[0].get_wilson_profile_definition(&"explorer"), {"hunger": 0.1, "thirst": 0.1}), "", "starts")
	_look(rig)
	rig.owners.attention.drop_moments()
	rig.owners.attention.watching = null
	rig.emotions.clear()
	return rig


func _thing(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _feels(rig, felt: Array) -> void:
	for one in felt:
		rig.emotions.raise(StringName(one[0]), &"felt", one[1], 90.0, _thing(one[2]) if one[2] is String else one[2], &"fruit")


## What shows at the end of an act.
func _after(rig) -> Array:
	rig.owners.attention.drop_moments()
	rig.composition.attention.settle([], 0.5, [], true, false, false)
	return rig.owners.attention.moments().map(func(one): return String(one.kind))
