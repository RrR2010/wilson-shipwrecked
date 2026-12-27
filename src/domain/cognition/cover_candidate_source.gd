class_name CoverCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## Rained on, he looks for cover: the walk to the best shelter he remembers.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const CoverKnowledge = preload("res://src/domain/cognition/cover_knowledge.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")

const INTENTION: StringName = &"take_cover"
const PLACE_ROLE: StringName = &"place"

var _cover
var _self_state
var _drives
var _body
var _planner


func _init(cover, beliefs, drives, content, self_state, body = null) -> void:
	assert(cover != null and beliefs != null and drives != null and content != null and self_state != null,
			"CoverCandidateSource requires CoverKnowledge and Wilson's own state")
	_cover = cover
	_self_state = self_state
	_drives = drives
	_body = body
	_planner = Planner.new(content, beliefs, self_state)


func generate(_perception_result = null) -> Array:
	var found: Dictionary = _cover.exposure()
	var from = _planner.own_point()
	if found.is_empty() or from == null:
		return []
	var definition = found.definition
	var metres: float = definition.cover.metres
	var spots: Array = _cover.spots(definition)
	var covered := CoverKnowledge.share_at(from, spots, metres)
	if _cover.holding(definition):
		covered = maxf(covered, definition.cover.held_share)
	var urge: float = _cover.urge(found)
	var tiredness := Planner.tiredness(_drives, _body)
	var best = null
	var best_score := 0.0
	for spot in spots:
		var gain: float = spot.share - covered
		if gain <= 0.001:
			continue
		var effort := Rules.effort_value(from.distance_to(spot.point), 0, tiredness, _planner.full_distance())
		var score: float = gain * urge - effort
		if best == null or score > best_score:
			best = {"spot": spot, "gain": gain, "effort": effort}
			best_score = score
	if best == null:
		return []
	var bindings = RoleBinding.new()
	bindings.bind(PLACE_ROLE, best.spot.subject)
	var reasons: Array = [WorthReason.new(Rules.Term.BODILY_NEED, best.gain * urge, CoverKnowledge.SOURCE, definition.need_id, {})]
	if best.effort > 0.0:
		reasons.append(WorthReason.new(Rules.Term.EFFORT, best.effort, &"distance", &"effort", {}))
	var candidate = WorthCandidate.new(
			DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, INTENTION), bindings, Rules.Rung.ROUTINE, reasons)
	candidate.steps = [ActivityStep.move(PLACE_ROLE)]
	return [candidate]
