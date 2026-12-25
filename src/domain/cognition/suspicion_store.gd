class_name SuspicionStore
extends "res://src/domain/core/state_owner.gd"

## Owner of Wilson's hunches about how something came about, one per thing, and of
## the other actors he has seen act. Bounded; the oldest hunch goes first.

const MAX_ENTRIES := 8
const MAX_ACTORS := 4

const MISSING: StringName = &"missing"
const WINDFALL: StringName = &"windfall"
## A work of his is short of a part it had; the entry is about the work.
const LOSS: StringName = &"loss"

const SELF: StringName = &"self"
const KNOWN_ACTOR: StringName = &"known_actor"
const NATURE: StringName = &"nature"
const UNSEEN_PRESENCE: StringName = &"unseen_presence"
const UNKNOWN: StringName = &"unknown"


class Entry:
	extends RefCounted
	var subject
	var anomaly: StringName
	var cause: StringName
	## The actor blamed; null unless the cause is a known actor.
	var actor
	var confidence: float
	## He saw it, so later evidence no longer weighs candidates.
	var confirmed: bool

	func _init(p_subject, p_anomaly: StringName, p_cause: StringName, p_actor = null, p_confidence: float = 0.0, p_confirmed: bool = false) -> void:
		assert(p_subject != null and p_anomaly != &"" and p_cause != &"", "Suspicion requires subject, anomaly and cause")
		assert((p_cause == &"known_actor") == (p_actor != null), "Only a known actor cause names an actor")
		assert(is_finite(p_confidence) and p_confidence >= 0.0 and p_confidence <= 1.0, "Suspicion confidence must be within [0,1]")
		subject = p_subject
		anomaly = p_anomaly
		cause = p_cause
		actor = p_actor
		confidence = p_confidence
		confirmed = p_confirmed


## How many hunches he has ever formed; keys each draw.
var formed: int = 0
var _entries: Dictionary = {}
## actor key -> {"actor", "takes"}, oldest first.
var _actors: Dictionary = {}


func get_entry(subject):
	return _entries.get(subject.key())


## Oldest first.
func entries() -> Array:
	return _entries.values()


func put(entry) -> void:
	_entries.erase(entry.subject.key())
	_entries[entry.subject.key()] = entry
	while _entries.size() > MAX_ENTRIES:
		_entries.erase(_entries.keys()[0])


func remove(subject) -> void:
	_entries.erase(subject.key())


func remember_actor(actor, takes: int = 0) -> void:
	var held: Dictionary = _actors.get(actor.key(), {"actor": actor, "takes": 0})
	held["takes"] += takes
	_actors.erase(actor.key())
	_actors[actor.key()] = held
	while _actors.size() > MAX_ACTORS:
		_actors.erase(_actors.keys()[0])


func remember_taker(actor) -> void:
	remember_actor(actor, 1)


## {"actor", "takes"} records, oldest first.
func actors() -> Array:
	return _actors.values()


func knows_actor(subject) -> bool:
	return _actors.has(subject.key())


## Who he thinks has it: places to look for a missing thing.
func suspects_for(subject) -> Array:
	var entry = get_entry(subject)
	return [] if entry == null or entry.actor == null else [entry.actor]


func snapshot_entries() -> Dictionary:
	return {"formed": formed, "entries": entries(), "actors": actors()}
