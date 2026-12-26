extends "res://tests/headless/support/emotion_case.gd"

## A refused attempt teaches (DOMAIN_OPERATIONS.md §13): what he sees to be a part
## he does not set out to take up, and what was refused he does not try again while
## the circumstances stay the same and the refusal is fresh.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")


func _run() -> void:
	_a_part_is_not_planned_for()
	_a_refused_act_is_left_alone_until_something_changes()
	_completed = true


func _fixture() -> String:
	return "res://tests/headless/fixtures/experience_island.json"


func _a_part_is_not_planned_for() -> void:
	var rig = _rig_from(_pack())
	if rig == null:
		return
	_look(rig)
	_expect(_acts(rig).has("strike coconut_1 stone_1"), "a loose stone is a tool to be had")
	_believe(rig, EpistemicClaim.property_claim(_ref(rig, "stone_1"), DomainId.property(&"slot:#bound"), true))
	var fetching: Array = _acts(rig).values().filter(func(candidate):
		return candidate.steps.any(func(step):
			return step.kind == ActivityStep.Kind.FETCH and candidate.bindings.get_subject(step.role_name).id.value == &"stone_1"))
	_expect_equal(fetching.map(func(candidate): return candidate.intention_id.value), [], "no plan takes up a part")


func _a_refused_act_is_left_alone_until_something_changes() -> void:
	var rig = _rig_from(_pack())
	if rig == null:
		return
	_look(rig)
	var bush = _ref(rig, "bush_1")
	# He is wrong about the bush, and nothing he can see tells him so.
	_believe(rig, EpistemicClaim.property_claim(bush, DomainId.property(&"graspable"), true))
	_expect(_acts(rig).has("take bush_1"), "he believes it can be taken up")
	_choose(rig, "take bush_1")
	_finish(rig)
	_expect(not _acts(rig).has("take bush_1"), "refused, he lets it be")
	_expect(_acts(rig).has("eat bush_1"), "and only that act")
	var copy = rig.restored_copy()
	_expect(copy != null and not _acts(copy).has("take bush_1"), "and remembers it after loading")

	_believe(rig, _seen_at(bush, &"elsewhere"))
	_expect(_acts(rig).has("take bush_1"), "somewhere else it is worth a try")
	_choose(rig, "take bush_1")
	_finish(rig)
	_expect(not _acts(rig).has("take bush_1"), "refused there as well")

	rig.owners.beliefs.advance(180.0, {})
	_expect(_acts(rig).has("take bush_1"), "after long enough he tries again")


func _believe(rig, claim) -> void:
	rig.owners.beliefs.apply_evidence(BeliefEvidence.new(BeliefProposition.new(claim), true, 1.0, &"test", &"vision"))


func _seen_at(subject, place: StringName):
	return EpistemicClaim.relation_claim(subject, DomainId.relation_type(&"at_place"), RuntimeWorldRef.place(DomainId.place(place)))
