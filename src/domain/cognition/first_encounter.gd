class_name FirstEncounter
extends RefCounted

## Meeting something unlike what he knows (DOMAIN_OPERATIONS.md §13): the more of its
## characteristics he never met, the longer he stays with it. First what costs nothing
## and tells him something, then the best try he can think of. Pure rules over how the
## thing looks to him; no act or thing is named.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Likeness = preload("res://src/domain/cognition/thing_likeness.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const SOURCE: StringName = &"first_encounter"
## Shares of what he never met of it (GUARDS_AND_CALIBRATION.md §11.20).
const STOPS_FROM := 0.3
const TRIES_FROM := 0.7
## What it has going for it while it is on his mind.
const PULL := 0.35
## Acts of this group come first.
const SENSES: StringName = &"senses"
## What says which one it is, and how it is just now, is not what it is like.
const ASIDE: Array[String] = ["individual", "kind", "category", "size", "band"]

enum Stage { SENSE, TRY }


## The characteristics that count, by the name they are remembered under.
static func traits_of(signature: Dictionary) -> Dictionary:
	var result := {}
	for name in signature:
		if not ASIDE.has(String(name).get_slice(":", 0)):
			result["trait|%s=%s" % [name, signature[name]]] = Likeness.weight_of(name)
	return result


## From 0, all of it known, to 1. `met` answers whether he met a trait before.
static func strangeness(traits: Dictionary, met: Callable) -> float:
	var total := 0.0
	var new := 0.0
	for name in traits:
		total += traits[name]
		new += 0.0 if met.call(name) else traits[name]
	return 0.0 if total <= 0.0 else new / total


## One more offer for each act on it that belongs to this stage. While nothing his
## senses could do is offered, any act on it does.
static func offers(candidates: Array, subject, stage: int, content) -> Array:
	var on_it: Array = candidates.filter(func(candidate):
		return not candidate.is_idle() and candidate.bindings.role_names().any(func(role): return candidate.bindings.get_subject(role).equals(subject)))
	var senses: Array = on_it.filter(func(candidate):
		var action = content.get_action_definition(DomainId.action(candidate.intention_id.value))
		return action != null and action.group == SENSES)
	var result: Array = []
	for candidate in senses if stage == Stage.SENSE and not senses.is_empty() else on_it:
		var offer = WorthCandidate.new(candidate.intention_id, candidate.bindings, mini(candidate.rung, Rules.Rung.SIMILAR),
				[WorthReason.new(Rules.Term.THREAD, PULL, SOURCE, &"unlike_anything", {})])
		offer.steps = candidate.steps
		result.append(offer)
	return result
