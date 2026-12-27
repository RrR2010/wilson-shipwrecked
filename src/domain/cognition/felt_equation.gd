class_name FeltEquation
extends RefCounted

## The one place that works out what he feels from what his body felt, how much it
## surprised him and the state he is in (GUARDS_AND_CALIBRATION.md §11.20). Pure
## functions over a FeelingDefinition: they read no World truth and change nothing.

const BodyEffect = preload("res://src/domain/composition/body_effect.gd")

const GOOD: StringName = &"good"
const BAD: StringName = &"bad"
const SURPRISE: StringName = &"surprise"
## Fainter than this is no emotion.
const FAINT := 0.1
## What is felt in full only when it surprises keeps this much without it.
const USED_TO := 0.35


## How far the needs of his body press on him together, 0 to 1.
static func distress(table, needs: Array) -> float:
	var calm := 1.0
	for value in needs:
		calm *= 1.0 - table.distress_per_need * pow(clampf(value, 0.0, 1.0), table.need_curve)
	return 1.0 - calm


## How much more or less a good, a bad or a surprise moves him in this state.
static func gain(table, row: StringName, state: Dictionary) -> float:
	var total := 0.0
	for name in table.gain[row]:
		total += table.gain[row][name] * float(state.get(name, 0.0))
	return clampf(exp(total), table.gain_limits[0], table.gain_limits[1])


## `felt`: [{effect, amount, surprise}], one of each. `state`: his state by name, with
## `hot` from -1 (cold) to 1. `agent`: who did it, of the table's.
## Returns [{emotion, intensity}], the strongest first.
static func emotions(table, felt: Array, state: Dictionary, agent: StringName = &"self") -> Array:
	var facts := {&"pain": 0.0, &"disgust": 0.0, &"threat": 0.0, &"violation": 0.0, &"fall": 0.0, &"soothed": 0.0, &"eased": 0.0, &"loss": 0.0}
	var good := 0.0
	var bad := 0.0
	for one in felt:
		var s := clampf(one.surprise * gain(table, SURPRISE, state), 0.0, 1.0)
		var amount: float = absf(one.amount)
		var size: float = amount * table.size.get(one.effect, 0.0)
		var left: float = USED_TO + (1.0 - USED_TO) * s
		var is_good := false
		match one.effect:
			BodyEffect.HURT:
				facts[&"pain"] = clampf(size * left * 1.5, 0.0, 1.0)
				facts[&"threat"] = maxf(facts[&"threat"], facts[&"pain"] * s)
			BodyEffect.SICKEN:
				facts[&"disgust"] = maxf(facts[&"disgust"], size * left)
			BodyEffect.TASTE:
				is_good = one.amount > 0.0
				if not is_good:
					facts[&"disgust"] = minf(1.0, facts[&"disgust"] + amount * left)
			BodyEffect.WET:
				is_good = float(state.get(&"hot", 0.0)) > 0.0
				size *= 0.4 + 0.6 * absf(float(state.get(&"hot", 0.0)))
				facts[&"violation"] = maxf(facts[&"violation"], 0.5 * amount * s)
			BodyEffect.THROW_DOWN:
				facts[&"threat"] = maxf(facts[&"threat"], 0.3 * s)
				facts[&"violation"] = maxf(facts[&"violation"], minf(1.0, 2.0 * amount) * s)
				facts[&"fall"] = 1.0
			BodyEffect.STARTLE:
				facts[&"threat"] = maxf(facts[&"threat"], amount * s)
				facts[&"violation"] = maxf(facts[&"violation"], minf(1.0, 2.0 * amount) * s)
			BodyEffect.SOOTHE:
				is_good = true
				facts[&"soothed"] = maxf(facts[&"soothed"], size * left)
			BodyEffect.NEED:
				is_good = one.amount < 0.0
				if is_good:
					facts[&"eased"] = size * left
		var share: float = table.floor.get(one.effect, 0.0)
		size *= share + (1.0 - share) * s
		if is_good:
			good += size
		else:
			bad += size
	facts[GOOD] = _shown(table, good * gain(table, GOOD, state))
	facts[BAD] = _shown(table, bad * gain(table, BAD, state))
	var result: Array = []
	for id in table.emotions:
		var intensity := one_emotion(table, id, facts, state, agent)
		if intensity >= FAINT:
			result.append({"emotion": id, "intensity": intensity})
	result.sort_custom(func(a, b): return String(a.emotion) < String(b.emotion) if a.intensity == b.intensity else a.intensity > b.intensity)
	return result


## One emotion's base times its bracket of modifiers, 0 to 1.
static func one_emotion(table, id: StringName, facts: Dictionary, state: Dictionary, agent: StringName = &"self") -> float:
	var row: Dictionary = table.emotions[id]
	var bracket: float = row.base
	for name in row.by:
		bracket += row.by[name] * float(facts.get(name, state.get(name, 0.0)))
	return clampf(float(facts.get(row.of, 0.0)) * (table.agent[agent] if row.times != &"" else 1.0) * bracket, 0.0, 1.0)


static func _shown(table, total: float) -> float:
	return 1.0 - exp(-table.saturation * maxf(0.0, total))
