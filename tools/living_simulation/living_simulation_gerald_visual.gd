extends Node3D
## Gerald's local presentation only. The existing body still owns all motion,
## collision and semantic position. The bird faces +Z in model space.

var _actor: CharacterBody3D
var _body: Node3D
var _head: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _ankles: Array[Node3D] = []
var _eyes: Array[MeshInstance3D] = []
var _phase := 0.0
var _stride := 0.0
var _facing := 0.65
var _moving := 0.0


func _ready() -> void:
	_actor = get_parent() as CharacterBody3D
	for key in ["Body", "Head", "WingLeft", "WingRight", "Beak"]:
		var old := _actor.get_node_or_null(key) as GeometryInstance3D
		if old != null:
			old.hide()
	var teal := _mat("347873")
	var dark_teal := _mat("235653")
	var green := _mat("478878")
	var scraps := _mat("66a18a")
	var cream := _mat("f3dcaa")
	var gold := _mat("d89445")
	var coral := _mat("a65d3f")
	var black := _mat("272924")

	_body = _pivot(self, "FeatheredBody", Vector3.ZERO)
	var breast := _facet(_body, "Breast", Vector3(0, 0.58, 0.04), Vector3(0.31, 0.29, 0.43), teal)
	breast.rotation_degrees.x = -11
	_facet(_body, "ThroatBib", Vector3(0, 0.67, 0.27), Vector3(0.223, 0.241, 0.205), cream)
	_head = _pivot(_body, "Head", Vector3(0, 0.69, 0.24))
	_facet(_head, "Crown", Vector3(0, 0.245, 0.088), Vector3(0.228, 0.22, 0.237), green)
	_facet(_head, "Chin", Vector3(0, 0.119, 0.225), Vector3(0.170, 0.118, 0.143), cream)
	_facet(_head, "Forehead", Vector3(0, 0.274, 0.265), Vector3(0.166, 0.125, 0.095), scraps)
	_spindle(_head, "CurvedBeak", Vector3(0, 0.204, 0.265), Vector3(0, 0.173, 0.516), Vector2(0.100, 0.079), Vector2(0.023, 0.026), gold, 7)
	_spindle(_head, "BeakUnder", Vector3(0, 0.150, 0.288), Vector3(0, 0.161, 0.501), Vector2(0.080, 0.028), Vector2(0.017, 0.014), coral, 7)
	for side in [-1.0, 1.0]:
		_facet(_head, "OchreCheek", Vector3(side * 0.173, 0.187, 0.223), Vector3(0.056, 0.071, 0.074), gold)
		_facet(_head, "EyeRing", Vector3(side * 0.182, 0.278, 0.245), Vector3(0.047, 0.065, 0.070), cream)
		_eyes.append(_facet(_head, "Eye", Vector3(side * 0.210, 0.282, 0.268), Vector3(0.041, 0.047, 0.047), black))
		_facet(_head, "EyeCatchlight", Vector3(side * 0.233, 0.301, 0.287), Vector3.ONE * 0.013, cream)
	for i in range(3):
		_feather(_head, "SweptCrest", Vector3(0.033 * (i - 1), 0.383, 0.105 - 0.033 * i),
			Vector3(0.047 * (i - 1), 0.503 - 0.036 * i, -0.04 - 0.027 * i), 0.041, teal if i == 2 else green)
	_tail = _pivot(_body, "TailFan", Vector3(0, 0.57, -0.28))
	for i in range(5):
		_feather(_tail, "TailFeather", Vector3(0.045 * (i - 2), 0, 0),
			Vector3(0.094 * (i - 2), 0.135 - 0.011 * abs(i - 2), -0.45 + 0.035 * abs(i - 2)), 0.084, teal if i % 2 == 1 else dark_teal)
	for side in [-1.0, 1.0]:
		var wing := _pivot(_body, "WingPivot", Vector3(side * 0.235, 0.68, 0.14))
		_wings.append(wing)
		_facet(wing, "WingCoverts", Vector3(side * 0.032, -0.025, -0.119), Vector3(0.10, 0.136, 0.237), green)
		for i in range(4):
			var root := Vector3(side * (0.064 + i * 0.016), 0.058 - i * 0.049, -0.02 - i * 0.01)
			_feather(wing, "FlightFeather", root, root + Vector3(side * 0.011, -0.043, -0.42 + i * 0.043), 0.068,
				dark_teal if i >= 2 else (teal if i == 1 else scraps))
		var ankle := _pivot(self, "Foot", Vector3(side * 0.122, 0.01, 0.035))
		_ankles.append(ankle)
		_spindle(ankle, "Tarsus", Vector3(0, 0.43, -0.06), Vector3(0, 0.052, 0.02), Vector2(0.028, 0.026), Vector2(0.022, 0.022), coral, 6)
		for toe in [-1.0, 0.0, 1.0]:
			_spindle(ankle, "Toe", Vector3(0, 0.048, 0.014), Vector3(toe * 0.053, 0.023, 0.151 - absf(toe)*0.03),
				Vector2(0.020, 0.019), Vector2(0.009, 0.008), coral, 5)
	rotation.y = _facing


