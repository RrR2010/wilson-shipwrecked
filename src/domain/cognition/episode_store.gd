class_name EpisodeStore
extends "res://src/domain/core/state_owner.gd"

## Wilson cognition owner of what he remembers having lived. An episode of a strong
## feeling also has a `memory` (EpisodeMemory), which fades; others only leave when
## there is no room. The store also keeps what recall needs to go on after a load:
## its clock, the things that caught his eye and have not been compared yet, and
## which look-alikes proved harmless.

const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")

## GUARDS_AND_CALIBRATION.md §11.18
const MAX_NOTICED := 32
const MAX_REMINDERS := 32
const FORGOTTEN_BELOW := 0.1
## Moments this strong may stay for good, and no more than a few of them.
const LASTING_FROM := 0.85
const MAX_LASTING := 6
## How often, in seconds, memories are looked over for what has faded.
const UPKEEP_SECONDS := 10.0

var _max_entries: int
var _minimum_importance: float
var _entries: Dictionary = {}
var _sequence: int = 0
var clock := 0.0
## Subjects waiting to be compared, oldest first.
var _noticed: Array = []
## "subject key|emotion" -> {subject, emotion, calm, at}: when it last woke that
## feeling, and how many times he looked closer and nothing came of it.
var _reminders: Dictionary = {}


func _init(max_entries: int = 64, minimum_importance: float = 0.35) -> void:
	assert(max_entries > 0, "EpisodeStore max entries must be positive")
	assert(is_finite(minimum_importance) and minimum_importance >= 0.0 and minimum_importance <= 1.0, "Episode minimum importance must be within [0,1]")
	_max_entries = max_entries
	_minimum_importance = minimum_importance


func consider(candidate) -> bool:
	assert(candidate != null, "EpisodeStore.consider requires candidate")
	if candidate.importance < _minimum_importance:
		return false
	var key: StringName = candidate.key()
	if _entries.has(key):
		return false
	_sequence += 1
	_entries[key] = {
		"claim": candidate.claim,
		"importance": candidate.importance,
		"source_execution_id": candidate.source_execution_id,
		"modality": candidate.modality,
		"sequence": _sequence,
		"memory": null,
	}
	_prune_if_needed()
	return true


## Keeps a strong moment. The episode of the same occurrence, if there is one
## without a feeling yet, becomes this one.
func remember(candidate, memory) -> void:
	assert(candidate != null and memory != null, "remember requires an episode and its memory")
	for key in _entries.keys():
		var entry: Dictionary = _entries[key]
		if entry["memory"] == null and entry["source_execution_id"] == candidate.source_execution_id and entry["claim"].subject.equals(candidate.claim.subject):
			_entries.erase(key)
	memory.lasting = memory.lasting or (memory.felt >= LASTING_FROM and memories().filter(func(entry): return entry["memory"].lasting).size() < MAX_LASTING)
	_sequence += 1
	_entries[_key(candidate.source_execution_id, candidate.claim, memory)] = {
		"claim": candidate.claim,
		"importance": maxf(candidate.importance, memory.felt),
		"source_execution_id": candidate.source_execution_id,
		"modality": candidate.modality,
		"sequence": _sequence,
		"memory": memory,
	}
	_prune_if_needed()


func entries() -> Array:
	return _in_order(_entries.values()).map(func(entry): return entry.duplicate())


## The episodes with a feeling, oldest first. Read only, but for their memory.
func memories() -> Array:
	return _in_order(_entries.values().filter(func(entry): return entry["memory"] != null))


static func _in_order(found: Array) -> Array:
	found.sort_custom(func(a, b): return int(a["sequence"]) < int(b["sequence"]))
	return found


## True when memories are due to be looked over (`fade`).
func advance(elapsed: float) -> bool:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	var before := floorf(clock / UPKEEP_SECONDS)
	clock += elapsed
	return floorf(clock / UPKEEP_SECONDS) > before


## Lets go of what is too weak and blurs the rest. Settling what stays of a memory
## means going over all he knows (`rarity`), so only one gets there at a time.
func fade(rarity: Callable) -> void:
	var settled := false
	for entry in memories():
		var memory = entry["memory"]
		if memory.strength_at(clock) < FORGOTTEN_BELOW:
			_entries.erase(_key(entry["source_execution_id"], entry["claim"], memory))
			continue
		while memory.is_due_to_blur(clock) and not (settled and memory.level + 1 == EpisodeMemory.VAGUEST):
			memory.blur(rarity)
			settled = settled or memory.level == EpisodeMemory.VAGUEST


