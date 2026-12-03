extends Node3D
## The staged visual follows the existing contributions; it has no collision.

const MODEL := preload("res://assets/models/structures/diorama_shelter.scn")
const MILESTONES := {
	"BaseFrame": 1, "PostLeft": 10, "PostRight": 25, "SleepingArea": 35,
	"CrossBeam": 45, "RoofA": 60, "RoofB": 75, "RoofC": 90,
}
const SETTLE_SECONDS := 0.29
const FRAME_SCALE := Vector3(1.18, 1.39, 1.10)

var _started := false
var _stages := {}
var _rests := {}
var _tweens := {}


func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	for key in MILESTONES:
		var piece := model.find_child(key, true, false) as Node3D
		assert(piece != null, "Shelter model is missing stage " + key)
		# Widen the footprint and raise the eaves, not the campsite/palm or mat.
		var fit := FRAME_SCALE
		if key == "SleepingArea" or key == "BaseFrame":
			fit.y = 1.0
		piece.scale *= fit
		_stages[key] = piece
		_rests[key] = piece.position
		piece.hide()


func project_contributions(contributions: int) -> void:
	for key in _stages:
		var piece: Node3D = _stages[key]
		var built: bool = contributions >= MILESTONES[key]
		if piece.visible == built:
			continue
		if _tweens.has(key):
			_tweens[key].kill()
			_tweens.erase(key)
		var rest: Vector3 = _rests[key]
		piece.position = rest
		piece.visible = built
		if built and _started:
			piece.position.y += 0.20
			var settle := piece.create_tween().set_ignore_time_scale(true)
			settle.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			settle.tween_property(piece, "position", rest, SETTLE_SECONDS)
			_tweens[key] = settle
	_started = true
