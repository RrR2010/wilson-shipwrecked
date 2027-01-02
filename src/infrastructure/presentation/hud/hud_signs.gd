extends RefCounted

## How each drawn button looks: the round wooden buttons, the knots of the time speed
## (an anchor pauses; one, two or four knots run) and the pinned note that asks why.
##
## Example:
##   DrawnButton.new(HudSigns.knot.bind(2, "2×"), Vector2(50, 52), "2×")

const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")


## `sign` is &"follow", &"map", &"sound", &"muted" or &"menu".
static func cork(button: Button, sign: StringName) -> void:
	var centre := button.size * 0.5
	var radius := minf(button.size.x, button.size.y) * 0.5 - 2.0
	var lit := button.button_pressed or button.is_hovered()
	button.draw_circle(centre + Vector2(1.5, 3), radius, Color(0, 0, 0, 0.25), true, -1.0, true)
	button.draw_circle(centre, radius, Kit.SUN if lit else Kit.CANVAS, true, -1.0, true)
	button.draw_circle(centre, radius, Kit.INK, false, 2.5, true)
	for dash in 14:
		button.draw_arc(centre, radius - 4.0, dash * TAU / 14, dash * TAU / 14 + 0.24, 4, Color(Kit.STITCH, 0.8), 1.2, true)
	button.draw_set_transform(centre, 0.0, Vector2.ONE * radius / 30.0)
	var ink := func(points: Array, width: float = 2.6):
		button.draw_polyline(PackedVector2Array(points), Kit.INK, width, true)
	var filled := func(points: Array, colour: Color):
		button.draw_colored_polygon(PackedVector2Array(points), colour)
		ink.call(points + [points[0]])
	match sign:
		&"follow":
			filled.call([Vector2(-16, 7), Vector2(-10, 15), Vector2(3, 5), Vector2(-3, -3)], Kit.BRASS)
			filled.call([Vector2(-3, -3), Vector2(3, 5), Vector2(16, -5), Vector2(10, -13)], Kit.BRASS)
		&"map":
			filled.call([Vector2(-16, 12), Vector2(-9, 7), Vector2(0, 5), Vector2(9, 7), Vector2(16, 12)], Color("#E8CB85"))
			ink.call([Vector2(0, 6), Vector2(2, -2), Vector2(0, -12)])
			filled.call([Vector2(0, -12), Vector2(-9, -15), Vector2(-14, -6), Vector2(-6, -10), Vector2(0, -9), Vector2(7, -10), Vector2(13, -3), Vector2(10, -14)], Color("#6FAE4E"))
		&"sound", &"muted":
			filled.call([Vector2(-14, 8), Vector2(-15, -6), Vector2(-7, -14), Vector2(7, -14), Vector2(15, -6), Vector2(14, 8), Vector2(5, 14), Vector2(-5, 14)], Color("#F2B8A0"))
			for x in [-10, 0, 10]:
				ink.call([Vector2(0, 13), Vector2(x, -10)], 1.6)
			if sign == &"muted":
				button.draw_line(Vector2(-18, -18), Vector2(18, 18), Kit.RED, 4.5, true)
		&"menu":
			button.draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Kit.INK, 2.6, true)
			button.draw_circle(Vector2.ZERO, 3.0, Kit.INK, true, -1.0, true)
			for spoke in 8:
				var way := Vector2.from_angle(spoke * TAU / 8)
				ink.call([way * 4.0, way * 18.0])
	button.draw_set_transform(Vector2.ZERO)


## `count` 0 is the anchor that pauses; else that many knots on a rope.
static func knot(button: Button, count: int, name: String) -> void:
	var box := Kit.patch(Kit.SUN if button.button_pressed else (Color("#FFF8E8") if button.is_hovered() else Kit.CANVAS), 9, 3.0 if button.button_pressed else 2.0)
	button.draw_style_box(box, Rect2(Vector2(1, 1), button.size - Vector2(2, 2)))
	var centre := Vector2(button.size.x * 0.5, button.size.y * 0.38)
	if count == 0:
		button.draw_circle(centre - Vector2(0, 10), 3.0, Kit.INK, false, 2.4, true)
		button.draw_line(centre - Vector2(0, 7), centre + Vector2(0, 11), Kit.INK, 2.6, true)
		button.draw_line(centre - Vector2(6, 3), centre + Vector2(6, -3), Kit.INK, 2.6, true)
		button.draw_arc(centre + Vector2(0, 1), 10.5, 0.15, PI - 0.15, 16, Kit.INK, 2.6, true)
	else:
		Kit.rope(button, Vector2(6, centre.y), Vector2(button.size.x - 6, centre.y), 3.5)
		var wide := 4.0 if count == 4 else 5.5
		for index in count:
			var at := centre + Vector2((index - (count - 1) * 0.5) * (8.5 if count == 4 else 13.0), 0)
			var loop := PackedVector2Array()
			for step in 17:
				loop.append(at + Vector2(cos(step * TAU / 16) * wide, sin(step * TAU / 16) * 7.5))
			button.draw_colored_polygon(loop.slice(0, 16), Kit.ROPE)
			button.draw_polyline(loop, Kit.INK, 2.0, true)
			button.draw_line(at + Vector2(-2, -4), at + Vector2(2, 4), Kit.STITCH, 2.0, true)
	Kit.words(button, Vector2(button.size.x * 0.5, button.size.y - 6.0), name, Kit.hand(), 12, Kit.INK, true)


## The folded note pinned to the sail.
static func note(button: Button) -> void:
	var w := button.size.x
	var h := button.size.y
	var fold := 11.0
	var sheet := PackedVector2Array([Vector2(3, 6), Vector2(w - 3 - fold, 6), Vector2(w - 3, 6 + fold), Vector2(w - 3, h - 3), Vector2(3, h - 3)])
	button.draw_colored_polygon(sheet, Kit.SUN if button.button_pressed else (Color.WHITE if button.is_hovered() else Color("#FFFDF4")))
	sheet.append(sheet[0])
	button.draw_polyline(sheet, Kit.INK, 2.5, true)
	button.draw_polyline(PackedVector2Array([Vector2(w - 3 - fold, 6), Vector2(w - 3 - fold, 6 + fold), Vector2(w - 3, 6 + fold)]), Kit.INK, 2.0, true)
	Kit.words(button, Vector2(w * 0.5, h * 0.55), "Por", Kit.hand(), 14, Kit.INK, true)
	Kit.words(button, Vector2(w * 0.5, h * 0.55 + 14.0), "quê?", Kit.hand(), 14, Kit.INK, true)
	button.draw_circle(Vector2(w * 0.42, 8), 4.5, Kit.RED, true, -1.0, true)
	button.draw_circle(Vector2(w * 0.42, 8), 4.5, Kit.INK, false, 1.8, true)
