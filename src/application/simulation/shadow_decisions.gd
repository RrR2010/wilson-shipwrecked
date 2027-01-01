class_name ShadowDecisions
extends RefCounted

## What he would have chosen with the backward planner, beside what he chose. Read by
## tools and tests only: it changes no choice unless it `leads`, is not saved, and keeps
## the last ones.

const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const GoalMotives = preload("res://src/domain/projects/goal_motives.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")

const KEPT := 256

## [{decision, regime, live, shadow, shadow_regime}]; "" where nothing new is taken up.
var choices: Array = []
## A tool's switch to measure a life led by these choices. The game never sets it.
var leads := false
## What he wanted at the last question: condition -> true.
var wanted := {}
## Work id -> whether every way he knows to go on with it has failed him.
var blocked_works := {}
var asked := 0
var differed := 0
var _source
var _works
var _mind
var _content


## `source` is the ExperienceCandidateSource, `works` the SiteProjectCandidateSource, `mind` the DecisionParts.Mind it reads.
func _init(source, works, mind, content) -> void:
	assert(source != null and works != null and mind != null and content != null, "ShadowDecisions requires its sources, a mind and content")
	_source = source
	_works = works
	_mind = mind
	_content = content


func offers(candidates: Array) -> Array:
	var view: Dictionary = _source.surroundings().merged(_works.wanted())
	wanted = {}
	for motive in MotiveProjection.every(_mind.drives, _mind.emotions, _content, view.goals):
		wanted[motive.condition] = true
	var result := PlannedOffers.of(candidates, _mind.experience, _mind.drives, _mind.emotions, _content, view)
	blocked_works = GoalMotives.blocked_works(view.goals + view.asides, view.blocked)
	return result


func note(decision: int, live, shadow) -> void:
	var choice := {
		"decision": decision, "regime": live.regime, "shadow_regime": shadow.regime,
		"live": _key(live.selected_candidate), "shadow": _key(shadow.selected_candidate),
	}
	asked += 1
	if choice.live != choice.shadow:
		differed += 1
	choices.append(choice)
	if choices.size() > KEPT:
		choices.pop_front()


static func _key(winner) -> String:
	return "" if winner == null else winner.stable_key()
