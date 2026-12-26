class_name EpisodicMemoryService
extends RefCounted

## Keeps the strong moments of a step and lets what catches his eye remind him of
## one (DOMAIN_OPERATIONS.md §13). A recall only wakes the feeling again, toward the
## look-alike; what he does about it is up to the same emotion responses as ever. It
## reads his beliefs and never the World.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const EpisodeCandidate = preload("res://src/domain/cognition/episode_candidate.gd")
const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")

const TARGET: StringName = &"target"
## GUARDS_AND_CALIBRATION.md §11.18; calibration starts.
const COMPARED_PER_STEP := 4
const LEAST_LIKENESS := 0.3
const LEAST_REACTION := 0.1
## Living something this like what it was brings an older memory back in full; the
## little that is left of it would say too much.
const RELIVED_FROM := 0.4
const FRESH_SECONDS := 60.0
const MEMORY_WAIT := 300.0
const THING_WAIT := 120.0
## What a harmless closer look leaves of the reaction to that look-alike.
const CALMED := 0.5
const REINFORCED := 0.3
## How many of the things he knows tell what is rare.
const RARITY_SAMPLE := 12

var _episodes
var _emotions
var _beliefs
var _content
var _likeness
## [moment, what its subject was like] of the step under way.
var _witnessed: Array = []
## What the last step reminded him of, {memory, subject, state}, or null. Derived.
var last_recall = null


func _init(episodes, emotions, beliefs, content) -> void:
	assert(episodes != null and emotions != null and beliefs != null and content != null, "EpisodicMemoryService requires episodes, emotions, beliefs and content")
	_episodes = episodes
	_emotions = emotions
	_beliefs = beliefs
	_content = content
	_likeness = ThingLikeness.new(content)


## Before he learns from the step: a thing is remembered as he took it to be, not as
## what became of it.
func witness(moments: Array) -> void:
	_witnessed = []
	for moment in moments:
		_witnessed.append([moment, _likeness.signature(moment["subject"], BelievedWorld.of(_beliefs))])


## After it. `records` are the step's ExperienceRecorder entries. Returns the
## emotions a memory woke.
func settle(perception_result, records: Array, later_moments: Array, elapsed: float) -> Array:
	last_recall = null
	var believed = BelievedWorld.of(_beliefs)
	var faded: bool = _episodes.advance(elapsed)
	for moment in later_moments:
		_witnessed.append([moment, {}])
	for witnessed in _witnessed:
		# Seen for the first time as it happened.
		var traits: Dictionary = witnessed[1] if not witnessed[1].is_empty() else _likeness.signature(witnessed[0]["subject"], believed)
		if not traits.is_empty():
			_keep(witnessed[0], traits)
	_calm(records)
	_witnessed = []
	if faded:
		_episodes.fade(_rarity(believed))
	_notice(perception_result, believed)
	return _recall(believed)


func _keep(moment: Dictionary, traits: Dictionary) -> void:
	var source: Dictionary = moment["source"]
	var happening: StringName = moment["appraisal"] if source.is_empty() else source["event"].value
	var kept := false
	for entry in _episodes.memories():
		var memory = entry["memory"]
		if memory.emotion != moment["emotion"]:
			continue
		if memory.happening == happening and entry["claim"].subject.equals(moment["subject"]):
			memory.relive(_episodes.clock, moment["intensity"], moment["harm"])
			kept = true
		elif ThingLikeness.likeness(memory.traits, traits) >= RELIVED_FROM:
			memory.relive(_episodes.clock, memory.felt, memory.harm)
	_episodes.alarm(moment["subject"], moment["emotion"])
	if kept:
		return
	var id: StringName = StringName("%s@%s" % [happening, _episodes.clock]) if source.is_empty() else source["id"]
	_episodes.remember(EpisodeCandidate.new(
		EpistemicClaim.event_claim(moment["subject"], DomainId.event_definition(happening), TARGET), moment["intensity"], id,
		&"inference" if source.is_empty() else source["modality"],
	), EpisodeMemory.of(moment["emotion"], happening, moment["intensity"], moment["harm"], traits, _episodes.clock))


