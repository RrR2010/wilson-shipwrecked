class_name LeisureCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## Strolling with nowhere to be, and stopping to look at the world: ordinary options
## that any real need or interest outweighs. The acts are the content's `leisure`
## ones; an act with a target is aimed at something tall he remembers in view.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")

const SOURCE: StringName = &"leisure"
const STROLL: StringName = &"stroll"
const TOWARD: StringName = &"toward"
const ACTOR: StringName = &"actor"
const TARGET: StringName = &"target"
## A stroll goes this far, no nearer and no farther.
const NEAREST := 5.0
const FARTHEST := 18.0
## Something tall can be gazed at from here.
const IN_VIEW := 25.0
const STROLLS := 2

var _beliefs
var _drives
var _content
var _random
var _attention
var _dreaminess: float
var _planner


func _init(beliefs, drives, content, self_state, random, attention, dreaminess: float) -> void:
	assert(beliefs != null and drives != null and content != null and random != null, "LeisureCandidateSource requires Wilson's own state")
	assert(attention != null, "LeisureCandidateSource requires his attention")
	_beliefs = beliefs
	_drives = drives
	_content = content
	_random = random
	_attention = attention
	_dreaminess = clampf(dreaminess, 0.0, 1.0)
	_planner = Planner.new(content, beliefs, self_state)


func generate(_perception_result = null) -> Array:
	var from = _planner.own_point()
	if _content.attention == null or from == null:
		return []
	var worth := _worth()
	if worth <= 0.01:
		return []
	var acts: Array = _content.action_resolution_definitions().filter(func(resolution):
		return _content.get_action_definition(resolution.action_id).leisure)
	if acts.is_empty():
		return []
	var tall: Array = []
	var ahead: Array = []
	var believed = BelievedWorld.of(_beliefs)
	for subject in _planner.at_hand(believed):
		var entry = _beliefs.location_entry(subject)
		if subject.kind != RuntimeWorldRef.Kind.ENTITY or entry == null or entry.point == null:
			continue
		var far: float = from.distance_to(entry.point)
		if far >= NEAREST and far <= FARTHEST:
			ahead.append([subject, far])
		if far <= IN_VIEW and _is_landmark(subject, believed):
			tall.append(subject)
	var turn: int = _random.decision_number
	var result: Array = []
	for resolution in acts:
		var bindings = RoleBinding.new()
		if _content.get_action_definition(resolution.action_id).roles.has(TARGET):
			if tall.is_empty():
				continue
			bindings.bind(TARGET, tall[posmod(turn, tall.size())])
		result.append(_offer(resolution.action_id.value, bindings, [ActivityStep.act(resolution.definition_id)], worth, 0.0))
	# At the end of a stroll he looks at something that needs no more than himself.
	var alone: Array = acts.filter(func(resolution): return not _content.get_action_definition(resolution.action_id).roles.has(TARGET))
	for index in range(mini(STROLLS, ahead.size()) if not alone.is_empty() else 0):
		var found: Array = ahead[posmod(turn * STROLLS + index, ahead.size())]
		var bindings = RoleBinding.new()
		bindings.bind(TOWARD, found[0])
		result.append(_offer(STROLL, bindings, [
			ActivityStep.move(TOWARD), ActivityStep.act(alone[posmod(turn, alone.size())].definition_id),
		], worth, found[1]))
	return result


## The more of a dreamer, the calmer his body and the longer since the last time.
func _worth() -> float:
	var boredom: Array = _content.need_set().boredom_ids()
	var pressing := 0.0
	for need_id in _drives.need_ids():
		if not boredom.has(need_id):
			pressing = maxf(pressing, _drives.pressure(need_id))
	var rested: float = minf(1.0, _attention.leisure_age / _content.attention.leisure_seconds)
	return minf(Rules.TERM_MAX[Rules.Term.LIKING], _content.attention.leisure_worth * (0.5 + _dreaminess)) * (1.0 - pressing) * rested


func _offer(action: StringName, bindings, steps: Array, worth: float, metres: float):
	var reasons: Array = [WorthReason.new(Rules.Term.LIKING, worth, SOURCE, SOURCE, {})]
	var effort: float = Rules.effort_value(metres, 0, 0.0, _planner.full_distance())
	if effort > 0.0:
		reasons.append(WorthReason.new(Rules.Term.EFFORT, effort, &"distance", &"effort", {"distance": metres}))
	var candidate = WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, action), bindings, Rules.Rung.ROUTINE, reasons)
	candidate.steps = steps
	return candidate


func _is_landmark(subject, believed) -> bool:
	var kind: StringName = believed.kind_of(subject)
	var definition = null if kind == &"" else _content.get_entity_definition(DomainId.entity_type(kind))
	return definition != null and definition.landmark
