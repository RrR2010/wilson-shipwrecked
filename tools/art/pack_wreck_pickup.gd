extends SceneTree

## Rebuild the checked-in, self-contained Godot scene from the Blender GLBs:
## godot --headless --path . --script tools/art/pack_wreck_pickup.gd

const DIR := "res://assets/models/props/"


func _initialize() -> void:
	if _pack("wreck_crate", []) and _pack("salvage_spyglass", ["ANCHOR_GRIP"]):
		print("PASS pack_wreck_pickup")
		quit(0)


func _pack(asset: String, anchors: Array[String]) -> bool:
	var source := DIR + asset + ".glb"
	var output := DIR + asset + ".scn"
	var importer := GLTFDocument.new()
	var state := GLTFState.new()
	var error := importer.append_from_file(source, state)
	if error != OK:
		_fail("Reading GLB failed", error)
		return false
	var model := importer.generate_scene(state) as Node3D
	if model == null:
		_fail("GLB has no 3D scene", ERR_INVALID_DATA)
		return false
	for name in anchors:
		if model.find_child(name, true, false) == null:
			model.free()
			_fail("Missing GLB node: " + name, ERR_INVALID_DATA)
			return false
	var packed := PackedScene.new()
	error = packed.pack(model)
	model.free()
	if error != OK:
		_fail("Packing the Godot scene failed", error)
		return false
	error = ResourceSaver.save(packed, output, ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_fail("Saving the Godot scene failed", error)
		return false
	if not ResourceLoader.get_dependencies(output).is_empty():
		_fail("Packed scene unexpectedly needs another resource", ERR_INVALID_DATA)
		return false
	return true


func _fail(message: String, error: Error) -> void:
	push_error("%s: %s" % [message, error_string(error)])
	quit(1)
