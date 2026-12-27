class_name Purpose
extends RefCounted

## What an activity is for, in a word: the weightiest reason he had for it, as
## "need:thirst", "emotion:joy" or one of the names below. Derived from the reasons a
## decision weighed; it knows no act and no thing.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")

const FIND_OUT := "find_out"
const EXPLORE := "explore"
const SEARCH := "search"
const HAVE_FUN := "have_fun"
const BUILD := "build"
const LEISURE := "leisure"
const FOND := "fond"
const IDEA := "idea"
const NEED := "need:"
const EMOTION := "emotion:"
const NAMES: Array[String] = [FIND_OUT, EXPLORE, SEARCH, HAVE_FUN, BUILD, LEISURE, FOND, IDEA]
## Reasons that say how, not what for.
const ASIDE: Array[int] = [Rules.Term.EFFORT, Rules.Term.DANGER, Rules.Term.THREAD, Rules.Term.WINDOW]


static func of(reasons: Array) -> String:
	var best = null
	for reason in reasons:
		if not ASIDE.has(reason.term) and reason.value > 0.0 and (best == null or reason.value > best.value):
			best = reason
	if best == null:
		return ""
	match best.term:
		Rules.Term.BODILY_NEED:
			return NEED + String(best.key)
		Rules.Term.BOREDOM_RELIEF:
			return EXPLORE if best.source == &"explore" else HAVE_FUN
		Rules.Term.CURIOSITY:
			return {&"explore": EXPLORE, &"search": SEARCH}.get(best.source, FIND_OUT)
		Rules.Term.EMOTION:
			return EMOTION + String(best.detail.get("emotion", ""))
		Rules.Term.GOAL:
			return BUILD
		Rules.Term.LIKING:
			return {&"leisure": LEISURE, &"search": SEARCH}.get(best.source, FOND)
	return IDEA
