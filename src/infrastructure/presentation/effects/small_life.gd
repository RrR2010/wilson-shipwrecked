extends Node3D

## Small decorative life of the diorama: fireflies after dark, butterflies by day and fish
## in the shallows. It only draws: the numbers it rolls are its own and never the run's,
## and nothing in the simulation knows it exists.
##
## Example:
##   var life := SmallLife.new()
##   add_child(life)
##   life.lay(plan, look, sea_level)                                   # once
##   life.tick(delta, camera_focus, figure.position, &"night", false)  # every frame
##
## Step by step:
##   1. lay() turns the scenery into "perches" (plant tops) and the edge into "shallows".
##   2. tick() eases how present each kind is (hour of the day, falling water), at the
##      paces of the data file; fireflies come out one by one.
##   3. Creatures whose home is out of sight move home near what is watched, so a few
##      dozen of them are enough for the whole map.
## How it is kept compact: every creature is one dictionary and its motion a formula of
## the clock; fireflies and fish are MultiMeshes (three draw calls for all of them).

const DATA := "res://src/infrastructure/presentation/effects/small_life.json"
## Metres around the watched point where creatures live.
const NEAR := 15.0
## Metres kept free around him, so that he reads well even very small.
const PERSONAL := 1.1
## Metres from the edge out to the middle of a school.
const OUT := 2.1
const JUMP_SECONDS := 0.9

const HALO := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float soft = max(0.0, 1.0 - length(UV - vec2(0.5)) * 2.0);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * soft * soft;
}"
## The tail swings from side to side, more the further back; INSTANCE_CUSTOM.r is the beat.
const SWIM := "shader_type spatial;
render_mode cull_disabled;
varying vec4 tint;
void vertex() {
	tint = COLOR;
	VERTEX.z += sin(INSTANCE_CUSTOM.r + VERTEX.x * 11.0) * smoothstep(0.08, -0.26, VERTEX.x) * 0.07;
}
void fragment() {
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * 0.12;
	ALPHA = 0.9;
}"

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var perches := PackedVector3Array()
var shallows := PackedVector3Array()
## 0 (gone) to 1 (all out), by kind; negative until the first picture sets it at once.
var presence := {"fireflies": -1.0, "butterflies": -1.0}

var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _sea := 0.0
## What is in sight, kept until the eye moves: [which points, reach] -> list.
var _seen: Dictionary = {}
var _seen_from := Vector3.INF
var _flies: Array[Dictionary] = []
var _wings: Array[Dictionary] = []
var _schools: Array[Dictionary] = []
var _cores: MultiMesh
var _halos: MultiMesh
var _fish: MultiMesh
var _lamps: Array[OmniLight3D] = []
var _rings: Array[Dictionary] = []
var _jump := {"wait": 1.5, "age": -1.0}


func _init() -> void:
	_dice.seed = 11
	_build_flies()
	_build_wings()
	_build_fish()


## Reads where creatures may live: the tops of low plants and the water along the edge.
func lay(plan, look, sea_level: float) -> void:
	_sea = sea_level
	_seen_from = Vector3.INF
	perches.clear()
	shallows.clear()
	for item: Dictionary in plan.scenery:
		if data.plants.has(item.kind):
			perches.append(Vector3(item.point.x, plan.height_at(item.point) + look.top_of(item.kind, 0) * item.size, item.point.y))
	var outline: PackedVector2Array = plan.outline
	for index in outline.size():
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		var out := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.3, outline):
			out = -out
		for step in ceili(a.distance_to(b) / 2.0):
			var point := a.move_toward(b, step * 2.0) + out * OUT
			shallows.append(Vector3(point.x, sea_level, point.y))


