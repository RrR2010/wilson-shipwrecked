class_name ProjectIdeaService
extends RefCounted

## The project idea (the project system proposal §5, GUARDS §11.13). Rarely, while he
## explores, a thing that could be part of a work makes him think of it. The idea opens
## the project without the interactions it requires; for each slot he guesses, from
## features he perceives, what a part must show, and may be wrong. Three failures with
## nothing staying up make it unworkable, until he comes to know the interactions
## himself. It mutates only the ProjectIdeaStore and reads his beliefs, ledger and
## needs and the project records.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const Ideas = preload("res://src/domain/cognition/project_idea_store.gd")
const ProjectUnlock = preload("res://src/domain/projects/project_unlock.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")

## GUARDS_AND_CALIBRATION.md §11.13
const CHANCE := 0.03
const WAIT_SECONDS := 600.0
const UNWORKABLE_FAILURES := 3
## An idea he does nothing about for this long is set aside.
const SET_ASIDE_SECONDS := 600.0

var _ideas
var _projects
var _beliefs
var _ledger
var _drives
var _content
var _self_state
var _random
var _curiosity: float
var _planner
var _actor_role: StringName
## Transient: what he explored this step.
var _moments: Dictionary = {}


func _init(ideas, projects, beliefs, ledger, drives, content, self_state, random, curiosity: float, actor_role: StringName = &"actor") -> void:
	assert(ideas != null and projects != null and beliefs != null and ledger != null and drives != null, "ProjectIdeaService requires Wilson's own state")
	assert(content != null and self_state != null and random != null, "ProjectIdeaService requires content, self state and run random")
	assert(is_finite(curiosity) and curiosity >= 0.0 and curiosity <= 1.0, "curiosity must be within [0,1]")
	_ideas = ideas
	_projects = projects
	_beliefs = beliefs
	_ledger = ledger
	_drives = drives
	_content = content
	_self_state = self_state
	_random = random
	_curiosity = curiosity
	_actor_role = actor_role
	_planner = Planner.new(content, beliefs, self_state, actor_role)


## What he explores in this step: a thing he sees for the first time and the
## participants of a lesson that was new to him. Call before he learns from the step,
## while what he has not seen is still unknown.
func notice(perception_result, recorded: Array) -> void:
	var believed = BelievedWorld.of(_beliefs)
	for item in perception_result.evidence:
		var claim = item.claim
		if claim.kind == EpistemicClaim.Kind.PROPERTY and claim.semantic_id.value == BelievedWorld.KIND_PROPERTY \
				and believed.kind_of(claim.subject) == &"":
			_moments[claim.subject.sort_key()] = claim.subject
	for entry in recorded:
		if entry["new"]:
			for role in entry["bindings"].role_names():
				var subject = entry["bindings"].get_subject(role)
				_moments[subject.sort_key()] = subject


## After he has learned from the step: the new idea, or null.
func consider():
	var keys: Array = _moments.keys()
	keys.sort()
	var moments: Array = keys.map(func(key): return _moments[key])
	_moments = {}
	if _ideas.wait > 0.0 or _ideas.open_idea() != null or moments.is_empty():
		return null
	var believed = BelievedWorld.of(_beliefs)
	var evaluator = Evaluator.new(believed, _self_state, _actor_role, _content.composition)
	for subject in moments:
		if believed.kind_of(subject) == &"":
			continue
		for definition in _content.site_project_definitions():
			if not _may_think_of(definition) or not _could_be_part(definition, subject, believed, evaluator) \
					or _random.unit("idea|%s|%s" % [definition.id.value, subject.sort_key()]) >= CHANCE * _curiosity:
				continue
			var idea = _born(definition, subject, believed, evaluator)
			if idea != null:
				return idea
	return null


## Time passes; returns the definitions of given-up ideas he has now learned about.
func advance(elapsed: float) -> Array:
	_ideas.wait = maxf(0.0, _ideas.wait - elapsed)
	var learned: Array = []
	for definition in _content.site_project_definitions():
		var idea = _ideas.get_idea(definition.id)
		if idea != null and idea.status == Ideas.Status.HYPOTHESIS:
			idea.untried = minf(SET_ASIDE_SECONDS, idea.untried + elapsed)
			if idea.untried >= SET_ASIDE_SECONDS:
				idea.status = Ideas.Status.SET_ASIDE
		if idea != null and idea.status == Ideas.Status.UNWORKABLE and _knows_how(definition) \
				and (definition.serves == &"" or _drives.has_felt(definition.serves)):
			idea.status = Ideas.Status.LEARNED
			learned.append(definition)
	return learned


