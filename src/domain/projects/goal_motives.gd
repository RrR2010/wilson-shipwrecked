class_name GoalMotives
extends RefCounted

## What the work under way still asks of him, as motives for the backward planner
## (GUARDS_AND_CALIBRATION.md §11.10): one for each open slot of the stage he works on,
## and for each what fills it. Pure reads of his project records, beliefs and needs;
## nothing is stored. A shelved work wants nothing; of one shelved as blocked it is only
## asked whether it still is. Without a work, a dream taken up asks for what it requires.

const Motive = preload("res://src/domain/cognition/motive.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const Dreams = preload("res://src/domain/projects/dream_service.gd")
const GoalDefinition = preload("res://src/domain/projects/goal_definition.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")

## Hope about what he does not know, for what he has taken up (standing decision).
const INSISTENCE := 0.5


## {"goals": [Motive], "asides": the same of blocked works, without pressure, "fills":
## {condition: {action, site, asked, feature, fitted, failed}, or {gathers: whether a
## thing counts}}, "site": the site of the work or null, "shut": [sites of blocked works],
## "answers": the need it serves, "slots_left": how many slots of it stand open}. `asked` is
## what the slot requires of a part; where he only guesses, `feature` is the cue instead.
static func of(projects, content, ideas, drives, believed) -> Dictionary:
	var result := {"goals": [], "asides": [], "fills": {}, "site": null, "shut": [], "answers": &"", "slots_left": 0}
	for instance in projects.instances():
		if instance.blocked and instance.lifecycle == ProjectInstance.Lifecycle.PAUSED and instance.subject_bindings.has(Progress.SITE_ROLE):
			result.shut.append(instance.subject_bindings.get_subject(Progress.SITE_ROLE))
			result.asides.append_array(_of_work(instance, content, ideas, drives, believed, result).map(
				func(motive): return Motive.new(motive.condition, 0.0, motive.band, motive.source, motive.insistence)))
	var work = Progress.active_instance(projects, content)
	if work != null:
		if work.subject_bindings.has(Progress.SITE_ROLE):
			result.site = work.subject_bindings.get_subject(Progress.SITE_ROLE)
			result.slots_left = 0
			result.goals = _of_work(work, content, ideas, drives, believed, result)
		return result
	result.answers = &""
	result.slots_left = 0
	for dream in Dreams.dreams(projects, content):
		if dream.is_active():
			result.goals = of_dream(dream, content, believed, result.fills)
	return result


## What the dream requires and he has not had in his hands yet; adds to `fills`.
static func of_dream(instance, content, believed, fills: Dictionary) -> Array:
	var result: Array = []
	for requirement in Dreams.definition_of(instance, content).requires:
		var had: int = Dreams.had(instance, requirement)
		var pressure := Rules.goal_pressure(instance.interest, float(had) / requirement["count"], 0.0, instance.idle_seconds)
		if had >= requirement["count"] or pressure <= 0.0:
			continue
		var condition := Motive.condition_of(Motive.FILLED, "%s/%s" % [instance.id.value, requirement["id"]])
		result.append(_motive(condition, pressure))
		fills[condition] = {"gathers": func(subject) -> bool:
			var kind: StringName = believed.kind_of(subject)
			return kind != &"" and not instance.met.has(Dreams.counted(requirement, subject)) \
				and GoalDefinition.fits(requirement, content.get_entity_definition(DomainId.entity_type(kind)))}
	return result


## {work id: whether every way he knows has failed him} for these motives.
static func blocked_works(motives: Array, blocked: Array) -> Dictionary:
	var result := {}
	for motive in motives:
		var work := StringName(String(motive.condition).get_slice(":", 1).get_slice("/", 0))
		result[work] = result.get(work, true) and blocked.has(motive.condition)
	return result


static func _motive(condition: StringName, pressure: float):
	return Motive.new(condition, pressure, NeedSet.term_band(Rules.TERM_NAMES[Rules.Term.GOAL]), Motive.GOAL, INSISTENCE)


static func _of_work(instance, content, ideas, drives, believed, result: Dictionary) -> Array:
	var goals: Array = []
	var site = instance.subject_bindings.get_subject(Progress.SITE_ROLE)
	var definition = content.site_project_definitions().filter(func(one): return one.id.equals(instance.definition_id))[0]
	var stage: Array = Progress.open_stage(definition, site, believed)
	if stage.is_empty():
		return goals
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
			goals.append(_motive(condition, pressure))
		result.fills[condition] = {
			"action": resolution.action_id.value, "site": site,
			"asked": assembly.get_slot(slot_id).accepted_component_predicate, "feature": ideas.guess_for(definition, slot_id),
			"fitted": StringName(assembly.install["fitted"]), "failed": StringName(assembly.install["failed"]),
		}
	return goals
