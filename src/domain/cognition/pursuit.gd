class_name Pursuit
extends RefCounted

## What he is after at the moment, so that the several acts of one plan hold together
## (GUARDS_AND_CALIBRATION.md §11): one condition, for a while, and the one before it
## with its clock stopped. It gives a pull towards the acts that serve it and chooses
## nothing. CurrentIntentionStore owns the record; the rest here are pure rules.

const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")

const SOURCE: StringName = &"pursuit"
const GAIN := 0.15
const LASTS := 300.0
const MAX_FAILURES := 2
## An act takes up something new only when it would bring about this share of what he
## wants, or when that is his weightiest reason for it.
const IN_EARNEST := 0.2

var condition: StringName
## Motive.SOURCES.
var source: StringName
## Seconds he has been at it.
var age := 0.0
var failures := 0
## The act he now does for it, and the effects (ExperienceLedger) any of which shows
## that it led on. Empty while he is at something else.
var act: StringName = &""
var sought: Array = []
## Null, or {condition, source, left}: what he was after before, with the seconds it has left.
var returns_to = null


func _init(p_condition: StringName, p_source: StringName) -> void:
	assert(String(p_condition).contains(":"), "Pursuit requires a condition of the form what:whom")
	assert(Motive.SOURCES.has(p_source), "Pursuit requires a known source")
	condition = p_condition
	source = p_source


func left() -> float:
	return maxf(0.0, LASTS - age)


## Whether what this try showed leads nowhere for what he is after. Of an act whose
## effect he had no belief about, nothing is said.
func in_vain(action: StringName, effects: Array) -> bool:
	return act != &"" and action == act and not sought.is_empty() \
			and not effects.any(func(effect): return effect["occurred"] and sought.has(String(effect["effect"])))


## The condition that pulls him while he wants these (condition -> true): what he is
## after or, that being over, what waited for it. Empty for none.
static func pulling(current, wanted: Dictionary) -> StringName:
	if current == null:
		return &""
	if wanted.has(current.condition):
		return current.condition
	return current.returns_to["condition"] if current.returns_to != null and wanted.has(current.returns_to["condition"]) else &""


## What choosing this asks of the record: {condition, source, act, sought}, or empty
## when the act is for nothing that could be pursued. It stays with what he is after as
## long as the act serves it too.
static func served_by(candidate, held: StringName) -> Dictionary:
	var best = null
	var weightiest := 0.0
	for reason in candidate.reasons:
		if reason.term == Rules.Term.EFFORT or reason.term == Rules.Term.DANGER or reason.term == Rules.Term.THREAD:
			continue
		weightiest = maxf(weightiest, reason.value)
		if reason.value <= 0.0 or condition_of(reason) == &"":
			continue
		if condition_of(reason) == held:
			return _asked(candidate, reason)
		if best == null or WorthReason.less(reason, best) and reason.value == best.value or reason.value > best.value:
			best = reason
	if best == null or best.value < weightiest and _share(best) < IN_EARNEST:
		return {}
	return _asked(candidate, best)


## The condition a reason speaks for. A need is one, whichever source names it.
static func condition_of(reason) -> StringName:
	if reason.condition != &"":
		return reason.condition
	return Motive.condition_of(Motive.RELIEVED, String(reason.key)) if reason.term == Rules.Term.BODILY_NEED and reason.key != &"" else &""


## The offers that going on with a subject adds (`threads`), with the pull of what he is
## after: of the two, each act has the stronger alone.
static func offers(candidates: Array, threads: Array, pursued: StringName) -> Array:
	if pursued == &"":
		return threads
	var held := {}
	for candidate in candidates:
		if not candidate.is_idle() and not held.has(candidate.stable_key()) \
				and candidate.reasons.any(func(reason): return reason.value > 0.0 and condition_of(reason) == pursued):
			held[candidate.stable_key()] = candidate
	var result: Array = []
	for thread in threads:
		var gained := 0.0
		for reason in thread.reasons:
			gained += reason.value
		if gained >= GAIN:
			held.erase(thread.stable_key())
		if gained >= GAIN or not held.has(thread.stable_key()):
			result.append(thread)
	for candidate in held.values():
		var offer = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung,
				[WorthReason.new(Rules.Term.THREAD, GAIN, SOURCE, SOURCE, {"condition": String(pursued)})])
		offer.steps = candidate.steps
		result.append(offer)
	return result


static func _asked(candidate, reason) -> Dictionary:
	var effects: Array = []
	for through in reason.detail.get("through", []):
		# What hangs is one effect to him, whatever it is that hangs.
		var effect := ActExpectations.effect_of(StringName(String(through).get_slice("/", 0)))
		if effect != "" and not effects.has(effect):
			effects.append(effect)
	var source_of := Motive.NEED
	if reason.term == Rules.Term.GOAL:
		source_of = Motive.GOAL
	elif reason.term == Rules.Term.EMOTION:
		source_of = Motive.EMOTION
	return {"condition": condition_of(reason), "source": source_of, "act": candidate.intention_id.value, "sought": effects}


static func _share(reason) -> float:
	return float(reason.detail.get("chance", 0.0)) * float(reason.detail.get("share", 0.0)) * float(reason.detail.get("trust", 0.0))
