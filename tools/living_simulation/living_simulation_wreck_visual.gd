extends Node3D
## A broken section of hull, a leaning spar and the remnant of a dyed sail.
## The parent remains the original actionable relic; no collision is added.

var _planks: Array[StandardMaterial3D] = []
var _endgrain: StandardMaterial3D
var _rope: StandardMaterial3D
var _sail: StandardMaterial3D
var _seam: StandardMaterial3D


func _ready() -> void:
	for sibling in ["Mast", "CrossBar", "SailScrap"]:
		var marker := get_parent().get_node_or_null(sibling) as Node3D
		if marker != null:
			marker.hide()
	for hex in ["694735", "95694b", "7d5740"]:
		_planks.append(_material(hex))
	_endgrain = _material("ae8158")
	_rope = _material("c4a66a")
	_sail = _material("b78957", true)
	_seam = _material("825847", true)

	var base := Vector3(-0.46, 0.12, 0.13)
	var top := Vector3(-0.97, 2.33, -0.15)
	var yard_left := Vector3(-1.59, 1.80, -0.02)
	var yard_right := Vector3(0.31, 1.54, -0.10)
	_wood("LeaningMast", base, top, 0.106, 0.061, _planks[1])
	_wood("BrokenYard", yard_left, yard_right, 0.065, 0.041, _planks[0])
	_wood("MastBrace", Vector3(0.33, 0.22, 0.44), base.lerp(top, 0.42), 0.068, 0.057, _planks[2])
	for t in [0.70, 0.72, 0.74]:
		_wood("Lashing", base.lerp(top, t), base.lerp(top, t + 0.014), 0.108, 0.108, _rope)
	# Organic contour comes from varying grain courses, not scaling a cuboid.
	for row in range(3):
		var y := float(row) * 0.15
		var strip := []
		for i in range(7):
			var t := float(i) / 6.0
			var x := lerpf(-1.06 - row * 0.05, 0.67 - row * 0.15, t)
			var z := 0.27 + 0.38 * sin(PI * t) + row * 0.065
			var rise := pow(absf(2.0 * t - 1.0), 2.0) * 0.23
			var p := Vector3(x, 0.09 + y + rise, z)
			strip.append(p)
			strip.append(p + Vector3(0.0, 0.133 + 0.02 * sin(i * 3.4 + row), -0.026))
		_ribbon("CurvedHullCourse", strip, _planks[row])
	for i in range(3):
		var x := -0.84 + i * 0.44
		var h := 0.46 + i * 0.06
		var rib := Vector3(x, h, 0.61)
		_wood("HullRib", Vector3(x, 0.055, 0.21), rib, 0.055, 0.044, _planks[0])
		_wood("ExposedWood", rib - Vector3.UP * 0.022, rib, 0.045, 0.040, _endgrain)

	var torn: Array = [
		Vector3(-1.58, 1.77, -0.005), Vector3(-1.43, 1.06, 0.095),
		Vector3(-1.32, 1.74, 0.096), Vector3(-1.17, 1.17, 0.19),
		Vector3(-1.04, 1.70, 0.14), Vector3(-0.94, 0.98, 0.24),
		Vector3(-0.74, 1.64, 0.126), Vector3(-0.72, 1.14, 0.19),
		Vector3(-0.51, 1.61, 0.045), Vector3(-0.58, 1.33, 0.12),
	]
	_ribbon("TornSail", torn, _sail)
	var hem: Array = []
	for i in range(0, torn.size(), 2):
		hem.append(torn[i] + Vector3(0.0, -0.035, 0.006))
		hem.append(torn[i] + Vector3(0.0, -0.085, 0.009))
	_ribbon("SailHem", hem, _seam)


func _material(hex: String, two_sided := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.html(hex)
	material.roughness = 0.92
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _wood(label: String, a: Vector3, b: Vector3, lower: float, upper: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = lower
	mesh.top_radius = upper
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = (a + b) * 0.5
	node.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	add_child(node)


func _ribbon(label: String, points: Array, mat: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for i in range(0, points.size() - 2, 2):
		for index in [i, i + 1, i + 2, i + 2, i + 1, i + 3]:
			surface.add_vertex(points[index])
	surface.generate_normals()
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = surface.commit()
	# Thin wooden strips are visible from inside and outside the wreck.
	node.material_override = mat
	if label == "CurvedHullCourse":
		var sided := mat.duplicate() as StandardMaterial3D
		sided.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = sided
	add_child(node)
