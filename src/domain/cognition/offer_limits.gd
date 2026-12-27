class_name OfferLimits
extends RefCounted

## What does not occur to him though he could do it (DOMAIN_OPERATIONS.md §13): a long
## way for little, and the same act on the same thing once more when the last time showed
## nothing new. Pure reads of his own state; it names no act and no thing.

const Purpose = preload("res://src/domain/cognition/purpose.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

## A walk longer than this asks for a reason (GUARDS_AND_CALIBRATION.md §11.20). It is
## measured as the crow flies, so it is set under the 15 s of the acceptance figure.
const LONG_WALK_SECONDS := 12.5
## A need of the body from here on is one.
const LONG_WALK_NEED := 0.45


## `needs`: need id -> how strong it is. `met`: whether he has been to a place.
static func keeps(candidate, longest_metres: float, pace: float, needs: Dictionary, trail: Array, met: Callable) -> bool:
	var why := Purpose.of(candidate.reasons)
	return not (_once_more_for_nothing(candidate, why, trail) or (longest_metres / pace > LONG_WALK_SECONDS and not _worth_the_way(candidate, why, needs, met)))


static func _worth_the_way(candidate, why: String, needs: Dictionary, met: Callable) -> bool:
	if why == Purpose.BUILD:
		return true
	if why.begins_with(Purpose.NEED):
		return needs.get(StringName(why.trim_prefix(Purpose.NEED)), 0.0) >= LONG_WALK_NEED
	if candidate.reasons.any(func(reason): return reason.term == Rules.Term.EMOTION and reason.detail.get("response") == Emotion.AVOID):
		return true
	return candidate.bindings.role_names().any(func(role):
		var subject = candidate.bindings.get_subject(role)
		return subject.kind == RuntimeWorldRef.Kind.PLACE and not met.call(subject))


## Eating and drinking go on until he has had enough, and a work until it is done.
static func _once_more_for_nothing(candidate, why: String, trail: Array) -> bool:
	if trail.is_empty() or trail[0].regard > 0.0 or trail[0].subjects.is_empty() or trail[0].action != candidate.intention_id.value \
			or why == Purpose.BUILD or why.begins_with(Purpose.NEED):
		return false
	var subjects: Array = candidate.bindings.role_names().map(func(role): return candidate.bindings.get_subject(role)) \
			.filter(func(subject): return subject.kind != RuntimeWorldRef.Kind.WILSON)
	return subjects.size() == trail[0].subjects.size() and subjects.all(func(subject):
		return trail[0].subjects.any(func(done): return done.equals(subject)))
