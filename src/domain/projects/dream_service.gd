class_name DreamService
extends RefCounted

## The life of goals without a site. Something he sees leaves a seed; a pause brings it to
## mind and it becomes a goal that waits while any work is under way: thought about, never
## offered as work. With nothing under way it is taken up, and it makes way for a work
## again. It mutates the ProjectIdeaStore's seeds and its own records in the ProjectStore,
## and reads his beliefs and hands.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const GoalDefinition = preload("res://src/domain/projects/goal_definition.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")

var _seeds
var _projects
var _beliefs
var _content
var _self_state
## Transient: what he saw in this step.
var _seen: Dictionary = {}


func _init(ideas, projects, beliefs, content, self_state) -> void:
	assert(ideas != null and projects != null and beliefs != null, "DreamService requires Wilson's own state")
	assert(content != null and self_state != null, "DreamService requires content and his hands")
	_seeds = ideas
	_projects = projects
	_beliefs = beliefs
	_content = content
	_self_state = self_state


func notice(perception_result) -> void:
	for item in perception_result.evidence:
		if item.claim.subject.kind == RuntimeWorldRef.Kind.ENTITY:
			_seen[item.claim.subject.sort_key()] = item.claim.subject


## Once per step, after he has learned from what he saw. Returns true when he let one go.
func advance(elapsed: float) -> bool:
	_sow()
	var working: bool = Progress.active_instance(_projects, _content) != null
	var let_go := false
	for instance in dreams(_projects, _content):
		if instance.is_active() and working:
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.WAITING)
		elif instance.lifecycle == ProjectInstance.Lifecycle.WAITING and not working:
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ACTIVE)
		if not instance.is_active():
			continue
		working = true
		instance.idle_seconds = minf(Rules.PULL_GONE, instance.idle_seconds + elapsed)
		_count_in(instance)
		if instance.idle_seconds >= Rules.PULL_GONE:
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.ABANDONED)
			let_go = true
			working = false
	return let_go


## The goal a pause brings to mind: a seed, which is then a goal of his, or one that
## waits. With `act`, only a seed that this act shows. Empty for none.
func comes_to_mind(act: StringName = &"") -> StringName:
	for definition in _content.goal_definitions():
		if _seeds.seed_of(definition.id) != null and (act == &"" or definition.shown_by == act):
			return definition.id.value if _take_root(definition) else &""
	if act == &"":
		for instance in dreams(_projects, _content):
			if instance.lifecycle == ProjectInstance.Lifecycle.WAITING:
				return instance.definition_id.value
	return &""


## His goals without a site, the oldest first.
static func dreams(projects, content) -> Array:
	var known: Array = content.goal_definitions().map(func(definition): return definition.id.key())
	var result: Array = projects.instances().filter(func(instance): return known.has(instance.definition_id.key()))
	result.sort_custom(func(a, b): return a.ordinal < b.ordinal)
	return result


static func definition_of(instance, content):
	for definition in content.goal_definitions():
		if definition.id.equals(instance.definition_id):
			return definition
	return null


## The word for a thing that counts towards a requirement.
static func counted(requirement: Dictionary, subject) -> StringName:
	return ProjectInstance.requirement(requirement["id"], StringName(subject.sort_key()))


static func had(instance, requirement: Dictionary) -> int:
	return instance.met.filter(func(key): return String(key).begins_with("%s:" % requirement["id"])).size()


func _sow() -> void:
	var seen := _seen
	_seen = {}
	var open: Array = _content.goal_definitions().filter(func(definition):
		return _seeds.seed_of(definition.id) == null and Progress.works_of(_projects, definition.id).is_empty())
	if open.is_empty() or seen.is_empty():
		return
	var believed = BelievedWorld.of(_beliefs)
	var keys: Array = seen.keys()
	keys.sort()
	for definition in open:
		for key in keys:
			var last = _beliefs.location_entry(seen[key])
			var at = null if last == null else last.proposition.claim.object
			var place: StringName = at.id.value if at != null and at.kind == RuntimeWorldRef.Kind.PLACE else &""
			if definition.born_of(_kind(believed, seen[key]), place):
				_seeds.sow(definition.id, seen[key])
				break


func _take_root(definition) -> bool:
	var ordinal: int = _projects.next_ordinal()
	var instance = ProjectInstance.new(DomainId.new(DomainId.Kind.PROJECT_INSTANCE, StringName("%s~%d" % [definition.id.value, ordinal])),
			definition.id, RoleBinding.new(), ProjectInstance.Lifecycle.WAITING)
	instance.ordinal = ordinal
	if not _projects.add(instance):
		return false
	_seeds.take_seed(definition.id)
	return true


## A thing that fits counts once he has had it in his hands.
func _count_in(instance) -> void:
	var believed = null
	for requirement in definition_of(instance, _content).requires:
		if had(instance, requirement) >= requirement["count"]:
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		for subject in believed.known_subjects():
			var key := counted(requirement, subject)
			if had(instance, requirement) >= requirement["count"] or instance.met.has(key) or not GoalDefinition.fits(requirement, _kind(believed, subject)) \
					or not RelationTypes.with_trait(RelationType.IN_HAND).any(func(relation): return _self_state.holds(subject, relation)):
				continue
			instance.met.append(key)
			instance.idle_seconds = 0.0


func _kind(believed, subject):
	var kind: StringName = believed.kind_of(subject)
	return null if kind == &"" else _content.get_entity_definition(DomainId.entity_type(kind))