## The projects open to him: unlocked by need, then those he has an idea of.
func available() -> Array:
	var definitions: Array = _content.site_project_definitions()
	var result: Array = ProjectUnlock.unlocked(definitions, _ledger, _drives)
	for definition in definitions:
		var idea = _ideas.get_idea(definition.id)
		if idea != null and not [Ideas.Status.UNWORKABLE, Ideas.Status.SET_ASIDE].has(idea.status) and not result.has(definition):
			result.append(definition)
	return result


func is_unworkable(definition_id) -> bool:
	var idea = _ideas.get_idea(definition_id)
	return idea != null and idea.status == Ideas.Status.UNWORKABLE


## The feature he thinks a part for that slot must show, or "" when he goes by the
## slot's real requirement: no idea, or he knows the interactions.
func guess_for(definition, slot_id) -> String:
	var idea = _ideas.get_idea(definition.id)
	return "" if idea == null or not _guessing(idea, definition) else idea.guesses.get(slot_id.value, "")


## His install visibly did not stay up: that guess changes, and may be the last.
## Returns the definitions that became unworkable.
func failed(action_id: StringName, event_id: StringName, part) -> Array:
	var given_up: Array = []
	for definition in _content.site_project_definitions():
		var idea = _ideas.get_idea(definition.id)
		if idea == null or not _guessing(idea, definition):
			continue
		var assembly = _content.get_assembly_definition(definition.assembly_id)
		var slots := _slots_of_act(assembly, action_id)
		if slots.is_empty() or StringName(assembly.install["failed"]) != event_id:
			continue
		idea.untried = 0.0
		if idea.status == Ideas.Status.HYPOTHESIS:
			idea.failures = mini(UNWORKABLE_FAILURES, idea.failures + 1)
			if idea.failures >= UNWORKABLE_FAILURES:
				idea.status = Ideas.Status.UNWORKABLE
				given_up.append(definition)
		_guess_again(idea, definition, slots, part)
	return given_up


## A part of his stayed up at a site of that assembly.
func succeeded(assembly_id) -> void:
	for definition in _content.site_project_definitions():
		var idea = _ideas.get_idea(definition.id)
		if idea != null and definition.assembly_id.equals(assembly_id):
			idea.failures = 0
			idea.untried = 0.0
			if idea.status == Ideas.Status.SET_ASIDE:
				idea.status = Ideas.Status.HYPOTHESIS


## A whole stage of it stands.
func prove(definition_id) -> void:
	var idea = _ideas.get_idea(definition_id)
	if idea != null and idea.status == Ideas.Status.HYPOTHESIS:
		idea.status = Ideas.Status.PROVEN


func _guessing(idea, definition) -> bool:
	return ([Ideas.Status.HYPOTHESIS, Ideas.Status.PROVEN, Ideas.Status.SET_ASIDE].has(idea.status)) and not _knows_how(definition)


func _knows_how(definition) -> bool:
	return definition.requires_known.all(
		func(required): return ProjectUnlock.knows(_ledger, required["action"], required["event"]))


## Each definition once, unless he had set it aside, and no idea about a kind of site
## another project speaks for.
func _may_think_of(definition) -> bool:
	var had = _ideas.get_idea(definition.id)
	if had != null:
		return had.status == Ideas.Status.SET_ASIDE
	return _content.site_project_definitions().all(func(other):
		return not other.assembly_id.equals(definition.assembly_id) \
			or (Progress.works_of(_projects, other.id).is_empty() \
				and ProjectUnlock.unlocked([other], _ledger, _drives).is_empty()))


func _could_be_part(definition, subject, believed, evaluator) -> bool:
	return _content.get_assembly_definition(definition.assembly_id).slots.any(
		func(slot): return Progress.serves_slot(slot, subject, null, believed, evaluator, _content))


