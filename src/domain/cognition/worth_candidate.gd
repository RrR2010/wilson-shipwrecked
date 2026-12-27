class_name WorthCandidate
extends RefCounted

## One act Wilson could take, with every reason for it on the shared worth scale.
## Identity is the intention plus its bindings; candidates with the same identity
## are merged by the decision core. `goals` lists the unresolved goals this act
## would continue.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")

const IDLE: StringName = &"idle"

var intention_id
var bindings
var rung: int
var reasons: Array
var goals: Array[StringName] = []
## Activity steps to commit with the intention.
var steps: Array = []
## An act on a thing that does not look made for it: done for the fun of it.
var odd := false
## Ordinary intention for the commit coordinator; threats never reach worth.
var scope: int = DecisionCandidate.Scope.INTENTIONAL
## The last composed key and the bindings key it was made from.
var _key := ""
var _key_from := ""


func _init(p_intention_id, p_bindings, p_rung: int, p_reasons: Array = [], p_continues_goal: StringName = &"") -> void:
	assert(p_intention_id != null, "WorthCandidate requires SemanticIntentionId")
	p_intention_id.assert_kind(DomainId.Kind.SEMANTIC_INTENTION)
	assert(p_bindings != null, "WorthCandidate requires bindings")
	assert(p_rung >= 0 and p_rung < Rules.Rung.size(), "Unknown rung")
	intention_id = p_intention_id
	bindings = p_bindings
	rung = p_rung
	reasons = p_reasons.duplicate()
	if p_continues_goal != &"":
		goals.append(p_continues_goal)


func stable_key() -> String:
	var bound: String = bindings.stable_key()
	if _key == "" or bound != _key_from:
		_key_from = bound
		_key = "%s|%s" % [intention_id.sort_key(), bound]
	return _key


func is_idle() -> bool:
	return intention_id.value == IDLE
