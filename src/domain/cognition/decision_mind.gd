class_name DecisionMind
extends RefCounted

## Focus and reach, derived at each decision from plain inputs and never stored.
## `need_urgencies` maps need id to DriveState.urgency; `unsolved_needs` names the
## needs with no familiar solution; monotony and joy come from later systems.
## `boredom_needs` comes from the run's NeedSet; null means the core set.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")

var focus: float
var reach: float
## The bodily needs that set focus and that he has never felt relieved.
var pressing_unsolved: Array = []
var inputs: Dictionary


static func derive(
	need_urgencies: Dictionary,
	curiosity: float,
	monotony: float,
	unsolved_needs: Array,
	joy_shift: float = 0.0,
	boredom_needs = null
):
	assert(is_finite(curiosity) and is_finite(monotony) and is_finite(joy_shift), "Mind inputs must be finite")
	var boredom: Array = boredom_needs if boredom_needs != null else NeedSet.core().boredom_ids()
	var highest := 0.0
	var desperation := 0.0
	var boredom_urgency := 0.0
	for need_id in need_urgencies:
		var need_pressure := Rules.pressure(float(need_urgencies[need_id]))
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
	for need_id in unsolved_needs:
		if highest > 0.0 and not boredom.has(need_id) and need_urgencies.has(need_id) \
				and Rules.pressure(float(need_urgencies[need_id])) >= highest:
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
	}
	return mind


func to_dictionary() -> Dictionary:
	return {"focus": focus, "reach": reach, "inputs": inputs.duplicate(true)}
