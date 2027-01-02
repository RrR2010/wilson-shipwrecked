class_name MotiveProjection
extends RefCounted

## What he wants at this moment, as motives, read from the owners of his needs and
## emotions. Pure reads: nothing is stored and no act is looked at. Goals, curiosity
## and suggestions hand in their own motives through choose().

const Motive = preload("res://src/domain/cognition/motive.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")

const MAX_MOTIVES := 12
## Places kept for each group of sources. Unused ones pass on in this order, so that
## one list by size never leaves the later groups out.
const QUOTAS: Array = [
	[[Motive.NEED], 4],
	[[Motive.GOAL], 4],
	[[Motive.CURIOSITY], 2],
	[[Motive.EMOTION, Motive.SUGGESTION], 2],
]


static func project(drives, emotions, content, goals: Array = []) -> Array:
	return choose(every(drives, emotions, content, goals))


## All he wants, before choosing what is worth planning for.
static func every(drives, emotions, content, goals: Array = []) -> Array:
	return of_needs(drives, content.need_set()) + goals + of_emotions(emotions, content)


## One per bodily need that presses. Boredom has no condition an act could be
## planned towards; it stays with its own source.
static func of_needs(drives, need_set) -> Array:
	var boredom: Array = need_set.boredom_ids()
	var curves: Dictionary = drives.curves()
	var result: Array = []
	for need_id in drives.need_ids():
		var pressure: float = drives.pressure(need_id)
		if pressure > 0.0 and not boredom.has(need_id):
			result.append(Motive.new(Motive.condition_of(Motive.RELIEVED, String(need_id)), pressure, curves[need_id]["band"], Motive.NEED))
	return result


## One per emotion strong enough to call for a confrontation and not yet answered.
static func of_emotions(emotions, content) -> Array:
	var band := NeedSet.term_band(Rules.TERM_NAMES[Rules.Term.EMOTION])
	var result: Array = []
	for state in emotions.active():
		var definition = content.get_emotion_definition(state.emotion)
		if definition == null or state.answered or not definition.calls_for(EmotionDefinition.CONFRONT, state.intensity()):
			continue
		var whom: String = "kind/%s" % state.kind if state.subject == null else state.subject.sort_key()
		var motive = Motive.new(Motive.condition_of(Motive.CONFRONTED, whom), Rules.emotion_value(state.intensity(), 1.0), band, Motive.EMOTION)
		motive.emotion = state.emotion
		result.append(motive)
	return result


## The motives worth planning for: one per condition (the strongest), at most
## MAX_MOTIVES, by quota. The order they come in does not matter.
static func choose(motives: Array) -> Array:
	var sorted: Array = motives.duplicate()
	sorted.sort_custom(Motive.before)
	var seen := {}
	var waiting: Array = QUOTAS.map(func(_quota): return [])
	for motive in sorted:
		if seen.has(motive.condition):
			continue
		seen[motive.condition] = true
		for index in range(QUOTAS.size()):
			if QUOTAS[index][0].has(motive.source):
				waiting[index].append(motive)
	var places: Array = []
	var free := MAX_MOTIVES
	for index in range(QUOTAS.size()):
		places.append(mini(QUOTAS[index][1], waiting[index].size()))
		free -= places[index]
	var result: Array = []
	for index in range(QUOTAS.size()):
		var more := mini(free, waiting[index].size() - places[index])
		free -= more
		result.append_array(waiting[index].slice(0, places[index] + more))
	return result
