extends Node3D
## A driftwood mallet and peg used only to show the existing construction action.

var _mallet: Node3D
var _peg: Node3D
var _chips: Array[MeshInstance3D] = []
var _chip_velocity: Array[Vector3] = []
var _chip_age := 0.5
var _last_count := -1


func mount(contact: Marker3D) -> void:
	var wood := _material("79533d")
	var endgrain := _material("af8054")
	var cloth := _material("7d8866")
	_mallet = Node3D.new()
	_mallet.name = "DriftwoodMallet"
	add_child(_mallet)
	_log(_mallet, Vector3(0, -0.13, 0), Vector3(0, 0.31, 0), 0.027, 0.031, wood)
	_log(_mallet, Vector3(-0.13, 0.298, 0), Vector3(0.13, 0.302, 0), 0.068, 0.057, endgrain)
	for j in range(5):
		var y := -0.09 + j * 0.024
		_log(_mallet, Vector3(0, y, 0), Vector3(0, y + 0.016, 0), 0.033, 0.033, cloth)
	_mallet.hide()

	_peg = Node3D.new()
	_peg.name = "Workpiece"
	add_child(_peg)
	_peg.global_position = contact.global_position
	# A short timber at the building edge gives the opening blows a
	# physical destination even before the larger structural posts appear.
	_log(_peg, Vector3(0.02, -0.69, 0.025), Vector3.ZERO, 0.103, 0.084, wood)
	_log(_peg, Vector3(0, -0.025, 0), Vector3.ZERO, 0.087, 0.085, endgrain)
	_peg.hide()

	var shard := PrismMesh.new()
	shard.size = Vector3(0.046, 0.026, 0.026)
	shard.material = endgrain
	for i in range(7):
		var chip := MeshInstance3D.new()
		chip.mesh = shard
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.hide()
		_chips.append(chip)
		var angle := float(i) * TAU / 7.0
		_chip_velocity.append(Vector3(cos(angle) * 0.74, 0.74 + 0.25 * sin(angle), sin(angle) * 0.72))
		add_child(chip)


func project(mallet_pose: Transform3D, working: bool, progress: int, total: int, delta: float) -> void:
	_mallet.visible = working
	_peg.visible = progress < total or working
	if working:
		_mallet.global_transform = mallet_pose
		if _last_count >= 0 and progress > _last_count:
			_chip_age = 0.0
	_last_count = progress
	var dt := clampf(delta / maxf(1.0, Engine.time_scale), 0.0, 0.05)
	_chip_age += dt
	for i in range(_chips.size()):
		var chip := _chips[i]
		chip.visible = _chip_age < 0.35
		if chip.visible:
			chip.global_position = _peg.global_position + _chip_velocity[i] * _chip_age
			chip.global_position.y -= 2.5 * _chip_age * _chip_age
			chip.rotation.z = _chip_age * (8.0 + i)


func _log(parent: Node3D, a: Vector3, b: Vector3, radius_a: float, radius_b: float, mat: Material) -> void:
	var segment := CylinderMesh.new()
	segment.height = a.distance_to(b)
	segment.bottom_radius = radius_a
	segment.top_radius = radius_b
	segment.radial_segments = 7
	segment.rings = 0
	segment.material = mat
	var mesh := MeshInstance3D.new()
	mesh.mesh = segment
	mesh.position = (a + b) * 0.5
	mesh.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	parent.add_child(mesh)


func _material(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html(hex)
	mat.roughness = 0.93
	return mat
