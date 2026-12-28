extends Node3D

## A few dozen small meshes flown by hand, for what is too shaped or too few for a
## particle system: leaves, foam rings, breeze streaks, sparks. Meshes are reused and
## nothing casts a shadow.
##
## How it is kept compact: a fleck is one dictionary and one formula,
## `at + move*t + pull*t*t/2 + side*sin(t*beat)`, so every effect is only a choice of numbers.
##
## Example: a gold diamond rising for a second
##   flecks.add(Kit.puff(0.06), Color("#FFD45C"), head, 1.0, {"move": Vector3.UP})

## No more than this many at once; a new one is dropped when all are out.
const MOST := 90

var _live: Array[Dictionary] = []
var _spare: Array[MeshInstance3D] = []
## colour -> unshaded material.
var _paints: Dictionary = {}


## Optional numbers: move, pull (per second squared), side (swing to and fro), beat (swings
## per second), turn, spin (radians), from and to (scale over the life), floor (lowest height).
func add(mesh: Mesh, colour: Color, at: Vector3, life: float, numbers: Dictionary = {}) -> void:
	if _live.size() >= MOST:
		return
	var node: MeshInstance3D = _spare.pop_back() if not _spare.is_empty() else null
	if node == null:
		node = MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	node.mesh = mesh
	node.material_override = _paint(colour)
	node.visible = true
	var fleck := {"move": Vector3.ZERO, "pull": Vector3.ZERO, "side": Vector3.ZERO, "beat": 0.0, "turn": Vector3.ZERO,
		"spin": Vector3.ZERO, "from": 1.0, "to": 1.0, "floor": -INF}
	fleck.merge(numbers, true)
	fleck.merge({"node": node, "at": at, "age": 0.0, "life": life}, true)
	_live.append(fleck)
	_place(fleck)


## Moves everything on by `step` seconds; zero holds it in the air.
func advance(step: float) -> void:
	for index in range(_live.size() - 1, -1, -1):
		var fleck := _live[index]
		fleck.age += step
		if fleck.age < fleck.life:
			_place(fleck)
			continue
		fleck.node.visible = false
		_spare.append(fleck.node)
		_live.remove_at(index)


func count() -> int:
	return _live.size()


func _place(fleck: Dictionary) -> void:
	var t: float = fleck.age
	var share: float = t / fleck.life
	var at: Vector3 = fleck.at + fleck.move * t + fleck.pull * t * t * 0.5 + fleck.side * sin(t * fleck.beat * TAU)
	var down: bool = at.y <= fleck.floor
	at.y = maxf(at.y, fleck.floor)
	var node: MeshInstance3D = fleck.node
	# It pops in and shrinks away; what has come down lies still and flat.
	var size: float = lerpf(fleck.from, fleck.to, share) * clampf(minf(share * 8.0 + 0.2, (1.0 - share) * 4.0), 0.0, 1.0)
	var turned: Vector3 = Vector3(0, fleck.turn.y, 0) if down else fleck.turn + fleck.spin * t
	node.transform = Transform3D(Basis.from_euler(turned).scaled(Vector3.ONE * maxf(size, 0.001)), at)


func _paint(colour: Color) -> StandardMaterial3D:
	if not _paints.has(colour):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if colour.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		paint.albedo_color = colour
		_paints[colour] = paint
	return _paints[colour]
