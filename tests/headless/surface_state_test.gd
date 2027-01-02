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
	await _the_island_shows_wet_and_rot()
	for failure in _failures:
		push_error(failure)
	print("PASS surface_state_test" if _failures.is_empty() else "FAIL surface_state_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


## In the first island scene, a soaked thing is laid wet and a rotten one rotten.
func _the_island_shows_wet_and_rot() -> void:
	var scene = load("res://scenes/first_island.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	var run = scene.run
	var made := {}
	for entity in run.owners.entities.entities():
		var definition = run.content.get_entity_definition(entity.type_id)
		if entity.point == null or definition == null or definition.composition == null \
				or float(scene.look.of(String(entity.type_id.value)).get("sway", 0.0)) > 0.0:
			continue
		for axis in definition.composition.axes:
			for wanted in [[&"moisture", "soaked", &"wet"], [&"decay", "rotten", &"rotten"]]:
				if axis.id == wanted[0] and not made.has(wanted[2]) and not made.values().has(String(entity.id.value)):
					entity.set_property_override(axis.band_property_id, wanted[1])
					made[wanted[2]] = String(entity.id.value)
	var view: Dictionary = scene.RunView.of(run, scene.view)
	scene.things.show_view(view, view)
	for state in [&"wet", &"rotten"]:
		_expect(made.has(state), "something on the island can be %s" % state)
		var shown: Array = view.surfaces.get(made.get(state, ""), [])
		_expect(shown == [state, 1.0], "the view says it is %s: %s" % [state, shown])
		var node: Node3D = scene.things.node_of(made.get(state, ""))
		var worn: Array = [] if node == null else node.find_children("*", "MeshInstance3D", true, false).filter(
				func(mesh) -> bool: return mesh.material_overlay != null)
		_expect(node != null and not worn.is_empty(), "and it shows %s" % state)
	scene.free()


func _expect(truth: bool, what: String) -> void:
	if not truth:
		_failures.append(what)
