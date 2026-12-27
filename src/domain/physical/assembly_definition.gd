class_name AssemblyDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## A part fills a slot of its host through this relation, qualified by the slot id.
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
static var BINDING_RELATION: StringName = RelationTypes.with_trait(RelationType.BINDS_PART)[0]

var id
var slots: Array
## Entity type that stands for the assembled object, or null. Only a hosted assembly is
## assembled, comes apart and lends its parts' capabilities to the whole.
var host
## A site rather than a tool: it is born with its first single part and stays when it
## loses essential parts.
var keeps_host := false
## Declared install act, or empty: {found, add, fitted, failed, duration,
## commit_fraction}. The loader turns it into two resolutions per slot.
var install: Dictionary = {}
## What the finished site does, function -> its numbers (SiteFunctions).
var functions: Dictionary = {}
var _slots_by_key: Dictionary = {}


func _init(p_id, p_slots: Array, p_host = null) -> void:
	assert(p_id != null, "AssemblyDefinition requires AssemblyDefinitionId")
	p_id.assert_kind(DomainId.Kind.ASSEMBLY_DEFINITION)
	id = p_id
	slots = p_slots.duplicate()
	if p_host != null:
		p_host.assert_kind(DomainId.Kind.ENTITY_TYPE)
	host = p_host
	for slot in slots:
		assert(slot != null, "AssemblyDefinition slots cannot contain null")
		var slot_key = slot.id.key()
		assert(not _slots_by_key.has(slot_key), "Duplicate assembly slot: %s" % slot.id.sort_key())
		_slots_by_key[slot_key] = slot


func get_slot(slot_id):
	assert(slot_id != null, "get_slot requires AssemblySlotId")
	slot_id.assert_kind(DomainId.Kind.ASSEMBLY_SLOT)
	return _slots_by_key.get(slot_id.key())


func stable_key() -> String:
	return id.sort_key()
