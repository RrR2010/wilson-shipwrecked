class_name Planning
extends RefCounted

## His offers of one decision as the backward planner values them, with what it found on
## the way: what he wants now, and which works every way he knows has failed him for. It
## reads his mind through the sources and keeps nothing from one decision to the next.

const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const GoalMotives = preload("res://src/domain/projects/goal_motives.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")

## What he wanted at the last question: condition -> true.
var wanted := {}
## Work id -> whether every way he knows to go on with it has failed him.
var blocked_works := {}
var _source
var _works
var _mind
var _content


## `source` is the ExperienceCandidateSource, `works` the SiteProjectCandidateSource, `mind` the DecisionParts.Mind it reads.
func _init(source, works, mind, content) -> void:
	assert(source != null and works != null and mind != null and content != null, "Planning requires its sources, a mind and content")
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
