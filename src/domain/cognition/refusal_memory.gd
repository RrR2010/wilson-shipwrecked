class_name RefusalMemory
extends RefCounted

## What a refused attempt taught him (DOMAIN_OPERATIONS.md §13): that the act came
## to nothing on these things as he then believed them to be. A belief like any
## other, kept by BeliefStore, which lets it go after REFUSAL_STALE_SECONDS. It is
## no ban: once he believes one of the things to be elsewhere, held, bound or of
## another kind, the belief no longer speaks of what is before him.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")


## The claim that `action_id` is refused on the participants of `bindings` as
## things stand in his beliefs; null when the act has none but himself.
static func claim(beliefs, action_id: StringName, bindings, actor_role: StringName):
	var subjects := {}
	var main = null
	for role in bindings.role_names():
		if role == actor_role:
			continue
		var subject = bindings.get_subject(role)
		subjects[String(subject.key())] = subject
		if role == &"target":
			main = subject
	if subjects.is_empty():
		return null
	var keys: Array = subjects.keys()
	keys.sort()
	var believed = BelievedWorld.of(beliefs)
	var found: Array = keys.map(func(key):
		var subject = subjects[key]
		var seen = beliefs.location_entry(subject)
		var where := ""
		if seen != null:
			var held = seen.proposition.claim
			where = "%s>%s%s" % [held.semantic_id.value, held.object.key(), "?" if seen.missing else ""]
		return "%s,%s,%s" % [believed.kind_of(subject), where, believed.is_bound(subject)])
	var result = EpistemicClaim.property_claim(
		subjects[keys[0]] if main == null else main,
		DomainId.property(StringName("%s%s:%s" % [BelievedWorld.REFUSAL_PREFIX, action_id, "+".join(keys)])),
		";".join(found))
	result.exclusive = true
	return result


## Whether a refusal `claim` was about this subject, among others.
static func is_about(refusal, subject) -> bool:
	var named: PackedStringArray = String(refusal.semantic_id.value).trim_prefix(BelievedWorld.REFUSAL_PREFIX).split(":", true, 1)
	return named.size() == 2 and named[1].split("+").has(String(subject.key()))


## Whether he still holds this act refused on these things as they stand.
static func holds(beliefs, action_id: StringName, bindings, actor_role: StringName) -> bool:
	var found = claim(beliefs, action_id, bindings, actor_role)
	if found == null:
		return false
	var entry = beliefs.get_entry(BeliefProposition.new(found))
	return entry != null and entry.confidence > 0.0
