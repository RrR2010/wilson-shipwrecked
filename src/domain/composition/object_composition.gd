class_name ObjectComposition
extends RefCounted

## What follows from the parts of one authored object, worked out once at load:
## weight, capabilities with how well it has each, the states it can be in and what
## each stimulus does to it. It is rebuilt from content, never saved.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")

## How much of the room a part takes is empty, for a fully hollow and a fully thin
## one, and the least of it that is there.
const HOLLOW_SHARE := 0.8
const THIN_SHARE := 0.6
const LEAST_SOLID := 0.1
## A thick part bends by this share of what its material allows; a thin one by all.
const THICK_BEND := 0.4
## A part is rigid when it bends less than this and is at least this hard.
const RIGID_BELOW := 0.35
const RIGID_HARDNESS := 0.3
## A number read from the parts, like any property: how easily the thing falls off what
## it is balanced on, from 0 to 1.
const UNSTEADINESS: StringName = &"unsteadiness"
const LEAST_UNSTEADY := 0.1
const ROLL_UNSTEADY := 0.75
const LONG_UNSTEADY := 0.3
const FLAT_STEADIES := 0.1

var parts: Array
var weight := 0.0
var axes: Array = []
## What it strikes the eye as: ids of looks, in order.
var looks: Array = []
## Capabilities its looks are a sign of inside it, in order.
var hints: Array = []
## stimulus id -> [{rule, effects: [{effect, axis, values, results}], against: float,
## fits: the parts it applies to, weakest: of those, the one that gives first,
## turns: the thing is not what it was after it}], the most specific rule first. `results` is what the thing turns into (PieceBook).
var reactions: Dictionary = {}
var _qualities: Dictionary = {}
## capability name -> {axis: {band id: true}}
var _blocks: Dictionary = {}
var _capacities: Dictionary = {}


func _init(p_parts: Array, catalogue) -> void:
	parts = p_parts
	for part in parts:
		weight += part.material.traits[&"density"] * part.volume() * _solid_share(part.form.traits)
	for affordance in catalogue.affordances():
		var best := 0.0
		for part in parts:
			if part.is_free():
				best = maxf(best, affordance.quality_for(_facts(part), part.size))
		if best > 0.0:
			_qualities[affordance.id] = best
	var exposed: Array = parts.filter(func(part): return part.is_exposed())
	for look in catalogue.looks():
		if exposed.any(func(part): return look.shown_by(_facts(part))):
			if look.hints.is_empty():
				looks.append(look.id)
			for name in look.hints:
				if not hints.has(name):
					hints.append(name)
	for axis in catalogue.axes():
		var held := 0.0
		var applies := false
		for part in exposed:
			if axis.applies_to(_facts(part)):
				applies = true
				held += part.volume() * (1.0 if axis.capacity_trait == &"" else part.material.traits[axis.capacity_trait])
		if applies:
			axes.append(axis)
			_capacities[axis.id] = held
	for affordance in catalogue.affordances():
		for axis in axes:
			if affordance.blocked_by.has(axis.id):
				_blocks.get_or_add(affordance.id, {})[axis] = affordance.blocked_by[axis.id]
	for rule in catalogue.rules():
		_react(rule, exposed.filter(func(part): return rule.fits(_facts(part))), catalogue)
	for stimulus_id in reactions:
		reactions[stimulus_id].sort_custom(func(a, b):
			return a.rule.specificity > b.rule.specificity if a.rule.specificity != b.rule.specificity else String(a.rule.id) < String(b.rule.id))


## What a condition can ask of a part. `whole_weight` is that of the object it is in:
## a blade is lifted with its handle.
static func facts_of(form, material, size: StringName, whole_weight: float, closed := false, joins := false) -> Dictionary:
	var volume: float = TraitSchema.VOLUMES[size]
	var bend: float = material.traits[&"flexibility"] * (THICK_BEND + (1.0 - THICK_BEND) * form.traits[&"thinness"])
	return {
		&"form": form.traits.merged({&"id": form.id, &"family": form.family}).merged({&"mouth": &"none"} if closed else {}, true),
		&"material": material_facts(material),
		&"size": {&"rank": float(TraitSchema.SIZES.find(size))},
		&"derived": {
			# An edge or a point cuts only as far as what it is made of is hard.
			&"sharp": maxf(form.traits[&"edge"], form.traits[&"point"]) * material.traits[&"hardness"],
			&"weight": whole_weight, &"volume": volume, &"bend": bend, &"joins": joins,
			&"rigid": bend < RIGID_BELOW and material.traits[&"hardness"] >= RIGID_HARDNESS and not material.traits[&"granular"],
		},
	}


func _facts(part) -> Dictionary:
	return facts_of(part.form, part.material, part.size, weight, part.closed, not part.joins.is_empty())


static func material_facts(material) -> Dictionary:
	return material.traits.merged({&"id": material.id.value, &"family": material.family})


