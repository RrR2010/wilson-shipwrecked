class_name DecisionRecord
extends RefCounted

## The result and trace of one decision: question, trigger, mind, every candidate
## with its reasons, terms, worth, exclusion and draw number, and the outcome.
## It is derived and never authoritative; run seed plus decision number replay it.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")


class Entry:
	extends RefCounted
	var key: String
	var candidate
	var rung: int
	var reasons: Array
	var terms: Dictionary = {}
	var worth: float = 0.0
	## Loss applied to worth because the option was just left.
	var just_left_penalty: float = 0.0
	## Empty when the candidate took part.
	var exclusion: StringName = &""
	## Its rung was beyond reach and a player suggestion opened it.
	var opened_by_suggestion: bool = false
	## Desperation kept focus from shrinking its curiosity.
	var curiosity_unshrunk: bool = false
	## Optional term -> what its band let it weigh.
	var weights: Dictionary = {}
	## Keyed number in [0,1); -1 when the question draws no dice.
	var draw: float = -1.0


var question: StringName
var trigger: StringName
var mind
var run_seed: int = 0
var decision_number: int = -1
var entries: Array = []
## rung -> {"weight": float, "draw": float} for rungs that took part.
var rung_draws: Dictionary = {}
var continued: bool = false
var winner = null
var verdict: StringName = &""
var current_key: String = ""
var current_worth: float = 0.0
var threshold: float = 0.0
var progress: float = 0.0


func entry(key: String):
	for candidate_entry in entries:
		if candidate_entry.key == key:
			return candidate_entry
	return null


func run_random_draws() -> int:
	var count := rung_draws.size()
	for candidate_entry in entries:
		if candidate_entry.draw >= 0.0:
			count += 1
	return count


## The largest reasons for an act, costs excluded: the player's one-line "why".
func leading_terms(key: String, count: int) -> Array[String]:
	var found = entry(key)
	var result: Array[String] = []
	if found == null:
		return result
	var positive: Array = []
	for term in found.terms:
		if term != Rules.Term.EFFORT and term != Rules.Term.DANGER and found.terms[term] > 0.0:
			positive.append(term)
	positive.sort_custom(func(a, b):
		if found.terms[a] != found.terms[b]:
			return found.terms[a] > found.terms[b]
		return a < b
	)
	for term in positive.slice(0, count):
		result.append(Rules.TERM_NAMES[term])
	return result


func to_dictionary() -> Dictionary:
	var candidates := {}
	for candidate_entry in entries:
		var named_terms := {}
		for term in range(Rules.Term.size()):
			if candidate_entry.terms.has(term):
				named_terms[Rules.TERM_NAMES[term]] = candidate_entry.terms[term]
		candidates[candidate_entry.key] = {
			"rung": Rules.RUNG_NAMES[candidate_entry.rung],
			"worth": candidate_entry.worth,
			"terms": named_terms,
			"reasons": candidate_entry.reasons.map(func(reason): return reason.to_dictionary()),
			"just_left_penalty": candidate_entry.just_left_penalty,
			"exclusion": String(candidate_entry.exclusion),
			"opened_by_suggestion": candidate_entry.opened_by_suggestion,
			"curiosity_unshrunk": candidate_entry.curiosity_unshrunk,
			"draw": candidate_entry.draw,
		}
	var rungs := {}
	for rung in range(Rules.Rung.size()):
		if rung_draws.has(rung):
			rungs[Rules.RUNG_NAMES[rung]] = rung_draws[rung].duplicate()
	return {
		"question": String(question),
		"trigger": String(trigger),
		"mind": mind.to_dictionary(),
		"run_seed": run_seed,
		"decision_number": decision_number,
		"candidates": candidates,
		"rungs": rungs,
		"continued": continued,
		"winner": "" if winner == null else winner.stable_key(),
		"verdict": String(verdict),
		"current": current_key,
		"current_worth": current_worth,
		"threshold": threshold,
		"progress": progress,
	}
