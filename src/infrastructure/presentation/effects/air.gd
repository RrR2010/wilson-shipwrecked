extends "res://src/infrastructure/presentation/effects/flecks.gd"

## What goes on around the island and around him: waves breaking on the shore, leaves
## coming off the crowns, streaks of breeze, and the short marks of a discovery, an idea
## or a fright, and what becomes of things: broken apart, dried or sprouted. Kinds, colours and
## which moment shows which mark are in effects.json.
## It only draws; the numbers it rolls are its own and never the run's.
##
## Example:
##   air.lay(plan.outline, plan.scenery, sea_level)
##   air.follow(watched, false, 0.0, 1.0)   # every frame: where, raining, gloom, pace
##   air.moment("wonder", head_position)

const Kit = preload("res://src/infrastructure/presentation/effects/effects_kit.gd")

## Metres between the points of the shore where a wave may break.
const SHORE_STEP := 1.5
## How far out from the edge a wave breaks.
const SURF := 1.6
## Only what is this near the watched point is drawn.
const NEAR := 16.0
const TREMBLE_SECONDS := 0.7
## New things this near to one that is gone are its pieces, metres.
const PIECES := 0.7

var data: Dictionary = {}
var shore := PackedVector3Array()
var crowns := PackedVector3Array()
var _watched := Vector3.ZERO
var _raining := false
## 1 on a clear day, up to about 3.6 in a storm.
var _wind := 1.0
var _pace := 1.0
var _tremble := 0.0
var _dice := RandomNumberGenerator.new()
## What is due -> seconds until the next one.
var _due := {"wave": 0.2, "leaf": 0.5, "breeze": 0.8}
var _foam := Kit.ring(0.22)
var _drop := Kit.puff(0.06)
var _leaf := _diamond(0.46, 0.2)
var _streak := _diamond(1.6, 0.05)
var _gem := Kit.puff(0.07)
var _ray := _diamond(0.3, 0.07)
var _vapour := _ball(0.07)


func _init(numbers: Dictionary = {}) -> void:
	data = numbers
	_dice.seed = 7


## Where waves and leaves can happen: the edge of the ground and the tall scenery.
func lay(outline: PackedVector2Array, scenery: Array, sea_level: float) -> void:
	shore.clear()
	crowns.clear()
	for index in outline.size():
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		for step in ceili(a.distance_to(b) / SHORE_STEP):
			# Waves break a little out to sea from the edge.
			var out := (b - a).orthogonal().normalized()
			var point := a.move_toward(b, step * SHORE_STEP)
			point += out * (-SURF if Geometry2D.is_point_in_polygon(point + out * 0.3, outline) else SURF)
			shore.append(Vector3(point.x, sea_level + 0.05, point.y))
	var heights: Dictionary = data.get("crowns", {})
	for item in scenery:
		if heights.has(item.kind):
			crowns.append(Vector3(item.point.x, float(heights[item.kind]) * item.size, item.point.y))


func follow(watched: Vector3, raining: bool, gloom: float, pace: float) -> void:
	_watched = watched
	_raining = raining
	_wind = 1.0 + 2.6 * clampf(gloom, 0.0, 1.0)
	_pace = pace


func _process(delta: float) -> void:
	tick(delta * _pace)


## `step` seconds of air; zero holds everything, as in a paused game.
func tick(step: float) -> void:
	advance(step)
	_tremble = maxf(_tremble - step, 0.0)
	if step <= 0.0:
		return
	for what in _due:
		_due[what] -= step * _wind
		if _due[what] > 0.0:
			continue
		match what:
			"wave":
				_due[what] = 0.35
				_wave()
			"leaf":
				_due[what] = 0.6
				_shed()
			"breeze":
				_due[what] = 1.3
				_gust()


## A lean from side to side, radians, while a fright lasts.
func tremor() -> float:
	return sin(_tremble * 60.0) * 0.09 * _tremble / TREMBLE_SECONDS


