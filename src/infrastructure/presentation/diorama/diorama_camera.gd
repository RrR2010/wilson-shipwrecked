class_name DioramaCamera
extends Camera3D

## The game's eye: a mild perspective from above and to the side. It follows one point
## until it is moved by hand, and one key brings it back. All of it is adjustable while
## the game runs; `lens` goes from nearly without perspective to strong.
##
## Right drag turns and tilts, middle or left drag moves, the wheel zooms. Q and E
## turn, W A S D or the arrows move, + and - zoom, [ and ] change the lens, F follows
## again, M shows everything.

const TILT_RANGE := Vector2(18, 85)
const HEIGHT_RANGE := Vector2(5, 120)
const LENS_RANGE := Vector2(4, 55)
## Metres of the picture's height, tilt, turn and lens (degrees of view) to begin with.
const HEIGHT := 17.0
const TILT := 38.0
const TURN := 0.0
## The strongest perspective, which the operator liked best at this zoom.
const LENS := 55.0
const EASE := 6.0
const TURN_SPEED := 90.0
const MOVE_SPEED := 0.8

## Where following him starts and returns to; a look or the developer's panel sets it.
var home_height := HEIGHT
var home_tilt := TILT
var height := HEIGHT
var tilt := TILT
var turn := TURN
var lens := LENS
var following := true
## What it follows, given every frame.
var watched := Vector3.ZERO
## The middle and size of everything there is, for the wide view.
var everything := Rect2()
var wide := false

var _focus := Vector3.ZERO
var _shown_height := HEIGHT
var _shown_tilt := TILT
var _shown_turn := TURN
var _shown_lens := LENS


func _ready() -> void:
	far = 4000.0
	place_now()


func follow() -> void:
	if wide:
		height = home_height
		tilt = home_tilt
	wide = false
	following = true


func set_home(new_height: float, new_tilt: float, new_lens: float) -> void:
	lens = clampf(new_lens, LENS_RANGE.x, LENS_RANGE.y)
	home_height = clampf(new_height, HEIGHT_RANGE.x, HEIGHT_RANGE.y)
	home_tilt = clampf(new_tilt, TILT_RANGE.x, TILT_RANGE.y)
	if not wide:
		height = home_height
		tilt = home_tilt


func show_everything() -> void:
	wide = true
	following = false
	tilt = 52.0
	var seen := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var across := everything.size.rotated(deg_to_rad(turn)).abs()
	height = clampf(maxf(across.x / (seen.x / seen.y), across.y * 0.95) * 1.06, HEIGHT_RANGE.x, HEIGHT_RANGE.y)


## Moves over the ground by hand, in the directions of the picture.
func move(by: Vector2) -> void:
	following = false
	wide = false
	_focus += (Basis(Vector3.UP, deg_to_rad(_shown_turn)) * Vector3(by.x, 0, by.y))
	var bounds := everything.grow(8.0)
	_focus.x = clampf(_focus.x, bounds.position.x, bounds.end.x)
	_focus.z = clampf(_focus.z, bounds.position.y, bounds.end.y)


func zoom(factor: float) -> void:
	height = clampf(height * factor, HEIGHT_RANGE.x, HEIGHT_RANGE.y)


func rotate_by(degrees_turned: float, degrees_tilted: float = 0.0) -> void:
	turn += degrees_turned
	tilt = clampf(tilt + degrees_tilted, TILT_RANGE.x, TILT_RANGE.y)


func change_lens(by: float) -> void:
	lens = clampf(lens + by, LENS_RANGE.x, LENS_RANGE.y)


## To where it is going at once, without the ease.
func place_now() -> void:
	if following:
		_focus = watched
	elif wide:
		_focus = _middle()
	_shown_height = height
	_shown_tilt = tilt
	_shown_turn = turn
	_shown_lens = lens
	_place()


func _middle() -> Vector3:
	var middle := everything.get_center()
	# The near side takes more of the picture than the far one.
	return Vector3(middle.x, 0, middle.y) + Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(0, 0, everything.size.y * 0.05)


## The point of the ground it looks at, and its turn in degrees, as shown.
func focus() -> Vector3:
	return _focus


func shown_turn() -> float:
	return _shown_turn


## Metres to what it looks at.
func distance() -> float:
	return position.distance_to(_focus)


func _process(delta: float) -> void:
	_read_keys(delta)
	var eased := 1.0 - exp(-EASE * delta)
	if following:
		_focus = _focus.lerp(watched, eased)
	elif wide:
		_focus = _focus.lerp(_middle(), eased)
	_shown_height = lerpf(_shown_height, height, eased)
	_shown_tilt = lerpf(_shown_tilt, tilt, eased)
	_shown_turn = lerpf(_shown_turn, turn, eased)
	_shown_lens = lerpf(_shown_lens, lens, eased)
	_place()


## The lens changes how far it stands, never how much it shows.
func _place() -> void:
	fov = _shown_lens
	var distance := _shown_height * 0.5 / tan(deg_to_rad(_shown_lens * 0.5))
	var facing := Basis.from_euler(Vector3(deg_to_rad(-_shown_tilt), deg_to_rad(_shown_turn), 0))
	transform = Transform3D(facing, _focus + facing.z * distance)
	near = maxf(0.1, distance * 0.05)


func _read_keys(delta: float) -> void:
	var by := Vector2.ZERO
	for held in [[KEY_A, KEY_LEFT, Vector2.LEFT], [KEY_D, KEY_RIGHT, Vector2.RIGHT], [KEY_W, KEY_UP, Vector2.UP], [KEY_S, KEY_DOWN, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(held[0]) or Input.is_physical_key_pressed(held[1]):
			by += held[2]
	if by != Vector2.ZERO:
		move(by.normalized() * MOVE_SPEED * height * delta)
	if Input.is_physical_key_pressed(KEY_Q):
		rotate_by(-TURN_SPEED * delta)
	if Input.is_physical_key_pressed(KEY_E):
		rotate_by(TURN_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			rotate_by(-event.relative.x * 0.3, event.relative.y * 0.2)
		elif event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_LEFT):
			var by: Vector2 = event.relative * height / get_viewport().get_visible_rect().size.y
			move(Vector2(-by.x, -by.y / sin(deg_to_rad(_shown_tilt))))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.0 / 0.9)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F, KEY_HOME:
				follow()
			KEY_M:
				show_everything()
			KEY_BRACKETLEFT:
				change_lens(-4.0)
			KEY_BRACKETRIGHT:
				change_lens(4.0)
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				zoom(0.9)
			KEY_MINUS, KEY_KP_SUBTRACT:
				zoom(1.0 / 0.9)
