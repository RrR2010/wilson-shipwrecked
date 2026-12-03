extends Node3D
## Driftwood and sailcloth resting prop. Its origin and facing preserve the
## existing RestSpot: the head is at negative X and the sleeping axis is X.

var _wood: StandardMaterial3D
var _endgrain: StandardMaterial3D
var _rope: StandardMaterial3D
var _batches: Dictionary = {}


func _ready() -> void:
	for key in ["Mat", "Pillow", "Headboard"]:
		var old := get_parent().get_node_or_null(key) as GeometryInstance3D
		if old != null:
			old.hide()
	_wood = _mat("735036")
	_endgrain = _mat("a8794d")
	_rope = _mat("bf985b")
	var straw := [_mat("9b703e"), _mat("bc9152"), _mat("ae8147")]
	var canvas := _mat("b9894c")
	var faded_canvas := _mat("d3b774")
	var blanket := _mat("487d73")
	var stitched := _mat("83a18c")
	var cream := _mat("dbc69e")

	for side in [-1.0, 1.0]:
		var z: float = side * 0.425
		_log("DriftwoodRail", Vector3(-1.11, 0.20, z), Vector3(1.10, 0.18, z + side * 0.025), 0.058, 0.045)
		for i in range(2):
			var x := -0.88 if i == 0 else 0.88
			var rise := 0.40 if i == 0 else 0.24
			_log("SplayedFoot", Vector3(x * 1.08, 0.025, z * 1.10), Vector3(x, rise, z * 0.97), 0.054, 0.041)
			for j in range(4):
				var along := x + (float(j) - 1.5) * 0.027
				_ring("RailLashing", Vector3(along, 0.198, z), Vector3.RIGHT, 0.063, 0.012)
		_log("SideWeft", Vector3(-0.97, 0.246, z*0.97), Vector3(0.98, 0.245, z*0.97), 0.018, 0.015, _rope)
	for i in range(2):
		var x := -0.91 if i == 0 else 0.92
		_log("Crosspiece", Vector3(x, 0.174, -0.49), Vector3(x + 0.035, 0.166, 0.49), 0.049, 0.047)
	_log("PillowRest", Vector3(-0.88, 0.337, -0.413), Vector3(-0.93, 0.357, 0.430), 0.033, 0.039)
	for i in range(23):
		var x := -0.91 + i * 0.082
		var dip := 0.019 + 0.020 * cos(x * 1.2)
		_log("WovenReed", Vector3(x, 0.239, -0.402), Vector3(x+0.016, 0.239 - dip, 0), 0.017, 0.016, straw[i % 3])
		_log("WovenReed", Vector3(x+0.016, 0.239 - dip, 0), Vector3(x+0.024, 0.235, 0.407), 0.016, 0.019, straw[i % 3])
	for z in [-0.31, -0.155, 0.15, 0.31]:
		_log("BindingCord", Vector3(-0.94, 0.245, z), Vector3(0.96, 0.238, z), 0.009, 0.009, _rope)
	_pad("ThinSailclothPad", Vector3(-0.13, 0.242, 0), Vector3(0.811, 0.053, 0.368), canvas)
	_pad("SailScrapPillow", Vector3(-0.689, 0.309, -0.025), Vector3(0.224, 0.112, 0.294), cream)
	_pad("PillowPatch", Vector3(-0.666, 0.405, -0.132), Vector3(0.102, 0.015, 0.101), faded_canvas)
	_pad("WeatheredBlanket", Vector3(0.578, 0.273, -0.008), Vector3(0.374, 0.060, 0.366), blanket)
	_pad("BlanketFold", Vector3(0.405, 0.315, -0.012), Vector3(0.115, 0.040, 0.362), blanket)
	for x in [0.413, 0.461, 0.812]:
		_log("StitchedHem", Vector3(x, 0.330, -0.332), Vector3(x + 0.008, 0.327, 0.321), 0.010, 0.009, stitched)
	for i in range(10):
		var z := -0.305 + i * 0.067
		_log("FrayedCanvas", Vector3(0.92, 0.280, z), Vector3(1.00 + 0.025 * sin(i * 3.97), 0.242 - 0.021 * cos(i * 2.3), z + 0.009), 0.010, 0.004, stitched)

	var combined := ArrayMesh.new()
	for surface: SurfaceTool in _batches.values():
		surface.index()
		surface.commit(combined)
	var visual := MeshInstance3D.new()
	visual.name = "DriftwoodCot"
	visual.mesh = combined
	add_child(visual)
	_batches.clear()


func _mat(hex: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(hex)
	material.roughness = 0.96
	return material


func _log(label: String, a: Vector3, b: Vector3, radius_a: float, radius_b: float, tint: Material = null) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 0
	mesh.height = a.distance_to(b)
	mesh.bottom_radius = radius_a
	mesh.top_radius = radius_b
	mesh.material = _wood if tint == null else tint
	var axis := (b - a).normalized()
	_part(label, (a + b) * 0.5, mesh, Quaternion(Vector3.UP, axis))
	if tint == null:
		_cap(a, axis, radius_a)
		_cap(b, -axis, radius_b)


func _cap(at: Vector3, axis: Vector3, radius: float) -> void:
	var cap := CylinderMesh.new()
	cap.radial_segments = 6
	cap.rings = 0
	cap.height = 0.004
	cap.top_radius = radius * 0.81
	cap.bottom_radius = cap.top_radius
	cap.material = _endgrain
	_part("CutEnd", at - axis * 0.001, cap, Quaternion(Vector3.UP, axis))


func _ring(label: String, at: Vector3, axis: Vector3, radius: float, cord: float) -> void:
	var loop := TorusMesh.new()
	loop.inner_radius = radius - cord * 0.5
	loop.outer_radius = radius + cord * 0.5
	loop.rings = 10
	loop.ring_segments = 5
	loop.material = _rope
	_part(label, at, loop, Quaternion(Vector3.UP, axis))


func _pad(label: String, at: Vector3, r: Vector3, tint: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(tint)
	var ring := PackedVector2Array([Vector2(-0.78, -1), Vector2(0.78, -1), Vector2(1, -0.73), Vector2(1, 0.73), Vector2(0.78, 1), Vector2(-0.78, 1), Vector2(-1, 0.73), Vector2(-1, -0.73)])
	for i in range(ring.size()):
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		var outer_a := Vector3(p.x * r.x, 0, p.y * r.z)
		var outer_b := Vector3(q.x * r.x, 0, q.y * r.z)
		var rim_a := outer_a * 0.76 + Vector3.UP * r.y * (0.65 + 0.06 * sin(i * 4.0))
		var rim_b := outer_b * 0.76 + Vector3.UP * r.y * (0.65 + 0.06 * sin((i + 1) % ring.size() * 4.0))
		_tri(surface, outer_a, outer_b, rim_b)
		_tri(surface, outer_a, rim_b, rim_a)
		_tri(surface, rim_a, rim_b, Vector3.UP * r.y)
		_tri(surface, outer_b, outer_a, Vector3.DOWN * r.y * 0.23)
	_part(label, at, surface.commit())


func _tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(v)


func _part(_label: String, at: Vector3, model: Mesh, orientation := Quaternion.IDENTITY) -> void:
	# The cot never moves internally, so combine its pieces by material.
	# This keeps the weave and rope detail to a handful of draw calls.
	var mat := model.surface_get_material(0)
	if not _batches.has(mat):
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(mat)
		_batches[mat] = builder
	var surface: SurfaceTool = _batches[mat]
	surface.append_from(model, 0, Transform3D(Basis(orientation), at))