func _born(definition, subject, believed, evaluator):
	var had = _ideas.get_idea(definition.id)
	if had != null:
		had.status = Ideas.Status.HYPOTHESIS
		had.untried = 0.0
		had.inspiration = subject
		_ideas.wait = WAIT_SECONDS
		return had
	var pool := _pool(definition, believed, evaluator)
	if pool.is_empty():
		return null
	var assembly = _content.get_assembly_definition(definition.assembly_id)
	var idea = Ideas.Idea.new(definition.id, subject)
	# What stands or falls is remembered per act, so slots of one act share a guess.
	var by_act := {}
	for slot in assembly.slots:
		var act: StringName = slot.install_actions.get("add", assembly.install["add"])
		if not by_act.has(act):
			by_act[act] = pool[_random.below("idea_guess|%s|%s" % [definition.id.value, act], pool.size())]
		idea.guesses[slot.id.value] = by_act[act]
	_ideas.add(idea)
	_ideas.wait = WAIT_SECONDS
	return idea


## Features of the things he knows that he could try as a part, sorted. What he must
## find in anything to take it in hand says nothing about whether it stays up.
func _pool(definition, believed, evaluator) -> Array:
	var assembly = _content.get_assembly_definition(definition.assembly_id)
	var resolution = _content.get_action_resolution_definition(
		StringName("install/%s/%s/found" % [assembly.id.value, assembly.slots[0].id.value]))
	var action = _content.get_action_definition(resolution.action_id)
	var plain := _gathering_labels()
	var found := {}
	for subject in _planner.at_hand(believed):
		var kind = _content.hosted_assembly(DomainId.entity_type(believed.kind_of(subject)))
		if believed.is_bound(subject) or (kind != null and kind.keeps_host):
			continue
		var bindings = RoleBinding.new()
		bindings.bind(Progress.PART_ROLE, subject)
		if _planner.steps_for(action, resolution, bindings, evaluator) == null:
			continue
		for cue in FeatureCues.labels(Progress.PART_ROLE, believed.features_of(subject), _content):
			if not plain.has(cue):
				found[cue] = true
	var result: Array = found.keys()
	result.sort()
	return result


## Part-role labels of what an act that puts a thing in his hand requires of it.
func _gathering_labels() -> Dictionary:
	var result := {}
	var in_hand: Array = RelationTypes.with_trait(RelationType.IN_HAND)
	for resolution in _content.action_resolution_definitions():
		var takes: bool = resolution.effects.any(func(effect):
			return effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.object_role == _actor_role \
				and in_hand.has(effect.semantic_id.value))
		if not takes:
			continue
		for required in FeatureCues.required_labels(_content.get_action_definition(resolution.action_id).requirements):
			result[FeatureCues.label(Progress.PART_ROLE, StringName(String(required).get_slice(".", 1)))] = true
	return result


func _slots_of_act(assembly, action_id: StringName) -> Array:
	return assembly.slots.filter(func(slot):
		return slot.install_actions.get("found", assembly.install["found"]) == action_id \
			or slot.install_actions.get("add", assembly.install["add"]) == action_id)


## Something he has not tried, and if possible nothing the failed part showed. With
## all tried he starts over.
func _guess_again(idea, definition, slots: Array, part) -> void:
	var believed = BelievedWorld.of(_beliefs)
	var pool := _pool(definition, believed, Evaluator.new(believed, _self_state, _actor_role, _content.composition))
	var first: StringName = slots[0].id.value
	var current: String = idea.guesses.get(first, "")
	var tried: Array = idea.tried.get(first, []).duplicate()
	if not tried.has(current):
		tried.append(current)
	var open: Array = pool.filter(func(cue): return not tried.has(cue))
	if open.is_empty():
		tried = [current]
		open = pool.filter(func(cue): return cue != current)
	if open.is_empty():
		return
	var shown: Array = FeatureCues.labels(Progress.PART_ROLE, believed.features_of(part), _content)
	var unlike: Array = open.filter(func(cue): return not shown.has(cue))
	if not unlike.is_empty():
		open = unlike
	var next: String = open[_random.below("idea_guess|%s|%s|%d" % [definition.id.value, first, tried.size()], open.size())]
	while tried.size() > Ideas.MAX_TRIED:
		tried.pop_front()
	for slot in slots:
		idea.guesses[slot.id.value] = next
		idea.tried[slot.id.value] = tried.duplicate()
