extends SceneTree

## Rebuild the checked-in, self-contained Godot scene from the Blender GLB:
## godot --headless --path . --script tools/art/pack_diorama_shelter.gd

const SOURCE := "res://assets/models/structures/diorama_shelter.glb"
const OUTPUT := "res://assets/models/structures/diorama_shelter.scn"


func _initialize() -> void:
	var importer := GLTFDocument.new()
	var state := GLTFState.new()
	var error := importer.append_from_file(SOURCE, state)
	if error != OK:
		_fail("Reading GLB failed", error)
		return
	var model := importer.generate_scene(state) as Node3D
	if model == null:
		_fail("GLB has no 3D scene", ERR_INVALID_DATA)
		return
	for name in ["CampDressing", "BaseFrame", "PostLeft", "PostRight", "SleepingArea", "CrossBeam", "RoofA", "RoofB", "RoofC"]:
		if model.find_child(name, true, false) == null:
			model.free()
			_fail("Missing GLB node: " + name, ERR_INVALID_DATA)
			return
	var packed := PackedScene.new()
	error = packed.pack(model)
	model.free()
	if error != OK:
		_fail("Packing the Godot scene failed", error)
		return
	error = ResourceSaver.save(packed, OUTPUT, ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_fail("Saving the Godot scene failed", error)
		return
	if not ResourceLoader.get_dependencies(OUTPUT).is_empty():
		_fail("Packed scene unexpectedly needs another resource", ERR_INVALID_DATA)
		return
	print("PASS pack_diorama_shelter")
	quit(0)


func _fail(message: String, error: Error) -> void:
	push_error("%s: %s" % [message, error_string(error)])
	quit(1)