## Draws the mark of a moment at his head; a moment with none draws nothing.
func moment(kind: String, head: Vector3) -> void:
	match String(data.get("moments", {}).get(kind, "")):
		"discovery":
			# A ring of gold gems that opens and rises.
			for index in 10:
				var out := Vector3.RIGHT.rotated(Vector3.UP, index * TAU / 10.0)
				add(_gem, Color("#FFD45C") if index % 2 == 0 else Color("#FFF6C2"), head + out * 0.3, 1.1,
					{"move": out * 0.7 + Vector3.UP * (0.5 + 0.3 * (index % 3)), "pull": -out * 0.6, "spin": Vector3(0, 6, 0), "from": 0.6, "to": 1.3})
		"idea":
			# One bright gem above him with rays standing out of it.
			var above := head + Vector3.UP * 0.22
			add(_gem, Color("#FFF06A"), above, 1.3, {"from": 1.0, "to": 2.4, "spin": Vector3(0, 3, 0)})
			for index in 7:
				var angle := PI * index / 6.0
				var out := Vector3(cos(angle), sin(angle), 0)
				add(_ray, Color("#FF9F1C"), above + out * 0.3, 1.0, {"turn": Vector3(0, 0, angle), "move": out * 0.45, "from": 0.6, "to": 1.3})
		"fright":
			# Short jagged marks on both sides and a shake of the whole of him.
			_tremble = TREMBLE_SECONDS
			for side in [-1.0, 1.0]:
				for index in 3:
					var at := head + Vector3(side * (0.45 + 0.05 * (index % 2)), 0.25 - 0.22 * index, 0)
					for bend in 2:
						add(_ray, Color("#F4FBFF"), at + Vector3(side * 0.12 * bend, 0.04 - 0.08 * bend, 0), TREMBLE_SECONDS,
							{"turn": Vector3(0, 0, side * (0.7 - 1.4 * bend)), "side": Vector3(0.03, 0, 0), "beat": 9.0, "from": 0.8, "to": 0.8})


## Compares the things of two pictures of the view and marks what became of them. `ground`
## turns a point of the map into a place in the world.
func changes(before: Dictionary, after: Dictionary, ground: Callable) -> void:
	if before.is_empty():
		return
	var gone: Array = before.keys().filter(func(id): return not after.has(id) and before[id].shows == &"ground")
	var sprouts: Array = data.get("sprouts", [])
	for id in after:
		var now: Dictionary = after[id]
		if now.shows != &"ground":
			continue
		var was = before.get(id)
		var at: Vector3 = ground.call(now.at)
		if was == null:
			var left: Array = gone.filter(func(old): return before[old].at.distance_to(now.at) < PIECES)
			if not left.is_empty():
				# One burst for each thing that came apart, however many pieces it left.
				gone = gone.filter(func(old): return not left.has(old))
				change("broke", at)
			elif sprouts.has(now.kind):
				change("sprouted", at)
		elif was.kind != now.kind:
			change("broke", at)
		elif was.get("wet", false) and not now.get("wet", false):
			change("dried", at)
		elif sprouts.has(now.kind) and was.get("quantity") == 0 and now.get("quantity", 0) != 0:
			change("sprouted", at)