## Every frame: `step` seconds (0 while paused), the point the camera looks at, where he
## stands, the phase of the day and whether water is falling from the sky.
func tick(step: float, watched: Vector3, him: Vector3, daylight: StringName, falls: bool) -> void:
	_clock += step
	if watched.distance_to(_seen_from) > 1.0:
		_seen_from = watched
		_seen.clear()
	for kind: String in presence:
		var wanted: float = 0.0 if falls else float(data.presence[kind].get(String(daylight), 0.0))
		# The first picture: fireflies still start from none, the rest is just there.
		if presence[kind] < 0.0:
			presence[kind] = 0.0 if kind == "fireflies" else wanted
		var pace := "falls" if falls else ("come" if wanted > presence[kind] else "go")
		presence[kind] = move_toward(presence[kind], wanted, step / float(data.seconds[kind][pace]))
	_fly(watched, him)
	_flutter(step, watched, him)
	_swim(step, watched)


# Fireflies: a slow wander around home and a short flash now and then.
func _build_flies() -> void:
	var glow := Color(String(data.fireflies.glow))
	var core := SphereMesh.new()
	core.radius = 0.03
	core.height = 0.06
	core.radial_segments = 6
	core.rings = 3
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.material = paint
	var soft := QuadMesh.new()
	soft.size = Vector2(0.5, 0.5)
	soft.material = _shaded(HALO)
	var count: int = data.fireflies.count
	_cores = _swarm(core, count)
	_halos = _swarm(soft, count)
	for index in count:
		_flies.append({"home": Vector3.INF, "phase": _dice.randf() * TAU, "period": _dice.randf_range(2.2, 4.6), "pace": _dice.randf_range(0.25, 0.6), "shown": 0.0})
	for index in int(data.fireflies.lights):
		var lamp := OmniLight3D.new()
		lamp.light_color = glow
		lamp.omni_range = 1.9
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


func _fly(watched: Vector3, him: Vector3) -> void:
	var here: float = presence.fireflies
	var glow := Color(String(data.fireflies.glow))
	var near := _near(perches, watched, 11.0)
	for index in _flies.size():
		var fly := _flies[index]
		if _lost(fly.home, watched):
			# Two in three gather by a plant; the others wander over open ground.
			var spot: Vector3 = near[_dice.randi() % near.size()] if index % 3 > 0 and not near.is_empty() \
				else Vector3(watched.x + _dice.randf_range(-8, 8), him.y + 0.3, watched.z + _dice.randf_range(-7, 7))
			fly.home = spot + Vector3(_dice.randf_range(-1.2, 1.2), _dice.randf_range(0.1, 0.9), _dice.randf_range(-1.2, 1.2))
		var t: float = _clock * fly.pace + fly.phase
		var at: Vector3 = fly.home + Vector3(sin(t * 1.3) + sin(t * 2.9) * 0.3, sin(t * 1.9) * 0.45, cos(t * 1.1) + sin(t * 2.3) * 0.3) * 0.55
		at = _clear_of(at, him)
		# Lit for the first 55% of its period, fast up and slow down; an ember otherwise.
		var u := fposmod(_clock / fly.period + fly.phase / TAU, 1.0) / 0.55
		var lit: float = 0.25 + (0.75 * sin(PI * pow(u, 0.6)) if u < 1.0 else 0.0)
		# One by one: each has its own share of the arrival and leaves in the reverse order.
		var shown: float = lit * clampf((here * (_flies.size() + 2) - index) * 0.5, 0.0, 1.0)
		fly.shown = shown
		var place := Transform3D(Basis.from_scale(Vector3.ONE * (1.0 if shown > 0.0 else 0.0)), at)
		_cores.set_instance_transform(index, place)
		_halos.set_instance_transform(index, place)
		_cores.set_instance_color(index, Color(glow.lerp(Color.WHITE, lit * 0.4), minf(1.0, shown * 1.4)))
		_halos.set_instance_color(index, Color(glow, minf(1.0, shown)))
		if index < _lamps.size():
			_lamps[index].position = at
			_lamps[index].light_energy = shown * 0.6
			_lamps[index].visible = shown > 0.01


