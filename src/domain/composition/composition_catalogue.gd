class_name CompositionCatalogue
extends RefCounted

## The vocabulary objects are composed from: forms, materials with traits, states,
## affordances, stimuli, effects and the rules between them. Content without a
## "composition" section has none. Filled at load and only read afterwards.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const ObjectComposition = preload("res://src/domain/composition/object_composition.gd")
const StimulusDefinition = preload("res://src/domain/composition/stimulus_definition.gd")
const PieceBook = preload("res://src/domain/composition/piece_book.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")

const FORMS: StringName = &"forms"
const AXES: StringName = &"state_axes"
const AFFORDANCES: StringName = &"affordances"
const STIMULI: StringName = &"stimuli"
const EFFECTS: StringName = &"effects"
const RULES: StringName = &"rules"
const QUALITIES: StringName = &"qualities"
const LOOKS: StringName = &"looks"
## In the order they may refer to each other.
const FAMILIES: Array[StringName] = [FORMS, QUALITIES, STIMULI, AXES, AFFORDANCES, LOOKS, EFFECTS, RULES]

## family -> {id: definition}
var _items: Dictionary = {}
## family -> definitions in id order
var _sorted: Dictionary = {}
## Names the weather and the protection rules of a pack may use for these stimuli,
## whether or not this pack has them: {name: true}.
var weather_conditions: Dictionary = {}
var protections: Dictionary = {}
## MaterialDefinition with traits, by id name.
var _materials: Dictionary = {}
## possible_parts() once worked out; cleared when a form or a material is added.
var _possible: Array = []


func _init() -> void:
	for family in FAMILIES:
		_items[family] = {}


## False when the id is taken.
func add(family: StringName, definition) -> bool:
	if _items[family].has(definition.id):
		return false
	_items[family][definition.id] = definition
	_sorted.erase(family)
	_possible = []
	return true


func add_material(material) -> void:
	_materials[material.id.value] = material
	_possible = []


func form(id: StringName):
	return _items[FORMS].get(id)


func material(id: StringName):
	return _materials.get(id)


func axis(id: StringName):
	return _items[AXES].get(id)


func quality(id: StringName):
	return _items[QUALITIES].get(id)


func qualities() -> Array:
	return _in_order(QUALITIES)


func stimulus(id: StringName):
	return _items[STIMULI].get(id)


func effect(id: StringName):
	return _items[EFFECTS].get(id)


func affordance(id: StringName):
	return _items[AFFORDANCES].get(id)


func forms() -> Array:
	return _in_order(FORMS)


func axes() -> Array:
	return _in_order(AXES)


func affordances() -> Array:
	return _in_order(AFFORDANCES)


func looks() -> Array:
	return _in_order(LOOKS)


func look(id: StringName):
	return _items[LOOKS].get(id)


func stimuli() -> Array:
	return _in_order(STIMULI)


func effects() -> Array:
	return _in_order(EFFECTS)


func rules() -> Array:
	return _in_order(RULES)


func materials() -> Array:
	var result: Array = _materials.values()
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


func _in_order(family: StringName) -> Array:
	if not _sorted.has(family):
		var result: Array = _items[family].values()
		result.sort_custom(func(a, b): return String(a.id) < String(b.id))
		_sorted[family] = result
	return _sorted[family]


## The state a property is the number or the band of, or null.
func axis_of_property(property_id):
	for axis_definition in axes():
		if axis_definition.property_id.equals(property_id) or axis_definition.band_property_id.equals(property_id):
			return axis_definition
	return null


## Every form, material and size that can be one part, open and closed, as facts.
func possible_parts() -> Array:
	if not _possible.is_empty():
		return _possible
	var result: Array = []
	for form_definition in forms():
		for material_definition in materials():
			if not form_definition.admits(ObjectComposition.material_facts(material_definition)):
				continue
			for size in TraitSchema.SIZES:
				for closed in ([false, true] if form_definition.is_hollow() else [false]):
					result.append({"form": form_definition, "material": material_definition, "size": size, "facts": ObjectComposition.facts_of(
						form_definition, material_definition, size, ObjectComposition.lone_weight(form_definition, material_definition, size), closed)})
	_possible = result
	return result


