class_name DecisionMind
extends RefCounted

## Focus and reach, derived at each decision from plain inputs and never stored.
## `need_urgencies` maps need id to DriveState.urgency; `unsolved_needs` names the
## needs with no familiar solution; monotony and joy come from later systems.
## `boredom_needs` comes from the run's NeedSet; null means the core set.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

## Where a distressing emotion presses from.
const DISTRESS_BAND := 2

## The strongest pressure of any need but boredom.
var focus: float
var reach: float
## The strongest pressure of the body alone, and of distressing emotions.
var body_pressure: float
var distress: float
var _bands: Dictionary = {}
## band -> the strongest pressure of what is in it, on the bands above.
var _pressing: Dictionary = {}
## The bodily needs that set focus and that he has never felt relieved.
var pressing_unsolved: Array = []
var inputs: Dictionary
## What distance weighs: less for a bored mind, where content says so.
var effort_factor := 1.0


static func derive(
	need_urgencies: Dictionary,
	curiosity: float,
	monotony: float,
	unsolved_needs: Array,
	joy_shift: float = 0.0,
	boredom_needs = null,
	curves: Dictionary = {},
	p_distress: float = 0.0
):
	assert(is_finite(curiosity) and is_finite(monotony) and is_finite(joy_shift), "Mind inputs must be finite")
	var boredom: Array = boredom_needs if boredom_needs != null else NeedSet.core().boredom_ids()
	var shaped: Dictionary = curves if not curves.is_empty() else NeedSet.core().curves()
	var pressures := {}
	var body := 0.0
	var pressing := {}
	for need_id in need_urgencies:
		var curve: Dictionary = shaped.get(need_id, {"exponent": NeedDefinition.DEFAULT_EXPONENT, "band": 1})
		pressures[need_id] = pow(clampf(float(need_urgencies[need_id]), 0.0, 1.0), curve["exponent"])
		if curve["band"] == 1 and not boredom.has(need_id):
			body = maxf(body, pressures[need_id])
		pressing[curve["band"]] = maxf(pressing.get(curve["band"], 0.0), minf(pressures[need_id], curve.get("presses", 1.0)))
	var highest := 0.0
	var desperation := 0.0
	var boredom_urgency := 0.0
	for need_id in need_urgencies:
		var need_pressure: float = pressures[need_id]
		if boredom.has(need_id):
			boredom_urgency = maxf(boredom_urgency, float(need_urgencies[need_id]))
		else:
			highest = maxf(highest, need_pressure)
		if unsolved_needs.has(need_id):
			desperation = maxf(desperation, need_pressure)
	var restlessness := maxf(
		clampf(boredom_urgency, 0.0, 1.0),
		clampf(monotony, 0.0, 1.0)
	)
	var mind = new()
	mind.focus = highest
	mind.body_pressure = body
	mind.distress = clampf(p_distress, 0.0, 1.0)
	pressing[DISTRESS_BAND] = maxf(pressing.get(DISTRESS_BAND, 0.0), mind.distress)
	mind._pressing = pressing
	for need_id in shaped:
		mind._bands[need_id] = shaped[need_id]["band"]
	for need_id in unsolved_needs:
		if highest > 0.0 and not boredom.has(need_id) and need_urgencies.has(need_id) \
				and pressures[need_id] >= highest:
			mind.pressing_unsolved.append(need_id)
	mind.reach = clampf(
		maxf(
			clampf(curiosity, 0.0, 1.0) * (0.3 + 0.7 * restlessness),
			minf(Rules.DESPERATION_REACH_CAP, desperation)
		) + clampf(joy_shift, 0.0, Rules.JOY_SHIFT_CAP),
		0.0,
		1.0
	)
	mind.inputs = {
		"need_urgencies": need_urgencies.duplicate(),
		"curiosity": curiosity,
		"monotony": monotony,
		"unsolved_needs": unsolved_needs.duplicate(),
		"joy_shift": joy_shift,
		"curves": shaped.duplicate(true),
		"distress": mind.distress,
	}
	return mind


func discount_distance(share: float) -> void:
	effort_factor = 1.0 - clampf(share, 0.0, 1.0)
	inputs["effort_factor"] = effort_factor


## What a reason of this band weighs, with what presses below it.
func band_weight(band: int) -> float:
	var below := 0.0
	for pressing in _pressing:
		if pressing < band:
			below = maxf(below, _pressing[pressing])
	return Rules.band_weight(below)


## The band of one reason: its own, that of the need it is about, or its term's.
func band_of(reason) -> int:
	if reason.band > 0:
		return reason.band
	if reason.term in [Rules.Term.BODILY_NEED, Rules.Term.BOREDOM_RELIEF]:
		return _bands.get(reason.key, 1 if reason.term == Rules.Term.BODILY_NEED else 2)
	return NeedSet.term_band(Rules.TERM_NAMES[reason.term])


func danger_factor(danger: StringName) -> float:
	if danger == Rules.OUTING_DANGER:
		return 1.0 - Rules.OUTING_DAMPING * body_pressure
	return 1.0 - Rules.HARM_DAMPING * body_pressure


func to_dictionary() -> Dictionary:
	return {"focus": focus, "reach": reach, "inputs": inputs.duplicate(true)}
