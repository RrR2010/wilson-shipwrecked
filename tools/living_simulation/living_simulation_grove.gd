extends Node3D
## Hand-placed habitat pockets, not harvestable resources or navigation blockers.
## The terrain, original palm/rock anchors and all action approaches stay untouched.

const WIND_SHADER := preload("res://tools/living_simulation/living_simulation_foliage.gdshader")
const WOOD := Color("#917457")
const WOOD_LIGHT := Color("#ab8c66")
const PALM_COLORS := [Color("#638246"), Color("#758f52"), Color("#909853"), Color("#5a8557")]
const UNDERSTORY_COLORS := [Color("#4b6d47"), Color("#607c4c"), Color("#768249"), Color("#4e7862")]
const STONE := Color("#85857a")
const MOSS := Color("#66784b")
# x, z, cluster scale. Between, not on top of, published activity anchors.
const UNDERSTORY := [
	Vector3(-8.55, -1.72, 1.0), Vector3(-9.37, 1.94, 1.05),
	Vector3(-8.42, 5.68, 0.96), Vector3(-5.75, 5.96, 0.83),
	Vector3(-3.70, 4.55, 0.75), Vector3(-2.68, 1.48, 0.76),
	Vector3(0.25, -2.20, 1.04), Vector3(-1.42, -5.94, 1.16),
	Vector3(1.62, -6.77, 1.36), Vector3(3.63, -5.21, 1.0),
	Vector3(5.77, -6.79, 0.94), Vector3(9.25, -5.80, 1.13),
	Vector3(9.13, -2.50, 1.08), Vector3(8.18, 0.21, 0.9),
	Vector3(9.11, 2.65, 0.82), Vector3(-10.27, -4.79, 0.71),
]
const ROCKS := [
	Vector3(-9.2, -1.0, 0.84), Vector3(-3.88, 4.77, 0.41),
	Vector3(0.28, -2.52, 0.55), Vector3(2.56, -6.12, 0.85),
	Vector3(8.58, 0.28, 0.81), Vector3(9.02, -6.82, 0.77),
]
var _wind: ShaderMaterial
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func mount(palm_origin: Vector3, rocks_origin: Vector3) -> void:
	_rng.seed = 881642
	_wind = ShaderMaterial.new()
	_wind.shader = WIND_SHADER
	var foliage := _surface(_wind)
	var solid := _surface(_solid_material())
	_palm(solid, foliage, palm_origin, 3.72, 1.32, Vector2(0.69, -0.48), 0.14)
	_palm(solid, foliage, Vector3(-9.66, 0, 5.79), 2.57, 0.96, Vector2(-0.59, 0.16), 1.32)
	_palm(solid, foliage, Vector3(-0.09, 0, -6.54), 4.27, 1.42, Vector2(0.71, -0.20), 0.56)
	_palm(solid, foliage, Vector3(7.98, 0, -6.61), 3.62, 1.22, Vector2(-0.66, 0.46), 1.18)
	_rock_group(solid, Vector3(rocks_origin.x, 0.0, rocks_origin.z), 0.96)
	for point in ROCKS:
		_rock_group(solid, Vector3(point.x, 0.0, point.y), point.z)
	for i in UNDERSTORY.size():
		var spec: Vector3 = UNDERSTORY[i]
		var p := Vector3(spec.x, 0.012, spec.y)
		var scale: float = spec.z
		_rosette(foliage, p, scale, i, 7 if i % 3 != 0 else 5)
		_rosette(foliage, p + Vector3(_rng.randf_range(0.42, 0.70), 0, _rng.randf_range(-0.48, 0.05)), scale * 0.62, i + 1, 6)
		if i % 3 != 2:
			_fern(foliage, p + Vector3(-0.46, 0, 0.48), scale * 0.75, i)
	for point in [Vector3(-9.50, 0.015, -2.10), Vector3(-8.50, 0.015, -0.69),
			Vector3(-0.23, 0.015, -5.86), Vector3(1.13, 0.015, -5.73),
			Vector3(7.91, 0.015, -0.50), Vector3(8.91, 0.015, 0.76)]:
		_rosette(foliage, point, _rng.randf_range(0.45, 0.70), _rng.randi_range(0, 8), 5)
	_mesh("GroveTrunksAndStones", solid)
	_mesh("GroveCanopyAndUnderstory", foliage)