## What is wrong between the items, or "". Each item alone was checked before.
func problem() -> String:
	var unmet := _condition_problem()
	if unmet != "":
		return unmet
	for affordance_definition in affordances():
		var found := _band_problem(affordance_definition.blocked_by)
		if found != "":
			return "affordance %s: blocked_by: %s" % [affordance_definition.id, found]
	for axis_definition in axes():
		for band in axis_definition.band_ids():
			var found := _emission_problem(axis_definition.emissions_of(band))
			for given in axis_definition.given_off(band):
				var sent = stimulus(given.stimulus)
				if sent == null or sent.channel != StimulusDefinition.AREA:
					found = "gives off %s, which is no stimulus of channel %s" % [given.stimulus, StimulusDefinition.AREA]
				for name in given.qualities:
					if quality(name) == null:
						found = "unknown quality %s" % name
			if found != "":
				return "state %s: %s" % [axis_definition.id, found]
	for effect_definition in effects():
		var found := _emission_problem(effect_definition.emits)
		if found == "" and effect_definition.axis_id() != &"" and axis(effect_definition.axis_id()) == null:
			found = "unknown state %s" % effect_definition.axis_id()
		if found != "":
			return "effect %s: %s" % [effect_definition.id, found]
	for rule in rules():
		var found := _rule_problem(rule)
		if found != "":
			return "rule %s: %s" % [rule.id, found]
	var tie := _tie_problem()
	return tie if tie != "" else _loop_problem()


## A condition must name what there is, and something must be able to meet that of a
## rule. An affordance or a state nothing has yet is only noticed (CompositionReport).
func _condition_problem() -> String:
	var asked: Array = []
	for form_definition in forms():
		for need in form_definition.requires_material:
			asked.append(["form %s: requires_material" % form_definition.id, need, false])
	for axis_definition in axes():
		asked.append(["state %s: applies_when" % axis_definition.id, axis_definition.applies_when(), false])
	for affordance_definition in affordances():
		for way in affordance_definition.when:
			asked.append(["affordance %s: when" % affordance_definition.id, way, false])
	for look_definition in looks():
		for way in look_definition.when:
			asked.append(["look %s: when" % look_definition.id, way, true])
	for rule in rules():
		if rule.condition() != null:
			asked.append(["rule %s: receiver" % rule.id, rule.condition(), true])
	for item in asked:
		var unknown: String = item[1].unknown_name(self)
		if unknown != "":
			return "%s: %s" % [item[0], unknown]
	var possible := possible_parts()
	for item in asked:
		if item[2] and not possible.any(func(part): return item[1].could_hold(part.facts)):
			return "%s: nothing can meet it, in any form, material and size" % item[0]
	return ""


func _band_problem(states: Dictionary) -> String:
	for axis_id in states:
		if axis(axis_id) == null:
			return "unknown state %s" % axis_id
		for band in states[axis_id]:
			if not axis(axis_id).band_ids().has(band):
				return "state %s has no band %s" % [axis_id, band]
	return ""


func _emission_problem(emissions: Array) -> String:
	for emission in emissions:
		var sent = stimulus(emission.stimulus)
		if sent == null:
			return "unknown stimulus %s" % emission.stimulus
		if sent.unit != StimulusDefinition.ONCE:
			return "emits %s, which is not a stimulus given %s" % [sent.id, StimulusDefinition.ONCE]
	return ""


func _rule_problem(rule) -> String:
	var received = stimulus(rule.stimulus)
	if received == null:
		return "unknown stimulus %s" % rule.stimulus
	if received.channel == StimulusDefinition.AREA:
		return "nothing carries a stimulus of channel %s yet" % received.channel
	var lasting: bool = received.unit == StimulusDefinition.PER_SECOND
	if lasting and (not rule.wilson.is_empty() or rule.chance < 1.0 or rule.rare != null):
		return "%s lasts, so nobody feels it and nothing is drawn" % received.id
	if lasting and rule.against != &"":
		return "compare measures a blow, and %s lasts" % received.id
	var found := _band_problem(rule.state)
	if found != "":
		return found
	for index in rule.effects.size():
		var use: Dictionary = rule.effects[index]
		var used = effect(use.effect)
		if used == null:
			return "unknown effect %s" % use.effect
		if used.turns() and index < rule.effects.size() - 1:
			return "effect %s leaves nothing for the effects after it" % used.id
		if not EffectDefinition.CARRIED_OUT.has(used.operation):
			return "effect %s needs the operation %s, which nothing carries out yet" % [used.id, used.operation]
		var fitting: Array = EffectDefinition.CARRIED_OUT.filter(func(operation): return operation != EffectDefinition.TRANSFER)
		if lasting:
			fitting = [EffectDefinition.CHANGE_STATE if received.channel == StimulusDefinition.EXPOSURE else EffectDefinition.TRANSFER]
		if not fitting.has(used.operation):
			return "operation %s of effect %s does not suit the stimulus %s" % [used.operation, used.id, received.id]
		if lasting and (used.event != &"" or not used.emits.is_empty()):
			return "effect %s leaves an event or emits, and %s lasts: only the state shows" % [used.id, received.id]
		found = _turning_problem(rule, used)
		if found != "":
			return found
		for name in use.values:
			var parameter = used.parameters.get(name)
			if parameter == null:
				return "effect %s has no parameter %s" % [used.id, name]
			if EffectDefinition.OPERATIONS[used.operation][name] != TYPE_FLOAT:
				return "parameter %s of effect %s is not for a rule to change" % [name, used.id]
			if not TraitSchema.is_number(use.values[name]) or float(use.values[name]) < float(parameter["min"]) or float(use.values[name]) > float(parameter["max"]):
				return "parameter %s of effect %s is out of its bounds: %s" % [name, used.id, use.values[name]]
	return ""


