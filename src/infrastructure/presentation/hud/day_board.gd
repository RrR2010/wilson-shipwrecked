extends Control

## The days scratched on drift wood in groups of five, with a sun or a moon over the
## sea and the weather in words.
##
## Example:
##   board.show_day("Dia 7", 7, "dia · tempo aberto", &"day")

const Kit = preload("res://src/infrastructure/presentation/hud/sail_kit.gd")
const EXTENT := Vector2(236, 66)
## Phase of the day -> how far the sun (or moon) is across the little sky, 0 to 1.
const ARC := {&"dawn": 0.12, &"day": 0.5, &"dusk": 0.88, &"night": 0.5}
## Tally marks past this many would leave the board; the number still tells the day.
const MOST_MARKS := 15

var _told := ""
var _title := ""
var _day := 0
var _line := ""
var _phase: StringName = &"day"


func _init() -> void:
	size = EXTENT
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_day(title: String, day: int, line: String, phase: StringName) -> void:
	var told := "%s|%s|%s" % [title, line, phase]
	if told == _told:
		return
	_told = told
	_title = title
	_day = day
	_line = line
	_phase = phase
	queue_redraw()


func _draw() -> void:
	Kit.board(self, Rect2(-8, -8, EXTENT.x + 8, EXTENT.y + 6), 5)
	var centre := Vector2(34, 30)
	var night := _phase == &"night"
	draw_circle(centre, 22.0, Color("#25355C") if night else Color("#A9DDE0"), true, -1.0, true)
	var sea := PackedVector2Array()
	for step in 13:
		var angle := 0.35 + (PI - 0.7) * step / 12.0
		sea.append(centre + Vector2.from_angle(angle) * 21.0)
	draw_colored_polygon(sea, Kit.TEAL)
	var angle := PI + PI * float(ARC.get(_phase, 0.5))
	var orb := centre + Vector2(cos(angle) * 13.0, sin(angle) * 14.0 + 3.0)
	draw_circle(orb, 5.5, Color("#E8ECF5") if night else Kit.SUN, true, -1.0, true)
	draw_circle(orb, 5.5, Kit.INK, false, 1.8, true)
	draw_circle(centre, 22.0, Kit.INK, false, 2.5, true)
	Kit.words(self, Vector2(64, 28), _title, Kit.head(), 19)
	Kit.words(self, Vector2(64, 49), _line, Kit.hand(), 14, Kit.CANVAS)
	# Four upright scratches and the fifth across them.
	var from := 76.0 + Kit.head().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	for mark in mini(_day, MOST_MARKS):
		var x := from + (mark / 5) * 25.0 + (mark % 5) * 5.5
		if mark % 5 == 4:
			draw_line(Vector2(x - 26, 25), Vector2(x - 1, 14), Kit.CANVAS, 2.4, true)
		else:
			draw_line(Vector2(x, 12), Vector2(x + (1.5 if mark % 2 else -1.5), 29), Kit.CANVAS, 2.4, true)
