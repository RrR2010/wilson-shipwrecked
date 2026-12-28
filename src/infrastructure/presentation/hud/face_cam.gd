extends Control

## A second camera on Wilson's face, in a wooden frame glued to the bottom left corner:
## his expressions, the light and the place as they are. What he lets out is written
## beside it. It only draws; nothing reads it back.
##
## The cost is a second picture of the world, so it is small and redrawn at RATE.
##
## Example:
##   face.follow(figure, delta)     # every frame
##   face.say("Ué!")

const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")
const Scale = preload("res://src/infrastructure/presentation/menu/screen_scale.gd")
## Pictures a second, on a computer and on a phone.
const RATE := 20.0
const HANDHELD_RATE := 12.0
const SAY_SECONDS := 3.0
## Where the camera stands from his head: ahead of him, to one side and a little up.
const AHEAD := 1.6
const ASIDE := 0.38
const ABOVE := 0.12
## What is closer to the camera than this much before his head is cut away.
const CLEAR := 0.7
const EASE := 7.0

var view := SubViewport.new()
var camera := Camera3D.new()
## How far above the frame what he says is written, to stay clear of what sits on it.
var say_lift := 50.0
var _words := ""
var _say_left := 0.0
var _wait := 0.0
var _at := Vector3.INF
var _aim := Vector3.INF
## The head bone's own axis that points out of his face, found while he stands.
var _face_axis := Vector3.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	camera.fov = 30.0
	# Only the near surroundings: the far end of the world is not worth drawing twice.
	camera.far = 45.0
	view.add_child(camera)


func say(text: String) -> void:
	_words = text
	_say_left = SAY_SECONDS if text != "" else 0.0
	queue_redraw()


## A figure without a skinned body (the plain solids) has no face to show.
func follow(figure: Node3D, delta: float) -> void:
	var body = figure.get(&"body")
	if body == null:
		hide()
		return
	if _say_left > 0.0:
		_say_left -= delta
		if _say_left <= 0.0:
			queue_redraw()
	if not is_visible_in_tree() or not is_inside_tree():
		return
	var model: Transform3D = body.root.global_transform
	var bone: Transform3D = body.bone_at("Head")
	if _face_axis == Vector3.ZERO:
		_face_axis = bone.basis.orthonormalized().inverse() * Vector3.BACK
	var head: Vector3 = model * bone.origin + Vector3(0, 0.14, 0)
	var front: Vector3 = (model.basis.orthonormalized() * (bone.basis.orthonormalized() * _face_axis)).normalized()
	# Lying on his back the face looks up: the camera leans rather than stand above him.
	front = Vector3(front.x, clampf(front.y, -0.5, 0.6), front.z)
	front = front.normalized() if front.length() > 0.1 else model.basis.z.normalized()
	var side := front.cross(Vector3.UP).normalized()
	var at := head + front * AHEAD + side * ASIDE + Vector3(0, ABOVE, 0)
	at.y = maxf(at.y, figure.global_position.y + 0.4)
	var share := 1.0 if not _at.is_finite() or head.distance_to(_aim) > 2.0 else 1.0 - exp(-EASE * delta)
	_at = at if share >= 1.0 else _at.lerp(at, share)
	_aim = head if share >= 1.0 else _aim.lerp(head, share)
	camera.position = _at
	camera.look_at_from_position(_at, _aim)
	camera.near = maxf(0.05, _at.distance_to(_aim) - CLEAR)
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0 / (HANDHELD_RATE if Scale.is_handheld() else RATE)
		# The window may be scaled (a phone): the picture is as sharp as the screen.
		view.size = Vector2i((size * get_window().content_scale_factor).max(Vector2(16, 16)))
		view.world_3d = figure.get_world_3d()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		camera.current = true
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Kit.INK)
	draw_texture_rect(view.get_texture(), rect, false)
	# Only the two sides away from the screen edge need a frame, tied with a bit of rope.
	var edge := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, size.y)])
	draw_polyline(edge, Kit.INK, 13.0, true)
	draw_polyline(edge, Kit.WOOD, 8.0, true)
	for offset in [0.0, 10.0]:
		Kit.rope(self, Vector2(size.x - 24 - offset, -5), Vector2(size.x + 4, 23 + offset), 3.5)
	draw_circle(Vector2(12, 0), 3.0, Color("#6E6A66"), true, -1.0, true)
	if _say_left > 0.0:
		var font := Kit.hand()
		var line := "“%s”" % _words
		var wide := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26.0
		var at := Vector2(12.0, -say_lift)
		var paper := PackedVector2Array([at, at + Vector2(wide, 0), at + Vector2(wide, 34), at + Vector2(36, 34), at + Vector2(22, 46), at + Vector2(20, 34), at + Vector2(0, 34)])
		draw_colored_polygon(paper, Color("#FFFDF4"))
		paper.append(at)
		draw_polyline(paper, Kit.INK, 2.5, true)
		Kit.words(self, at + Vector2(13, 23), line, font, 18)
