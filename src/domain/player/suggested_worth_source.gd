class_name SuggestedWorthSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## The player's suggestion as one more reason on the shared worth scale
## (DOMAIN_OPERATIONS.md §13). It wraps the other sources and adds the reason to
## the option they already offer; it never commands and never invents an option
## Wilson has no way to do.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")

var _sources: Array
var _player_state
var _independence: float
var _trust_factor: float


## `trust_factor` is how much he trusts the suggester, 0.5 to 1.
func _init(sources: Array, player_state, independence: float, trust_factor: float) -> void:
	assert(player_state != null, "SuggestedWorthSource requires PlayerRunState")
	_sources = sources.duplicate()
	_player_state = player_state
	_independence = independence
	_trust_factor = trust_factor


func generate(_perception_result = null) -> Array:
	var result: Array = []
	for source in _sources:
		result.append_array(source.generate())
	var suggestion = _player_state.active_suggestion
	if suggestion == null:
		return result
	var key: String = suggestion.key()
	for index in range(result.size()):
		if result[index].stable_key() == key:
			result[index] = _with_suggestion(result[index])
	return result


func _with_suggestion(offered):
	var reasons: Array = offered.reasons.duplicate()
	reasons.append(WorthReason.new(
		Rules.Term.SUGGESTION, Rules.suggestion_value(_independence, _trust_factor),
		Rules.PLAYER_SUGGESTION_SOURCE, &"player", {"trust_factor": _trust_factor}
	))
	var candidate = WorthCandidate.new(offered.intention_id, offered.bindings, offered.rung, reasons)
	candidate.goals = offered.goals.duplicate()
	candidate.steps = offered.steps.duplicate()
	candidate.scope = offered.scope
	return candidate
