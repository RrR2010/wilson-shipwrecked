extends "res://tests/headless/support/memory_case.gd"

## How a thought is turned into pictures: the fixed order, and that nothing missing
## ever stops it. What it looks like is for the preview tool.

const Row = preload("res://src/infrastructure/presentation/thought_row.gd")
const IconLibrary = preload("res://src/infrastructure/presentation/thought_icon_library.gd")
const Studio = preload("res://src/infrastructure/presentation/thing_portrait_studio.gd")
const Balloon = preload("res://src/infrastructure/presentation/thought_balloon.gd")
const MAP := "res://assets/icons/thought/icon_map.json"


func _run() -> void:
	_the_order_is_fixed()
	_every_drawing_is_there()
	_what_is_missing_is_told_and_stops_nothing()
	_a_thing_without_a_model_has_a_shape()
	_the_domain_does_not_know_the_pictures()
	_completed = true


func _the_order_is_fixed() -> void:
	expect_equal(_places(_stories.stories.lamp_and_cupboard[1]), ["target:object", "held:object", "intent:intent", "obstacle:state", "emotion:emotion"], "a plan")
	expect_equal(_places(_stories.stories.crab_then_buoy[0]), ["target:object", "happened:happened"], "what hurt him")
	expect_equal(_places(_stories.stories.something_round[0]), ["target:trait", "emotion:emotion"], "a feeling of long ago")
	expect_equal(_places({"mode": "thinking", "need": "thirst", "intent": "drink"}), ["target:need", "intent:intent"], "a need")
	expect_equal(_places({"mode": "feeling", "target": {"category": "creature"}, "emotion": "fear"}), ["target:category", "emotion:emotion"], "only what sort of thing")


func _places(record: Dictionary) -> Array:
	return Row.of(record).map(func(place): return "%s:%s" % [place.place, place.family])


func _every_drawing_is_there() -> void:
	var library := IconLibrary.new()
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	for family in IconLibrary.FAMILIES:
		for key in map[family]:
			expect(library.has_drawing(family, key), "%s %s has its drawing" % [family, key])
	for kind in map.object_models:
		expect(library.model_of(kind) != null, "%s has its model" % kind)


func _what_is_missing_is_told_and_stops_nothing() -> void:
	var content = load_pack(memory_pack()).value
	var library := IconLibrary.new()
	var studio := Studio.new(content, library)
	var balloon := Balloon.new(library, studio)
	balloon.show_thought({"mode": "thinking", "thought_id": "a", "need": "itch", "intent": "scratch", "emotion": "whimsy"})
	expect(balloon.visible, "the thought still shows")
	expect_equal(library.missing.keys(), ["need:itch", "intent:scratch", "emotion:whimsy"], "and what had no drawing is told")
	balloon.show_thought({})
	expect(not balloon.visible, "nothing on his mind, nothing shown")
	var names: Array = library.missing_for(content)
	expect(names.has("intent:pat") and not names.has("intent:drink"), "the tool lists what a pack lacks: %s" % [names])
	balloon.free()
	studio.free()


func _a_thing_without_a_model_has_a_shape() -> void:
	var content = load_pack(memory_pack()).value
	var library := IconLibrary.new()
	var studio := Studio.new(content, library)
	for object in _stories.objects:
		var shape: Node3D = studio.plain_shape(object.id)
		expect(studio.can_picture(object.id) and shape.get_child_count() > 0, "%s has a shape" % object.id)
		shape.free()
	expect_equal(library.colour_of_part(content.get_entity_definition(DomainId.entity_type(&"red_buoy")), content.get_entity_definition(DomainId.entity_type(&"red_buoy")).composition.main_part(), content), library.colour_of("red"), "in its own colour")
	studio.free()


func _the_domain_does_not_know_the_pictures() -> void:
	for folder in ["res://src/domain", "res://src/application"]:
		for path in _scripts(folder):
			var text := FileAccess.get_file_as_string(path)
			expect(not text.contains("infrastructure/presentation") and not text.contains("assets/"), "%s knows no picture" % path)


func _scripts(folder: String) -> Array:
	var found: Array = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			found.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(name)))
	return found
