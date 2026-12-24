class_name AgendaWant
extends RefCounted

## A loose interest waiting behind the current activity (BEHAVIORAL_MODEL.md §12):
## goal and bindings, why it is kept, how much it was worth then, and how long ago.
## It holds no steps and never becomes current by itself. Mutate only through
## CurrentIntentionStore.

const DomainId = preload("res://src/domain/core/domain_id.gd")

## He lost a draw on it, or left it for something clearly better.
const RUNNER_UP: StringName = &"runner_up"
const JUMPED_FROM: StringName = &"jumped_from"

var intention_id
var bindings
var reason: StringName
var strength: float
## Seconds since it became a want.
var age: float
## Facts that argued for it when it became a want, as "term:key".
var facts: Array


func _init(p_intention_id, p_bindings, p_reason: StringName, p_strength: float, p_facts: Array = [], p_age: float = 0.0) -> void:
	assert(p_intention_id != null and p_bindings != null, "A want requires intention and bindings")
	p_intention_id.assert_kind(DomainId.Kind.SEMANTIC_INTENTION)
	assert(p_reason == RUNNER_UP or p_reason == JUMPED_FROM, "Unknown want reason")
	assert(is_finite(p_strength) and is_finite(p_age) and p_age >= 0.0, "Want values must be finite")
	intention_id = p_intention_id
	bindings = p_bindings.duplicate_binding()
	reason = p_reason
	strength = p_strength
	facts = p_facts.duplicate()
	age = p_age


## Same identity as the candidate that would pursue it.
func key() -> String:
	return "%s|%s" % [intention_id.sort_key(), bindings.stable_key()]
