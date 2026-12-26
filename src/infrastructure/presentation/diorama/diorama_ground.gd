class_name DioramaGround
extends Node3D

## Draws the ground, the sea and the scenery of a GroundPlan. Everything stands on
## plan.height_at().

const GroundPaint = preload("res://src/infrastructure/presentation/diorama/diorama_ground.gdshader")
const SeaPaint = preload("res://src/infrastructure/presentation/diorama/diorama_sea.gdshader")

const CELL := 0.6
const MARGIN := 9.0
const SEA_LEVEL := -0.18
const SEA_CELL := 1.5
const SEA_REACH := 26.0
## How wide the wet and the dry sand along the edge are.
const WET := 1.0
const SAND := 5.0

var _plan
var _look


func build(plan, look) -> void:
	_plan = plan
	_look = look
	_build_ground()
	_build_sea()
	_build_scenery()


## Metres to the edge; negative out at sea.
func _to_edge(point: Vector2) -> float:
	var nearest := INF
	var outline: PackedVector2Array = _plan.outline
	for index in outline.size():
		var on := Geometry2D.get_closest_point_to_segment(point, outline[index], outline[(index + 1) % outline.size()])
		nearest = minf(nearest, on.distance_squared_to(point))
	return sqrt(nearest) * (1.0 if Geometry2D.is_point_in_polygon(point, outline) else -1.0)


func _bounds() -> Rect2:
	var box := Rect2(_plan.outline[0], Vector2.ZERO)
	for point in _plan.outline:
		box = box.expand(point)
	return box


func _build_ground() -> void:
	var colours: Dictionary = _look.data["ground"]
	var tints := {}
	for name in colours:
		tints[name] = Color(colours[name])
	_add_grid(_bounds().grow(MARGIN), CELL, GroundPaint, func(point: Vector2):
		var edge := _to_edge(point)
		var wobble := sin(point.x * 1.1 + point.y * 0.7) * 0.5 + sin(point.y * 1.7 - point.x * 0.6) * 0.4
		var tint: Color = tints["belt"].lerp(tints["sand"], 1.0 - smoothstep(SAND - 1.5, SAND + 1.0, edge + wobble))
		var shifted := point + Vector2(wobble, -wobble) * 0.6
		for patch in _plan.patches:
			if edge > 0.8 and Geometry2D.is_point_in_polygon(shifted, patch.points):
				tint = tints[patch.ground]
		var trail := 0.0
		for path in _plan.trails:
			for index in range(1, path.points.size()):
				var on := Geometry2D.get_closest_point_to_segment(point, path.points[index - 1], path.points[index])
				trail = maxf(trail, 1.0 - smoothstep(path.width * 0.5 - 0.5, path.width * 0.5 + 0.35, on.distance_to(point) + wobble * 0.15))
		tint = tint.lerp(tints["trail"], trail * 0.85)
		tint = tint.lerp(tints["wet"], 1.0 - smoothstep(0.0, WET, edge))
		var fall := 0.0 if edge > WET else -0.16 * (WET - edge)
		return [_plan.height_at(point) + maxf(fall, -1.6), tint])


func _build_sea() -> void:
	var bounds := _bounds().grow(SEA_REACH)
	_add_grid(bounds, SEA_CELL, SeaPaint, func(point: Vector2):
		return [SEA_LEVEL, Color(clampf(-_to_edge(point) / 20.0, 0.0, 1.0), 0, 0)])
	# Out to where nobody looks closely.
	var far := MeshInstance3D.new()
	far.mesh = PlaneMesh.new()
	far.mesh.size = Vector2(900, 900)
	far.position.y = SEA_LEVEL - 1.5
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.07, 0.42, 0.56)
	paint.roughness = 0.4
	far.material_override = paint
	add_child(far)


## A sheet of cells; `at` gives [height, colour] of a point.
func _add_grid(bounds: Rect2, cell: float, shader: Shader, at: Callable) -> void:
	var columns := ceili(bounds.size.x / cell) + 1
	var rows := ceili(bounds.size.y / cell) + 1
	var points := PackedVector3Array()
	var tints := PackedColorArray()
	for row in rows:
		for column in columns:
			var point := bounds.position + Vector2(column, row) * cell
			var found: Array = at.call(point)
			points.append(Vector3(point.x, found[0], point.y))
			tints.append(found[1].srgb_to_linear() if shader == GroundPaint else found[1])
	var normals := PackedVector3Array()
	for row in rows:
		for column in columns:
			var index := row * columns + column
			var across := points[mini(column + 1, columns - 1) + row * columns] - points[maxi(column - 1, 0) + row * columns]
			var down := points[column + mini(row + 1, rows - 1) * columns] - points[column + maxi(row - 1, 0) * columns]
			normals.append(down.cross(across).normalized())
	var corners := PackedInt32Array()
	for row in rows - 1:
		for column in columns - 1:
			var a := row * columns + column
			corners.append_array([a, a + 1, a + columns, a + 1, a + columns + 1, a + columns])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = tints
	arrays[Mesh.ARRAY_INDEX] = corners
	var sheet := MeshInstance3D.new()
	sheet.mesh = ArrayMesh.new()
	sheet.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = shader
	sheet.material_override = paint
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)


## One MultiMesh for each piece of each model of a kind of scenery.
func _build_scenery() -> void:
	var placed := {}  # "kind|variant" -> [Transform3D]
	for index in _plan.scenery.size():
		var item: Dictionary = _plan.scenery[index]
		var variant: int = index % maxi(1, _look.of(item.kind).get("models", [1]).size())
		var turned := Basis.from_euler(Vector3(0, item.turn, 0)).scaled(Vector3.ONE * item.size)
		var at := Vector3(item.point.x, _plan.height_at(item.point), item.point.y)
		placed.get_or_add([item.kind, variant], []).append(Transform3D(turned, at))
	for key in placed:
		for piece in _look.pieces(key[0], key[1]):
			var copies := MultiMesh.new()
			copies.transform_format = MultiMesh.TRANSFORM_3D
			copies.mesh = piece.mesh
			copies.instance_count = placed[key].size()
			for index in placed[key].size():
				copies.set_instance_transform(index, placed[key][index] * piece.at)
			var shown := MultiMeshInstance3D.new()
			shown.multimesh = copies
			add_child(shown)
