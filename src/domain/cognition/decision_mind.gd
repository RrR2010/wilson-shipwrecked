class_name DecisionMind
extends RefCounted

## Focus and reach, derived at each decision from plain inputs and never stored.
## `need_urgencies` maps need id to DriveState.urgency; `unsolved_needs` names the
## needs with no familiar solution; monotony and joy come from later systems.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")

var focus: float
var reach: float
var inputs: Dictionary


static func derive(
	need_urgencies: Dictionary,
	curiosity: float,
	monotony: float,
	unsolved_needs: Array,
	joy_shift: float = 0.0
):
	assert(is_finite(curiosity) and is_finite(monotony) and is_finite(joy_shift), "Mind inputs must be finite")
	var highest := 0.0
	var desperation := 0.0
	for need_id in need_urgencies:
		var need_pressure := Rules.pressure(float(need_urgencies[need_id]))
		if need_id != DriveState.STIMULATION:
			highest = maxf(highest, need_pressure)
		if unsolved_needs.has(need_id):
			desperation = maxf(desperation, need_pressure)
	var restlessness := maxf(
		clampf(float(need_urgencies.get(DriveState.STIMULATION, 0.0)), 0.0, 1.0),
		clampf(monotony, 0.0, 1.0)
	)
	var mind = new()
	mind.focus = highest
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
	}
	return mind


func to_dictionary() -> Dictionary:
	return {"focus": focus, "reach": reach, "inputs": inputs.duplicate(true)}
