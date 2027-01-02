extends Control

## One need as a round badge: its icon fills like a level and, below a quarter, the
## badge grows, shakes, sends out rings and says what is wrong.
##
## Example:
##   var gauge := NeedGauge.new(&"fish", "Comida", "com fome!")
##   gauge.level = 0.1   # what is left, 0 to 1

const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")
const Art = preload("res://src/infrastructure/presentation/hud/need_art.gd")
const URGENT := 0.25
## Steps in which the icon is redrawn, so that pictures are made a few times only.
const STEPS := 24

## Which of the icons of `NeedArt` it is.
var picture: StringName
var radius := 30.0
## What is left of it, 0 to 1.
var level := 1.0:
	set(value):
		var step := roundf(clampf(value, 0.0, 1.0) * STEPS) / STEPS
		if step != level:
			level = step
			queue_redraw()
var urgent: bool:
	get:
		return level < URGENT

var _name: String
var _cry: String
var _time := 0.0


func _init(p_picture: StringName, p_name: String, cry: String) -> void:
	picture = p_picture
	_name = p_name
	_cry = cry
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	z_index = 1 if urgent else 0
	if urgent and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var low := urgent
	var grow := 1.3 + 0.05 * sin(_time * 4.0) if low else 1.0
	var centre := size * 0.5 - Vector2(0, 9 if low else 0)
	var r := radius * grow
	# 1. Attention: two rings beating around it and a jolt to each side.
	if low:
		for half in [0.0, 0.5]:
			var beat := fposmod(_time * 0.9 + half, 1.0)
			draw_circle(centre, radius * (1.42 + 0.5 * beat), Color(Kit.RED, 0.8 * (1.0 - beat) + 0.1), false, 3.0, true)
		for side in [-1.0, 1.0]:
			draw_arc(centre, r + 6.0, PI * 0.5 - side * PI * 0.5 - 0.3, PI * 0.5 - side * PI * 0.5 + 0.3, 8, Kit.INK, 2.5, true)
	# 2. A light disc keeps it readable over any part of the view.
	draw_circle(centre, r, Color("#FFE3DA") if low else Color("#FFF8E8"), true, -1.0, true)
	draw_circle(centre, r, Kit.INK, false, 2.5, true)
	var across := r * 1.75
	draw_set_transform(centre, sin(_time * 19.0) * 0.19 if low else 0.0)
	draw_texture_rect(Kit.art(Art.svg(picture, level, low), int(ceil(across * 2.0))), Rect2(Vector2(-across, -across) * 0.5, Vector2(across, across)), false)
	draw_set_transform(Vector2.ZERO)
	# 3. What is wrong, or its name.
	if low:
		Kit.words(self, centre - Vector2(0, r + 7.0), _cry, Kit.hand(), 17, Color.WHITE, true, Kit.RED)
	else:
		Kit.words(self, Vector2(size.x * 0.5, size.y - 2.0), _name, Kit.hand(), 13, Kit.INK, true)
