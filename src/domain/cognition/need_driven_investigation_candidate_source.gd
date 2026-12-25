class_name NeedDrivenInvestigationCandidateSource # PROTOTYPE(#156): FROZEN, no new features; hunger-driven investigation, used only by the old living scene; remove at step 19
extends "res://src/domain/cognition/decision_candidate_source.gd"

const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")

## Reuses a known investigation affordance when a critical need has no
## actionable known resource. Never invents a target or queries World truth.
## Investigation remains a fallback, not a perpetual substitute for work or
## other grounded actions after the same clue has been visited.
## Keep a desperate fallback below the authored 0.28 chest follow-through.
## At 0.20 both candidates tie, and stable-key ordering favors explore.
const MAX_URGENCY_CONTRIBUTION := 0.15

var _drives
var _beliefs
var _resource_property
var _investigation_property
var _investigation_intention


func _init(drives, beliefs, resource_property, investigation_property, investigation_intention) -> void:
	_drives = drives
	_beliefs = beliefs
	_resource_property = resource_property
	_investigation_property = investigation_property
	_investigation_intention = investigation_intention


func generate(_perception_result = null) -> Array:
	if _drives.band(DriveState.HUNGER) != DriveState.UrgencyBand.URGENT:
		return []
	var known_food := false
	var investigations: Array = []
	for entry in _beliefs.entries():
		if entry.confidence < 0.5:
			continue
		var claim = entry.proposition.claim
		if claim.kind != EpistemicClaim.Kind.PROPERTY or claim.value != true:
			continue
		if claim.semantic_id.equals(_resource_property):
			# A stale-empty patch still counts as known food: Wilson checks it instead of wrecks.
			known_food = known_food or _beliefs.quantity_expectation(claim.subject) != BeliefStore.Expectation.EMPTY
		elif claim.semantic_id.equals(_investigation_property):
			var bindings = RoleBinding.new()
			bindings.bind(&"target", claim.subject)
			investigations.append(DecisionCandidate.new(
				_investigation_intention, bindings, DecisionCandidate.Scope.INTENTIONAL,
				0.08, 0.0, 0.0, MAX_URGENCY_CONTRIBUTION * _drives.urgency(DriveState.HUNGER),
				0.0, {"source": "need_driven_investigation", "drive_id": "hunger",
					"claim_key": claim.sort_key(), "belief_confidence": entry.confidence,
					"belief_modality": String(entry.last_modality)}
			))
	if known_food:
		return []
	investigations.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return investigations
