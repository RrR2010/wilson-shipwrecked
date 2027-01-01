class_name StartingKnowledge
extends RefCounted

## What the records of a scenario and a profile (KnowledgeRecordLoader shape) mean
## when a run begins: what is wrong with them against the content, and the hunches
## they seed. Every fresh-run bootstrap goes through here.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")


## General knowledge may only name authored actions, their roles, the run's needs
## and authored properties. Intuitions about one act and need may not add up to
## what he would count on. Empty when the records are admissible.
static func problems(knowledge: Array, content) -> Array[String]:
	var diagnostics: Array[String] = []
	for known in knowledge:
		var action = content.get_action_definition(DomainId.action(known["action"]))
		if known.get("brings_down", false):
			if action == null:
				diagnostics.append("Knowledge of what an act brings down names no authored action: %s" % known["action"])
			continue
		if known.get("gives", &"") != &"":
			if action == null or not content.knows_capability(known["gives"]):
				diagnostics.append("Knowledge of what an act gives names no authored action or capability: %s %s" % [known["action"], known["gives"]])
			continue
		if known.get("quality", &"") != &"":
			if action == null or not action.roles.has(known["role"]) or content.composition == null or content.composition.quality(known["quality"]) == null:
				diagnostics.append("Knowledge of harm names no authored action, role or quality: %s %s %s" % [known["action"], known["role"], known["quality"]])
			continue
		if action == null or not content.need_set().has(known["need"]) \
				or (known["role"] != &"" and not action.roles.has(known["role"])):
			diagnostics.append("Knowledge names no authored action, role or need: %s %s %s" % [known["action"], known["role"], known["need"]])
		elif known["property"] != &"" and not _is_feature(known["property"], known["value"], content):
			diagnostics.append("Knowledge names no feature he could perceive: %s=%s" % [known["property"], known["value"]])
		elif known["capability"] != &"" and not content.knows_capability(known["capability"]):
			diagnostics.append("Knowledge names an unknown capability: %s" % known["capability"])
	if diagnostics.is_empty():
		diagnostics = _counted_on_intuitions(knowledge, content)
	return diagnostics


## Starting knowledge as hunches. A capability the act already requires is what
## the act itself stands for.
static func hunches(knowledge: Array, content) -> Array:
	return knowledge.map(func(known):
		if known.get("brings_down", false):
			return {"action": known["action"], "effect": ExperienceLedger.BRINGS_DOWN, "cue": "act", "weight": known["confidence"], "size": 0.0}
		if known.get("gives", &"") != &"":
			return {"action": known["action"], "effect": ExperienceLedger.GIVES + String(known["gives"]), "cue": "act", "weight": known["confidence"], "size": 0.0}
		if known.get("quality", &"") != &"":
			return {
				"action": known["action"], "effect": ExperienceLedger.HURTS,
				"cue": FeatureCues.label(known["role"], content.composition.quality(known["quality"]).property_id.value),
				"weight": known["confidence"], "size": known["expected_relief"],
			}
		var action = content.get_action_definition(DomainId.action(known["action"]))
		var cue := "act"
		if known["property"] != &"":
			cue = "%s=%s" % [FeatureCues.label(known["role"], known["property"]), known["value"]]
		elif known["role"] != &"":
			var label := FeatureCues.label(known["role"], known["capability"])
			if not FeatureCues.required_labels(action.requirements).has(label):
				cue = label
		return {
			"action": known["action"], "effect": ExperienceLedger.FEELS + String(known["need"]), "cue": cue,
			"weight": known["confidence"], "size": known["expected_relief"],
		}
	)


## A symbol property takes any symbol; a number one of the bands of its range.
static func _is_feature(property: StringName, value: String, content) -> bool:
	var definition = content.get_property_definition(DomainId.property(property))
	if definition == null or definition.value_family == PropertyDefinition.ValueFamily.BOOLEAN:
		return false
	if definition.value_family == PropertyDefinition.ValueFamily.NUMBER:
		return definition.min_value != null and definition.max_value != null and FeatureCues.BANDS.has(value)
	return true


## A weak record only inclines him to try, also when several of them meet in one
## thing (ExperienceCandidateSource.FAMILIAR_HUNCH).
static func _counted_on_intuitions(knowledge: Array, content) -> Array[String]:
	var lines := {}
	for hunch in hunches(knowledge.filter(func(known): return known["confidence"] < ExperienceCandidateSource.FAMILIAR_HUNCH), content):
		var line := "%s|%s" % [hunch["action"], hunch["effect"]]
		if not lines.has(line):
			lines[line] = {}
		lines[line][hunch["cue"]] = maxf(hunch["weight"], lines[line].get(hunch["cue"], 0.0))
	var diagnostics: Array[String] = []
	for line in lines:
		var total: float = lines[line].values().reduce(func(sum, weight): return sum + weight, 0.0)
		if total >= ExperienceCandidateSource.FAMILIAR_HUNCH:
			diagnostics.append("Intuitions add up to what he would count on (%s): %s" % [total, line])
	return diagnostics
