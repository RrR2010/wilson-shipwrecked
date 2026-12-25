class_name SiteProjectProgressService
extends RefCounted

## Projects' grounded consequence of Wilson's own installs (the project system
## proposal §6): founding the site of an unlocked project starts it, and filling every
## essential slot completes it. It mutates only the ProjectStore. Interest, shelving
## and abandoning are not handled here yet.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectUnlock = preload("res://src/domain/projects/project_unlock.gd")
const SiteInstalls = preload("res://src/domain/projects/site_installs.gd")

## Role under which an instance holds its site.
const SITE_ROLE: StringName = &"site"

var _projects
var _ledger
var _drives
var _world
var _entities
var _content


func _init(projects, ledger, drives, world_query, entities, content) -> void:
	assert(projects != null and ledger != null and drives != null, "SiteProjectProgressService requires owners")
	assert(world_query != null and entities != null and content != null, "SiteProjectProgressService requires World reads")
	_projects = projects
	_ledger = ledger
	_drives = drives
	_world = world_query
	_entities = entities
	_content = content


## The instances started or completed by this commit.
func apply_grounded(outcome, commit_result) -> Array:
	var changed: Array = []
	for install in SiteInstalls.of(outcome, commit_result, _world, _entities, _content):
		var instance = _instance_at(install.host)
		if instance == null and install.founded:
			instance = _start(install)
		if instance != null and instance.is_active() and _is_whole(install):
			_projects.set_lifecycle(instance.id, ProjectInstance.Lifecycle.COMPLETED)
		if instance != null:
			changed.append(instance)
	return changed


## The one active site project, or null. Other projects in the store are not ours.
static func active_instance(projects, content):
	var sites: Array = content.site_project_definitions().map(func(definition): return definition.id.key())
	for instance in projects.instances():
		if instance.is_active() and sites.has(instance.definition_id.key()):
			return instance
	return null


static func instance_of(projects, definition_id):
	for instance in projects.instances():
		if instance.definition_id.equals(definition_id):
			return instance
	return null


func _start(install: Dictionary):
	if active_instance(_projects, _content) != null:
		return null
	for definition in ProjectUnlock.unlocked(_content.site_project_definitions(), _ledger, _drives):
		if not definition.assembly_id.equals(install.assembly_id) or instance_of(_projects, definition.id) != null:
			continue
		var bindings = RoleBinding.new()
		bindings.bind(SITE_ROLE, install.host)
		var instance = ProjectInstance.new(
			DomainId.new(DomainId.Kind.PROJECT_INSTANCE, definition.id.value), definition.id, bindings
		)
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
