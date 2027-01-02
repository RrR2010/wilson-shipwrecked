class_name ThoughtIconLibrary
extends RefCounted

## Which picture stands for which domain id, from data next to the pictures. What has
## none is remembered in `missing` and never stops anything.

const FOLDER := "res://assets/icons/thought/"
const WORKS := "res://assets/icons/works/"
const FAMILIES: Array[String] = ["purpose", "intent", "state", "need", "emotion", "happened", "category", "cause"]
const Attention = preload("res://src/domain/cognition/attention_store.gd")
const FEATURE := "feature:"
const NO_COLOUR := Color("#8F877A")

var _map: Dictionary
## "family:key" -> true
var missing: Dictionary = {}


func _init(map = null) -> void:
	_map = map if map != null else JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "icon_map.json"))


## Null when there is no drawing for it.
func drawn(family: String, key: String) -> Texture2D:
	var path := _path(family, key)
	if path == "" or not ResourceLoader.exists(path):
		missing["%s:%s" % [family, key]] = true
		return null
	return load(path)


func has_drawing(family: String, key: String) -> bool:
	return ResourceLoader.exists(_path(family, key))


## A work has the drawing of its own id, unless the map names another.
func _path(family: String, key: String) -> String:
	var name = _map.get(family, {}).get(key)
	if name != null:
		return "%s%s.svg" % [FOLDER, name]
	return "%s%s.svg" % [WORKS, key] if family == "work" else ""


## The model of a kind of thing, or null: then a plain shape stands for it.
func model_of(kind: String) -> PackedScene:
	var path = _map["object_models"].get(kind)
	return load(path) if path != null and ResourceLoader.exists(path) else null


## The spot for a colour that is all he recalls, or null when it is no colour.
func spot_of(trait_name: String, value: String):
	return colour_of(value) if trait_name == FEATURE + _map["spot_property"] else null


func colour_of(name: String) -> Color:
	return Color(_map["colours"][name]) if _map["colours"].has(name) else NO_COLOUR


## A thing of parts as it would look: its own colour, or that of what it is made of.
func colour_of_part(definition, part, content) -> Color:
	var property_id = preload("res://src/domain/core/domain_id.gd").property(StringName(_map["spot_property"]))
	if content.get_property_definition(property_id) != null and definition.composition.main_part() == part:
		var named = definition.get_base_property(property_id)
		if named != null and _map["colours"].has(String(named)):
			return Color(_map["colours"][String(named)])
	return Color(_map["family_colours"].get(String(part.material.family), NO_COLOUR.to_html()))


## Every id of this content that may turn up in a thought and has no drawing.
func missing_for(content) -> Array:
	var asked: Array = []
	for action in content.action_definitions():
		asked.append(["intent", action.id.value])
	for name in preload("res://src/domain/cognition/purpose.gd").NAMES:
		asked.append(["purpose", name])
	if content.attention != null:
		for name in [Attention.WATCH, Attention.LOOK, Attention.LOOK_AROUND, Attention.NOTICE, Attention.GIVE_UP, Attention.PAUSE, preload("res://src/domain/cognition/leisure_candidate_source.gd").STROLL]:
			asked.append(["intent", name])
	for goal in content.goal_definitions():
		asked.append(["work", goal.id.value])
	for work in content.site_project_definitions():
		asked.append(["work", work.id.value])
	for emotion in content.emotion_definitions():
		asked.append(["emotion", emotion.id])
	asked.append(["emotion", preload("res://src/domain/cognition/thought.gd").CONFUSION])
	for need_id in content.need_set().ids():
		asked.append(["need", need_id])
	for category in preload("res://src/domain/content/core_mind.gd").category_ids():
		asked.append(["category", category])
	if content.composition != null:
		for affordance in content.composition.affordances():
			for axis_id in affordance.blocked_by:
				for band in affordance.blocked_by[axis_id]:
					asked.append(["state", "%s:%s" % [axis_id, band]])
	var result := {}
	for pair in asked:
		if not has_drawing(pair[0], String(pair[1])):
			result["%s:%s" % pair] = true
	var names: Array = result.keys()
	names.sort()
	return names
