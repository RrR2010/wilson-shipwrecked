class_name LineOfThought
extends RefCounted

## Going on with a subject is worth something in itself: an act that shares its
## thing, its purpose, its kind of thing or its surroundings with what he has just
## been doing gains a bounded reason. It fades with time and with every other thing
## done, so nothing is ever held for good (GUARDS_AND_CALIBRATION.md §11.19). Pure
## rules over his own trail of activities; no act or thing is named.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")

const SOURCE: StringName = &"line_of_thought"
const SAME_THING := 1.0
const SAME_PURPOSE := 0.7
const SAME_KIND := 0.6
const NEARBY := 0.4
## The same act on the same thing over again leads nowhere new.
const REPEATED := 0.2
## After this many activities with one thing among those he remembers, he has had enough of it.
const ENOUGH := 5
const HALF_SECONDS := 45.0
## What each further activity back counts for.
const TURN_SHARE := 0.6
## Purposes that say enough of what he is at to be a subject of their own.
const SUBJECTS: Array[String] = [Purpose.BUILD, Purpose.SEARCH]


## One more offer, with this reason alone, for each candidate it speaks for.
## `metres_to` answers how far a thing is from where he stands, or INF.
static func offers(candidates: Array, trail: Array, kind_of: Callable, metres_to: Callable, most: float, steadiness: float, nearby_metres: float) -> Array:
	var result: Array = []
	if trail.is_empty() or most <= 0.0:
		return result
	var seen := {}
	for candidate in candidates:
		if candidate.is_idle() or seen.has(candidate.stable_key()):
			continue
		seen[candidate.stable_key()] = true
		var found: Array = _likeness(candidate, trail, kind_of, metres_to, nearby_metres)
		var value: float = minf(Rules.TERM_MAX[Rules.Term.THREAD], most * (0.5 + steadiness) * found[0])
		if value > 0.01:
			var offer = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung,
					[WorthReason.new(Rules.Term.THREAD, value, SOURCE, found[1], {"likeness": found[0]})])
			offer.steps = candidate.steps
			result.append(offer)
	return result


## [how much it goes on from what he did, by what].
static func _likeness(candidate, trail: Array, kind_of: Callable, metres_to: Callable, nearby_metres: float) -> Array:
	var subjects: Array = candidate.bindings.role_names().map(func(role): return candidate.bindings.get_subject(role)) \
			.filter(func(subject): return subject.kind == RuntimeWorldRef.Kind.ENTITY)
	if subjects.is_empty():
		return [0.0, &""]
	var purpose := Purpose.of(candidate.reasons)
	var best := [0.0, &""]
	for index in range(trail.size()):
		var done = trail[index]
		var fade: float = pow(0.5, done.age / HALF_SECONDS) * pow(TURN_SHARE, index)
		var likeness := 0.0
		var by: StringName = &""
		if subjects.any(func(subject): return _has(done.subjects, subject)):
			var turns: int = trail.filter(func(past): return subjects.any(func(subject): return _has(past.subjects, subject))).size()
			likeness = SAME_THING * maxf(0.0, 1.0 - float(turns - 1) / (ENOUGH - 1))
			by = &"same_thing"
			# Something else done with it in between does not make the act new again.
			if trail.any(func(past): return past.action == candidate.intention_id.value and subjects.size() == past.subjects.size() \
					and subjects.all(func(subject): return _has(past.subjects, subject))):
				likeness *= REPEATED
		elif purpose != "" and purpose == done.purpose and (SUBJECTS.has(purpose) or purpose.begins_with(Purpose.NEED)):
			likeness = SAME_PURPOSE
			by = &"same_purpose"
		elif subjects.any(func(subject): return done.kinds.has(kind_of.call(subject))):
			likeness = SAME_KIND
			by = &"same_kind"
		elif index == 0:
			var far: float = 0.0
			for subject in subjects:
				far = maxf(far, metres_to.call(subject))
			likeness = NEARBY * maxf(0.0, 1.0 - far / nearby_metres)
			by = &"nearby"
		if likeness * fade > best[0]:
			best = [likeness * fade, by]
	return best


static func _has(held: Array, wanted) -> bool:
	return held.any(func(subject): return subject.equals(wanted))
