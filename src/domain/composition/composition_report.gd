class_name CompositionReport
extends RefCounted

## What the composition vocabulary connects, worked out from the rules: read it to see
## what a new item does and what no item uses. Never authored, never read by the
## simulation. Areas are not checked for balance, only for being connected.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")
const StimulusDefinition = preload("res://src/domain/composition/stimulus_definition.gd")


## {edges: sorted "a -> b", notices: sorted text, reach: {"affordance:x" or "rule:x":
## object ids}, admitted: pairs of form and material}. Empty lists without composition.
static func analyse(registry) -> Dictionary:
	var catalogue = registry.composition
	var result := {"edges": [], "notices": [], "reach": {}, "admitted": 0}
	if catalogue == null:
		return result
	var edges := {}
	var pairs := {}
	var given := {}
	var fitted := {}
	for part in catalogue.possible_parts():
		var form := "form:%s" % part.form.id
		var material := "material:%s" % part.material.id.value
		pairs["%s|%s" % [form, material]] = true
		for affordance in catalogue.affordances():
			if affordance.quality_for(part.facts, part.size) > 0.0:
				given[affordance.id] = true
				edges["%s -> affordance:%s" % [form, affordance.id]] = true
				edges["%s -> affordance:%s" % [material, affordance.id]] = true
		for axis in catalogue.axes():
			if axis.applies_to(part.facts):
				edges["%s -> state:%s" % [material, axis.id]] = true
		for rule in catalogue.rules():
			if rule.fits(part.facts):
				fitted[rule.id] = true
				edges["%s -> rule:%s" % [material, rule.id]] = true
	var used := {}
	for rule in catalogue.rules():
		edges["stimulus:%s -> rule:%s" % [rule.stimulus, rule.id]] = true
		for use in rule.effects:
			used[use.effect] = true
			edges["rule:%s -> effect:%s" % [rule.id, use.effect]] = true
	var changed := {}
	var sent := {}
	for effect in catalogue.effects():
		if effect.axis_id() != &"":
			edges["effect:%s -> state:%s" % [effect.id, effect.axis_id()]] = true
			if used.has(effect.id):
				changed[effect.axis_id()] = true
		for emission in effect.emits:
			sent[emission.stimulus] = true
			edges["effect:%s -> stimulus:%s" % [effect.id, emission.stimulus]] = true
	for axis in catalogue.axes():
		for band in axis.band_ids():
			for emission in axis.emissions_of(band):
				sent[emission.stimulus] = true
				edges["state:%s -> stimulus:%s" % [axis.id, emission.stimulus]] = true
	for affordance in catalogue.affordances():
		for axis_id in affordance.blocked_by:
			edges["state:%s -> affordance:%s" % [axis_id, affordance.id]] = true
	for event in registry.event_definitions():
		for emission in event.emissions:
			sent[emission.stimulus] = true
			edges["event:%s -> stimulus:%s" % [event.id.value, emission.stimulus]] = true

	var notices: Array = []
	for affordance in catalogue.affordances():
		if not given.has(affordance.id):
			notices.append("affordance:%s: no form, material and size gives it" % affordance.id)
	for rule in catalogue.rules():
		if not fitted.has(rule.id):
			notices.append("rule:%s: no form, material and size fits it" % rule.id)
	for effect in catalogue.effects():
		if not used.has(effect.id):
			notices.append("effect:%s: no rule uses it%s" % [effect.id, "" if EffectDefinition.CARRIED_OUT.has(effect.operation) else " (operation %s is not carried out yet)" % effect.operation])
	for axis in catalogue.axes():
		if not changed.has(axis.id):
			notices.append("state:%s: no rule changes it" % axis.id)
	for stimulus in catalogue.stimuli():
		if not catalogue.rules().any(func(rule): return rule.stimulus == stimulus.id):
			notices.append("stimulus:%s: no rule reads it" % stimulus.id)
		if stimulus.unit == StimulusDefinition.ONCE and not sent.has(stimulus.id):
			notices.append("stimulus:%s: nothing sends it" % stimulus.id)
	for family in [["form", catalogue.forms().map(func(form): return form.id)], ["material", catalogue.materials().map(func(material): return material.id.value)]]:
		for id in family[1]:
			var label := "%s:%s" % [family[0], id]
			if not edges.keys().any(func(edge): return edge.begins_with(label + " ->")):
				notices.append("%s: no rule or affordance reads it" % label)

	var reach := {}
	for affordance in catalogue.affordances():
		reach["affordance:%s" % affordance.id] = []
	for rule in catalogue.rules():
		reach["rule:%s" % rule.id] = []
	for definition in registry.entity_definitions():
		if definition.composition == null:
			continue
		for name in definition.composition.capability_names():
			reach["affordance:%s" % name].append(String(definition.id.value))
		for stimulus_id in definition.composition.reactions:
			for reaction in definition.composition.reactions[stimulus_id]:
				reach["rule:%s" % reaction.rule.id].append(String(definition.id.value))
	result.edges = edges.keys()
	result.edges.sort()
	notices.sort()
	result.notices = notices
	result.reach = reach
	result.admitted = pairs.size()
	return result
