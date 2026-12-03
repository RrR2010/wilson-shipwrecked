extends Node3D
## The count is read from World; stems and leaves remain after depletion.

@export_range(1, 8) var capacity := 3
@export var variation := 0.0

var _fruits: Array[MeshInstance3D] = []


func _ready() -> void:
	var leaves := [
		_make_material("355931"), _make_material("4a7135"), _make_material("658347")
	]
	var stem_mat := _make_material("665035")
	var fruit_mats := [_make_material("e79739"), _make_material("d77b30")]
	var base := Vector3(0.0, 0.05, 0.0)
	var crown := Vector3(-0.05, 0.78, 0.0)
	_stem(base, crown, 0.070, stem_mat)
	var crown_outer := 0.48 if capacity <= 3 else 0.70
	for i in range(7):
		var angle := variation + TAU * i / 7.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var y := 0.50 + 0.37 * (0.5 + 0.5 * sin(float(i) * 2.4))
		var fork := radial * crown_outer + Vector3.UP * y
		_stem(base.lerp(crown, 0.47 + 0.13 * (i % 3)), fork, 0.037, stem_mat)
		_leaf(fork * 0.80, fork + radial * 0.30 - Vector3.UP * 0.12, 0.18, leaves[i % leaves.size()])
		var cross := radial.cross(Vector3.UP)
		_leaf(fork * 0.84, fork + cross * 0.27 + Vector3.UP * 0.09, 0.125, leaves[(i + 1) % leaves.size()])
	for i in range(capacity):
		var a := variation + i * TAU / capacity
		var radius := 0.29 if capacity <= 3 else 0.47 + 0.09 * (i % 2)
		var spot := Vector3(cos(a) * radius, 0.91 - (i % 3) * 0.09, sin(a) * radius)
		_stem(crown.lerp(base, 0.21), spot - Vector3.UP * 0.04, 0.020, stem_mat)
		var fruit := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.122
		shape.height = 0.245
		shape.radial_segments = 7
		shape.rings = 4
		shape.material = fruit_mats[i % 2]
		fruit.name = "Fruit%02d" % (i + 1)
		fruit.mesh = shape
		fruit.position = spot
		fruit.scale = Vector3(1.0, 0.9, 0.91)
		fruit.rotation.z = 0.26 * sin(a)
		_fruits.append(fruit)
		add_child(fruit)
	project_quantity(0)


func project_quantity(quantity: int) -> void:
	for i in range(_fruits.size()):
		_fruits[i].visible = i < quantity


## Reserve an existing fruit without changing what the player can see. The last
## visible slot is the one that disappears when the World's count drops by one.
func contact_fruit(quantity: int, near: Vector3) -> MeshInstance3D:
	var count := clampi(quantity, 0, _fruits.size())
	if count == 0:
		return null
	var nearest := 0
	for i in range(1, count):
		if _fruits[i].global_position.distance_squared_to(near) < _fruits[nearest].global_position.distance_squared_to(near):
			nearest = i
	var selected := _fruits[nearest]
	_fruits[nearest] = _fruits[count - 1]
	_fruits[count - 1] = selected
	return selected


func _make_material(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html(hex)
	mat.roughness = 0.94
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _stem(a: Vector3, b: Vector3, thickness: float, mat: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	var branch := CylinderMesh.new()
	branch.top_radius = thickness * 0.62
	branch.bottom_radius = thickness
	branch.height = a.distance_to(b)
	branch.radial_segments = 5
	branch.rings = 0
	branch.material = mat
	part.name = "Fork"
	part.mesh = branch
	part.position = a.lerp(b, 0.5)
	part.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	add_child(part)


func _leaf(a: Vector3, b: Vector3, width: float, mat: StandardMaterial3D) -> void:
	var sideways := (b - a).cross(Vector3.UP).normalized() * width
	var mid := a.lerp(b, 0.47)
	var fold := mid + Vector3.UP * 0.092
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for triangle in [[a, mid + sideways, fold], [fold, mid + sideways, b], [a, fold, mid - sideways], [fold, b, mid - sideways]]:
		var normal: Vector3 = (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
		if normal.y < 0.0:
			normal = -normal
			triangle.reverse()
		surface.set_normal(normal)
		for point in triangle:
			surface.add_vertex(point)
	var part := MeshInstance3D.new()
	part.name = "FoldedLeaf"
	part.mesh = surface.commit()
	add_child(part)
