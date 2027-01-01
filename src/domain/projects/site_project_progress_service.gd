class_name SiteProjectProgressService
extends RefCounted

## The life of site projects (the project system proposal §6, GUARDS §11.11). His own
## install at a site of an unlocked project starts it, and filling every essential slot
## completes it. Interest grows with each part and falls with a failed install, a loss
## he sees and time without a part; low interest shelves, none abandons, and coming
## back to the site beside a part that serves revives. It tells the idea service what
## stayed up and what did not. By `pull_over_time` interest moves with progress and
## setbacks only: a work left alone calls him more, then less (DecisionRules.goal_pull),
## and is given up when nothing of that is left. It mutates the ProjectStore, and reads Wilson's beliefs, plus
## where he is for what he has in view.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectUnlock = preload("res://src/domain/projects/project_unlock.gd")
const SiteInstalls = preload("res://src/domain/projects/site_installs.gd")

## Role under which an instance holds its site.
const SITE_ROLE: StringName = &"site"
## The role a part takes in an install act and in a slot's requirement.
const PART_ROLE: StringName = &"component"
const SITE_TARGET_ROLE: StringName = &"target"

## GUARDS_AND_CALIBRATION.md §11.11
const PART_SET_GAIN := 0.35
const BLOW_LOSS := 0.10
const GRACE_SECONDS := 300.0
## All of it in twenty minutes without a part, after the grace.
const FADE_PER_SECOND := 1.0 / 1200.0
const SHELVE_BELOW := 0.25
const REVIVED_INTEREST := 0.5
const REVIVE_WAIT_SECONDS := 600.0
const MAX_SHELVED := 2
## Setbacks past this make the finished work no sweeter.
const MAX_SETBACKS := 3
const MAX_PARTS_COUNTED := 32
## Another of a kind he already has is worth thinking of from this pressure of the need
## it answers, and only this far from those that stand.
const ANOTHER_FROM := 0.25
const ANOTHER_METRES := 30.0
## The word of a requirement met by a thing set in a slot.
const PART: StringName = &"part"
const EPSILON := 0.000001

var _projects
var _ledger
var _drives
var _world
var _entities
var _content
var _beliefs
var _self_state
var _ideas
## Transient, drained within the step: what he finished and the sites
## he saw lose a part.
var _completions: Array = []
var _losses: Array = []
var _given_up: Array = []
## Until a save holds all that goes with it the game leaves this off, and interest fades.
var pull_over_time := false
## DreamService, or null as in the game until a save holds what goes with it: then works
## are not shelved as blocked and nothing he sees leaves a seed.
var dreams = null
var _let_go := false


func _init(projects, ledger, drives, world_query, entities, content, beliefs, self_state, ideas) -> void:
	assert(projects != null and ledger != null and drives != null and beliefs != null, "SiteProjectProgressService requires owners")
	assert(world_query != null and entities != null and content != null and self_state != null, "SiteProjectProgressService requires World reads")
	assert(ideas != null, "SiteProjectProgressService requires the idea service")
	_ideas = ideas
	_beliefs = beliefs
	_self_state = self_state
	_projects = projects
	_ledger = ledger
	_drives = drives
	_world = world_query
	_entities = entities
	_content = content


