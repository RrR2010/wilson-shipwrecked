extends Node3D

## Marks of passage that the walking leaves behind: footprints on soft ground, fading with
## time and washed sooner near the water and in the rain. An act may also leave something
## behind where it ended. Only for the eye: nothing reads them.
##
## Example:
##   var marks := Marks.new()
##   add_child(marks)
##   marks.print_at(figure.position, figure.rotation.y, "sand")
##   marks.advance(delta, raining)

## Seconds a print lasts on each ground that takes one.
const LASTS := {"sand": 90.0, "trail": 70.0, "wet": 25.0}
const MOST := 120
## Seconds what an act left stays, and how many may lie around.
const LEFT_FOR := 240.0
const LEFTOVERS := 8
## Half of the distance between the two feet.
const APART := 0.11

var _prints: Array[Dictionary] = []
var _shown := MultiMeshInstance3D.new()
var _left := false
var _act := ""
var _things: Array[Dictionary] = []


func _init() -> void:
	# A flat sole: an oval, wider at the toes (+Z).
	var sole := SurfaceTool.new()
	sole.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = []
	for step in 10:
		var turn := TAU * step / 10.0
		rim.append(Vector3(cos(turn) * (0.062 + 0.012 * sin(turn)), 0.0, sin(turn) * 0.125))
	for step in 10:
		for point in [Vector3.ZERO, rim[step], rim[(step + 1) % 10]]:
			sole.set_normal(Vector3.UP)
			sole.add_vertex(point)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_colors = true
	copies.mesh = sole.commit()
	copies.mesh.surface_set_material(0, paint)
	copies.instance_count = MOST
	copies.visible_instance_count = 0
	_shown.multimesh = copies
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shown)


## A foot came down at `at`, heading `turn` (radians about Y), on this kind of ground.
func print_at(at: Vector3, turn: float, surface: String) -> void:
	_left = not _left
	if not LASTS.has(surface):
		return
	var side := Vector3(cos(turn), 0.0, -sin(turn)) * (APART if _left else -APART)
	_prints.append({"at": Transform3D(Basis(Vector3.UP, turn), at + side + Vector3.UP * 0.015), "age": 0.0, "lasts": LASTS[surface]})
	if _prints.size() > MOST:
		_prints.pop_front()


## The act going on now ("" for none). When one that `leaves` something ends, `make`
## builds that kind and it is left at `at`.
func acting(act: String, at: Vector3, leaves: Dictionary, make: Callable) -> void:
	if act != _act and leaves.has(_act):
		var node: Node3D = make.call(leaves[_act])
		node.position = at
		node.rotation.y = fposmod(at.x * 7.0 + at.z * 3.0, TAU)
		add_child(node)
		_things.append({"node": node, "age": 0.0})
		if _things.size() > LEFTOVERS:
			_things.pop_front().node.queue_free()
	_act = act


## Ages the marks; rain wears the prints four times as fast.
func advance(delta: float, raining: bool) -> void:
	for mark in _prints:
		mark.age += delta * (4.0 if raining else 1.0)
	_prints = _prints.filter(func(mark: Dictionary): return mark.age < mark.lasts)
	for thing in _things.duplicate():
		thing.age += delta
		if thing.age >= LEFT_FOR:
			thing.node.queue_free()
			_things.erase(thing)
	var copies := _shown.multimesh
	copies.visible_instance_count = _prints.size()
	for index in _prints.size():
		var mark := _prints[index]
		copies.set_instance_transform(index, mark.at)
		copies.set_instance_color(index, Color(0.30, 0.20, 0.09, 0.55 * (1.0 - smoothstep(0.5, 1.0, mark.age / mark.lasts))))


## How many prints and leftovers there are.
func count() -> Vector2i:
	return Vector2i(_prints.size(), _things.size())
