class_name ExperienceLedger
extends RefCounted

## Wilson's record of his own attempts (DOMAIN_MODEL.md §15): per action and
## perceived kind of each participant, how often each outcome was perceived, the
## relief or harm he felt, and ages since the first and last time. It counts
## outcomes, not failures, and reads nothing but what it is told. Ages are elapsed
## seconds rather than clock times, so a restored run ages them the same way.

const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_ENTRIES := 256
## Monotony reaches 1 when nothing new happened for this long.
const MONOTONY_SECONDS := 600.0
## A repeated act is fresh again after this long.
const FRESHNESS_RECOVERY_SECONDS := 900.0
const REPETITION_CAP := 4.0
## Ages stop growing here; anything older behaves the same.
const AGE_CAP := 36000.0


class Entry:
	extends RefCounted
	var action: StringName
	## role name -> perceived kind
	var kinds: Dictionary = {}
	## outcome id -> times perceived
	var outcomes: Dictionary = {}
	## need id -> [times felt, total drop]
	var relief: Dictionary = {}
	var harm_count: int = 0
	var harm_total: float = 0.0
	var first_age: float = 0.0
	var last_age: float = 0.0
	var repetition: float = 0.0

	func total() -> int:
		var sum := 0
		for outcome in outcomes:
			sum += int(outcomes[outcome])
		return sum

	func freshness() -> float:
		return 1.0 / (1.0 + repetition)


var _entries: Dictionary = {}
## Seconds since something was new to him.
var _since_new: float = 0.0


static func key_of(action: StringName, kinds: Dictionary) -> String:
	var roles: Array = kinds.keys()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var parts: Array[String] = []
	for role in roles:
		parts.append("%s=%s" % [role, kinds[role]])
	return "%s|%s" % [action, ",".join(parts)]


## `relief` maps need id to the drop felt; `harm` is the harm felt.
## Returns true when this outcome was new to him for this act.
func record(action: StringName, kinds: Dictionary, outcome: StringName, relief: Dictionary = {}, harm: float = 0.0) -> bool:
	assert(action != &"" and outcome != &"", "Experience requires action and outcome")
	assert(is_finite(harm) and harm >= 0.0, "Harm must be finite and non-negative")
	var key := key_of(action, kinds)
	var entry: Entry = _entries.get(key)
	var is_new := false
	if entry == null:
		entry = Entry.new()
		entry.action = action
		entry.kinds = kinds.duplicate()
		_entries[key] = entry
	if not entry.outcomes.has(outcome):
		is_new = true
		_since_new = 0.0
	entry.outcomes[outcome] = int(entry.outcomes.get(outcome, 0)) + 1
	for need_id in relief:
		var drop := float(relief[need_id])
		assert(is_finite(drop) and drop >= 0.0, "Relief must be finite and non-negative")
		if drop <= 0.0:
			continue
		var held: Array = entry.relief.get(need_id, [0, 0.0])
		entry.relief[need_id] = [held[0] + 1, held[1] + minf(drop, 1.0)]
	if harm > 0.0:
		entry.harm_count += 1
		entry.harm_total += minf(harm, 1.0)
	entry.last_age = 0.0
	entry.repetition = minf(REPETITION_CAP, entry.repetition + 1.0)
	_evict()
	return is_new


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	_since_new = minf(AGE_CAP, _since_new + elapsed)
	for entry in _entries.values():
		entry.first_age = minf(AGE_CAP, entry.first_age + elapsed)
		entry.last_age = minf(AGE_CAP, entry.last_age + elapsed)
		entry.repetition = maxf(0.0, entry.repetition - elapsed * REPETITION_CAP / FRESHNESS_RECOVERY_SECONDS)


func monotony() -> float:
	return minf(1.0, _since_new / MONOTONY_SECONDS)


## Null when he never did this to these kinds. Read-only use.
func entry(action: StringName, kinds: Dictionary) -> Entry:
	return _entries.get(key_of(action, kinds))


## Stable key order. Read-only use.
func entries() -> Array:
	var keys: Array = _entries.keys()
	keys.sort()
	return keys.map(func(key): return _entries[key])


func entry_count() -> int:
	return _entries.size()


func to_record() -> Dictionary:
	var records: Array = []
	for entry in entries():
		var kinds := {}
		for role in entry.kinds:
			kinds[String(role)] = String(entry.kinds[role])
		var outcomes := {}
		for outcome in entry.outcomes:
			outcomes[String(outcome)] = entry.outcomes[outcome]
		var relief := {}
		for need_id in entry.relief:
			relief[String(need_id)] = entry.relief[need_id].duplicate()
		records.append({
			"action": String(entry.action),
			"kinds": kinds,
			"outcomes": outcomes,
			"relief": relief,
			"harm_count": entry.harm_count,
			"harm_total": entry.harm_total,
			"first_age": entry.first_age,
			"last_age": entry.last_age,
			"repetition": entry.repetition,
		})
	return {"since_new": _since_new, "entries": records}


func restore(record: Dictionary) -> MutationResult:
	_entries.clear()
	_since_new = clampf(float(record.get("since_new", 0.0)), 0.0, AGE_CAP)
	for saved in record.get("entries", []):
		var entry := Entry.new()
		entry.action = StringName(saved["action"])
		for role in saved["kinds"]:
			entry.kinds[StringName(role)] = StringName(saved["kinds"][role])
		for outcome in saved["outcomes"]:
			entry.outcomes[StringName(outcome)] = int(saved["outcomes"][outcome])
		for need_id in saved["relief"]:
			entry.relief[StringName(need_id)] = [int(saved["relief"][need_id][0]), float(saved["relief"][need_id][1])]
		entry.harm_count = int(saved["harm_count"])
		entry.harm_total = float(saved["harm_total"])
		entry.first_age = float(saved["first_age"])
		entry.last_age = float(saved["last_age"])
		entry.repetition = clampf(float(saved["repetition"]), 0.0, REPETITION_CAP)
		var key := key_of(entry.action, entry.kinds)
		if _entries.has(key):
			return MutationResult.failure(&"duplicate_experience_entry", [key])
		_entries[key] = entry
	_evict()
	return MutationResult.success(&"experience_restored")


## Least informative (fewest outcomes), then longest unused, goes first.
func _evict() -> void:
	while _entries.size() > MAX_ENTRIES:
		var victim := ""
		var victim_entry: Entry = null
		for key in _entries:
			var candidate: Entry = _entries[key]
			if victim_entry == null or _less_worth_keeping(candidate, key, victim_entry, victim):
				victim = key
				victim_entry = candidate
		_entries.erase(victim)


func _less_worth_keeping(a: Entry, a_key: String, b: Entry, b_key: String) -> bool:
	if a.total() != b.total():
		return a.total() < b.total()
	if a.last_age != b.last_age:
		return a.last_age > b.last_age
	return a_key < b_key