# Butterflies: flit from plant to plant, rest there opening and closing the wings.
func _build_wings() -> void:
	# Right wing seen from above: x out from the body, y towards the head.
	var shape := PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.09, 0.14), Vector2(0.19, 0.13), Vector2(0.17, 0.03),
		Vector2(0.09, -0.005), Vector2(0.13, -0.06), Vector2(0.09, -0.12), Vector2(0.02, -0.08), Vector2(0.0, -0.03)])
	var dark := _paint(Color("#1d140e"))
	var body := BoxMesh.new()
	body.size = Vector3(0.028, 0.028, 0.17)
	body.material = dark
	for kind: Dictionary in data.butterflies:
		var node := Node3D.new()
		var trunk := MeshInstance3D.new()
		trunk.mesh = body
		node.add_child(trunk)
		var sides: Array[Node3D] = []
		# The wing is a dark outline with the colour a hair above it; the left one is mirrored.
		var rim := _wing(shape, 1.0, 0.0, Color(String(kind.rim)))
		var field := _wing(shape, 0.8, 0.004, Color(String(kind.wing)))
		for side in [1.0, -1.0]:
			var pivot := Node3D.new()
			pivot.scale = Vector3(side, 1.0, 1.0)
			for mesh: Mesh in [rim, field]:
				var half := MeshInstance3D.new()
				half.mesh = mesh
				half.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				pivot.add_child(half)
			node.add_child(pivot)
			sides.append(pivot)
		node.visible = false
		add_child(node)
		_wings.append({"node": node, "sides": sides, "from": Vector3.INF, "to": Vector3.INF, "u": 1.0, "takes": 1.0,
			"rest": 0.0, "phase": _dice.randf() * TAU})


func _flutter(step: float, watched: Vector3, him: Vector3) -> void:
	var here: float = presence.butterflies
	var near := _near(perches, watched, 11.0)
	for wing: Dictionary in _wings:
		var node: Node3D = wing.node
		if _lost(wing.to, watched):
			if near.is_empty():
				node.visible = false
				continue
			wing.from = near[_dice.randi() % near.size()]
			wing.to = wing.from
			wing.rest = 0.0
			wing.u = 1.0
		if wing.u >= 1.0 and wing.rest <= 0.0:
			# Off to a plant a few steps away, or out over open ground, where it does not land.
			var next := Array(near).filter(func(p: Vector3): return p.distance_to(wing.to) > 0.8 and p.distance_to(wing.to) < 6.0)
			var roam := next.is_empty() or _dice.randf() < 0.35
			wing.from = wing.to
			wing.to = Vector3(watched.x + _dice.randf_range(-6, 6), wing.from.y, watched.z + _dice.randf_range(-5, 5)) if roam \
				else next[_dice.randi() % next.size()]
			wing.u = 0.0
			wing.takes = maxf(1.2, wing.from.distance_to(wing.to) / 1.1)
			wing.rest = 0.0 if roam else _dice.randf_range(0.8, 3.0)
		var flying: bool = wing.u < 1.0
		if flying:
			wing.u = minf(1.0, wing.u + step / wing.takes)
		else:
			wing.rest -= step
		var at := _clear_of(_path(wing, wing.u), him)
		if flying:
			var ahead := _path(wing, minf(1.0, wing.u + 0.04)) - at
			if Vector2(ahead.x, ahead.z).length() > 0.005:
				node.rotation.y = atan2(ahead.x, ahead.z)
		node.position = at
		# Fast beats in flight; a slow open and close while resting.
		var beat: float = sin(_clock * 38.0 + wing.phase) * 0.95 + 0.25 if flying else 0.75 + sin(_clock * 2.6 + wing.phase) * 0.6
		for index in 2:
			wing.sides[index].rotation.z = beat if index == 0 else -beat
		node.scale = Vector3.ONE * maxf(here * float(data.butterfly_size), 0.001)
		node.visible = here > 0.02


# A lifted, wobbling line from one perch to the next.
func _path(wing: Dictionary, u: float) -> Vector3:
	var line: Vector3 = wing.from.lerp(wing.to, smoothstep(0.0, 1.0, u))
	var loose := sin(PI * u)
	var t: float = u * wing.takes * 5.0 + wing.phase
	return line + Vector3(sin(t * 1.3) * 0.3, 0.55 + sin(t * 2.2) * 0.18, cos(t) * 0.3) * loose + Vector3.UP * 0.03


