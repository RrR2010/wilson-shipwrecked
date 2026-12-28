class_name SurfaceState
extends RefCounted

## Lays a surface state over a model, or takes it off. A state is a material in
## res://assets/materials/states (wet, rotten, dirty, burnt, worn); it fits any model.
##
## Example:
##   SurfaceState.lay(crate, &"wet")        # soaked
##   SurfaceState.lay(crate, &"wet", 0.4)   # drying
##   SurfaceState.lay(crate, &"")           # as it was

const FOLDER := "res://assets/materials/states/%s.tres"
const STATES: Array[StringName] = [&"wet", &"rotten", &"dirty", &"burnt", &"worn"]


## One state at a time on every mesh under `node`; `amount` 0 to 1 is how far it has come.
static func lay(node: Node, state: StringName, amount: float = 1.0) -> void:
	var layer: ShaderMaterial = null
	if state != &"" and amount > 0.0:
		layer = (load(FOLDER % state) as ShaderMaterial).duplicate()
		layer.set_shader_parameter(&"amount", amount)
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in meshes + ([node] if node is MeshInstance3D else []):
		mesh.material_overlay = layer