## A closer look from which nothing came.
func _calm(records: Array) -> void:
	for record in records:
		var action = _content.get_action_definition_by_name(record["action"])
		if action == null or record["lesson"].origin == Lesson.SUFFERED or not record["lesson"].tried or record["harm"] > 0.0 \
				or not action.responses.has(Emotion.EXAMINE) or not record["bindings"].has(TARGET):
			continue
		var target = record["bindings"].get_subject(TARGET)
		if not _witnessed.any(func(witnessed): return witnessed[0]["subject"].equals(target)):
			_episodes.calm(target)


## How many of the things he knows share a characteristic, out of a few spread over
## all of them.
func _rarity(believed) -> Callable:
	var known: Array = []
	return func(name: StringName, value: String) -> int:
		if known.is_empty():
			var things: Array = believed.known_subjects()
			var count := mini(RARITY_SAMPLE, things.size())
			WorkMeter.add(&"rarity_things", count)
			for index in count:
				known.append(things[index * things.size() / count])
		return known.filter(func(subject): return _likeness.has(subject, believed, name, value)).size()


func _notice(perception_result, believed) -> void:
	var seen := {}
	for observed in perception_result.observed_events:
		for role in observed.perceived_bindings:
			seen[observed.perceived_bindings[role].key()] = observed.perceived_bindings[role]
	for item in perception_result.evidence:
		seen[item.claim.subject.key()] = item.claim.subject
	var keys: Array = seen.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	for key in keys:
		if seen[key].kind == RuntimeWorldRef.Kind.ENTITY and believed.kind_of(seen[key]) != &"":
			_episodes.notice(seen[key])


## At most one recall a step, of the few things compared: what once hurt him before
## what did not, and then the strongest.
func _recall(believed) -> Array:
	if not _episodes.has_noticed():
		return []
	var now: float = _episodes.clock
	var at_rest: Array = _episodes.memories().filter(func(entry):
		var memory = entry["memory"]
		if memory.recalled_at >= 0.0 and now - memory.recalled_at < MEMORY_WAIT:
			return false
		return memory.first_level > 0 or now - memory.lived_at >= FRESH_SECONDS)
	var best := {}
	for turn in COMPARED_PER_STEP:
		var subject = _episodes.next_noticed()
		if subject == null:
			break
		if at_rest.is_empty():
			continue
		var traits: Dictionary = _likeness.signature(subject, believed)
		if traits.is_empty():
			continue
		WorkMeter.add(&"likenesses", at_rest.size())
		for entry in at_rest:
			var memory = entry["memory"]
			var alike: float = ThingLikeness.likeness(memory.recalled(), traits)
			if alike < LEAST_LIKENESS:
				continue
			var share: float = alike * EpisodeMemory.CLARITY[memory.level]
			var reminder = _episodes.reminder_of(subject, memory.emotion)
			if reminder != null:
				if now - reminder["at"] < THING_WAIT:
					continue
				share *= pow(CALMED, reminder["calm"])
			var reaction: float = memory.strength_at(now) * share
			var rank := [1 if memory.harm > 0.0 else 0, reaction]
			if reaction < LEAST_REACTION or (not best.is_empty() and rank <= best["rank"]) \
					or _already_feels(memory.emotion, subject, StringName(traits[ThingLikeness.KIND])):
				continue
			best = {"memory": memory, "subject": subject, "kind": StringName(traits[ThingLikeness.KIND]), "rank": rank, "reaction": reaction, "share": share, "alike": alike}
	if best.is_empty():
		return []
	var memory = best["memory"]
	var definition = _content.get_emotion_definition(memory.emotion)
	if definition == null:
		return []
	memory.recall(now, REINFORCED * best["alike"])
	_episodes.reminded_by(best["subject"], memory.emotion)
	var state = _emotions.raise(memory.emotion, Emotion.REMINDED, best["reaction"], definition.fade_seconds, best["subject"], best["kind"], &"", memory.harm * best["share"])
	last_recall = {"memory": memory, "subject": best["subject"], "state": state}
	return [state]


func _already_feels(emotion: StringName, subject, kind: StringName) -> bool:
	return _emotions.active().any(func(state):
		return state.emotion == emotion and (state.kind == kind if state.subject == null else state.subject.equals(subject)))
