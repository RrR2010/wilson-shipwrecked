class_name LivingSimulationChestVisual
extends Node3D
## Visual-only hinge. Observe committed world truth; never commit from a pose.

const MODEL = preload("res://assets/models/props/salvage_chest.scn")
const OPEN_ANGLE := deg_to_rad(104.0)
const TRAVEL_SECONDS := 0.42

var _hinge: Node3D
var _grip: Node3D
var _content: Node3D
var _parcel: Node3D
var _progress := 0.0
var _initialized := false


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	_hinge = model.find_child("SOCKET_LID", true, false) as Node3D
	assert(_hinge != null, "The salvage chest scene requires a SOCKET_LID node")

	_grip = model.find_child("ANCHOR_GRIP", true, false) as Node3D
	_content = model.find_child("SOCKET_CONTENT", true, false) as Node3D
	_parcel = _make_parcel()
	_parcel.hide()
	add_child(_parcel)


func latch_position() -> Vector3:
	return _grip.global_position


func lid_progress() -> float:
	return _progress


func parcel_position() -> Vector3:
	# Nestle the rations near the front of the chest, not on its lid.
	return _content.to_global(Vector3(-0.025, 0.105, -0.185))


func project_parcel(is_inside: bool, is_held: bool, hand: Transform3D) -> void:
	_parcel.visible = is_held or (is_inside and _progress > 0.16)
	if is_held:
		_parcel.global_transform = hand
	elif is_inside:
		_parcel.global_transform = Transform3D(global_basis, parcel_position())


func _make_parcel() -> Node3D:
	var parcel := Node3D.new()
	parcel.name = "RationParcel"
	# A battered cloth bundle, tied with an ochre band. One model represents
	# the existing stored-food entity; it doesn't create two loose food props.
	_add_piece(parcel, "Dyed sailcloth", Vector3.ZERO, Vector3(0.34, 0.22, 0.21), Color("#88c7ad"))
	_add_piece(parcel, "Cloth folds", Vector3(-0.095, 0.028, 0.0), Vector3(0.15, 0.18, 0.195), Color("#6ca990"))
	_add_piece(parcel, "Twine band", Vector3(0.030, 0.004, 0.001), Vector3(0.054, 0.226, 0.216), Color("#dbac63"))
	_add_piece(parcel, "Twine knot", Vector3(0.039, 0.115, 0.0), Vector3(0.089, 0.047, 0.062), Color("#e4b575"))
	return parcel


func _add_piece(parent: Node3D, label: String, at: Vector3, size: Vector3, tint: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 4
	mesh.radius = 0.5
	mesh.height = 1.0
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.95
	mesh.material = material
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.scale = size
	part.position = at
	parent.add_child(part)


func project_open_state(is_open: bool, delta: float) -> void:
	if _hinge == null:
		return
	var target := 1.0 if is_open else 0.0
	if not _initialized:
		# Starting from an existing snapshot should never replay a historical action.
		_progress = target
		_initialized = true
	else:
		_progress = move_toward(_progress, target, maxf(0.0, delta) / TRAVEL_SECONDS)
	_hinge.rotation.x = OPEN_ANGLE * smoothstep(0.0, 1.0, _progress)