# Fish: schools circling in the shallows; now and then one leaps.
func _build_fish() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	tool.set_color(Color.WHITE)
	var nose := Vector3(0.22, 0, 0)
	var tail := Vector3(-0.15, 0, 0)
	var ring: Array[Vector3] = [Vector3(0.03, 0.085, 0), Vector3(0.03, 0, 0.085), Vector3(0.03, -0.07, 0), Vector3(0.03, 0, -0.085)]
	for index in 4:
		for corner: Vector3 in [nose, ring[(index + 1) % 4], ring[index], tail, ring[index], ring[(index + 1) % 4]]:
			tool.add_vertex(corner)
	# Tail fin and back fin.
	for corner: Vector3 in [tail, Vector3(-0.27, 0.09, 0), Vector3(-0.24, -0.08, 0), Vector3(0.07, 0.075, 0), Vector3(-0.08, 0.15, 0), Vector3(-0.07, 0.04, 0)]:
		tool.add_vertex(corner)
	# Side fins, and a dark eye on each side: the vertex colour darkens the paint.
	for side: float in [1.0, -1.0]:
		for corner: Vector3 in [Vector3(0.07, -0.01, 0.07 * side), Vector3(-0.05, -0.02, 0.16 * side), Vector3(-0.04, -0.01, 0.07 * side)]:
			tool.add_vertex(corner)
	tool.set_color(Color(0.08, 0.08, 0.1))
	for side: float in [1.0, -1.0]:
		for corner: Vector3 in [Vector3(0.15, 0.052, 0.028 * side), Vector3(0.115, 0.078, 0.035 * side), Vector3(0.11, 0.048, 0.07 * side)]:
			tool.add_vertex(corner)
	tool.generate_normals()
	var mesh := tool.commit()
	var paint := _shaded(SWIM)
	paint.render_priority = 1
	mesh.surface_set_material(0, paint)
	var each: int = data.fish.per_school
	_fish = _swarm(mesh, int(data.fish.schools) * each, true)
	for number in int(data.fish.schools):
		_schools.append({"home": Vector3.INF, "phase": _dice.randf() * TAU, "turn": 1.0 if number % 2 == 0 else -1.0,
			"colour": Color(String(data.fish.colours[number % data.fish.colours.size()]))})
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.17
	hoop.outer_radius = 0.21
	hoop.rings = 16
	hoop.ring_segments = 3
	for index in 4:
		var shown := MeshInstance3D.new()
		shown.mesh = hoop
		shown.material_override = _paint(Color(0.95, 0.99, 1.0, 0.8), true)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visible = false
		add_child(shown)
		_rings.append({"node": shown, "age": 9.0})


