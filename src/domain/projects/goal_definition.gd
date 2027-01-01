class_name GoalDefinition
extends "res://src/domain/content/content_definition.gd"

## An authored goal in the format of the needs design (2026-12-27): what it means to him,
## what he must have seen for it to come to mind, when it does, and what it requires.
## It has no site. Kinds of thing are told by their tags and form, as he knows them.

const DomainId = preload("res://src/domain/core/domain_id.gd")

const SCALE_DREAM: StringName = &"dream"
const SCALES: Array[StringName] = [SCALE_DREAM]

var id
var meaning: StringName
var scale: StringName
## [{tag or form, place}]: any one of them leaves a seed.
var born_from: Array
## The act in which a seed comes to mind, beside the pause after a relief.
var shown_by: StringName
## [{id, role, count, fits: {tag or form}}]
var requires: Array


func _init(p_id, p_meaning: StringName, p_scale: StringName, p_born_from: Array, p_shown_by: StringName, p_requires: Array) -> void:
	assert(p_id != null, "GoalDefinition requires id")
	p_id.assert_kind(DomainId.Kind.PROJECT_DEFINITION)
	assert(p_meaning != &"" and SCALES.has(p_scale), "GoalDefinition requires a meaning and a known scale")
	assert(not p_born_from.is_empty() and not p_requires.is_empty(), "GoalDefinition requires what it is born from and what it takes")
	id = p_id
	meaning = p_meaning
	scale = p_scale
	born_from = p_born_from.duplicate(true)
	shown_by = p_shown_by
	requires = p_requires.duplicate(true)


func stable_key() -> String:
	return id.sort_key()


## Whether seeing one of this kind there may bring it to mind.
func born_of(kind, place: StringName) -> bool:
	return born_from.any(func(seen): return _is(kind, seen) and (not seen.has("place") or seen["place"] == place))


static func fits(requirement: Dictionary, kind) -> bool:
	return _is(kind, requirement["fits"])


static func _is(kind, asked: Dictionary) -> bool:
	if kind == null:
		return false
	if asked.has("tag") and not kind.has_category(DomainId.category(asked["tag"])):
		return false
	return not asked.has("form") or (kind.composition != null and kind.composition.main_part().form.id == asked["form"])