func project_pose(mode: String, delta: float) -> void:
	if _body == null or _actor == null or delta <= 0.0:
		return
	var dt := minf(delta, 0.11)
	_phase = fposmod(_phase + dt, TAU * 10.0)
	var motion := Vector2(_actor.velocity.x, _actor.velocity.z)
	var speed := motion.length()
	_moving = lerpf(_moving, clampf(speed / 1.45, 0.0, 1.0), 1.0 - exp(-12.0 * dt))
	_stride = fposmod(_stride + dt * speed * 11.0, TAU)
	if speed > 0.1:
		_facing = lerp_angle(_facing, atan2(motion.x, motion.y), 1.0 - exp(-11.0 * dt))
	rotation.y = _facing
	var gait := sin(_stride)
	var forage := pow(maxf(0.0, sin(_phase * 1.7)), 11.0) if mode == "beach" else 0.0
	_body.position.y = 0.015 * sin(_phase * 3.0) + 0.047 * absf(gait) * _moving
	_body.rotation.x = 0.08 * _moving
	_body.rotation.z = gait * 0.06 * _moving
	_head.rotation.x = 0.40 * forage * (1.0 - _moving) + 0.09 * gait * _moving
	_head.rotation.y = sin(_phase * (1.75 if mode == "lookout" else 0.98)) * 0.22 * (1.0 - _moving)
	_tail.rotation.x = 0.11 * sin(_phase * 2.3) + 0.10 * gait * _moving
	for i in range(2):
		var sign := -1.0 if i == 0 else 1.0
		var step := gait * sign
		_ankles[i].position.y = 0.015 + maxf(0.0, step) * 0.065 * _moving
		_ankles[i].position.z = 0.035 + step * 0.12 * _moving
		_ankles[i].rotation.x = 0.16 * step * _moving
		_wings[i].rotation.z = sign * (0.08 + 0.05 * cos(_phase * 2.8) + _moving * 0.14 * absf(gait))
		_wings[i].rotation.x = -0.06 * step * _moving
	var blink := fposmod(_phase, 4.9) > 4.78
	for eye in _eyes:
		eye.scale.y = 0.15 if blink else 1.0


func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var item := Node3D.new()
	item.name = label
	item.position = at
	parent.add_child(item, true)
	return item


func _mat(hex: String) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color.html(hex)
	result.roughness = 0.9
	return result


func _facet(parent: Node3D, label: String, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 10
	sphere.rings = 6
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]] * radii * 2.0
		var b := vertices[indices[i + 1]] * radii * 2.0
		var c := vertices[indices[i + 2]] * radii * 2.0
		if (b - a).cross(c - a).length_squared() > 0.00000001:
			_triangle(surface, a, b, c)
	return _mesh(parent, label, at, surface.commit())


func _spindle(parent: Node3D, label: String, a: Vector3, b: Vector3, from: Vector2, to: Vector2, mat: Material, sides: int) -> void:
	var axis := (b - a).normalized()
	var right := axis.cross(Vector3.UP).normalized()
	if right.is_zero_approx():
		right = Vector3.RIGHT
	var cross := right.cross(axis).normalized()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for i in range(sides):
		var t := TAU * float(i) / sides
		var u := TAU * float(i + 1) / sides
		var p := a + right * (cos(t)*from.x) + cross * (sin(t)*from.y)
		var q := a + right * (cos(u)*from.x) + cross * (sin(u)*from.y)
		var r := b + right * (cos(t)*to.x) + cross * (sin(t)*to.y)
		var s := b + right * (cos(u)*to.x) + cross * (sin(u)*to.y)
		_triangle(surface, p, q, r)
		_triangle(surface, q, s, r)
		_triangle(surface, a, q, p)
		_triangle(surface, b, r, s)
	_mesh(parent, label, Vector3.ZERO, surface.commit())


func _feather(parent: Node3D, label: String, base: Vector3, tip: Vector3, width: float, mat: Material) -> void:
	var axis := tip - base
	var lateral := axis.cross(Vector3.UP).normalized() * width
	var middle := base.lerp(tip, 0.48)
	var ridge := middle + Vector3.UP * width * 0.52
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for tri in [[base, middle + lateral, ridge], [ridge, middle + lateral, tip], [base, ridge, middle - lateral], [ridge, tip, middle - lateral]]:
		_triangle(surface, tri[0], tri[1], tri[2])
		_triangle(surface, tri[0], tri[2], tri[1])
	_mesh(parent, label, Vector3.ZERO, surface.commit())


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(v)


func _mesh(parent: Node3D, label: String, at: Vector3, geometry: Mesh) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.position = at
	item.mesh = geometry
	parent.add_child(item, true)
	return item