func _swim(step: float, watched: Vector3) -> void:
	var near := _near(shallows, watched)
	var each: int = data.fish.per_school
	_jump.wait -= step
	if _jump.age >= 0.0:
		_jump.age += step
		if _jump.age >= JUMP_SECONDS:
			_jump.age = -1.0
			_splash(_jump.to)
	elif _jump.wait <= 0.0:
		_jump.wait = _dice.randf_range(3.0, 7.0)
		var school := _dice.randi() % _schools.size()
		if _schools[school].home != Vector3.INF:
			var from: Vector3 = _schools[school].home + Vector3(_dice.randf_range(-0.6, 0.6), 0, _dice.randf_range(-0.4, 0.4))
			_jump.merge({"age": 0.0, "fish": school * each, "from": from,
				"to": from + Vector3.RIGHT.rotated(Vector3.UP, _dice.randf() * TAU) * 0.8, "colour": _schools[school].colour}, true)
			_splash(from)
	for number in _schools.size():
		var school := _schools[number]
		if _lost(school.home, watched) and not near.is_empty():
			# Spread the schools along the water in sight.
			school.home = near[(number * near.size() / _schools.size() + _dice.randi() % 3) % near.size()]
		for member in each:
			var index := number * each + member
			var gone: bool = school.home == Vector3.INF
			var angle: float = school.turn * (_clock * 0.55 + member * 0.5 + sin(_clock * 0.7 + member) * 0.15) + school.phase
			var reach: float = 0.95 - 0.13 * (member % 3)
			var at: Vector3 = Vector3.ZERO if gone else school.home + Vector3(cos(angle) * reach, -0.07 - 0.02 * (member % 2), sin(angle) * reach * 0.65)
			var along := Vector3(-sin(angle), 0, cos(angle) * 0.65) * float(school.turn)
			var basis := Basis(Vector3.UP, atan2(-along.z, along.x))
			if _jump.age >= 0.0 and _jump.fish == index:
				var u: float = _jump.age / JUMP_SECONDS
				var leap: Vector3 = _jump.to - _jump.from
				at = _jump.from.lerp(_jump.to, u) + Vector3.UP * (2.8 * u * (1.0 - u) - 0.08)
				basis = Basis(Vector3.UP, atan2(-leap.z, leap.x)) * Basis(Vector3.BACK, atan2(2.8 * (1.0 - 2.0 * u), leap.length()))
			var size := 0.0 if gone else 1.35 + 0.25 * (member % 3)
			_fish.set_instance_transform(index, Transform3D(basis.scaled_local(Vector3.ONE * size), at))
			_fish.set_instance_color(index, school.colour)
			_fish.set_instance_custom_data(index, Color(_clock * 9.0 + member * 1.7, 0, 0))
	for hoop: Dictionary in _rings:
		hoop.age += step
		var node: MeshInstance3D = hoop.node
		node.visible = hoop.age < 0.8
		if node.visible:
			node.scale = Vector3(1, 0.25, 1) * (0.5 + hoop.age * 2.2)
			node.material_override.albedo_color.a = 0.85 * (1.0 - hoop.age / 0.8)


## A ring on the water where a fish went out or came back.
func _splash(at: Vector3) -> void:
	for hoop: Dictionary in _rings:
		if hoop.age >= 0.8:
			hoop.age = 0.0
			hoop.node.position = Vector3(at.x, _sea + 0.02, at.z)
			return


## True when a home is unset or out of sight.
func _lost(home: Vector3, watched: Vector3) -> bool:
	return home == Vector3.INF or Vector2(home.x - watched.x, home.z - watched.z).length() > NEAR + 4.0


## The points within `reach` of what is watched, filtered again only after the eye moves.
func _near(points: PackedVector3Array, watched: Vector3, reach := NEAR) -> Array:
	var key := [points == perches, reach]
	if not _seen.has(key):
		_seen[key] = Array(points).filter(func(p: Vector3): return Vector2(p.x - watched.x, p.z - watched.z).length() < reach)
	return _seen[key]


## Pushes a point out of the space around him.
func _clear_of(at: Vector3, him: Vector3) -> Vector3:
	var off := Vector2(at.x - him.x, at.z - him.z)
	if off.length() >= PERSONAL or off == Vector2.ZERO:
		return at
	off = off.normalized() * PERSONAL
	return Vector3(him.x + off.x, at.y, him.z + off.y)


func _swarm(mesh: Mesh, count: int, custom := false) -> MultiMesh:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_colors = true
	copies.use_custom_data = custom
	copies.mesh = mesh
	copies.instance_count = count
	# Instances move all over the map, so the box is never used to cull them.
	copies.custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))
	for index in count:
		copies.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = copies
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	return copies


## A flat wing: the outline scaled towards its middle and lifted a little.
func _wing(shape: PackedVector2Array, share: float, lift: float, colour: Color) -> Mesh:
	var middle := Vector2.ZERO
	for point in shape:
		middle += point / shape.size()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for index in Geometry2D.triangulate_polygon(shape):
		var point := middle.lerp(shape[index], share)
		tool.add_vertex(Vector3(point.x, lift, point.y))
	var mesh := tool.commit()
	var paint := _paint(colour)
	paint.emission_enabled = true
	paint.emission = colour * 0.3
	mesh.surface_set_material(0, paint)
	return mesh


static func _paint(colour: Color, bright := false) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 1.0
	if bright:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.render_priority = 1
	return paint


static func _shaded(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var paint := ShaderMaterial.new()
	paint.shader = shader
	return paint
