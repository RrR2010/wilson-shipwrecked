extends "res://src/infrastructure/runtime/autonomous_run.gd"

## A run without a scene for tools and tests, with the parts of its composition at
## hand. By default Wilson walks in a straight line (headless_motion.gd).

const DecisionParts = preload("res://src/application/simulation/decision_parts.gd")
const HeadlessMotion = preload("res://tools/experience_trace/headless_motion.gd")

const Hands = DecisionParts.Hands

var source
var project_source
var progress
var ideas
var router
var recorder
var executor
## His needs over time, weather and shelter included.
var needs
var commit
var emotions
var appraisal
var suspicion
var weakening
var orchestrator
var clock: int:
	get:
		return composition.clock
	set(value):
		composition.clock = value
## The latest lesson a caller saw, kept for traces and tests.
var last_lesson = null


func _init(make_motion := func(world_query, _entities): return HeadlessMotion.new(world_query)) -> void:
	super(make_motion)


## A saved and restored copy, which goes on as this run does.
func restored_copy():
	var copy = get_script().new(_make_motion)
	copy.content = content
	copy.impact_rules = impact_rules
	var failure: String = copy.restore(save_text())
	if not failure.is_empty():
		push_error("restore failed: %s" % failure)
		return null
	return copy


## What he could do and what it is worth to him, as the decision weighs it; `of` takes the
## place of what the sources give.
func offers(of = null) -> Array:
	return router.planning.offers(source.generate() + project_source.generate() if of == null else of)


func _wire() -> void:
	super()
	source = composition.source
	project_source = composition.project_source
	progress = composition.progress
	ideas = composition.ideas
	router = composition.router
	recorder = composition.recorder
	executor = composition.executor
	needs = composition.needs
	commit = composition.commit
	emotions = composition.emotions
	appraisal = composition.appraisal
	suspicion = composition.suspicion
	weakening = composition.weakening
	orchestrator = composition.orchestrator
