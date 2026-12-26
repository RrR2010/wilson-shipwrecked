class_name DecisionRules
extends RefCounted

## Closed vocabulary, constants and formulae of the decision core
## (DOMAIN_OPERATIONS.md §13 "Mental state" and "Worth", GUARDS_AND_CALIBRATION.md
## §11). Every number is a starting point for calibration. Changing the vocabulary
## (terms, rungs) is a code change; content only supplies inputs.

const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

enum Term { BODILY_NEED, BOREDOM_RELIEF, CURIOSITY, LIKING, EMOTION, SUGGESTION, WINDOW, EFFORT, DANGER, THREAD }
const TERM_NAMES: Array[String] = [
	"bodily_need", "boredom_relief", "curiosity", "liking", "emotion", "suggestion", "window", "effort", "danger", "thread",
]
const TERM_MIN: Array[float] = [0.0, 0.0, 0.0, -0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const TERM_MAX: Array[float] = [1.0, 1.0, 0.35, 0.35, 0.75, 0.25, 0.20, 0.25, 0.75, 0.35]
## Terms summed under one cap and reduced by focus.
const OPTIONAL_TERMS: Array[int] = [
	Term.BOREDOM_RELIEF, Term.CURIOSITY, Term.LIKING, Term.EMOTION, Term.SUGGESTION, Term.WINDOW, Term.THREAD,
]
const OPTIONAL_CAP := 0.75
const FOCUS_SHRINK := 0.7
## How much a pressing body mutes the needs of safety and the danger of an outing.
const SAFETY_DAMPING := 0.9
## How much it mutes the harm an act itself may do him: less, so that a starving
## Wilson still weighs what he puts in his mouth.
const HARM_DAMPING := 0.4
## The fact of a danger reason that is about being out, not about the act's harm.
const OUTING_DANGER: StringName = &"exposure"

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
## A project's offer: its interest plus how much of the stage stands
## (GUARDS_AND_CALIBRATION.md §11.10); a shelved one is offered at this share.
const PROJECT_INTEREST_VALUE := 0.30
const PROJECT_STAGE_VALUE := 0.05
const PAUSED_PROJECT_SHARE := 0.5
## Effort of one fetch, and of acting while exhausted.
const EFFORT_PER_FETCH := 0.05
const EFFORT_TIRED := 0.10


## The default curve. A run's own needs are read through DriveState.pressure.
static func pressure(urgency: float) -> float:
	return pow(_unit(urgency), NeedDefinition.DEFAULT_EXPONENT)


## What a level weighs under `below`, the strongest pressure of the levels under it.
## Bounded: nothing is ever muted entirely.
static func level_factor(level: int, below: float) -> float:
	if level <= 1:
		return 1.0
	return 1.0 - (SAFETY_DAMPING if level == 2 else FOCUS_SHRINK) * _unit(below)


## Share of the deficit above the calm band that an expected drop removes.
static func deficit_share(need_value: float, expected_drop: float) -> float:
	var deficit := _unit(need_value) - DriveState.PRESSING_EXIT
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


static func liking_value(habit: float, association: float, project: float) -> float:
	var total := clampf(habit, 0.0, 0.20) + clampf(association, -0.15, 0.15) + clampf(project, 0.0, 0.35)
	return clampf(total, TERM_MIN[Term.LIKING], TERM_MAX[Term.LIKING])


static func project_value(interest: float, stage_done: float) -> float:
	return liking_value(0.0, 0.0, PROJECT_INTEREST_VALUE * _unit(interest) + PROJECT_STAGE_VALUE * _unit(stage_done))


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


## worth = N + min(cap, optional) x (1 - 0.7 x focus) - E - D
## With `desperate`, focus leaves the curiosity of an option he sees no danger in
## whole; the other optional reasons still shrink.
static func worth(terms: Dictionary, focus: float, desperate: bool = false, distress: float = 0.0) -> float:
	var optional := 0.0
	for term in OPTIONAL_TERMS:
		optional += float(terms.get(term, 0.0))
	var capped := minf(OPTIONAL_CAP, optional)
	var whole := 0.0
	if desperate and float(terms.get(Term.DANGER, 0.0)) <= 0.0:
		whole = minf(capped, float(terms.get(Term.CURIOSITY, 0.0)))
	var shrunk := (capped - whole) * level_factor(3, focus)
	if distress > focus:
		# Distress mutes only what is above the level of the emotions.
		var felt := 0.0
		for term in OPTIONAL_TERMS:
			if NeedSet.term_level(TERM_NAMES[term]) <= 3:
				felt += float(terms.get(term, 0.0))
		felt = minf(felt, capped - whole)
		shrunk = felt * level_factor(3, focus) + (capped - whole - felt) * level_factor(4, distress)
	return (
		float(terms.get(Term.BODILY_NEED, 0.0))
		+ whole
		+ shrunk
		- float(terms.get(Term.EFFORT, 0.0))
		- float(terms.get(Term.DANGER, 0.0))
	)


static func rung_open(rung: int, reach: float) -> bool:
	return reach + COMPARISON_EPSILON >= RUNG_REACH[rung]


static func _unit(value: float) -> float:
	assert(is_finite(value), "Decision inputs must be finite")
	return clampf(value, 0.0, 1.0)
