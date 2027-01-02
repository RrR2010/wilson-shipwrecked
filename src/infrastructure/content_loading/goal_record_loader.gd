class_name GoalRecordLoader
extends RefCounted

## Reads the "goals" of a pack: {id, meaning, scale, born_from, shown_by, requires}. A goal
## with a site and stages is still a record of "projects".

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const GoalDefinition = preload("res://src/domain/projects/goal_definition.gd")

const KEYS: Array[String] = ["id", "meaning", "scale", "born_from", "shown_by", "requires"]


static func load_into(records, registry) -> MutationResult:
	if not (records is Array):
		return _failure("goals must be an Array")
	for record in records:
		if not _has_exactly(record, KEYS) or not ["id", "meaning", "scale", "shown_by"].all(func(key): return _is_name(record[key])) \
				or not GoalDefinition.SCALES.has(StringName(record["scale"])):
			return _failure("goal requires id, meaning, a known scale, born_from, shown_by and requires")
		var born = record["born_from"]
		if not (born is Array) or born.is_empty() or not born.all(func(one): return _has_exactly(one, ["sees"]) and _is_kind(one["sees"], ["place"])):
			return _failure("goal born_from lists {sees: {tag or form[, place]}}")
		var requires = record["requires"]
		if not (requires is Array) or requires.is_empty() or not requires.all(_is_requirement):
			return _failure("goal requires lists {id, part: {role, count, fits: {tag or form}}}")
		var names := {}
		for asked in requires:
			names[asked["id"]] = true
		if names.size() != requires.size():
			return _failure("goal requirements have ids of their own")
		var result = registry.register_goal_definition(GoalDefinition.new(
			DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(record["id"])), StringName(record["meaning"]), StringName(record["scale"]),
			born.map(func(one): return _named(one["sees"])), StringName(record["shown_by"]),
			requires.map(func(asked): return {
				"id": StringName(asked["id"]), "role": StringName(asked["part"]["role"]), "count": int(asked["part"]["count"]),
				"fits": _named(asked["part"]["fits"]),
			})
		))
		if not result.ok:
			return result
	return MutationResult.success(&"content_goals_loaded")


static func _is_requirement(asked) -> bool:
	if not _has_exactly(asked, ["id", "part"]) or not _is_name(asked["id"]) or not _has_exactly(asked["part"], ["role", "count", "fits"]):
		return false
	var count = asked["part"]["count"]
	return _is_name(asked["part"]["role"]) and (count is int or count is float) and is_finite(count) and count == floorf(count) and count >= 1 and count <= 16 \
			and _is_kind(asked["part"]["fits"], [])


## A kind of thing by its tag, its form or both.
static func _is_kind(value, also: Array) -> bool:
	return value is Dictionary and (value.has("tag") or value.has("form")) \
			and value.keys().all(func(key): return (["tag", "form"] + also).has(key) and _is_name(value[key]))


static func _named(value: Dictionary) -> Dictionary:
	var result := {}
	for key in value:
		result[String(key)] = StringName(value[key])
	return result


static func _has_exactly(value, keys: Array) -> bool:
	return value is Dictionary and value.size() == keys.size() and value.has_all(keys)


static func _is_name(value) -> bool:
	return value is String and value != ""


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_content_shape", [message])
