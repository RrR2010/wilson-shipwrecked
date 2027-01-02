class_name ThoughtBalloon
extends Control

## Shows one thought as a few pictures in a row. While the thought is the same, what
## is there stays and what is new comes in at its place with a small tremble. It only
## reads the record it is given.

const Row = preload("res://src/infrastructure/presentation/thought_row.gd")

const ICON := 96.0
const GAP := 14.0
const PAD := 26.0
const TAIL := 46.0
const CORNER := 34.0
const TREMBLE_SECONDS := 0.6
const INK := Color("#2B2320")
const PAPER := {"thinking": Color("#FBFFFD"), "remembering": Color("#FBF5E6"), "feeling": Color("#FFD9C9")}
const PHOTO := Color("#E4D2A8")
const TAPE := Color(0.94, 0.886, 0.714, 0.88)

var _library
var _studio
## The signs of the points of interest (the "markers" of a look), or empty: then a
## place is not shown and a landmark is pictured like any thing.
var markers: Dictionary = {}
var _thought_id := ""
var _mode := "thinking"
## [{name, picture or null, spot: Color or null, ring, age}]
var _places: Array = []
var _turn := 0


func _init(library, studio) -> void:
	assert(library != null and studio != null, "ThoughtBalloon requires pictures")
	_library = library
	_studio = studio
	hide()


## `record` is Thought.to_record(), or an empty one for nothing. Await it when the
## picture must be complete.
func show_thought(record: Dictionary) -> void:
	_turn += 1
	var turn := _turn
	if record.is_empty():
		_places = []
		_thought_id = ""
		hide()
		return
	var same: bool = record["thought_id"] == _thought_id
	var held := {}
	for place in _places if same else []:
		held[place.name] = place
	var places: Array = []
	for item in Row.of(record):
		var sign := _sign_of(item)
		if item.family == "place" and sign == "":
			continue
		var name := "%s|%s|%s|%s" % [item.place, item.family, item.key, sign]
		var place = held.get(name)
		if place == null:
			place = {"name": name, "picture": null, "spot": null, "ring": false, "over": item.get("over", false), "age": 0.0 if same else TREMBLE_SECONDS}
			if sign != "":
				place.picture = load("%s%s.svg" % [markers["folder"], sign])
			elif item.family == "object" and not _studio.can_picture(item.key) and _library.has_drawing("category", item.category):
				place.picture = _library.drawn("category", item.category)
			elif item.family == "object":
				place.picture = await _studio.picture_of(item.key)
				# Something newer came to mind meanwhile.
				if turn != _turn:
					return
			elif item.family == "trait":
				place.spot = _library.spot_of(item.key, item.value)
				place.ring = place.spot == null
			else:
				place.picture = _library.drawn(item.family, item.key)
		# What he wants and how he goes about it may be one picture: once is enough.
		if place.picture != null and item.place == "intent" and places.any(func(shown): return shown.picture == place.picture):
			continue
		places.append(place)
	_thought_id = record["thought_id"]
	_mode = record["mode"]
	_places = places
	custom_minimum_size = Vector2(PAD * 2.0 + places.size() * ICON + maxi(0, places.size() - 1) * GAP, PAD * 2.0 + ICON + TAIL)
	size = custom_minimum_size
	visible = not places.is_empty()
	queue_redraw()


## The sign that stands for this item, as it does on the map, or "".
func _sign_of(item: Dictionary) -> String:
	if markers.is_empty():
		return ""
	var sign := ""
	if item.family == "place":
		var places: Dictionary = markers.get("places", {})
		sign = String(places.get(item.key, {}).get("icon", "")) if item.known else String(markers["unknown"])
	elif item.family == "object":
		sign = String(markers.get("things", {}).get(item.key, {}).get("icon", ""))
		for held in markers.get("places", {}).values():
			if held.get("at", "") == item.key:
				sign = String(held["icon"])
	return sign if sign != "" and ResourceLoader.exists("%s%s.svg" % [markers["folder"], sign]) else ""


## What is in the balloon now, for tests: {name, picture}.
func shown() -> Array:
	return _places