## The mark of one change at `at`: "broke", "dried" or "sprouted".
func change(what: String, at: Vector3) -> void:
	match what:
		"broke":
			# Splinters jump out, fall and lie for a moment.
			for index in 14:
				var out := Vector3.RIGHT.rotated(Vector3.UP, index * TAU / 14.0) * _dice.randf_range(0.35, 0.85)
				add(_drop if index % 3 == 0 else _ray, Color("#8A5A30") if index % 2 == 0 else Color("#F0D9A8"), at + Vector3.UP * 0.15, 1.2,
					{"move": out + Vector3.UP * _dice.randf_range(1.2, 2.2), "pull": Vector3(0, -7.0, 0), "floor": at.y + 0.03,
					"spin": Vector3(5, 3, 7), "from": 1.3, "to": 1.3})
		"dried":
			# Pale puffs of vapour rise, swell and thin away.
			for index in 7:
				var off := Vector3(_dice.randf_range(-0.2, 0.2), 0.1 + 0.05 * index, _dice.randf_range(-0.2, 0.2))
				add(_vapour, Color(0.97, 0.99, 1.0, 0.4), at + off, 1.6,
					{"move": Vector3(0, 0.45, 0), "side": Vector3(0.07, 0, 0.05), "beat": 0.9, "from": 0.6, "to": 1.6})
		"sprouted":
			# Young leaves open outwards from the ground, with a few gold specks.
			for index in 6:
				var angle := index * TAU / 6.0
				var out := Vector3.RIGHT.rotated(Vector3.UP, angle)
				add(_leaf, Color("#7FB53A") if index % 2 == 0 else Color("#A9D65C"), at + out * 0.08 + Vector3.UP * 0.05, 1.3,
					{"move": out * 0.25 + Vector3.UP * 0.35, "turn": Vector3(0.5, -angle, 0.7), "from": 0.3, "to": 1.1})
				add(_gem, Color("#FFE68A"), at + out * 0.2 + Vector3.UP * 0.2, 0.9, {"move": Vector3.UP * 0.6, "from": 0.4, "to": 0.4})


## Foam and a few drops at a point of the shore near what is watched.
func _wave() -> void:
	var near := _near(shore)
	if near.is_empty():
		return
	var at: Vector3 = near[_dice.randi() % near.size()]
	var wide := _dice.randf_range(0.5, 0.95) * sqrt(_wind)
	add(_foam, Color(0.95, 0.99, 1.0, 0.8), at, 1.1, {"from": wide * 0.3, "to": wide})
	for index in int(3 * _wind):
		var out := Vector3(_dice.randf_range(-1, 1), _dice.randf_range(1.4, 2.6), _dice.randf_range(-1, 1))
		add(_drop, Color(0.9, 0.97, 1.0, 0.9), at, 0.6, {"move": out, "pull": Vector3(0, -7.0, 0), "floor": at.y})


## One leaf off a crown near what is watched; rain keeps them where they are only in part.
func _shed() -> void:
	var near := _near(crowns)
	if near.is_empty():
		return
	var at: Vector3 = near[_dice.randi() % near.size()] + Vector3(_dice.randf_range(-0.8, 0.8), 0, _dice.randf_range(-0.8, 0.8))
	var fall := _dice.randf_range(0.6, 0.9)
	var tones: Array = data.get("leaves", ["#80A238"])
	add(_leaf, Color(String(tones[_dice.randi() % tones.size()])), at, at.y / fall + 1.5,
		{"move": Vector3(0.25 * _wind, -fall, 0.1), "side": Vector3(0.3, 0, 0.15), "beat": _dice.randf_range(0.35, 0.6),
		"turn": Vector3(0, _dice.randf_range(0, TAU), 0), "spin": Vector3(2.2, 1.0, 1.7), "floor": 0.04})


## A pale streak that crosses the air; none while it rains or in still air.
func _gust() -> void:
	if _raining:
		return
	var at := _watched + Vector3(_dice.randf_range(-7, 3), _dice.randf_range(0.2, 1.8), _dice.randf_range(-4, 4))
	add(_streak, Color(1, 1, 1, 0.6), at, 1.4, {"move": Vector3(2.6 * _wind, 0, 0.4), "side": Vector3(0, 0.12, 0), "beat": 0.7, "from": 0.6, "to": 1.2})


func _near(points: PackedVector3Array) -> Array:
	return Array(points).filter(func(point: Vector3): return Vector2(point.x - _watched.x, point.z - _watched.z).length() < NEAR)


## A coarse ball: a puff of vapour.
static func _ball(radius: float) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 7
	mesh.rings = 3
	return mesh


## A flat pointed shape along x: a leaf, a ray or a streak.
static func _diamond(length: float, width: float) -> Mesh:
	var half := Vector3(length * 0.5, 0, 0)
	var across := Vector3(0, width * 0.35, width * 0.5)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([-half, across, half, -half, half, -across])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
