class_name NeedSet
extends RefCounted

## The ordered needs of one run: the core needs authored in `content/core_needs.json`,
## followed by the needs a content pack adds, sorted by id.

const NeedDefinition = preload("res://src/domain/content/need_definition.gd")
const CORE_DATA = preload("res://content/core_needs.json")

var _definitions: Array = []
var _by_id: Dictionary = {}


func _init(definitions: Array) -> void:
	for definition in definitions:
		assert(definition != null and not _by_id.has(definition.id), "NeedSet requires unique need definitions")
		_definitions.append(definition)
		_by_id[definition.id] = definition


static func core():
	var definitions: Array = []
	for record in CORE_DATA.data["needs"]:
		definitions.append(NeedDefinition.from_record(record))
	return new(definitions)


## A new set with the extra needs appended; ids must not repeat.
func extended(extra: Array):
	var sorted := extra.duplicate()
	sorted.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return get_script().new(_definitions + sorted)


func definitions() -> Array:
	return _definitions.duplicate()


func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for definition in _definitions:
		result.append(definition.id)
	return result


func has(need_id: StringName) -> bool:
	return _by_id.has(need_id)


func boredom_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for definition in _definitions:
		if definition.kind == NeedDefinition.KIND_BOREDOM:
			result.append(definition.id)
	return result


## The band of the reasons of a worth term, authored with the core needs. A reason
## about a need takes the need's own.
static func term_band(term_name: String) -> int:
	return int(CORE_DATA.data["term_bands"].get(term_name, 1))


## need id -> {"exponent", "band", "presses", "satisfied_at", "in_a_row"}.
func curves() -> Dictionary:
	var result: Dictionary = {}
	for definition in _definitions:
		result[definition.id] = {
			"exponent": definition.pressure_exponent, "band": definition.band, "presses": definition.presses,
			"satisfied_at": definition.satisfied_at, "in_a_row": definition.in_a_row,
		}
	return result


func rates() -> Dictionary:
	var result: Dictionary = {}
	for definition in _definitions:
		result[definition.id] = definition.rate_per_second
	return result
