class_name CoreMind
extends RefCounted

## What every Wilson has whatever the pack: feelings only a memory wakes, and the
## general categories a thing falls back to when he no longer recalls, or never
## knew, what it was. Authored in `content/core_mind.json`.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const CORE_DATA = preload("res://content/core_mind.json")


## Emotion records, in the shape of a pack's own.
static func emotions() -> Array:
	return CORE_DATA.data["emotions"]


## The first category that fits: `definition` is of the kind he takes the thing for,
## or null, and `can` holds the capabilities he believes it has, as name -> true.
static func category_of(definition, can: Dictionary) -> StringName:
	for record in CORE_DATA.data["categories"]:
		if can.has(StringName(record.get("capability", ""))) \
				or (record.has("tag") and definition != null and definition.has_category(DomainId.category(StringName(record["tag"])))):
			return StringName(record["id"])
	return any_thing()


## The category of what fits no other.
static func any_thing() -> StringName:
	return StringName(CORE_DATA.data["any_thing"])


static func category_ids() -> Array:
	return CORE_DATA.data["categories"].map(func(record): return StringName(record["id"])) + [any_thing()]
