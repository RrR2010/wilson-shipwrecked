extends Camera3D
## An observer camera; both modes use the same current Camera3D for inspection UI.

const FOLLOW_YAW := deg_to_rad(40.0)
const FOLLOW_ELEVATION := deg_to_rad(35.0)
const FOLLOW_DISTANCE := 24.0
const FOLLOW_SIZE := 11.6
const FOCUS_HEIGHT := 0.85
const DEAD_ZONE := 0.50

var _wilson: CharacterBody3D
var _overview: Transform3D
var _overview_size: float
var _following := true
var _follow_focus: Vector3
var _last_tick_usec: int


func _ready() -> void:
	_overview = global_transform
	_overview_size = size
	_wilson = get_parent().get_node_or_null("Wilson") as CharacterBody3D
	_last_tick_usec = Time.get_ticks_usec()
	if _wilson != null:
		_follow_focus = _wilson.global_position + Vector3.UP * FOCUS_HEIGHT
		global_transform = _follow_transform()
		size = FOLLOW_SIZE


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		toggle_view()
		get_viewport().set_input_as_handled()


func toggle_view() -> void:
	_following = not _following


func is_following() -> bool:
	return _following


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	advance_view(clampf(float(now - _last_tick_usec) / 1000000.0, 0.0, 0.10))
	_last_tick_usec = now


func advance_view(real_delta: float) -> void:
	if _wilson == null:
		return
	var look_ahead := Vector3(_wilson.velocity.x, 0.0, _wilson.velocity.z).limit_length(1.1)
	var wanted := _wilson.global_position + Vector3.UP * FOCUS_HEIGHT + look_ahead * 0.8
	var drift := wanted - _follow_focus
	if drift.length() > DEAD_ZONE:
		var aim := wanted - drift.normalized() * DEAD_ZONE
		_follow_focus = _follow_focus.lerp(aim, 1.0 - exp(-5.2 * real_delta))
	var blend := 1.0 - exp(-6.5 * real_delta)
	var goal := _follow_transform() if _following else _overview
	var zoom := FOLLOW_SIZE if _following else _overview_size
	global_transform = global_transform.interpolate_with(goal, blend)
	size = lerpf(size, zoom, blend)


func _follow_transform() -> Transform3D:
	var ray := Vector3(
		sin(FOLLOW_YAW) * cos(FOLLOW_ELEVATION),
		sin(FOLLOW_ELEVATION),
		cos(FOLLOW_YAW) * cos(FOLLOW_ELEVATION)
	)
	return Transform3D(Basis.IDENTITY, _follow_focus + ray * FOLLOW_DISTANCE).looking_at(_follow_focus, Vector3.UP)