func project_wind(rain: float, visual_delta: float) -> void:
	_clock = fposmod(_clock + clampf(visual_delta, 0.0, 0.08), TAU * 20.0)
	_wind.set_shader_parameter("wind_phase", _clock)
	_wind.set_shader_parameter("storm", clampf(rain, 0.0, 1.0))


func add_driftwood(start: Vector3, angle: float, length: float) -> void:
	var solid := _surface(_solid_material())
	var lateral := Vector3(cos(angle), 0, sin(angle))
	var across := Vector3(-lateral.z, 0, lateral.x)
	var a := start + Vector3.UP * 0.045
	var b := start + lateral * length * 0.50 + Vector3.UP * 0.060
	var c := start + lateral * length + across * length * 0.14 + Vector3.UP * 0.085
	_branch(solid, [a, b, c], [0.096, 0.080, 0.035], Color("#9d8569"), 6)
	_branch(solid, [b, b + across * length * 0.31 + Vector3.UP * 0.15], [0.049, 0.021], Color("#a28c70"), 5)
	_branch(solid, [b.lerp(c, 0.50), c + across * length * -0.24], [0.043, 0.018], Color("#937b60"), 5)
	# Shell shards read as beach debris, not as the nearby fruit or salvage.
	for i in 3:
		var point := b + across * (float(i) * 0.14 + 0.11) - lateral * (0.13 * i)
		var up := point + Vector3.UP * 0.028
		var tip := point + lateral * 0.115
		var col := (Color("#cdb899") if i == 1 else Color("#ad907b")).srgb_to_linear()
		_face(solid, point, tip, up - across * 0.036, col, col, col)
		_face(solid, point, up + across * 0.043, tip, col, col.lightened(0.1), col)
	var decoration := _mesh("TideWrack", solid)
	decoration.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _palm(solid: SurfaceTool, foliage: SurfaceTool, base: Vector3, height: float, crown_size: float, lean: Vector2, spin: float) -> void:
	var bend := Vector3(lean.x, 0, lean.y)
	var crown := base + Vector3.UP * height + bend
	var rings: Array[Vector3] = [base - Vector3.UP * 0.025, base + Vector3.UP * height * 0.24 + bend * 0.12,
		base + Vector3.UP * height * 0.54 + bend * 0.35, base + Vector3.UP * height * 0.82 + bend * 0.72, crown]
	var radius := height * 0.040
	_branch(solid, rings, [radius * 1.24, radius, radius * 0.89, radius * 0.75, radius * 0.56], WOOD, 8)
	for i in range(1, 8):
		var along := float(i) / 8.0
		var k := mini(int(along * 4.0), 3)
		var f := fposmod(along * 4.0, 1.0)
		var p := rings[k].lerp(rings[k + 1], f)
		var scar: float = radius * [1.24, 1.0, 0.89, 0.75][k] + 0.006 - 0.014 * f
		_branch(solid, [p, p + Vector3.UP * 0.067], [scar, scar * 0.98], WOOD_LIGHT, 8)
	for i in 10:
		var angle := spin + i * TAU / 10.0 + _rng.randf_range(-0.15, 0.15)
		var dir := Vector3(cos(angle), 0, sin(angle))
		var length := crown_size * _rng.randf_range(1.02, 1.48)
		var crest := crown + dir * length * 0.37 + Vector3.UP * crown_size * _rng.randf_range(0.20, 0.40)
		var tip := crown + dir * length + Vector3.UP * crown_size * _rng.randf_range(-0.48, -0.12)
		_leaf(foliage, crown, crest, tip, crown_size * _rng.randf_range(0.16, 0.23),
			PALM_COLORS[i % PALM_COLORS.size()], spin + i, 1.0)
	for i in 3:
		var theta := spin + i * TAU / 3.0
		var dir := Vector3(cos(theta), 0, sin(theta))
		_leaf(foliage, crown, crown + dir * crown_size * 0.22 + Vector3.UP * 0.36,
			crown + dir * crown_size * 0.61 + Vector3.UP * 0.43, 0.15, PALM_COLORS[2], i + spin, 0.65)


