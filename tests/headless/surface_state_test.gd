extends SceneTree

## Every surface state loads, lays over any model, fades by amount and comes off.

const SurfaceState = preload("res://src/infrastructure/presentation/diorama/surface_state.gd")
const MODELS := ["res://assets/models/drafts/castaway/bench_simple.glb", "res://assets/models/drafts/castaway/bucket.glb",
		"res://assets/models/drafts/crate/plank.glb"]

var _failures: Array[String] = []


func _initialize() -> void:
	for path in MODELS:
		var model: Node3D = (load(path) as PackedScene).instantiate()
		var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
		if model is MeshInstance3D:
			meshes.append(model)
		_expect(not meshes.is_empty(), "%s has meshes" % path)
		for state in SurfaceState.STATES:
			SurfaceState.lay(model, state, 0.5)
			for mesh in meshes:
				var layer := mesh.material_overlay as ShaderMaterial
				_expect(layer != null and layer.get_shader_parameter(&"amount") == 0.5, "%s: %s is laid" % [path, state])
		SurfaceState.lay(model, &"")
		_expect(meshes.all(func(mesh) -> bool: return mesh.material_overlay == null), "%s: the state comes off" % path)
		model.free()
	for failure in _failures:
		push_error(failure)
	print("PASS surface_state_test" if _failures.is_empty() else "FAIL surface_state_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _expect(truth: bool, what: String) -> void:
	if not truth:
		_failures.append(what)