func notice(subject) -> void:
	if _noticed.size() < MAX_NOTICED and not _noticed.any(func(held): return held.equals(subject)):
		_noticed.append(subject)


func next_noticed():
	return _noticed.pop_front()


func has_noticed() -> bool:
	return not _noticed.is_empty()


## Its reminder of that feeling, or null. Read only.
func reminder_of(subject, emotion: StringName):
	return _reminders.get(_reminder_key(subject, emotion))


func reminded_by(subject, emotion: StringName) -> void:
	var held = reminder_of(subject, emotion)
	_keep_reminder({"subject": subject, "emotion": emotion, "calm": 0 if held == null else held["calm"], "at": clock})


## Looked at closely, it was nothing.
func calm(subject) -> void:
	for key in _reminders:
		if _reminders[key]["subject"].equals(subject):
			_reminders[key]["calm"] += 1


## It did deserve the feeling after all.
func alarm(subject, emotion: StringName) -> void:
	_reminders.erase(_reminder_key(subject, emotion))


static func _reminder_key(subject, emotion: StringName) -> String:
	return "%s|%s" % [subject.key(), emotion]


func _keep_reminder(reminder: Dictionary) -> void:
	_reminders[_reminder_key(reminder["subject"], reminder["emotion"])] = reminder
	while _reminders.size() > MAX_REMINDERS:
		var oldest = null
		for key in _reminders:
			if oldest == null or _reminders[key]["at"] < _reminders[oldest]["at"] \
					or (_reminders[key]["at"] == _reminders[oldest]["at"] and String(key) < String(oldest)):
				oldest = key
		_reminders.erase(oldest)


func restore_entry(claim, importance: float, source_execution_id: StringName, modality: StringName, sequence: int, memory = null) -> void:
	assert(claim != null and claim.has_method("sort_key"), "Episode restore requires claim")
	assert(is_finite(importance) and importance >= 0.0 and importance <= 1.0, "Episode importance must be within [0,1]")
	assert(sequence > 0, "Episode sequence must be positive")
	_entries[_key(source_execution_id, claim, memory)] = {
		"claim": claim,
		"importance": importance,
		"source_execution_id": source_execution_id,
		"modality": modality,
		"sequence": sequence,
		"memory": memory,
	}
	_sequence = maxi(_sequence, sequence)
	_prune_if_needed()


## Everything beside the episodes: {clock, sequence, noticed, reminders}.
func saved_mind() -> Dictionary:
	var keys: Array = _reminders.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	return {
		"clock": clock, "sequence": _sequence, "noticed": _noticed.duplicate(),
		"reminders": keys.map(func(key): return _reminders[key].duplicate()),
	}


func restore_mind(mind: Dictionary) -> void:
	assert(mind["noticed"].size() <= MAX_NOTICED and mind["reminders"].size() <= MAX_REMINDERS, "Saved reminders exceed their bounds")
	clock = mind["clock"]
	_sequence = maxi(_sequence, mind["sequence"])
	_noticed = mind["noticed"].duplicate()
	for reminder in mind["reminders"]:
		_keep_reminder(reminder.duplicate())


static func _key(source_execution_id: StringName, claim, memory) -> StringName:
	var plain := "%s|%s" % [String(source_execution_id), claim.sort_key()]
	return StringName(plain if memory == null else "%s|%s" % [plain, memory.emotion])


func _prune_if_needed() -> void:
	while _entries.size() > _max_entries:
		var weakest_key = null
		var weakest: Array = []
		for key in _entries:
			var entry: Dictionary = _entries[key]
			var memory = entry["memory"]
			var worth: float = entry["importance"] if memory == null else memory.strength_at(clock)
			var rank := [1 if memory != null and memory.lasting else 0, snappedf(worth, 0.000001), entry["sequence"]]
			if weakest_key == null or rank < weakest:
				weakest_key = key
				weakest = rank
		_entries.erase(weakest_key)


func snapshot_entries() -> Array:
	return entries()