## The instances started, completed or set back by this commit.
func apply_grounded(outcome, commit_result) -> Array:
	var changed: Array = []
	for install in SiteInstalls.of(outcome, commit_result, _world, _entities, _content):
		_ideas.succeeded(install.assembly_id)
		var instance = _instance_at(install.host)
		# A part set before he thought of the project is adopted by the next one.
		if instance == null:
			instance = _start(install)
		if instance == null:
			continue
		if instance.lifecycle != ProjectInstance.Lifecycle.COMPLETED:
			_take_up(instance)
		instance.interest = minf(1.0, instance.interest + PART_SET_GAIN)
		instance.idle_seconds = 0.0
		var filled := ProjectInstance.requirement(PART, install.slot_id)
		if not instance.met.has(filled):
			instance.met.append(filled)
		instance.contribution_count += 1
		instance.parts_set = mini(MAX_PARTS_COUNTED, instance.parts_set + 1)
		if _a_stage_stands(_definition(instance), install.host):
			_ideas.prove(instance.definition_id)
		if (instance.is_active() or instance.lifecycle == ProjectInstance.Lifecycle.COMPLETED) and _is_whole(install):
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.COMPLETED)
			_completions.append({"site": install.host, "kind": install.kind,
				"action": outcome.action_id.value, "effort": instance.parts_set + instance.setbacks})
			instance.parts_set = 0
			instance.setbacks = 0
		changed.append(instance)
	var set_back = _failed_at(outcome, commit_result)
	if set_back != null:
		set_back.setbacks = mini(MAX_SETBACKS, set_back.setbacks + 1)
		_lower(set_back, set_back.interest - BLOW_LOSS)
		changed.append(set_back)
	_note_failure(outcome, commit_result)
	return changed


## Before he learns from the step: what he explored, for the idea he may get.
func notice(perception_result, recorded: Array) -> void:
	_ideas.notice(perception_result, recorded)
	if dreams != null:
		dreams.notice(perception_result)


## [{site, kind, action, effort}] of work finished since last asked: the parts it took
## and what set it back.
func take_completions() -> Array:
	var result := _completions
	_completions = []
	return result


## Sites of live projects he has seen lose a part since last asked.
func take_losses() -> Array:
	var result := _losses
	_losses = []
	return result


## Sites of the works he has lost heart for since last asked.
func take_given_up() -> Array:
	var result := _given_up
	_given_up = []
	return result


## Once per step, after he has learned from what he saw: he may get an idea, time
## fades interest, a part he now knows is gone sets it back, and coming back to a site
## can revive it.
func advance_interest(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	_advance_works(elapsed)
	if dreams != null:
		_let_go = dreams.advance(elapsed) or _let_go


## Whether he let go of a dream since last asked.
func take_let_go() -> bool:
	var result := _let_go
	_let_go = false
	return result


## What a decision found of his works (GoalMotives.blocked_works): one that every way he
## knows has failed him for is shelved, and goes on when there is another way.
func review_blocked(works: Dictionary) -> void:
	if dreams == null:
		return
	for instance in _site_instances():
		if not works.has(instance.id.value):
			continue
		if instance.is_active() and works[instance.id.value]:
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.PAUSED)
			instance.blocked = true
			_keep_limits()
		elif instance.blocked and not works[instance.id.value]:
			instance.blocked = false
			if instance.lifecycle == ProjectInstance.Lifecycle.PAUSED and active_instance(_projects, _content) == null:
				_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE)


func _advance_works(elapsed: float) -> void:
	for definition in _ideas.advance(elapsed):
		_return_to(definition)
	_ideas.consider()
	var instances: Array = _site_instances()
	if instances.is_empty():
		return
	_pass_time(instances, elapsed)
	var believed = BelievedWorld.of(_beliefs)
	for instance in instances:
		if instance.subject_bindings.has(SITE_ROLE):
			_notice_losses(instance, believed)
			if not _ideas.is_unworkable(instance.definition_id):
				_notice_site(instance, believed)
	_keep_limits()


## Choosing to work on a shelved site makes it the active one.
func take_up_selected(current) -> void:
	if current == null or not current.bindings.has(SITE_TARGET_ROLE):
		return
	var instance = _instance_at(current.bindings.get_subject(SITE_TARGET_ROLE))
	if instance == null or instance.lifecycle != ProjectInstance.Lifecycle.PAUSED:
		return
	var prefix := "install/%s/" % _definition(instance).assembly_id.value
	if current.steps.any(func(step): return step.kind == ActivityStep.Kind.ACT and String(step.resolution_id).begins_with(prefix)):
		_take_up(instance)


## Slot ids of the first stage with a slot he believes empty; before the site, the
## first stage.
static func open_stage(definition, site, believed) -> Array:
	if site == null:
		return definition.stages[0]
	for stage in definition.stages:
		if stage.any(func(slot_id): return believed.slot_filled(site, slot_id.value) == false):
			return stage
	return []


