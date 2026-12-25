class_name SubjectRelevance
extends RefCounted

## Which of the things he knows one decision considers, when there are too many
## (GUARDS_AND_CALIBRATION.md §11.1). Places are kept for what serves a pressing
## need, for what is on his mind, for the tools and parts needed along the way,
## for the nearest, for the new and for one that comes round; a place nobody takes comes round too. The same inputs and
## decision number always give the same things, each with why it got in. It only
## orders what it is handed; it reads no state.

const Planner = preload("res://src/domain/cognition/activity_planner.gd")

const PLACES_NEED := 4
const PLACES_CONCERN := 2
const PLACES_MEANS := 3
const PLACES_NEAREST := 1
const PLACES_NEW := 1
const PLACES_ROTATION := 1
const TOTAL := PLACES_NEED + PLACES_CONCERN + PLACES_MEANS + PLACES_NEAREST + PLACES_NEW + PLACES_ROTATION

const ALL: StringName = &"all"
const NEED := "need:"
const MEANS: StringName = &"means"
const NEAREST: StringName = &"nearest"
const NEW: StringName = &"new"
const ROTATION: StringName = &"rotation"


## `nearest` is the things by remembered distance, nearest first.
## `by_need` is [[need id, subjects best first]], the most pressing need first:
## the needs take turns. `on_his_mind` is [[subject, why]], the weightiest first.
## `groups` is [[goal or null, members]]: things only of use together, such as a
## tool and its target or the parts of a thing to make. A group gets in whole or
## not at all, when its goal is in, and the groups take turns at going first.
## Returns subject key -> why, in the order of `present`.
static func choose(present: Array, by_need: Array, on_his_mind: Array, fresh: Array, decision_number: int,
		groups: Array = [], nearest: Array = []) -> Dictionary:
	var why := {}
	if present.size() <= TOTAL:
		for subject in present:
			why[subject.key()] = ALL
		return why
	var places := PLACES_NEED
	var turn := 0
	while places > 0 and by_need.any(func(ranked): return turn < ranked[1].size()):
		for ranked in by_need:
			if places > 0 and turn < ranked[1].size() and not why.has(ranked[1][turn].key()):
				why[ranked[1][turn].key()] = StringName(NEED + String(ranked[0]))
				places -= 1
		turn += 1
	places = PLACES_CONCERN
	for held in on_his_mind:
		if places > 0 and not why.has(held[0].key()):
			why[held[0].key()] = held[1]
			places -= 1
	places = PLACES_MEANS
	for index in range(groups.size()):
		var group: Array = groups[posmod(decision_number + index, groups.size())]
		if group[0] != null and not why.has(group[0].key()):
			continue
		var missing: Array = group[1].filter(func(subject): return not why.has(subject.key()))
		if missing.size() <= places:
			for subject in missing:
				why[subject.key()] = MEANS
			places -= missing.size()
	# Without remembered points none is nearer, and these places come round.
	for subject in _left(nearest, why).slice(0, PLACES_NEAREST):
		why[subject.key()] = NEAREST
	for subject in Planner.rotate(_left(fresh, why), PLACES_NEW, decision_number):
		why[subject.key()] = NEW
	var free := TOTAL - why.size()
	for subject in Planner.rotate(_left(present, why), free, decision_number):
		why[subject.key()] = ROTATION
	var result := {}
	for subject in present:
		if why.has(subject.key()):
			result[subject.key()] = why[subject.key()]
	return result


static func _left(subjects: Array, taken: Dictionary) -> Array:
	return subjects.filter(func(subject): return not taken.has(subject.key()))


## At most `count` items: those `first` accepts keep their places, the rest come
## round as Planner.rotate does.
static func keep_then_rotate(items: Array, first: Callable, count: int, decision_number: int) -> Array:
	if items.size() <= count:
		return items
	var kept: Array = items.filter(first).slice(0, count)
	var rest: Array = items.filter(func(item): return not kept.has(item))
	var taken: Array = kept + Planner.rotate(rest, count - kept.size(), decision_number)
	return items.filter(func(item): return taken.has(item))
