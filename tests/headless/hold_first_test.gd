extends SceneTree

## What can be carried he takes up before he shakes, smells, licks or peers into it; what
## cannot, as the palm, he handles where it stands (`held_if` in the act's requirements).

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ActivityPlanner = preload("res://src/domain/cognition/activity_planner.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

var _failures: Array[String] = []


class EmptyHands:
	extends RefCounted
	func holds(_subject, _relation) -> bool:
		return false


func _init() -> void:
	_run()
	if _failures.is_empty():
		print("PASS hold_first_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL hold_first_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var content = ContentPackLoader.new().load_dictionary(ContentPackLoader.read("res://content/first_island.json")).value
	var beliefs := BeliefStore.new()
	# A coconut he sees can be taken up and shaken; the palm can only be shaken.
	var nut = _seen(beliefs, "nut", [&"graspable", &"shakeable"])
	var palm = _seen(beliefs, "palm", [&"shakeable"])
	var hands := EmptyHands.new()
	var planner = ActivityPlanner.new(content, beliefs, hands)
	var evaluator = Evaluator.new(BelievedWorld.of(beliefs), hands)
	var shake = content.get_action_definition_by_name(&"shake")
	var resolution = content.action_resolution_definitions().filter(func(each): return each.action_id.value == &"shake")[0]
	for case in [[nut, [ActivityStep.Kind.FETCH, ActivityStep.Kind.ACT]], [palm, [ActivityStep.Kind.ACT]]]:
		var bindings = RoleBinding.new()
		bindings.bind(&"target", case[0])
		var steps = planner.steps_for(shake, resolution, bindings, evaluator)
		var kinds: Array = [] if steps == null else steps.map(func(step): return step.kind)
		if kinds != case[1]:
			_failures.append("%s: expected steps %s, got %s" % [case[0].sort_key(), case[1], kinds])


## A thing he has seen, with these capabilities.
func _seen(beliefs, id: String, capabilities: Array):
	var subject = RuntimeWorldRef.entity(DomainId.entity(StringName(id)))
	for capability in capabilities:
		var claim = EpistemicClaim.property_claim(subject, DomainId.property(capability), true)
		beliefs.apply_evidence(BeliefEvidence.new(BeliefProposition.new(claim), true, 1.0, StringName("saw_%s_%s" % [id, capability]), &"vision"))
	return subject