func _rosette(surface: SurfaceTool, p: Vector3, size: float, index: int, count: int) -> void:
	for j in count:
		var angle := index * 0.83 + j * 2.39996 + _rng.randf_range(-0.30, 0.30)
		var dir := Vector3(cos(angle), 0, sin(angle))
		var length := size * _rng.randf_range(0.42, 0.89)
		var tip := p + dir * length + Vector3.UP * length * _rng.randf_range(0.18, 0.85)
		var crest := p.lerp(tip, 0.48) + Vector3.UP * length * _rng.randf_range(0.23, 0.42)
		_leaf(surface, p + 0.05 * dir, crest, tip, length * 0.22, UNDERSTORY_COLORS[(j + index) % 4], angle, 0.65)


func _fern(surface: SurfaceTool, p: Vector3, size: float, index: int) -> void:
	for j in 4:
		var angle := index * 0.44 + j * 1.66
		var dir := Vector3(cos(angle), 0, sin(angle))
		var across := Vector3(-dir.z, 0, dir.x)
		var tips := PackedVector3Array([p, p + dir * size * 0.34 + Vector3.UP * size * 0.53,
			p + dir * size * 0.83 + Vector3.UP * size * 0.40])
		var color: Color = UNDERSTORY_COLORS[(j + index + 1) % 4]
		_leaf(surface, p, tips[1], tips[2], size * 0.057, color, angle, 0.6)
		for k in 4:
			var t := 0.27 + k * 0.17
			var stem := tips[0].lerp(tips[1], t * 2.0) if t < 0.5 else tips[1].lerp(tips[2], (t - 0.5) * 2.0)
			for side in [-1, 1]:
				var tip: Vector3 = stem + across * side * size * (0.24 - t * 0.17) + dir * size * 0.20
				var crest := stem.lerp(tip, 0.49) + Vector3.UP * size * 0.075
				_leaf(surface, stem, crest, tip, size * 0.048, color, angle, 0.68 * t, 0.54 * t)


func _leaf(surface: SurfaceTool, start: Vector3, crest: Vector3, tip: Vector3, width: float, tint: Color,
		phase: float, bend: float, base_bend := 0.0) -> void:
	var dir := (tip - start).slide(Vector3.UP).normalized()
	var side := dir.cross(Vector3.UP)
	var left := crest - side * width - Vector3.UP * width * 0.24
	var right := crest + side * width - Vector3.UP * width * 0.29
	var paint := _vertex_paint(tint)
	var edge := paint.darkened(0.20)
	var bright := paint.lightened(0.07)
	var uv0 := Vector2(base_bend, phase)
	var uv1 := Vector2(lerpf(base_bend, bend, 0.48), phase)
	var uv2 := Vector2(bend, phase)
	_face(surface, start, left, crest, edge, paint, bright, uv0, uv1, uv1)
	_face(surface, start, crest, right, edge, bright, edge, uv0, uv1, uv1)
	# A second tapered cross section keeps wide palm fronds from looking like spikes.
	var fold := crest.lerp(tip, 0.53) + Vector3.UP * width * 0.20
	var left_tip := fold - side * width * 0.47 - Vector3.UP * width * 0.17
	var right_tip := fold + side * width * 0.53 - Vector3.UP * width * 0.20
	var uv_fold := Vector2(lerpf(base_bend, bend, 0.76), phase)
	_face(surface, left, left_tip, fold, paint, paint, bright, uv1, uv_fold, uv_fold)
	_face(surface, left, fold, crest, paint, bright, bright, uv1, uv_fold, uv1)
	_face(surface, crest, fold, right, bright, bright, edge, uv1, uv_fold, uv1)
	_face(surface, right, fold, right_tip, edge, bright, edge, uv1, uv_fold, uv_fold)
	_face(surface, left_tip, tip, fold, paint, bright, bright, uv_fold, uv2, uv_fold)
	_face(surface, fold, tip, right_tip, bright, bright, edge, uv_fold, uv2, uv_fold)


