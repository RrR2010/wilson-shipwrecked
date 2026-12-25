class_name DriveBackedBelievedOpportunityCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")

## Produces target-bound intentional candidates only while their backing drive is
## in an authored meaningful urgency band. This composes Wilson-owned need state
## with Wilson-owned beliefs without consulting hidden World truth.

var _drive_state
var _belief_store
var _drive_definitions: Array
var _opportunity_definitions: Array
var _peek


func _init(
	p_drive_state,
	p_belief_store,
	p_drive_definitions: Array,
	p_opportunity_definitions: Array,
	p_peek = null
) -> void:
	assert(p_drive_state != null, "Drive-backed opportunity source requires DriveState")
	assert(p_belief_store != null, "Drive-backed opportunity source requires BeliefStore")
	_drive_state = p_drive_state
	_belief_store = p_belief_store
	_drive_definitions = p_drive_definitions.duplicate()
	_opportunity_definitions = p_opportunity_definitions.duplicate()
	_peek = p_peek


func generate(_perception_result = null) -> Array:
	var result: Array = []
	# A remembered-empty source is only re-offered (STALE_EMPTY: not seen for a while)
	# when no stocked-or-unknown source is available, so Wilson checks it as a fallback.
	var stale_result: Array = []
	var remembered := {}  # candidate -> the remembered source it is about
	for entry in _belief_store.entries():
		if entry == null or entry.proposition == null or entry.proposition.claim == null:
			continue
		var claim = entry.proposition.claim
		if entry.confidence <= 0.0:
			continue
		var expectation: int = _belief_store.quantity_expectation(claim.subject)
		if expectation == BeliefStore.Expectation.EMPTY:
			continue
		for opportunity in _opportunity_definitions:
			if opportunity == null or not opportunity.matches(claim):
				continue
			for drive_definition in _drive_definitions:
				if drive_definition == null or not drive_definition.intention_id.equals(opportunity.intention_id):
					continue
				var current_band: int = _drive_state.band(drive_definition.drive_id)
				if current_band < drive_definition.minimum_band:
					continue
				var binding = RoleBinding.new()
				binding.bind(opportunity.target_role, _opportunity_target(claim))
				var candidate = DecisionCandidate.new(
					opportunity.intention_id,
					binding,
					opportunity.scope,
					clampf(opportunity.base_score + drive_definition.base_score, -1.0, 1.0),
					0.0,
					entry.confidence,
					_drive_state.urgency(drive_definition.drive_id),
					0.0,
					{
						"source": "drive_backed_belief",
						"drive_id": String(drive_definition.drive_id),
						"drive_value": _drive_state.value(drive_definition.drive_id),
						"urgency_band": current_band,
						"claim_kind": claim.kind,
						"claim_key": claim.sort_key(),
						"evidence_count": entry.evidence_count,
						"belief_source_execution_id": String(entry.last_source_execution_id),
						"belief_modality": String(entry.last_modality),
						"expectation": "stale_empty" if expectation == BeliefStore.Expectation.STALE_EMPTY else "stocked_or_unknown",
					}
				)
				remembered[candidate] = claim.subject
				if expectation == BeliefStore.Expectation.STALE_EMPTY:
					stale_result.append(candidate)
				else:
					result.append(candidate)
	if result.is_empty():
		result = stale_result
	elif _peek != null and not stale_result.is_empty():
		result = _with_peeks(result, stale_result, remembered)
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


## Now and then, per intention, a clearly nearer remembered-empty source takes the
## place of the stocked ones (#111).
func _with_peeks(stocked: Array, stale: Array, remembered: Dictionary) -> Array:
	var result: Array = []
	var peeked := {}
	for candidate in stale:
		var intention: String = candidate.intention_id.sort_key()
		if peeked.has(intention):
			continue
		var same: Callable = func(other): return other.intention_id.equals(candidate.intention_id)
		var chosen = _peek.choose(
			stale.filter(same).map(func(other): return remembered[other]),
			stocked.filter(same).map(func(other): return remembered[other])
		)
		if chosen == null:
			continue
		for other in stale.filter(same):
			if remembered[other].equals(chosen):
				other.provenance["expectation"] = "peek"
				peeked[intention] = other
				break
	for candidate in stocked:
		if not peeked.has(candidate.intention_id.sort_key()):
			result.append(candidate)
	result.append_array(peeked.values())
	return result


func _opportunity_target(claim):
	if claim.kind == EpistemicClaim.Kind.RELATION:
		return claim.object
	return claim.subject