func _process(delta: float) -> void:
	for place in _places:
		if place.age < TREMBLE_SECONDS:
			place.age += delta
			queue_redraw()


## One frame per way of minding: sea foam (thinking), a photograph held with tape
## (remembering), a splash (feeling). Only the art differs.
func _draw() -> void:
	var body := Rect2(6, 6, size.x - 12, size.y - TAIL - 12)
	var foot := Vector2(body.position.x + 46, body.end.y)
	if _mode == "remembering":
		draw_rect(body, PAPER[_mode])
		draw_rect(body.grow(-12), PHOTO)
		draw_rect(body, INK, false, 4.0)
		draw_set_transform(Vector2(body.get_center().x, body.position.y), 0.05)
		draw_rect(Rect2(-34, -10, 68, 22), TAPE)
		draw_set_transform(Vector2.ZERO)
	else:
		var outline := _outline(body)
		draw_colored_polygon(outline, PAPER[_mode])
		outline.append(outline[0])
		outline.append(outline[1])
		draw_polyline(outline, INK, 5.0, true)
	if _mode == "feeling":
		var tail := PackedVector2Array([foot + Vector2(-14, -10), foot + Vector2(-20, 34), foot + Vector2(18, -10)])
		draw_colored_polygon(tail, PAPER[_mode])
		draw_polyline(tail, INK, 5.0, true)
	else:
		for bubble in [[Vector2(-6, 14), 10.0], [Vector2(-22, 32), 6.0]]:
			draw_circle(foot + bubble[0], bubble[1], PAPER[_mode], true, -1.0, true)
			draw_circle(foot + bubble[0], bubble[1], INK, false, 4.0, true)
	for index in _places.size():
		var place: Dictionary = _places[index]
		var shake: float = maxf(0.0, 1.0 - place.age / TREMBLE_SECONDS)
		var box := Rect2(PAD + index * (ICON + GAP) + sin(place.age * 60.0) * 5.0 * shake, PAD, ICON, ICON)
		if place.picture != null:
			draw_texture_rect(place.picture, box, false)
			if place.over:
				draw_line(box.position + Vector2(8, 8), box.end - Vector2(8, 8), INK, 9.0, true)
				draw_line(Vector2(box.end.x - 8, box.position.y + 8), Vector2(box.position.x + 8, box.end.y - 8), INK, 9.0, true)
		elif place.spot != null:
			draw_circle(box.get_center(), ICON * 0.3, place.spot, true, -1.0, true)
			draw_circle(box.get_center(), ICON * 0.3, INK, false, 5.0, true)
		elif place.ring:
			# A look he recalls and nothing else: just its outline, not to be made out.
			draw_arc(box.get_center(), ICON * 0.34, 0.0, TAU, 40, Color(INK, 0.55), 6.0, true)
		else:
			draw_circle(box.get_center(), 7.0, Color(INK, 0.4), true, -1.0, true)


## Round bumps of foam for thinking, sharp drops of a splash for feeling.
func _outline(body: Rect2) -> PackedVector2Array:
	var inner := body.grow(-CORNER)
	var straight := [inner.size.x, inner.size.y, inner.size.x, inner.size.y]
	var bend := CORNER * PI * 0.5
	var around := 2.0 * (inner.size.x + inner.size.y) + 4.0 * bend
	var bumps := roundi(around / (30.0 if _mode == "feeling" else 46.0))
	var steps := bumps * 8
	var points := PackedVector2Array()
	for index in steps:
		var left := around * index / steps
		var side := 0
		while left >= straight[side] + bend:
			left -= straight[side] + bend
			side += 1
		var corners := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
		var out := Vector2.UP.rotated(side * PI * 0.5)
		var point: Vector2 = corners[side] + Vector2.RIGHT.rotated(side * PI * 0.5) * minf(left, straight[side])
		if left > straight[side]:
			out = out.rotated((left - straight[side]) / CORNER)
		var share := fposmod(index / 8.0, 1.0)
		var wave := sin(share * PI) * 11.0 - 6.0
		if _mode == "feeling":
			wave = maxf(0.0, 1.0 - absf(share - 0.5) * 2.0) * 20.0 - 9.0
		points.append(point + out * (CORNER + wave))
	return points