func _rock_group(surface: SurfaceTool, p: Vector3, size: float) -> void:
	_rock(surface, p, Vector3(0.82, 0.46, 0.61) * size, true)
	_rock(surface, p + Vector3(0.64, 0, 0.32) * size, Vector3(0.41, 0.24, 0.37) * size, false)
	_rock(surface, p + Vector3(-0.52, 0, -0.36) * size, Vector3(0.29, 0.16, 0.36) * size, true)


func _rock(surface: SurfaceTool, p: Vector3, bounds: Vector3, mossy: bool) -> void:
	var base := PackedVector3Array()
	var cap := PackedVector3Array()
	var angle := _rng.randf_range(0, TAU)
	for i in 6:
		var yaw := angle + i * TAU / 6.0
		var ring := Vector3(cos(yaw) * bounds.x, 0.0, sin(yaw) * bounds.z)
		base.append(p + ring * _rng.randf_range(0.73, 1.05))
		cap.append(p + ring * 0.64 + Vector3(0.10 * bounds.x, bounds.y * _rng.randf_range(0.76, 1.17), 0.0))
	var center := p + Vector3(0.10 * bounds.x, bounds.y * 1.03, 0.0)
	for i in 6:
		var j := (i + 1) % 6
		var stone := _vertex_paint(STONE).darkened(_rng.randf_range(0.0, 0.23))
		_face(surface, base[i], cap[i], base[j], stone, stone, stone)
		_face(surface, cap[i], cap[j], base[j], stone, stone, stone)
		var top := stone.lerp(_vertex_paint(MOSS), 0.67 if mossy and i < 4 else 0.08)
		_face(surface, cap[i], center, cap[j], top, top, top)


func _branch(surface: SurfaceTool, path: Array[Vector3], radii: Array, tint: Color, sides: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var axis := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var side := axis.cross(Vector3.FORWARD if absf(axis.dot(Vector3.FORWARD)) < 0.90 else Vector3.RIGHT).normalized()
		var forward := axis.cross(side)
		var ring := PackedVector3Array()
		for j in sides:
			var theta := j * TAU / sides
			ring.append(path[i] + (side * cos(theta) + forward * sin(theta)) * float(radii[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		for j in sides:
			var k := (j + 1) % sides
			var shade := _vertex_paint(tint).darkened(0.055 * ((j * 3) % 5))
			_face(surface, rings[i][j], rings[i + 1][j], rings[i][k], shade, shade, shade, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
			_face(surface, rings[i][k], rings[i + 1][j], rings[i + 1][k], shade, shade, shade, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, false)
	var end := rings.size() - 1
	for j in sides:
		var shade := _vertex_paint(tint).lightened(0.08)
		_face(surface, rings[end][j], rings[end][(j + 1) % sides], path[end], shade, shade, shade)


func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color,
		ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, face_up := true) -> void:
	var normal := (c - a).cross(b - a).normalized()
	var flip := face_up and normal.y < 0.0
	if flip:
		normal = -normal
	var points := [a, c, b] if flip else [a, b, c]
	var colors := [ca, cc, cb] if flip else [ca, cb, cc]
	var uvs := [ua, uc, ub] if flip else [ua, ub, uc]
	for i in 3:
		surface.set_normal(normal)
		surface.set_color(colors[i])
		surface.set_uv(uvs[i])
		surface.add_vertex(points[i])


func _surface(material: Material) -> SurfaceTool:
	var result := SurfaceTool.new()
	result.begin(Mesh.PRIMITIVE_TRIANGLES)
	result.set_material(material)
	return result


func _mesh(node_name: String, surface: SurfaceTool) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	mesh.mesh = surface.commit()
	add_child(mesh)
	return mesh


func _solid_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.97
	return mat



func _vertex_paint(swatch: Color) -> Color:
	# Plain vertex color must be balanced against the scene's existing painted props.
	return swatch.lerp(swatch.srgb_to_linear(), 0.52)
