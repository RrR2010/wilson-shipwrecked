class_name GoalMotives
extends RefCounted

## What the work under way still asks of him, as motives for the backward planner
## (GUARDS_AND_CALIBRATION.md §11.10): one for each open slot of the stage he works on,
## and for each what fills it. Pure reads of his project records, beliefs and needs;
## nothing is stored. A shelved work wants nothing.

const Motive = preload("res://src/domain/cognition/motive.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")

## Hope about what he does not know, for what he has taken up (standing decision).
const INSISTENCE := 0.5


## {"goals": [Motive], "fills": {condition: {action, site, asked, feature, fitted,
## failed}}, "site": the site of the work or null,
## "answers": the need it serves, "slots_left": how many slots of it stand open}. `asked` is what the slot requires of
## a part; where he only guesses, `feature` is the cue he goes by instead.
static func of(projects, content, ideas, drives, believed) -> Dictionary:
	var result := {"goals": [], "fills": {}, "site": null, "answers": &"", "slots_left": 0}
	var instance = Progress.active_instance(projects, content)
	if instance == null or not instance.subject_bindings.has(Progress.SITE_ROLE):
		return result
	var site = instance.subject_bindings.get_subject(Progress.SITE_ROLE)
	result.site = site
	var definition = content.site_project_definitions().filter(func(one): return one.id.equals(instance.definition_id))[0]
	var stage: Array = Progress.open_stage(definition, site, believed)
	if stage.is_empty():
		return result
	result.answers = definition.serves
	for each in definition.stages:
		result.slots_left += each.filter(func(slot_id): return believed.slot_filled(site, slot_id.value) != true).size()
	var assembly = content.get_assembly_definition(definition.assembly_id)
	var done: int = stage.filter(func(slot_id): return believed.slot_filled(site, slot_id.value) == true).size()
	var lack: float = drives.pressure(definition.serves) if definition.serves != &"" and drives.has_need(definition.serves) else 0.0
	var pressure := Rules.goal_pressure(instance.interest, float(done) / stage.size(), lack, instance.idle_seconds)
	var asked := {}  # action id -> true: two slots filled by one act are one thing to want
	for slot_id in stage:
		if believed.slot_filled(site, slot_id.value) != false:
			continue
		var resolution = content.get_action_resolution_definition(
				StringName("install/%s/%s/add" % [assembly.id.value, slot_id.value]))
		if resolution == null or asked.has(resolution.action_id.value):
			continue
		asked[resolution.action_id.value] = true
		var condition := Motive.condition_of(Motive.FILLED, "%s/%s" % [instance.id.value, slot_id.value])
		if pressure > 0.0:
			result.goals.append(Motive.new(condition, pressure, NeedSet.term_band(Rules.TERM_NAMES[Rules.Term.GOAL]), Motive.GOAL, INSISTENCE))
		result.fills[condition] = {
			"action": resolution.action_id.value, "site": site,
			"asked": assembly.get_slot(slot_id).accepted_component_predicate, "feature": ideas.guess_for(definition, slot_id),
			"fitted": StringName(assembly.install["fitted"]), "failed": StringName(assembly.install["failed"]),
		}
	return result