## Whether a thing he knows of seems to serve the slot: not a site and not a part of
## one, and it shows the guessed feature, or without a guess it meets the requirement.
static func serves_slot(slot, subject, site, believed, evaluator, content, guess: String = "") -> bool:
	if believed.is_bound(subject) or (site != null and subject.equals(site)):
		return false
	var assembly = content.hosted_assembly(DomainId.entity_type(believed.kind_of(subject)))
	if assembly != null and assembly.keeps_host:
		return false
	if guess != "":
		return FeatureCues.labels(PART_ROLE, believed.features_of(subject), content).has(guess)
	var bindings = RoleBinding.new()
	bindings.bind(PART_ROLE, subject)
	return evaluator.evaluate(slot.accepted_component_predicate, bindings) == Evaluator.Truth.TRUE


## The one active site project, or null. Other projects in the store are not ours.
static func active_instance(projects, content):
	var sites: Array = content.site_project_definitions().map(func(definition): return definition.id.key())
	for instance in projects.instances():
		if instance.is_active() and sites.has(instance.definition_id.key()):
			return instance
	return null


## His works of that kind, the oldest first.
static func works_of(projects, definition_id) -> Array:
	var works: Array = projects.instances().filter(func(instance): return instance.definition_id.equals(definition_id))
	works.sort_custom(func(a, b): return a.ordinal < b.ordinal)
	return works


## Whether he may start one of that kind: none is under way and there is room for it.
static func may_start(projects, definition_id) -> bool:
	return projects.standing(definition_id) < projects.MAX_STANDING \
		and not works_of(projects, definition_id).any(func(instance): return instance.is_open())


## A new project for that site, shelved until it is taken up.
func _start(install: Dictionary):
	for definition in _ideas.available():
		if not definition.assembly_id.equals(install.assembly_id) or not may_start(_projects, definition.id):
			continue
		var bindings = RoleBinding.new()
		bindings.bind(SITE_ROLE, install.host)
		var ordinal: int = _projects.next_ordinal()
		var instance = ProjectInstance.new(
			DomainId.new(DomainId.Kind.PROJECT_INSTANCE, StringName("%s~%d" % [definition.id.value, ordinal])), definition.id, bindings,
			ProjectInstance.Lifecycle.PAUSED
		)
		instance.ordinal = ordinal
		return instance if _projects.add(instance) else null
	return null


func _instance_at(site):
	for instance in _projects.instances():
		if instance.subject_bindings.has(SITE_ROLE) and instance.subject_bindings.get_subject(SITE_ROLE).equals(site):
			return instance
	return null


func _is_whole(install: Dictionary) -> bool:
	var filled: Array = _world.assembly_parts(install.host).map(func(part): return part.slot_id.value)
	return _content.get_assembly_definition(install.assembly_id).slots.all(
		func(slot): return slot.optional or filled.has(slot.id.value))


## The one he works on; whatever was active is shelved.
func _take_up(instance) -> void:
	var active = active_instance(_projects, _content)
	if active != null and active != instance:
		_projects.set_lifecycle(active.id, ProjectInstance.Lifecycle.PAUSED)
	_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE)
	instance.blocked = false
	_keep_limits()


## Interest fading over `elapsed`, cut where the active project is shelved so that one
## long step ends like many short ones.
func _pass_time(instances: Array, elapsed: float) -> void:
	if pull_over_time:
		_leave_alone(instances, elapsed)
		return
	var left := elapsed
	while left > 0.0:
		var span := left
		var active = active_instance(_projects, _content)
		if active != null and active.interest > SHELVE_BELOW + EPSILON:
			span = minf(left, maxf(0.0, GRACE_SECONDS - active.idle_seconds) + (active.interest - SHELVE_BELOW) / FADE_PER_SECOND)
		for instance in instances:
			instance.revive_wait = maxf(0.0, instance.revive_wait - span)
			if instance.lifecycle != ProjectInstance.Lifecycle.ACTIVE and instance.lifecycle != ProjectInstance.Lifecycle.PAUSED:
				continue
			var fading := maxf(0.0, span - maxf(0.0, GRACE_SECONDS - instance.idle_seconds))
			# Past the grace there is nothing more to count.
			instance.idle_seconds = minf(GRACE_SECONDS, instance.idle_seconds + span)
			_lower(instance, instance.interest - FADE_PER_SECOND * fading)
		left -= span
		_keep_limits()


