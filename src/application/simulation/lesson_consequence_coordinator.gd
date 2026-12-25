class_name LessonConsequenceCoordinator
extends RefCounted

## Applies what each lesson of a step proposes to the owners of liking, habit and
## episodic memory, once per lesson. Emotion reads the same lesson before this.

const LessonConsequences = preload("res://src/domain/cognition/lesson_consequences.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

var _derive = LessonConsequences.new()
var _associations
var _habits
var _episodes
var _beliefs


func _init(associations, habits, episodes, beliefs) -> void:
	assert(associations != null and habits != null and episodes != null and beliefs != null,
		"LessonConsequenceCoordinator requires associations, habits, episodes and beliefs")
	_associations = associations
	_habits = habits
	_episodes = episodes
	_beliefs = beliefs


## `records` are the step's ExperienceRecorder entries of his own acts.
func apply(records: Array) -> void:
	if records.is_empty():
		return
	var at_hand := {}
	for subject in BelievedWorld.new(_beliefs).known_subjects():
		var last = _beliefs.location_entry(subject)
		if last == null or not last.missing:
			at_hand[subject.sort_key()] = true
	for record in records:
		var proposed: Dictionary = _derive.derive(record["lesson"], _habits.entries(), at_hand)
		for impact in proposed.association_impacts:
			_associations.apply_impact(impact)
		for evidence in proposed.habit_evidence:
			_habits.apply_evidence(evidence)
		for candidate in proposed.episode_candidates:
			_episodes.consider(candidate)
