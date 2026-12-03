class_name LivingSimulationChestVisual
extends Node3D
## Visual-only hinge. Observe committed world truth; never commit from a pose.

const MODEL = preload("res://assets/models/props/salvage_chest.scn")
const OPEN_ANGLE := deg_to_rad(104.0)
const TRAVEL_SECONDS := 0.42

var _hinge: Node3D
var _progress := 0.0
var _initialized := false


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	_hinge = model.find_child("SOCKET_LID", true, false) as Node3D
	assert(_hinge != null, "The salvage chest scene requires a SOCKET_LID node")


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
