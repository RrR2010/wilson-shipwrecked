class_name SiteProjectCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## The work offer of the project system (DOMAIN_OPERATIONS.md §14): for the first
## stage with a slot he believes empty, "fetch a part that seems to serve, then install
## it at the site", one part per act. Without a site yet, an unlocked project offers the
## founding act. Where he only has an idea of a project, the parts offered are those
## showing what he guesses the slot needs. It reads Wilson's beliefs, hands, needs and ledger and the project
## records; it never reads World truth about other things and stores nothing.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const GoalMotives = preload("res://src/domain/projects/goal_motives.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_FILLERS_PER_SLOT := 4
const PART_ROLE := Progress.PART_ROLE
const SITE_TARGET_ROLE := Progress.SITE_TARGET_ROLE

var _projects
var _ledger
var _drives
var _content
var _random
var _body
var _planner
var _beliefs
var _self_state
var _actor_role: StringName
var _ideas
var _attention
## Null in the game; see ExperienceCandidateSource.memo. Here it also depends on
## the project records, which must not change while it is shared.
var memo = null


func _init(projects, beliefs, ledger, drives, content, self_state, random, ideas, body = null, actor_role: StringName = &"actor", attention = null) -> void:
	assert(projects != null and beliefs != null and ledger != null and drives != null, "SiteProjectCandidateSource requires Wilson's own state")
	assert(content != null and self_state != null and random != null, "SiteProjectCandidateSource requires content, self state and run random")
	_projects = projects
	_beliefs = beliefs
	_ledger = ledger
	_drives = drives
	_content = content
	_self_state = self_state
	_random = random
	assert(ideas != null, "SiteProjectCandidateSource requires the idea service")
	_ideas = ideas
	_body = body
	_attention = attention
	_actor_role = actor_role
	_planner = Planner.new(content, beliefs, self_state, actor_role)


func generate(_perception_result = null) -> Array:
	var believed = _believed()
	var result: Array = []
	for definition in _content.site_project_definitions():
		for instance in Progress.works_of(_projects, definition.id):
			if instance.lifecycle == ProjectInstance.Lifecycle.ABANDONED or not instance.subject_bindings.has(Progress.SITE_ROLE):
				continue
			var share := Rules.PAUSED_PROJECT_SHARE if instance.lifecycle == ProjectInstance.Lifecycle.PAUSED else 1.0
			# What the work under way is worth the planner thinks out from its open slots,
			# and a blocked one is worth nothing until there is another way.
			if instance.is_active() or instance.blocked:
				share = 0.0
			result.append_array(_work(definition, instance.subject_bindings.get_subject(Progress.SITE_ROLE), instance.interest, instance.idle_seconds, share, believed))
	# One active project: no second site is founded beside it.
	if Progress.active_instance(_projects, _content) != null:
		return result
	var founded := {}  # assembly key -> true: one definition speaks for a kind of site
	for definition in _ideas.available():
		var assembly_key = definition.assembly_id.key()
		if founded.has(assembly_key) or not _wants_one(definition):
			continue
		founded[assembly_key] = true
		result.append_array(_work(definition, null, 1.0, 0.0, 1.0, believed))
	return result


## What the work under way still asks for, for the backward planner.
func wanted() -> Dictionary:
	return GoalMotives.of(_projects, _content, _ideas, _drives, _believed())


## The first of a kind he may always think of; another only while what it answers is
## still lacking and none of them stands near him.
func _wants_one(definition) -> bool:
	if not Progress.may_start(_projects, definition.id):
		return false
	var standing: Array = Progress.works_of(_projects, definition.id).filter(
		func(instance): return instance.stands() and instance.subject_bindings.has(Progress.SITE_ROLE))
	if standing.is_empty():
		return true
	if _lack(definition) < Progress.ANOTHER_FROM:
		return false
	var from = _planner.own_point()
	return from != null and standing.all(func(instance):
		var last = _beliefs.location_entry(instance.subject_bindings.get_subject(Progress.SITE_ROLE))
		return last != null and last.point != null and from.distance_to(last.point) > Progress.ANOTHER_METRES)


## How much he lacks what it answers.
func _lack(definition) -> float:
	return _drives.pressure(definition.serves) if definition.serves != &"" and _drives.has_need(definition.serves) else 0.0


func _believed():
	if memo == null:
		return BelievedWorld.of(_beliefs)
	if not memo.has("believed"):
		memo["believed"] = BelievedWorld.of(_beliefs)
	return memo["believed"]


