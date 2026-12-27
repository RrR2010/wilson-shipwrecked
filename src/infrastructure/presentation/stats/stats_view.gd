class_name StatsView
extends Control

## Draws the blocks of StatsReport: tiles, horizontal bars, lines of text and the
## chart of needs. One control with no child nodes, so a refresh is only a redraw.
##
## Example: view.show_blocks([{"kind": "lines", "title": "Obras", "lines": ["Abrigo"]}])

const INK := Color("#2B2320")
const SOFT := Color("#7A6E66")
const FAINT := Color(0.17, 0.14, 0.13, 0.09)
## Height of one strip of the chart and how many points it draws at most.
const CHART_HEIGHT := 46.0
const CHART_POINTS := 120
const LABEL_WIDTH := 190.0

var blocks: Array = []


func show_blocks(value: Array) -> void:
	blocks = value
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	# 1. Block after block downwards; the height reached is what the scroll must cover.
	var y := 4.0
	for block in blocks:
		if block.has("title"):
			_text(Vector2(0, y + 18), block.title, 17, INK)
			y += 28.0
		match block.kind:
			"tiles":
				y = _tiles(block.items, y)
			"bars":
				y = _bars(block.rows, y)
			"lines":
				for line in block.lines:
					_text(Vector2(2, y + 15), line, 14, INK, size.x - 4)
					y += 22.0
			"chart":
				y = _chart(block, y)
		y += 14.0
	if not is_equal_approx(custom_minimum_size.y, y):
		custom_minimum_size.y = y


func _tiles(items: Array, y: float) -> float:
	var width := (size.x - 16.0) / 3.0
	for index in items.size():
		var at := Vector2((index % 3) * (width + 8.0), y + (index / 3) * 70.0)
		draw_style_box(_box(FAINT), Rect2(at, Vector2(width, 62)))
		_text(at + Vector2(10, 20), items[index][0], 13, SOFT, width - 20)
		_text(at + Vector2(10, 48), items[index][1], 22, INK, width - 20)
	return y + ceilf(items.size() / 3.0) * 70.0


## Label, bar and value on one line; the value goes under the bar when it is long.
func _bars(rows: Array, y: float) -> float:
	var room := size.x - LABEL_WIDTH
	for row in rows:
		var long: bool = String(row[1]).length() > 24
		var width := room - (8.0 if long else 180.0)
		_text(Vector2(0, y + 14), row[0], 14, INK, LABEL_WIDTH - 8)
		draw_style_box(_box(FAINT), Rect2(LABEL_WIDTH, y + 3, width, 13))
		if row[2] > 0.0:
			draw_style_box(_box(row[3]), Rect2(LABEL_WIDTH, y + 3, maxf(4.0, width * clampf(row[2], 0.0, 1.0)), 13))
		if long:
			_text(Vector2(LABEL_WIDTH, y + 32), row[1], 12, SOFT, room)
		else:
			_text(Vector2(LABEL_WIDTH + width + 10, y + 14), row[1], 13, SOFT, 170)
		y += 40.0 if long else 24.0
	return y


## One strip per series, all on the same time axis and from 0 to 100%, so that no line
## hides another. Each point drawn is the mean of its span, which keeps the trend legible.
func _chart(block: Dictionary, y: float) -> float:
	var points: Array = block.points
	if points.size() < 2:
		return y
	var from: float = points[0][0]
	var length: float = maxf(points[-1][0] - from, 0.001)
	var size_of_span := maxi(1, ceili(points.size() / float(CHART_POINTS)))
	for item in block.series:
		# 1. The name, the frame and a line at half.
		var plot := Rect2(LABEL_WIDTH * 0.6, y, size.x - LABEL_WIDTH * 0.6 - 4, CHART_HEIGHT)
		_text(Vector2(0, y + CHART_HEIGHT * 0.5 + 5), item[1], 14, INK, plot.position.x - 8)
		draw_style_box(_box(FAINT), plot)
		draw_line(Vector2(plot.position.x, plot.get_center().y), Vector2(plot.end.x, plot.get_center().y), FAINT, 1.0)
		# 2. The line, with a light fill down to zero.
		var line := PackedVector2Array()
		for first in range(0, points.size(), size_of_span):
			var group := points.slice(first, first + size_of_span)
			var sum := 0.0
			for point in group:
				sum += point[1].get(item[0], 0.0)
			line.append(Vector2(plot.position.x + plot.size.x * (group[-1][0] - from) / length,
				plot.end.y - plot.size.y * clampf(sum / group.size(), 0.0, 1.0)))
		var fill := Color(item[2], 0.18)
		for index in range(1, line.size()):
			draw_primitive(PackedVector2Array([line[index - 1], line[index], Vector2(line[index].x, plot.end.y), Vector2(line[index - 1].x, plot.end.y)]),
				PackedColorArray([fill, fill, fill, fill]), PackedVector2Array())
		if line.size() > 1:
			draw_polyline(line, item[2], 2.0, true)
		y += CHART_HEIGHT + 6.0
	# 3. The time axis, once.
	_text(Vector2(LABEL_WIDTH * 0.6, y + 10), StatsReport.clock(from), 11, SOFT)
	_text(Vector2(size.x - 56, y + 10), StatsReport.clock(points[-1][0]), 11, SOFT)
	return y + 16.0


func _text(at: Vector2, value: String, font_size: int, colour: Color, width: float = -1.0) -> void:
	draw_string(get_theme_default_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, colour)


static func _box(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(5)
	return box
