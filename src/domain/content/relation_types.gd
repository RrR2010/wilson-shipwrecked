class_name RelationTypes
extends RefCounted

## The relation types authored in `content/core_relations.json`, read by trait.
## A relation type that is not declared there has no traits.

const Definition = preload("res://src/domain/content/relation_type_definition.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const CORE_DATA = preload("res://content/core_relations.json")

static var _by_id: Dictionary = {}
static var _by_trait: Dictionary = {}
## trait -> DomainIds, for reads made many times a step.
static var _ids_by_trait: Dictionary = {}


static func definition(relation_id: StringName):
	_load()
	return _by_id.get(relation_id)


static func has_trait(relation_id: StringName, trait_name: StringName) -> bool:
	var held = definition(relation_id)
	return held != null and held.has_trait(trait_name)


## Relation type ids with the trait, by priority.
static func with_trait(trait_name: StringName) -> Array[StringName]:
	_load()
	var result: Array[StringName] = []
	result.assign(_by_trait.get(trait_name, []))
	return result


## The same as DomainIds. The caller must not change the list.
static func ids_with_trait(trait_name: StringName) -> Array:
	if not _ids_by_trait.has(trait_name):
		_ids_by_trait[trait_name] = with_trait(trait_name).map(func(name): return DomainId.relation_type(name))
	return _ids_by_trait[trait_name]


static func _load() -> void:
	if not _by_id.is_empty():
		return
	var definitions: Array = []
	for record in CORE_DATA.data["relations"]:
		var traits: Array[StringName] = []
		for trait_name in record["traits"]:
			traits.append(StringName(trait_name))
		definitions.append(Definition.new(StringName(record["id"]), int(record["priority"]), traits))
	definitions.sort_custom(func(a, b): return a.priority < b.priority if a.priority != b.priority else String(a.id) < String(b.id))
	for entry in definitions:
		assert(not _by_id.has(entry.id), "Duplicate relation type: %s" % String(entry.id))
		_by_id[entry.id] = entry
		for trait_name in entry.traits:
			_by_trait.get_or_add(trait_name, []).append(entry.id)
