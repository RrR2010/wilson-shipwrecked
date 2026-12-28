class_name SurfaceState
extends RefCounted

## Lays a surface state over a model, or takes it off. A state is a material in
## res://assets/materials/states (wet, rotten, dirty, burnt, worn); it fits any model.
## What sways in the wind is left bare: the layer would not move with it.
##
## Example:
##   SurfaceState.lay(crate, &"wet")        # soaked
##   SurfaceState.lay(crate, &"wet", 0.55)  # damp
##   SurfaceState.lay(crate, &"")           # as it was

const FOLDER := "res://assets/materials/states/%s.tres"
const STATES: Array[StringName] = [&"wet", &"rotten", &"dirty", &"burnt", &"worn"]

## "state|amount" -> the one material all things in that state share.
static var _layers: Dictionary = {}


## One state at a time on every mesh under `node`; `amount` 0 to 1 is how far it has come.
static func lay(node: Node, state: StringName, amount: float = 1.0) -> void:
	var layer: ShaderMaterial = null if state == &"" or amount <= 0.0 else _layer(state, amount)
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes + ([node] if node is MeshInstance3D else []):
		var under := mesh.get_active_material(0) as ShaderMaterial
		var sway = null if under == null else under.get_shader_parameter(&"sway")
		mesh.material_overlay = null if sway != null and sway > 0.0 else layer


## Opens in every layer the hole the paint opens so that the eye reaches what it watches.
static func clear_view(camera: Vector3, watched: Vector3, clearing: float) -> void:
	for layer in _layers.values():
		layer.set_shader_parameter(&"camera_at", camera)
		layer.set_shader_parameter(&"watched_at", watched)
		layer.set_shader_parameter(&"clearing", clearing)


static func _layer(state: StringName, amount: float) -> ShaderMaterial:
	var key := "%s|%.2f" % [state, amount]
	if not _layers.has(key):
		_layers[key] = (load(FOLDER % state) as ShaderMaterial).duplicate()
		_layers[key].set_shader_parameter(&"amount", amount)
	return _layers[key]