static func lone_weight(form, material, size: StringName) -> float:
	return material.traits[&"density"] * TraitSchema.VOLUMES[size] * _solid_share(form.traits)


static func _solid_share(form: Dictionary) -> float:
	var thin: float = 0.0 if form[&"axis"] == &"compact" else THIN_SHARE * form[&"thinness"]
	return maxf(LEAST_SOLID, 1.0 - HOLLOW_SHARE * form[&"cavity"] - thin)


func capability_names() -> Array:
	var names: Array = _qualities.keys()
	names.sort_custom(func(a, b): return String(a) < String(b))
	return names


## 0 when the parts do not give it.
func quality_of(capability_name: StringName) -> float:
	return _qualities.get(capability_name, 0.0)


## A number the parts give under a property's name, or null when they give none such.
## What rolls hardly stays up, what is long sways, what is flat lies well, and what
## hangs limp stays where it is put.
func number(property_name: StringName) -> Variant:
	var main = main_part() if property_name == UNSTEADINESS else null
	if main == null:
		return null
	var form: Dictionary = main.form.traits
	if form[&"flatness"] < 0.9 and float(_facts(main)[&"derived"][&"bend"]) >= RIGID_BELOW:
		return LEAST_UNSTEADY * 0.5
	return clampf(LEAST_UNSTEADY + ROLL_UNSTEADY * form[&"roll"] + (LONG_UNSTEADY if form[&"axis"] == &"long" else 0.0) \
			- FLAT_STEADIES * form[&"flatness"], 0.0, 1.0)


## The part one sees first: the biggest on the outside, or the first of equals.
func main_part():
	var result = null
	for part in parts:
		if part.is_exposed() and (result == null or part.volume() > result.volume()):
			result = part
	return result


func has_axis(axis) -> bool:
	return _capacities.has(axis.id)


## Whether what is in it is shut in.
func is_closed() -> bool:
	return parts.any(func(part): return part.is_exposed() and part.closed)


## How much there is of its biggest part, in volumes of a small one: how far it reaches
## over another thing, or how much there is of it to cover.
func breadth() -> float:
	return parts.reduce(func(most, part): return maxf(most, part.volume()), 0.0)


## The share of what falls on it that it lets no further, going by its tightest part
## that is on the outside.
func tightness() -> float:
	return parts.reduce(func(most, part): return maxf(most, part.material.traits[&"watertight"]) if part.is_free() else most, 0.0)


## How much the thing holds when the state is full.
func capacity_of(axis) -> float:
	return _capacities[axis.id]


## Whether the band the entity is in now keeps it from doing this.
func blocks(capability_name: StringName, entity) -> bool:
	var held: Dictionary = _blocks.get(capability_name, {})
	for axis in held:
		if held[axis].has(axis.band_in(entity)):
			return true
	return false


## Whether what keeps it from doing this now is nothing these routes show: to someone
## with no others it seems able.
func seems_able(capability_name: StringName, entity, routes: Array) -> bool:
	var blocking: Array = _blocks.get(capability_name, {}).keys().filter(func(axis):
		return _blocks[capability_name][axis].has(axis.band_in(entity)))
	return not blocking.is_empty() and not blocking.any(func(axis): return axis.perceived_by.any(func(route): return routes.has(route)))


func _react(rule, receivers: Array, catalogue) -> void:
	if receivers.is_empty():
		return
	var effects: Array = []
	for use in rule.effects:
		var effect = catalogue.effect(use.effect)
		var axis = null if effect.axis_id() == &"" else catalogue.axis(effect.axis_id())
		# What cannot be in this state is not changed by it.
		if axis != null and not has_axis(axis):
			continue
		var values := {}
		for name in effect.parameters:
			values[name] = use.values.get(name, effect.parameters[name]["default"])
			if use.scaled_by != &"" and EffectDefinition.OPERATIONS[effect.operation][name] == TYPE_FLOAT:
				values[name] = float(values[name]) * _average(receivers, use.scaled_by)
		effects.append({"effect": effect, "axis": axis, "values": values, "results": []})
	if effects.is_empty() and rule.wilson.is_empty():
		return
	# A blow is measured against the weakest part it can reach.
	var against := INF
	var weakest = null
	for part in receivers:
		var bears: float = 0.0 if rule.against == &"" else part.material.traits[rule.against]
		if bears < against:
			against = bears
			weakest = part
	reactions.get_or_add(rule.stimulus, []).append({"rule": rule, "effects": effects, "against": against, "fits": receivers, "weakest": weakest,
		"turns": not effects.is_empty() and effects.back().effect.turns()})


func _average(receivers: Array, trait_name: StringName) -> float:
	var total := 0.0
	var volume := 0.0
	for part in receivers:
		total += part.material.traits[trait_name] * part.volume()
		volume += part.volume()
	return total / volume
