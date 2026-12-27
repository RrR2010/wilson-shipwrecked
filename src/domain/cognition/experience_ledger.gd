class_name ExperienceLedger
extends RefCounted

## Wilson's record of his own attempts (DOMAIN_MODEL.md §15), on two levels. A
## case: per action and perceived kind of each participant, how often each outcome
## was perceived, the relief or harm he felt, how often each effect was tried and
## came, and ages since the first and last time. A hunch: per action and effect,
## what each perceived feature has been worth (HunchTable). It counts outcomes,
## not failures, and reads nothing but what it is told. Ages are elapsed seconds
## rather than clock times, so a restored run ages them the same way.

const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const Novelty = preload("res://src/domain/cognition/novelty.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_ENTRIES := 256
## Monotony reaches 1 when nothing new happened for this long.
const MONOTONY_SECONDS := 600.0
## A repeated act is fresh again after this long.
const FRESHNESS_RECOVERY_SECONDS := 900.0
const REPETITION_CAP := 4.0
## Ages stop growing here; anything older behaves the same.
const AGE_CAP := 36000.0
const MAX_HUNCHES := HunchTable.MAX_LINES
const MAX_CUES_PER_HUNCH := HunchTable.MAX_CUES_PER_LINE
## Share of the surprise one try teaches (GUARDS_AND_CALIBRATION.md §11.7).
const LEARNING_RATE := 0.30
## Added for the harm itself, per unit of harm felt.
const HARM_RATE := 0.40

## Effects are a closed list: relief of a need, harm, and a feature the thing
## came to show.
const FEELS := "feels:"
const HURTS := "hurts"
const GIVES := "gives:"
## What hung from a thing out of reach came down. It is a thing given, of whatever kind.
const HANGING: StringName = &"what_hangs"
const BRINGS_DOWN := "gives:what_hangs"


class Entry:
	extends RefCounted
	var action: StringName
	## role name -> perceived kind
	var kinds: Dictionary = {}
	## outcome id -> times perceived
	var outcomes: Dictionary = {}
	## need id -> [times felt, total whole drop, whole drops, largest cut drop].
	## A drop is cut when the need ran out under it: it shows that the act helps,
	## but only the least it could have helped.
	var relief: Dictionary = {}
	var harm_count: int = 0
	var harm_total: float = 0.0
	var first_age: float = 0.0
	var last_age: float = 0.0
	var repetition: float = 0.0
	## Tries that happened.
	var tries: int = 0
	## need id -> tries made while the need pressed (or that relieved it)
	var pressed: Dictionary = {}
	## effect -> times it came
	var occurred: Dictionary = {}

	## Fair tests of this effect: a need that did not press says nothing.
	func tests_of(effect: String) -> int:
		if effect.begins_with(FEELS):
			return int(pressed.get(StringName(effect.trim_prefix(FEELS)), 0))
		return tries

	## What another go is still worth: the one rule of repeating (Novelty).
	func freshness() -> float:
		return Novelty.worth_left(repetition)

	func total() -> int:
		var sum := 0
		for outcome in outcomes:
			sum += int(outcomes[outcome])
		return sum

	## The size he expects: the mean of whole drops; before any, what he knew
	## (`known`), never less than he has felt.
	func expected_drop(need_id: StringName, known: float) -> float:
		var held: Array = relief.get(need_id, [0, 0.0, 0, 0.0])
		return maxf(held[1] / held[2] if held[2] > 0 else known, held[3])


var _entries: Dictionary = {}
## Reconstructible order of _entries, dropped whenever one is added or removed.
var _sorted: Array = []
var _indexed := false
## Seconds since something was new to him.
var _since_new: float = 0.0
var _hunches := HunchTable.new()
## Open to whoever owns the ledger; a trait may one day set it.
var learning_rate: float = LEARNING_RATE


static func key_of(action: StringName, kinds: Dictionary) -> String:
	var roles: Array = kinds.keys()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var parts: Array[String] = []
	for role in roles:
		parts.append("%s=%s" % [role, kinds[role]])
	return "%s|%s" % [action, ",".join(parts)]


## `relief` maps need id to the drop felt; `harm` is the harm felt; `cut` names
## the needs that ran out under the act.
## Returns true when this outcome was new to him for this act.
func record(action: StringName, kinds: Dictionary, outcome: StringName, relief: Dictionary = {}, harm: float = 0.0, cut: Array = []) -> bool:
	assert(action != &"" and outcome != &"", "Experience requires action and outcome")
	assert(is_finite(harm) and harm >= 0.0, "Harm must be finite and non-negative")
	var entry := _entry_for(action, kinds)
	var is_new := false
	if not entry.outcomes.has(outcome):
		is_new = true
		_since_new = 0.0
	entry.outcomes[outcome] = int(entry.outcomes.get(outcome, 0)) + 1
	for need_id in relief:
		var drop := float(relief[need_id])
		assert(is_finite(drop) and drop >= 0.0, "Relief must be finite and non-negative")
		if drop <= 0.0:
			continue
		var held: Array = entry.relief.get(need_id, [0, 0.0, 0, 0.0]).duplicate()
		held[0] += 1
		if cut.has(need_id):
			held[3] = maxf(held[3], minf(drop, 1.0))
		else:
			held[1] += minf(drop, 1.0)
			held[2] += 1
		entry.relief[need_id] = held
	if harm > 0.0:
		entry.harm_count += 1
		entry.harm_total += minf(harm, 1.0)
	entry.last_age = 0.0
	entry.repetition = minf(REPETITION_CAP, entry.repetition + 1.0)
	_evict()
	return is_new


## What one try that happened says about the act's effects, moving the cases'
## counts and the hunches behind `cues`. `felt` holds what he perceived and felt:
## `relief` (need -> drop), `cut` (needs that ran out), `pressed` (needs pressing
## as he tried), `harm`, `gives` (features a thing came to show) and `shown`
## (features it showed already, so their absence tests nothing). A hunch line is
## born the first time its effect comes; from then on its absence teaches too.
## Returns {effect, expected, occurred, surprise} per effect at stake.
func teach(action: StringName, kinds: Dictionary, cues: Array, felt: Dictionary) -> Array:
	assert(cues.has(HunchTable.BASE), "Cues always include the base act")
	var relief: Dictionary = felt.get("relief", {})
	var harm := clampf(float(felt.get("harm", 0.0)), 0.0, 1.0)
	var cut: Array = felt.get("cut", [])
	var pressed: Array = felt.get("pressed", []).duplicate()
	for need_id in relief:
		# A drop cut short at a calm need says how little was left, not what the act
		# does: it may start a hunch, never confirm or weaken one.
		if not pressed.has(need_id) and (not cut.has(need_id) or _hunches.line(action, FEELS + String(need_id)) == null):
			pressed.append(need_id)
	# effect -> [occurred, size, cut]
	var trials := {}
	for need_id in pressed:
		var drop := float(relief.get(need_id, 0.0))
		trials[FEELS + String(need_id)] = [drop > 0.0, minf(drop, 1.0), cut.has(need_id)]
	if harm > 0.0 or _hunches.line(action, HURTS) != null:
		trials[HURTS] = [harm > 0.0, harm, false]
	var gives: Array = felt.get("gives", [])
	var shown: Array = felt.get("shown", [])
	for name in gives:
		trials[GIVES + String(name)] = [true, 0.0, false]
	for line in _hunches.lines_of(action):
		if line.effect.begins_with(GIVES) and not trials.has(line.effect) \
				and not shown.has(StringName(line.effect.trim_prefix(GIVES))):
			trials[line.effect] = [false, 0.0, false]
	var effects: Array = trials.keys()
	effects.sort()
	var result: Array = []
	for effect in effects:
		var came: bool = trials[effect][0]
		if not came and _hunches.line(action, effect) == null:
			continue
		var expected := chance(action, kinds, effect, cues)
		result.append({"effect": effect, "expected": expected, "occurred": came, "surprise": (1.0 if came else 0.0) - expected})
	var entry := _entry_for(action, kinds)
	entry.tries += 1
	for need_id in pressed:
		entry.pressed[need_id] = int(entry.pressed.get(need_id, 0)) + 1
	for effect in effects:
		var came: bool = trials[effect][0]
		if came:
			entry.occurred[effect] = int(entry.occurred.get(effect, 0)) + 1
		var line = _hunches.open(action, effect) if came else _hunches.line(action, effect)
		if line == null:
			continue
		var rate := learning_rate + (HARM_RATE * harm if effect == HURTS else 0.0)
		_hunches.update(line, cues, came, minf(1.0, rate))
		if came and trials[effect][1] > 0.0:
			_hunches.size_up(line, trials[effect][1], trials[effect][2])
	_hunches.trim()
	_evict()
	return result


## Believed before any try of his own: it weighs as a hunch like any other.
## `size` is how much he expects it to help until he has felt it.
func seed_hunch(action: StringName, effect: String, cue: String, weight: float, size: float) -> void:
	assert(action != &"" and effect != "" and cue != "", "A hunch requires action, effect and cue")
	assert(weight > 0.0 and weight <= 1.0 and size >= 0.0 and size <= 1.0, "Hunch weight and size must be within (0,1]")
	var line = _hunches.open(action, effect)
	line.weights[cue] = maxf(float(line.weights.get(cue, 0.0)), weight)
	line.size = maxf(line.size, size)
	_hunches.trim()


## What the features present suggest, within [0,1]; 0 with no hunch.
func predict(action: StringName, effect: String, cues: Array) -> float:
	var line = _hunches.line(action, effect)
	return 0.0 if line == null else line.predict(cues)


## The hunch counts as one try beside his own with these kinds.
func chance(action: StringName, kinds: Dictionary, effect: String, cues: Array) -> float:
	var held := entry(action, kinds)
	var came: int = 0 if held == null else int(held.occurred.get(effect, 0))
	var tests: int = 0 if held == null else held.tests_of(effect)
	return clampf((predict(action, effect, cues) + came) / (1.0 + tests), 0.0, 1.0)


## How big he expects the effect to be; 0 with no hunch.
func hunch_size(action: StringName, effect: String) -> float:
	var line = _hunches.line(action, effect)
	return 0.0 if line == null else line.expected_size()


## The lines of one act, in effect order. Read-only use.
func hunches_of(action: StringName) -> Array:
	return _hunches.lines_of(action)


## True when something good or new is suggested by at least `threshold`. A
## suspected harm makes nothing seem more familiar.
func has_hunch(action: StringName, cues: Array, threshold: float) -> bool:
	return _hunches.lines_of(action).any(func(line): return line.effect != HURTS and line.predict(cues) >= threshold)


## Lines in stable order. Read-only use.
func hunches() -> Array:
	return _hunches.lines()


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	_since_new = minf(AGE_CAP, _since_new + elapsed)
	_hunches.advance(elapsed)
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
	if not _indexed:
		var keys: Array = _entries.keys()
		keys.sort()
		_sorted = keys.map(func(key): return _entries[key])
		_indexed = true
	return _sorted.duplicate()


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
			"tries": entry.tries,
			"pressed": _named(entry.pressed),
			"occurred": entry.occurred.duplicate(),
		})
	return {"since_new": _since_new, "entries": records, "hunches": _hunches.to_record()}


