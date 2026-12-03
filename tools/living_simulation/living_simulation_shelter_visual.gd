extends Node3D
## The staged visual follows the existing contributions; it has no collision.

const MODEL := preload("res://assets/models/structures/diorama_shelter.scn")
const MILESTONES := {
	"BaseFrame": 1, "PostLeft": 10, "PostRight": 25, "SleepingArea": 35,
	"CrossBeam": 45, "RoofA": 60, "RoofB": 75, "RoofC": 90,
}
const SETTLE_SECONDS := 0.29
const FRAME_SCALE := Vector3(1.18, 1.39, 1.10)

var _started := false
var _stages := {}
var _rests := {}
var _tweens := {}


func _ready() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	# The continuous painted clearing now meets the footpath on the terrain.
	var old_clearing := model.find_child("Irregular clearing", true, false) as Node3D
	if old_clearing != null:
		old_clearing.hide()
	for key in MILESTONES:
		var piece := model.find_child(key, true, false) as Node3D
		assert(piece != null, "Shelter model is missing stage " + key)
		# Widen the footprint and raise the eaves, not the campsite/palm or mat.
		var fit := FRAME_SCALE
		if key == "SleepingArea" or key == "BaseFrame":
			fit.y = 1.0
		piece.scale *= fit
		_stages[key] = piece
		_rests[key] = piece.position
		piece.hide()
	_add_beam_lashings(_stages["CrossBeam"])
	_add_tapered_eave(_stages["RoofA"], -0.85, 201)
	_add_tapered_eave(_stages["RoofB"], 0.0, 227)
	_add_tapered_eave(_stages["RoofC"], 0.85, 281)


func project_contributions(contributions: int) -> void:
	for key in _stages:
		var piece: Node3D = _stages[key]
		var built: bool = contributions >= MILESTONES[key]
		if piece.visible == built:
			continue
		if _tweens.has(key):
			_tweens[key].kill()
			_tweens.erase(key)
		var rest: Vector3 = _rests[key]
		piece.position = rest
		piece.visible = built
		if built and _started:
			piece.position.y += 0.20
			var settle := piece.create_tween().set_ignore_time_scale(true)
			settle.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			settle.tween_property(piece, "position", rest, SETTLE_SECONDS)
			_tweens[key] = settle
	_started = true


func _add_beam_lashings(beam: Node3D) -> void:
	var cord := TorusMesh.new()
	cord.inner_radius = 0.106
	cord.outer_radius = 0.132
	cord.rings = 12
	cord.ring_segments = 5
	var fiber := StandardMaterial3D.new()
	fiber.albedo_color = Color("#b79762")
	fiber.roughness = 0.94
	cord.material = fiber
	var joins := Node3D.new()
	joins.name = "BeamLashings"
	beam.add_child(joins)
	for x in [-0.96, 1.08]:
		for joint in [Vector2(1.975, 0.711), Vector2(1.586, -0.699)]:
			for wrap in 3:
				var binding := MeshInstance3D.new()
				binding.mesh = cord
				binding.position = Vector3(x + (wrap - 1) * 0.061, joint.x, joint.y)
				binding.rotation = Vector3(0.08 * (wrap - 1), 0, PI * 0.5 + 0.17 * (wrap - 1))
				joins.add_child(binding)


func _add_tapered_eave(roof: Node3D, center_x: float, seed: int) -> void:
	# Four broad leaf tips per panel: irregular profile, no high-frequency fringe.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.94
	surface.set_material(mat)
	var tones: Array[Color] = [Color("#96934f"), Color("#a99857"), Color("#747d46"), Color("#9a8549")]
	for i in 4:
		var x := center_x - 0.33 + i * 0.215 + rng.randf_range(-0.025, 0.025)
		var ridge := Vector3(x, 1.585 + rng.randf_range(-0.018, 0.027), -0.98)
		var back := ridge + Vector3(-0.015, 0.099, 0.35)
		var tip := ridge + Vector3(rng.randf_range(-0.054, 0.051), -rng.randf_range(0.03, 0.115), -rng.randf_range(0.13, 0.24))
		var left := ridge + Vector3(-0.104, -0.026, 0.035)
		var right := ridge + Vector3(0.108, -0.027, 0.026)
		var color := tones[(i + seed) % tones.size()].srgb_to_linear()
		_leaf_face(surface, back, left, ridge, color)
		_leaf_face(surface, left, tip, ridge, color)
		_leaf_face(surface, ridge, right, back, color.lightened(0.09))
		_leaf_face(surface, ridge, tip, right, color.lightened(0.09))
	var eave := MeshInstance3D.new()
	eave.name = "HandCutEave"
	eave.mesh = surface.commit()
	roof.add_child(eave)


func _leaf_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	for point in [a, b, c]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.add_vertex(point)
