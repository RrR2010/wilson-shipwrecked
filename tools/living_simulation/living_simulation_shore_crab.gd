extends Node3D
## Tiny ornamental shore fauna, with no actor, inventory, or collision state.

const PERIOD := 13.0
var _home := Vector3.ZERO
var _far := Vector3.ZERO
var _phase := 0.0
var _stride := 0.0
var _body: Node3D
var _legs: Array[Node3D] = []
var _claws: Array[Node3D] = []
var _shell: StandardMaterial3D
var _edge: StandardMaterial3D
var _dark: StandardMaterial3D
var _cream: StandardMaterial3D


func mount(home: Vector3, far: Vector3, initial_phase: float, size: float) -> void:
	_home = home
	_far = far
	_phase = initial_phase
	var tangent := _home.direction_to(_far)
	rotation.y = atan2(-tangent.z, tangent.x)
	scale = Vector3.ONE * size
	_shell = _material(Color("#ca713d"))
	_edge = _material(Color("#ac552f"))
	_dark = _material(Color("#322a26"))
	_cream = _material(Color("#ddab78"))
	_body = Node3D.new()
	_body.name = "ShellAndPincers"
	add_child(_body)
	_round(_body, Vector3(0, 0.158, 0), Vector3(0.25, 0.134, 0.181), _shell, 8)
	_round(_body, Vector3(0, 0.121, -0.03), Vector3(0.215, 0.086, 0.18), _edge, 8)
	for side in [-1.0, 1.0]:
		var eye := Vector3(side * 0.080, 0.235, -0.067)
		_bar(_body, eye - Vector3.UP * 0.062, eye, 0.014, _cream)
		_round(_body, eye, Vector3.ONE * 0.030, _dark, 6)
		for row in 3:
			var leg := Node3D.new()
			leg.position = Vector3(side * 0.085, 0.119, (row - 1) * 0.050)
			_body.add_child(leg)
			_legs.append(leg)
			var knee := Vector3(side * (0.107 - row * 0.009), 0.032, (row - 1) * 0.032)
			var foot := knee + Vector3(side * 0.050, -0.128, (row - 1) * 0.029)
			_bar(leg, Vector3.ZERO, knee, 0.018, _edge)
			_bar(leg, knee, foot, 0.013, _edge)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.092, 0.144, -0.058)
		_body.add_child(arm)
		_claws.append(arm)
		var wrist := Vector3(side * 0.080, 0.014, -0.084)
		_bar(arm, Vector3.ZERO, wrist, 0.025, _edge)
		var claw_scale := 1.18 if side > 0.0 else 0.78
		_round(arm, wrist, Vector3(0.096, 0.055, 0.092) * claw_scale, _shell, 7)
		var pincer := wrist + Vector3(0, 0.003, -0.031)
		_bar(arm, pincer, pincer + Vector3(side * 0.022, 0.006, -0.054) * claw_scale, 0.014, _cream)
		_bar(arm, pincer - Vector3(side * 0.028, 0, 0), pincer + Vector3(-side * 0.024, 0.0, -0.040) * claw_scale, 0.011, _shell)
	project_motion(0.0, 0.0)


func project_motion(delta: float, storm: float) -> void:
	var old_t := _patrol_position(_phase)
	_phase = fposmod(_phase + clampf(delta, 0.0, 0.08) * lerpf(1.0, 0.28, storm) / PERIOD, 1.0)
	var t := _patrol_position(_phase)
	position = _home.lerp(_far, t)
	_stride = fposmod(_stride + absf(t - old_t) * 31.5, TAU)
	var walking := smoothstep(0.0, 0.65, 48.0 * absf(t - old_t) / maxf(0.01, delta))
	_body.position.y = 0.014 * walking * (1.0 + sin(_stride * 2.0))
	_body.rotation.z = 0.042 * walking * cos(_stride)
	for i in _legs.size():
		var sign_side := -1.0 if i < 3 else 1.0
		_legs[i].rotation.y = sign_side * walking * sin(_stride + i * 2.05) * 0.36
		_legs[i].rotation.z = sign_side * walking * maxf(0.0, cos(_stride + i * 2.05)) * 0.16
	for i in _claws.size():
		_claws[i].rotation.x = sin(_phase * TAU * 4.0 + i * 1.9) * (0.16 if walking < 0.01 else 0.08)


func _patrol_position(cycle: float) -> float:
	return smoothstep(0.17, 0.37, cycle) * (1.0 - smoothstep(0.51, 0.88, cycle))


func _round(parent: Node3D, center: Vector3, size: Vector3, material: Material, sides: int) -> void:
	var geometry := SphereMesh.new()
	geometry.radial_segments = sides
	geometry.rings = 3
	var part := _part(parent, geometry, material)
	part.position = center
	part.scale = size


func _bar(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var geometry := CylinderMesh.new()
	geometry.top_radius = width * 0.67
	geometry.bottom_radius = width
	geometry.height = a.distance_to(b)
	geometry.radial_segments = 5
	geometry.rings = 1
	var part := _part(parent, geometry, material)
	part.position = a.lerp(b, 0.5)
	part.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _part(parent: Node3D, geometry: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = geometry
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _material(paint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = paint
	material.roughness = 0.91
	return material
