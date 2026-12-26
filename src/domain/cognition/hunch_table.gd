class_name HunchTable
extends RefCounted

## The second level of the ledger (DOMAIN_MODEL.md §15): per action and effect, a
## weight for each perceived feature. All features present share one prediction
## error (Rescorla-Wagner), so what goes with the effect gains and what also goes
## without it loses. Holds no thing and no kind, and reads nothing.

const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## GUARDS_AND_CALIBRATION.md §11.1 and §11.7
const MAX_LINES := 96
const MAX_CUES_PER_LINE := 16
const AGE_CAP := 36000.0
## The base cue: the act itself, whatever it is done with.
const BASE := "act"


class Line:
	extends RefCounted
	var action: StringName
	var effect: String
	## cue -> weight, within [-1, 1]
	var weights: Dictionary = {}
	## Mean whole size of the effect (the expected one until he has felt any).
	var size: float = 0.0
	var sized: int = 0
	## Largest cut size: it shows the effect is at least this big.
	var floor_size: float = 0.0
	var uses: int = 0
	var age: float = 0.0

	func predict(cues: Array) -> float:
		var sum := 0.0
		for cue in cues:
			sum += float(weights.get(cue, 0.0))
		return clampf(sum, 0.0, 1.0)

	func expected_size() -> float:
		return maxf(size, floor_size)

	func strength() -> float:
		var sum := 0.0
		for cue in weights:
			sum += absf(weights[cue])
		return sum


var _lines: Dictionary = {}
## Reconstructible order of _lines, dropped whenever a line is added or removed.
var _sorted: Array = []
var _sorted_by_action: Dictionary = {}
var _indexed := false


static func key_of(action: StringName, effect: String) -> String:
	return "%s|%s" % [action, effect]


## Null when this effect never followed this act. Read-only use.
func line(action: StringName, effect: String) -> Line:
	return _lines.get(key_of(action, effect))


## Lines of one act, in effect order.
func lines_of(action: StringName) -> Array:
	_index()
	return _sorted_by_action.get(action, []).duplicate()


## Stable key order. Read-only use.
func lines() -> Array:
	_index()
	return _sorted.duplicate()


func _index() -> void:
	if _indexed:
		return
	var keys: Array = _lines.keys()
	keys.sort()
	_sorted = keys.map(func(key): return _lines[key])
	_sorted_by_action = {}
	for held in _sorted:
		_sorted_by_action.get_or_add(held.action, []).append(held)
	_indexed = true


func open(action: StringName, effect: String) -> Line:
	var key := key_of(action, effect)
	var held: Line = _lines.get(key)
	if held == null:
		held = Line.new()
		held.action = action
		held.effect = effect
		_lines[key] = held
		_indexed = false
	return held


## Moves every present cue by its share of the surprise.
func update(held: Line, cues: Array, occurred: bool, rate: float) -> void:
	assert(not cues.is_empty(), "A hunch needs at least the base cue")
	var step := rate * ((1.0 if occurred else 0.0) - held.predict(cues)) / cues.size()
	for cue in cues:
		held.weights[cue] = clampf(float(held.weights.get(cue, 0.0)) + step, -1.0, 1.0)
	held.uses += 1
	held.age = 0.0
	_trim_cues(held)


## A felt size; `cut` when the need ran out under it.
func size_up(held: Line, amount: float, cut: bool) -> void:
	if cut:
		held.floor_size = maxf(held.floor_size, amount)
		return
	held.sized += 1
	held.size = amount if held.sized == 1 else held.size + (amount - held.size) / held.sized


func advance(elapsed: float) -> void:
	for held in _lines.values():
		held.age = minf(AGE_CAP, held.age + elapsed)


## The weakest, then least used, then longest unused line goes first.
func trim() -> void:
	while _lines.size() > MAX_LINES:
		var victim := ""
		var worst: Line = null
		for key in _lines:
			var held: Line = _lines[key]
			if worst == null or _less_worth_keeping(held, key, worst, victim):
				victim = key
				worst = held
		_lines.erase(victim)
		_indexed = false


func to_record() -> Array:
	return lines().map(func(held): return {
		"action": String(held.action),
		"effect": held.effect,
		"weights": held.weights.duplicate(),
		"size": held.size,
		"sized": held.sized,
		"floor_size": held.floor_size,
		"uses": held.uses,
		"age": held.age,
	})


func restore(records: Array) -> MutationResult:
	_lines.clear()
	_indexed = false
	for saved in records:
		var key := key_of(StringName(saved["action"]), String(saved["effect"]))
		if _lines.has(key):
			return MutationResult.failure(&"duplicate_hunch", [key])
		var held := open(StringName(saved["action"]), String(saved["effect"]))
		# In the saved order: it is the order the sums of a live table run in.
		for cue in saved["weights"]:
			held.weights[String(cue)] = clampf(float(saved["weights"][cue]), -1.0, 1.0)
		held.size = float(saved["size"])
		held.sized = int(saved["sized"])
		held.floor_size = float(saved["floor_size"])
		held.uses = int(saved["uses"])
		held.age = clampf(float(saved["age"]), 0.0, AGE_CAP)
		_trim_cues(held)
	trim()
	return MutationResult.success(&"hunches_restored")


func _less_worth_keeping(a: Line, a_key: String, b: Line, b_key: String) -> bool:
	if a.strength() != b.strength():
		return a.strength() < b.strength()
	if a.uses != b.uses:
		return a.uses < b.uses
	if a.age != b.age:
		return a.age > b.age
	return a_key < b_key


## The least telling cues go; the base stays.
func _trim_cues(held: Line) -> void:
	while held.weights.size() > MAX_CUES_PER_LINE:
		var victim := ""
		for cue in held.weights:
			if cue == BASE:
				continue
			var weight: float = absf(held.weights[cue])
			if victim.is_empty() or weight < absf(held.weights[victim]) \
					or (weight == absf(held.weights[victim]) and cue < victim):
				victim = cue
		held.weights.erase(victim)