func restore(record: Dictionary) -> MutationResult:
	_entries.clear()
	_indexed = false
	_since_new = clampf(float(record.get("since_new", 0.0)), 0.0, AGE_CAP)
	for saved in record.get("entries", []):
		var entry := Entry.new()
		entry.action = StringName(saved["action"])
		for role in saved["kinds"]:
			entry.kinds[StringName(role)] = StringName(saved["kinds"][role])
		for outcome in saved["outcomes"]:
			entry.outcomes[StringName(outcome)] = int(saved["outcomes"][outcome])
		for need_id in saved["relief"]:
			var held: Array = saved["relief"][need_id]
			entry.relief[StringName(need_id)] = [int(held[0]), float(held[1]), int(held[2]), float(held[3])]
		entry.harm_count = int(saved["harm_count"])
		entry.harm_total = float(saved["harm_total"])
		entry.first_age = float(saved["first_age"])
		entry.last_age = float(saved["last_age"])
		entry.repetition = clampf(float(saved["repetition"]), 0.0, REPETITION_CAP)
		entry.tries = int(saved.get("tries", 0))
		for need_id in saved.get("pressed", {}):
			entry.pressed[StringName(need_id)] = int(saved["pressed"][need_id])
		for effect in saved.get("occurred", {}):
			entry.occurred[String(effect)] = int(saved["occurred"][effect])
		var key := key_of(entry.action, entry.kinds)
		if _entries.has(key):
			return MutationResult.failure(&"duplicate_experience_entry", [key])
		_entries[key] = entry
		_indexed = false
	_evict()
	var hunches := _hunches.restore(record.get("hunches", []))
	if not hunches.ok:
		return hunches
	return MutationResult.success(&"experience_restored")


func _entry_for(action: StringName, kinds: Dictionary) -> Entry:
	var key := key_of(action, kinds)
	var entry: Entry = _entries.get(key)
	if entry == null:
		entry = Entry.new()
		entry.action = action
		entry.kinds = kinds.duplicate()
		_entries[key] = entry
		_indexed = false
	return entry


static func _named(counts: Dictionary) -> Dictionary:
	var result := {}
	for name in counts:
		result[String(name)] = counts[name]
	return result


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
		_indexed = false


func _less_worth_keeping(a: Entry, a_key: String, b: Entry, b_key: String) -> bool:
	if a.total() != b.total():
		return a.total() < b.total()
	if a.last_age != b.last_age:
		return a.last_age > b.last_age
	return a_key < b_key