## A rule that breaks a thing or makes it something else must be able to, for whatever
## it fits.
func _turning_problem(rule, used) -> String:
	if used.operation != EffectDefinition.SPLIT and used.operation != EffectDefinition.BECOME:
		return ""
	for parameter in [&"piece_form", &"bits_form", &"form"]:
		if used.parameters.has(parameter) and used.name_of(parameter) != EffectDefinition.SAME and form(used.name_of(parameter)) == null:
			return "effect %s: unknown form %s" % [used.id, used.name_of(parameter)]
	if used.operation == EffectDefinition.SPLIT and (used.name_of(&"bits_form") == EffectDefinition.SAME or form(used.name_of(&"bits_form")).traits[&"axis"] != PieceBook.LOOSE):
		return "effect %s: bits_form must be a form that is loose" % used.id
	if used.operation == EffectDefinition.BECOME and used.name_of(&"material") != EffectDefinition.SAME and material(used.name_of(&"material")) == null:
		return "effect %s: unknown material %s" % [used.id, used.name_of(&"material")]
	for part in possible_parts():
		if not rule.fits(part.facts):
			continue
		if used.operation == EffectDefinition.SPLIT and part.form.traits[&"axis"] == PieceBook.LOOSE:
			return "effect %s splits a %s of %s, which is loose already" % [used.id, part.form.id, part.material.id.value]
		var made: Dictionary = PieceBook.turned(part, used, self)
		if not made.form.admits(ObjectComposition.material_facts(made.material)):
			return "effect %s: %s cannot take the form %s" % [used.id, made.material.id.value, made.form.id]
	return ""


## Two rules of a group that fit one part equally closely leave the winner to chance.
func _tie_problem() -> String:
	var possible: Array = []
	var list := rules()
	for index in range(list.size()):
		for other in list.slice(index + 1):
			var rule = list[index]
			if rule.group == &"" or rule.group != other.group or rule.stimulus != other.stimulus \
					or rule.specificity != other.specificity or not rule.may_meet(other):
				continue
			if possible.is_empty():
				possible = possible_parts()
			for part in possible:
				if rule.fits(part.facts) and other.fits(part.facts):
					return "rules %s and %s of group %s tie on a %s of %s" % [rule.id, other.id, rule.group, part.form.id, part.material.id.value]
	return ""


## A chain must end: no stimulus may lead back to itself unless a thing is used up
## on the way.
func _loop_problem() -> String:
	var leads: Dictionary = {}
	for rule in rules():
		for use in rule.effects:
			var used = effect(use.effect)
			if EffectDefinition.CONSUMING.has(used.operation):
				continue
			var sent: Array = used.emits.duplicate()
			if used.axis_id() != &"":
				var changed = axis(used.axis_id())
				for band in changed.band_ids():
					sent.append_array(changed.emissions_of(band))
			for emission in sent:
				leads.get_or_add(rule.stimulus, {})[emission.stimulus] = true
	for start in leads:
		var pending: Array = leads[start].keys()
		var seen := {}
		while not pending.is_empty():
			var next = pending.pop_back()
			if next == start:
				return "stimulus %s leads back to itself and nothing is used up" % start
			if not seen.has(next):
				seen[next] = true
				pending.append_array(leads.get(next, {}).keys())
	return ""