## Time alone shelves nothing: it only brings the day he gives the work up.
func _leave_alone(instances: Array, elapsed: float) -> void:
	for instance in instances:
		instance.revive_wait = maxf(0.0, instance.revive_wait - elapsed)
		if not instance.is_open():
			continue
		instance.idle_seconds = minf(Rules.PULL_GONE, instance.idle_seconds + elapsed)
		if instance.idle_seconds >= Rules.PULL_GONE:
			_give_up(instance)


func _give_up(instance) -> void:
	_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ABANDONED)
	if pull_over_time and instance.subject_bindings.has(SITE_ROLE):
		_given_up.append(instance.subject_bindings.get_subject(SITE_ROLE))


func _lower(instance, value: float) -> void:
	var before: float = instance.interest
	instance.interest = clampf(value, 0.0, 1.0)
	if instance.interest <= EPSILON:
		instance.interest = 0.0
		# What he finished stays finished, however little he cares for its repair.
		if instance.is_open():
			_give_up(instance)
	elif not pull_over_time and instance.is_active() and before > SHELVE_BELOW + EPSILON and instance.interest <= SHELVE_BELOW + EPSILON:
		_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.PAUSED)


## Never more than two shelved: the least interesting is abandoned.
func _keep_limits() -> void:
	var shelved: Array = _site_instances().filter(func(instance): return instance.lifecycle == ProjectInstance.Lifecycle.PAUSED)
	while shelved.size() > MAX_SHELVED:
		var least = shelved[0]
		for instance in shelved:
			if instance.interest < least.interest:
				least = instance
		_projects.set_lifecycle(least.id, ProjectInstance.Lifecycle.ABANDONED)
		shelved.erase(least)


## A part he held to be in place and now sees is not.
func _notice_losses(instance, believed) -> void:
	var site = instance.subject_bindings.get_subject(SITE_ROLE)
	var met: Array[StringName] = []
	var lost := 0
	for slot in _content.get_assembly_definition(_definition(instance).assembly_id).slots:
		var filled = believed.slot_filled(site, slot.id.value)
		var key := ProjectInstance.requirement(PART, slot.id.value)
		if filled == true or (filled == null and instance.met.has(key)):
			met.append(key)
		elif instance.met.has(key):
			lost += 1
	instance.met = met
	if lost > 0:
		if instance.lifecycle != ProjectInstance.Lifecycle.ABANDONED:
			_losses.append(site)
		instance.setbacks = mini(MAX_SETBACKS, instance.setbacks + lost)
		_lower(instance, instance.interest - BLOW_LOSS * lost)


## "Sees again": he had left, and now has the site and a part that serves in view. What
## changes while he stays beside it is not coming back.
func _notice_site(instance, believed) -> void:
	if not _world.are_co_located(RuntimeWorldRef.wilson(), instance.subject_bindings.get_subject(SITE_ROLE)):
		instance.away_from_site = true
		return
	if not instance.away_from_site or not _part_in_view(instance, believed):
		return
	instance.away_from_site = false
	# What he gave up with time he may have liked as much as ever.
	var taken_up: bool = pull_over_time and instance.lifecycle == ProjectInstance.Lifecycle.ABANDONED
	if instance.revive_wait > 0.0 or (instance.interest >= REVIVED_INTEREST and not taken_up):
		return
	instance.interest = maxf(instance.interest, REVIVED_INTEREST)
	if taken_up:
		instance.idle_seconds = 0.0
	instance.revive_wait = REVIVE_WAIT_SECONDS
	if instance.lifecycle == ProjectInstance.Lifecycle.COMPLETED:
		return
	if active_instance(_projects, _content) == null:
		_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE)
	elif instance.lifecycle == ProjectInstance.Lifecycle.ABANDONED:
		_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.PAUSED)