## The offers for one project; `site` is null before the first part stands.
func _work(definition, site, interest: float, idle: float, share: float, believed) -> Array:
	var assembly = _content.get_assembly_definition(definition.assembly_id)
	var stage: Array = Progress.open_stage(definition, site, believed)
	if stage.is_empty():
		return []
	var filled: int = stage.filter(func(slot_id): return _filled(site, slot_id, believed)).size()
	var pull := Rules.goal_pressure(interest, float(filled) / stage.size(), _lack(definition), idle) * share
	var missing: Array = assembly.slots.filter(func(slot): return not slot.optional and not _filled(site, slot.id, believed))
	var form := "found" if site == null else "add"
	var evaluator = Evaluator.new(believed, _self_state, _actor_role, _content.composition)
	var result: Array = []
	var offered := {}  # action id -> true: two slots of one act are one offer
	for slot_id in stage:
		if site != null and believed.slot_filled(site, slot_id.value) != false:
			continue
		var slot = assembly.get_slot(slot_id)
		var resolution = _content.get_action_resolution_definition(
			StringName("install/%s/%s/%s" % [assembly.id.value, slot_id.value, form]))
		if resolution == null or offered.has(resolution.action_id.value):
			continue
		offered[resolution.action_id.value] = true
		var action = _content.get_action_definition(resolution.action_id)
		var last: bool = missing.size() == 1 and missing[0] == slot
		var parts := _parts(definition, slot, site, evaluator, believed, _ideas.guess_for(definition, slot_id))
		for part in Planner.rotate(parts, MAX_FILLERS_PER_SLOT, _random.decision_number):
			var bindings = RoleBinding.new()
			bindings.bind(PART_ROLE, part)
			if site != null:
				bindings.bind(SITE_TARGET_ROLE, site)
			var steps = _plan(action, resolution, bindings, evaluator)
			if steps != null:
				result.append(_candidate(definition, resolution, bindings, steps, pull, last))
	return result


func _filled(site, slot_id, believed) -> bool:
	return site != null and believed.slot_filled(site, slot_id.value) == true


func _parts(definition, slot, site, evaluator, believed, guess: String) -> Array:
	if memo == null:
		return _parts_for(slot, site, evaluator, believed, guess)
	var key := "parts|%s|%s|%s|%s" % [definition.id.value, slot.id.value, "" if site == null else site.sort_key(), guess]
	if not memo.has(key):
		memo[key] = _parts_for(slot, site, evaluator, believed, guess)
	return memo[key]


func _plan(action, resolution, bindings, evaluator):
	if memo == null:
		return _planner.steps_for(action, resolution, bindings, evaluator)
	var key: String = "site_plan|%s|%s" % [resolution.definition_id, bindings.stable_key()]
	if not memo.has(key):
		memo[key] = _planner.steps_for(action, resolution, bindings, evaluator)
	return memo[key]


## Things he knows of that seem to serve the slot: not a site and not a part of one.
func _parts_for(slot, site, evaluator, believed, guess: String) -> Array:
	return _planner.at_hand(believed).filter(func(subject):
		return Progress.serves_slot(slot, subject, site, believed, evaluator, _content, guess))


func _candidate(definition, resolution, bindings, steps: Array, pull: float, last: bool):
	var reasons: Array = []
	# What did not hold several times lately draws him less, whatever the work is worth.
	if _attention != null:
		pull *= _attention.hope(resolution.action_id.value, bindings)
	if pull > 0.0:
		reasons.append(WorthReason.new(Rules.Term.GOAL, pull, &"project", definition.id.value))
	# The last essential part is one step from what the project is for.
	if last and definition.serves != &"" and _drives.has_need(definition.serves):
		var value: float = Rules.consequence_value(1.0, _lack(definition))
		if value > 0.0:
			var term: int = Rules.Term.BOREDOM_RELIEF if _content.need_set().boredom_ids().has(definition.serves) \
					else Rules.Term.BODILY_NEED
			reasons.append(WorthReason.new(term, value, &"consequence", definition.serves))
	var tiredness := Planner.tiredness(_drives, _body)
	var effort := Rules.effort_value(_planner.walk_distance(bindings, steps), steps.size() - 1, tiredness, _planner.full_distance())
	if effort > 0.0:
		reasons.append(WorthReason.new(Rules.Term.EFFORT, effort, &"effort", &"effort", {"fetches": steps.size() - 1}))
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, resolution.action_id.value), bindings, Rules.Rung.ROUTINE, reasons
	)
	candidate.steps = steps
	return candidate
