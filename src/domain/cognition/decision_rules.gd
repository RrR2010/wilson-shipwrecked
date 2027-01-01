class_name DecisionRules
extends RefCounted

## Closed vocabulary, constants and formulae of the decision core
## (DOMAIN_OPERATIONS.md §13 "Mental state" and "Worth", GUARDS_AND_CALIBRATION.md
## §11). Every number is a starting point for calibration. Changing the vocabulary
## (terms, rungs) is a code change; content only supplies inputs.

const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

enum Term { BODILY_NEED, BOREDOM_RELIEF, CURIOSITY, LIKING, EMOTION, SUGGESTION, WINDOW, EFFORT, DANGER, THREAD, GOAL }
const TERM_NAMES: Array[String] = [
	"bodily_need", "boredom_relief", "curiosity", "liking", "emotion", "suggestion", "window", "effort", "danger", "thread", "goal",
]
const TERM_MIN: Array[float] = [0.0, 0.0, 0.0, -0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const TERM_MAX: Array[float] = [1.0, 1.0, 0.35, 0.35, 0.75, 0.25, 0.20, 0.25, 0.75, 0.35, 0.75]
## Terms summed under one cap and weighed by their band.
const OPTIONAL_TERMS: Array[int] = [
	Term.BOREDOM_RELIEF, Term.CURIOSITY, Term.LIKING, Term.EMOTION, Term.SUGGESTION, Term.WINDOW, Term.THREAD, Term.GOAL,
]
const OPTIONAL_CAP := 0.75
## How much the strongest pressure below a band takes from what that band weighs.
const BAND_PRESS := 0.75
## How much a pressing body mutes the danger of an outing.
const OUTING_DAMPING := 0.9
## How much it mutes the harm an act itself may do him: less, so that a starving
## Wilson still weighs what he puts in his mouth.
const HARM_DAMPING := 0.4
## The fact of a danger reason that is about being out, not about the act's harm.
const OUTING_DANGER: StringName = &"exposure"
## How much a mind wholly taken up by a need or a strong emotion loses of the pull of
## what is new (GUARDS_AND_CALIBRATION.md §11). Read by the backward planner only.
const NOVELTY_PRESS := 0.8

enum Rung { ROUTINE, FAMILIAR, SIMILAR, NEW, WHIM }
const RUNG_NAMES: Array[String] = ["routine", "familiar", "similar", "new", "whim"]
const RUNG_REACH: Array[float] = [0.0, 0.0, 0.20, 0.40, 0.60]
const RUNG_WEIGHT: Array[float] = [1.0, 1.0, 0.8, 0.6, 0.05]

const IDLE_FLOOR := 0.12
## What one step of consequence is worth beside a direct solution.
const INDIRECT_DISCOUNT := 0.8
const RELATIVE_FLOOR := 0.5
const WEIGHT_EXPONENT := 3.0
const SWITCH_MARGIN := 0.10
const SWITCH_PROGRESS_COST := 0.15
## Chance from which he counts on an act he never felt work.
const FAMILIAR_HUNCH := 0.50
const JUST_LEFT_PENALTY := 0.15
const JUST_LEFT_SECONDS := 30.0
const MAX_CANDIDATES := 64
## Agenda wants (GUARDS_AND_CALIBRATION.md §11.1-§11.3).
const MAX_WANTS := 3
const WANT_FLOOR := 0.30
const WANT_BONUS := 0.05
const WANT_LIFETIME := 300.0
## Need pressure that clears unrelated wants.
const OVERWHELMING := 0.85
const MAX_CONTINUATIONS := 3
const DESPERATION_REACH_CAP := 0.5
const JOY_SHIFT_CAP := 0.15
const COMPARISON_EPSILON := 0.000001
## Reason source that may open one rung; other suggesters (Director) do not.
const PLAYER_SUGGESTION_SOURCE: StringName = &"player_suggestion"
## Believed distance at which effort reaches its maximum, on a small island; a
## larger one is its own span (ActivityPlanner.full_distance).
const EFFORT_FULL_DISTANCE := 30.0
## The pull of something he wants to bring about (GUARDS_AND_CALIBRATION.md §11.10):
## his interest, how much of the stage stands, the lack it answers and whether it
## serves his ambition. A shelved one is offered at the last share.
const GOAL_INTEREST := 0.35
const GOAL_STAGE := 0.10
const GOAL_LACK := 0.15
const GOAL_AMBITION := 0.15
## What the way to a step of his ambition counts for.
const AMBITION_EFFORT_SHARE := 0.4
const PAUSED_PROJECT_SHARE := 0.5
## How a work left alone draws him, by the seconds since its last progress: as ever for
## a while, more from day to day, then less until nothing is left of it. The times are
## the days of GUARDS_AND_CALIBRATION.md §11.11. Today interest fades instead
## and no count passes PULL_STEADY.
const PULL_STEADY := 300.0
const PULL_FULL := 960.0
const PULL_FALLS := 1600.0
const PULL_GONE := 1920.0
const PULL_MOST := 1.25
## Effort of one fetch, and of acting while exhausted.
const EFFORT_PER_FETCH := 0.05
const EFFORT_TIRED := 0.10


## The default curve. A run's own needs are read through DriveState.pressure.
static func pressure(urgency: float) -> float:
	return pow(_unit(urgency), NeedDefinition.DEFAULT_EXPONENT)


## What a band weighs under `below`, the strongest pressure of the bands under it.
## Bounded: nothing is ever muted entirely.
static func band_weight(below: float) -> float:
	return 1.0 - BAND_PRESS * _unit(below)


## What is left of the pull of what is new, by what has hold of him: a need (its value)
## from where it starts to ask to where it is urgent, or a strong emotion (its
## intensity). Apart from the need's pressure, which weighs the acts that relieve it.
static func novelty_left(need_value: float, intensity: float) -> float:
	var asked := (_unit(need_value) - DriveState.PRESSING_EXIT) / (DriveState.URGENT_ENTER - DriveState.PRESSING_EXIT)
	return 1.0 - NOVELTY_PRESS * maxf(clampf(asked, 0.0, 1.0), _unit(intensity))


## Share of the deficit above `calm`, where the need stops asking, that an expected
## drop removes.
static func deficit_share(need_value: float, expected_drop: float, calm: float = DriveState.PRESSING_EXIT) -> float:
	var deficit := _unit(need_value) - calm
	if deficit <= 0.0:
		return 0.0
	return minf(1.0, _unit(expected_drop) / deficit)


## Bodily need and boredom relief share one formula; the drive decides the term.
static func need_relief(need_pressure: float, share: float, believed_chance: float) -> float:
	return _unit(need_pressure) * _unit(share) * _unit(believed_chance)


## An act that may give what would be worth `value` if he had it.
static func consequence_value(gives_chance: float, value: float) -> float:
	return _unit(gives_chance) * _unit(value) * INDIRECT_DISCOUNT


static func curiosity_value(curiosity: float, unknown: float) -> float:
	return TERM_MAX[Term.CURIOSITY] * _unit(curiosity) * _unit(unknown)


static func liking_value(habit: float, association: float) -> float:
	var total := clampf(habit, 0.0, 0.20) + clampf(association, -0.15, 0.15)
	return clampf(total, TERM_MIN[Term.LIKING], TERM_MAX[Term.LIKING])


static func goal_value(interest: float, stage_done: float, lack: float = 0.0, ambition: float = 0.0) -> float:
	return GOAL_INTEREST * _unit(interest) + GOAL_STAGE * _unit(stage_done) + GOAL_LACK * _unit(lack) + GOAL_AMBITION * _unit(ambition)


static func goal_pull(idle_seconds: float) -> float:
	assert(is_finite(idle_seconds) and idle_seconds >= 0.0, "Idle seconds must be finite and >= 0")
	if idle_seconds <= PULL_FULL:
		return lerpf(1.0, PULL_MOST, clampf((idle_seconds - PULL_STEADY) / (PULL_FULL - PULL_STEADY), 0.0, 1.0))
	return PULL_MOST * (1.0 - clampf((idle_seconds - PULL_FALLS) / (PULL_GONE - PULL_FALLS), 0.0, 1.0))


## goal_value with the call of what was left alone. Nothing is left once the pull is gone.
static func goal_pressure(interest: float, stage_done: float, lack: float, idle_seconds: float, ambition: float = 0.0) -> float:
	var pull := goal_pull(idle_seconds)
	if pull <= 0.0:
		return 0.0
	if pull == 1.0:
		return goal_value(interest, stage_done, lack, ambition)
	return minf(TERM_MAX[Term.GOAL], GOAL_INTEREST * pull * _unit(interest) + goal_value(0.0, stage_done, lack, ambition))


static func emotion_value(intensity: float, fit: float) -> float:
	return TERM_MAX[Term.EMOTION] * _unit(intensity) * _unit(fit)


static func suggestion_value(independence: float, trust_factor: float) -> float:
	return TERM_MAX[Term.SUGGESTION] * (1.0 - 0.6 * _unit(independence)) * clampf(trust_factor, 0.5, 1.0)


## The one effort formula: the walk over the believed distance, plus each fetch,
## plus acting while tired. An unknown distance (INF) is a full walk.
static func effort_value(distance: float, fetches: int, tiredness: float, full_distance: float = EFFORT_FULL_DISTANCE) -> float:
	assert(not is_nan(distance) and distance >= 0.0, "Distance must be non-negative")
	assert(fetches >= 0, "Fetches cannot be negative")
	var walk := TERM_MAX[Term.EFFORT] * minf(1.0, distance / full_distance)
	return minf(TERM_MAX[Term.EFFORT], walk + EFFORT_PER_FETCH * fetches + EFFORT_TIRED * _unit(tiredness))


static func danger_value(believed_harm: float, risk_tolerance: float, fear: float) -> float:
	var value := _unit(believed_harm) * (1.0 - 0.7 * _unit(risk_tolerance)) * (1.0 + _unit(fear))
	return minf(TERM_MAX[Term.DANGER], value)


## worth = N + the optional terms, under one cap, each by what its band weighs - E - D
## `weights` maps an optional term to that (DecisionMind); one left out weighs whole.
## With `desperate`, the curiosity of an option he sees no danger in stays whole.
static func worth(terms: Dictionary, weights: Dictionary = {}, desperate: bool = false) -> float:
	var optional := 0.0
	for term in OPTIONAL_TERMS:
		optional += float(terms.get(term, 0.0))
	var held := OPTIONAL_CAP / optional if optional > OPTIONAL_CAP else 1.0
	var weighed := 0.0
	for term in OPTIONAL_TERMS:
		var weight: float = weights.get(term, 1.0)
		if desperate and term == Term.CURIOSITY and float(terms.get(Term.DANGER, 0.0)) <= 0.0:
			weight = 1.0
		weighed += float(terms.get(term, 0.0)) * held * weight
	return (
		float(terms.get(Term.BODILY_NEED, 0.0))
		+ weighed
		- float(terms.get(Term.EFFORT, 0.0))
		- float(terms.get(Term.DANGER, 0.0))
	)


static func rung_open(rung: int, reach: float) -> bool:
	return reach + COMPARISON_EPSILON >= RUNG_REACH[rung]


static func _unit(value: float) -> float:
	assert(is_finite(value), "Decision inputs must be finite")
	return clampf(value, 0.0, 1.0)