## A thing where he is that serves an empty slot of the stage he would work on.
func _part_in_view(instance, believed) -> bool:
	var wilson = RuntimeWorldRef.wilson()
	var site = instance.subject_bindings.get_subject(SITE_ROLE)
	var definition = _definition(instance)
	var assembly = _content.get_assembly_definition(definition.assembly_id)
	var empty: Array = open_stage(definition, site, believed) \
		.filter(func(slot_id): return believed.slot_filled(site, slot_id.value) == false) \
		.map(func(slot_id): return assembly.get_slot(slot_id))
	if empty.is_empty():
		return false
	var evaluator = Evaluator.new(believed, _self_state, &"actor", _content.composition)
	return believed.known_subjects().any(func(subject):
		return _world.are_co_located(wilson, subject) and not _concealed(subject) \
			and empty.any(func(slot): return serves_slot(
				slot, subject, site, believed, evaluator, _content, _ideas.guess_for(definition, slot.id))))


func _concealed(subject) -> bool:
	return RelationTypes.with_trait(RelationType.CONCEALS).any(func(name):
		return not _world.find_relations(DomainId.relation_type(name), subject).is_empty())


func _a_stage_stands(definition, site) -> bool:
	var filled: Array = _world.assembly_parts(site).map(func(part): return part.slot_id.value)
	return definition.stages.any(func(stage): return stage.all(func(slot_id): return filled.has(slot_id.value)))


## His own install, with or without a site yet, that visibly did not stay up.
func _note_failure(outcome, commit_result) -> void:
	if outcome == null or commit_result == null or not commit_result.ok \
			or not outcome.bindings.has(&"actor") or not outcome.bindings.has(PART_ROLE) \
			or not outcome.bindings.get_subject(&"actor").equals(RuntimeWorldRef.wilson()):
		return
	for definition in _ideas.failed(outcome.action_id.value, outcome.event_type.value, outcome.bindings.get_subject(PART_ROLE)):
		for instance in works_of(_projects, definition.id):
			if instance.lifecycle != ProjectInstance.Lifecycle.COMPLETED:
				_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ABANDONED)


## A work he had given up, now that he knows how: it stands there to be taken up again.
func _return_to(definition) -> void:
	var left: Array = works_of(_projects, definition.id).filter(
		func(work): return work.lifecycle == ProjectInstance.Lifecycle.ABANDONED)
	if left.is_empty():
		return
	var instance = left[-1]
	instance.interest = 1.0
	instance.idle_seconds = 0.0
	_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE \
		if active_instance(_projects, _content) == null else ProjectInstance.Lifecycle.PAUSED)


## The project whose site his own install act visibly did not stay at, or null.
func _failed_at(outcome, commit_result):
	if outcome == null or commit_result == null or not commit_result.ok \
			or not outcome.bindings.has(&"actor") or not outcome.bindings.has(SITE_TARGET_ROLE) \
			or not outcome.bindings.get_subject(&"actor").equals(RuntimeWorldRef.wilson()):
		return null
	var instance = _instance_at(outcome.bindings.get_subject(SITE_TARGET_ROLE))
	if instance == null:
		return null
	var install: Dictionary = _content.get_assembly_definition(_definition(instance).assembly_id).install
	return instance if StringName(install.get("failed", &"")) == outcome.event_type.value else null


func _definition(instance):
	return _content.site_project_definitions().filter(
		func(definition): return definition.id.equals(instance.definition_id))[0]


## Instances of site projects only; other projects in the store are not ours.
func _site_instances() -> Array:
	var sites: Array = _content.site_project_definitions().map(func(definition): return definition.id.key())
	return _projects.instances().filter(func(instance): return sites.has(instance.definition_id.key()))
