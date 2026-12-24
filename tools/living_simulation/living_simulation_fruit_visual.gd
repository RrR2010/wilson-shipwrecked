extends Node3D
## Ripe count and regrowth progress are read from World; stems and leaves remain
## after depletion. Presentation keeps no timer: green buds are a pure projection
## of (quantity, progress), so they are reconstructed identically after restore.

@export_range(1, 8) var capacity := 3
@export var variation := 0.0

const GREEN_HEX := "b5cc4a"
const GREEN_SCALE_MIN := 0.45
const GREEN_SCALE_MAX := 0.75

var _fruits: Array[MeshInstance3D] = []
var _ripe_mats: Array[StandardMaterial3D] = []
var _green_mat: StandardMaterial3D
## Authored content tag of this source; it selects the look, never the capacity.
var _variant := &""


func _ready() -> void:
	_build()


func project_variant(variant: StringName) -> void:
	if variant == _variant:
		return
	_variant = variant
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_fruits.clear()
	_build()


func _build() -> void:
	var leaves := [
		_make_material("355931"), _make_material("4a7135"), _make_material("658347")
	]
	var stem_mat := _make_material("665035")
	var large := _variant == &"large_crimson"
	# The default keeps the orange fruit; the tagged variant is larger and crimson.
	var ripe_hexes := ["b8433a", "9e3038"] if large else ["e79739", "d77b30"]
	_ripe_mats = []
	for hex in ripe_hexes:
		_ripe_mats.append(_make_material(hex))
	_green_mat = _make_material(GREEN_HEX)
	var ripe_radius := 0.14 if large else 0.11
	var base := Vector3(0.0, 0.05, 0.0)
	var crown := Vector3(-0.05, 0.78, 0.0)
	_stem(base, crown, 0.070, stem_mat)
	var crown_outer := 0.48 if capacity <= 3 else 0.70
	for i in range(7):
		var angle := variation + TAU * i / 7.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var y := 0.50 + 0.37 * (0.5 + 0.5 * sin(float(i) * 2.4))
		var fork := radial * crown_outer + Vector3.UP * y
		_stem(base.lerp(crown, 0.47 + 0.13 * (i % 3)), fork, 0.037, stem_mat)
		_leaf(fork * 0.80, fork + radial * 0.30 - Vector3.UP * 0.12, 0.18, leaves[i % leaves.size()])
		var cross := radial.cross(Vector3.UP)
		_leaf(fork * 0.84, fork + cross * 0.27 + Vector3.UP * 0.09, 0.125, leaves[(i + 1) % leaves.size()])
	for i in range(capacity):
		var a := variation + i * TAU / capacity
		var radius := 0.29 if capacity <= 3 else 0.47 + 0.09 * (i % 2)
		var spot := Vector3(cos(a) * radius, 0.91 - (i % 3) * 0.09, sin(a) * radius)
		_stem(crown.lerp(base, 0.21), spot - Vector3.UP * 0.04, 0.020, stem_mat)
		var fruit := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = ripe_radius
		shape.height = ripe_radius * 2.0
		shape.radial_segments = 7
		shape.rings = 4
		fruit.name = "Fruit%02d" % (i + 1)
		fruit.mesh = shape
		fruit.position = spot
		fruit.scale = Vector3(1.0, 0.9, 0.91)
		fruit.rotation.z = 0.26 * sin(a)
		_fruits.append(fruit)
		add_child(fruit)
	project_quantity(0, 0.0)


## quantity: whole ripe units in World. progress: regrowth progress toward the next
## unit, in [0, 1). Ripe slots come first; green buds follow while below capacity.
func project_quantity(quantity: int, progress: float = 0.0) -> void:
	var ripe := clampi(quantity, 0, _fruits.size())
	var green_slots := 0
	if ripe < capacity and not (ripe == 0 and progress < 0.25):
		green_slots = mini(2 if capacity <= 3 else 3, capacity - ripe)
	var growing := clampf(progress, 0.0, 1.0)
	for i in range(_fruits.size()):
		var fruit := _fruits[i]
		if i < ripe:
			_style(fruit, _ripe_mats[i % _ripe_mats.size()], 1.0)
		elif i < ripe + green_slots:
			var bud_scale := lerpf(GREEN_SCALE_MIN, GREEN_SCALE_MAX, growing) if i == ripe else GREEN_SCALE_MIN
			_style(fruit, _green_mat, bud_scale)
		else:
			fruit.visible = false


func _style(fruit: MeshInstance3D, mat: StandardMaterial3D, slot_scale: float) -> void:
	fruit.visible = true
	fruit.material_override = mat
	fruit.scale = Vector3(1.0, 0.9, 0.91) * slot_scale


## Reserve an existing fruit without changing what the player can see. The last
## visible slot is the one that disappears when the World's count drops by one.
func contact_fruit(quantity: int, near: Vector3) -> MeshInstance3D:
	var count := clampi(quantity, 0, _fruits.size())
	if count == 0:
		return null
	var nearest := 0
	for i in range(1, count):
		if _fruits[i].global_position.distance_squared_to(near) < _fruits[nearest].global_position.distance_squared_to(near):
			nearest = i
	var selected := _fruits[nearest]
	_fruits[nearest] = _fruits[count - 1]
	_fruits[count - 1] = selected
	return selected


func _make_material(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html(hex)
	mat.roughness = 0.94
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _stem(a: Vector3, b: Vector3, thickness: float, mat: StandardMaterial3D) -> void:
	var part := MeshInstance3D.new()
	var branch := CylinderMesh.new()
	branch.top_radius = thickness * 0.62
	branch.bottom_radius = thickness
	branch.height = a.distance_to(b)
	branch.radial_segments = 5
	branch.rings = 0
	branch.material = mat
	part.name = "Fork"
	part.mesh = branch
	part.position = a.lerp(b, 0.5)
	part.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	add_child(part)


func _leaf(a: Vector3, b: Vector3, width: float, mat: StandardMaterial3D) -> void:
	var sideways := (b - a).cross(Vector3.UP).normalized() * width
	var mid := a.lerp(b, 0.47)
	var fold := mid + Vector3.UP * 0.092
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	for triangle in [[a, mid + sideways, fold], [fold, mid + sideways, b], [a, fold, mid - sideways], [fold, b, mid - sideways]]:
		var normal: Vector3 = (triangle[2] - triangle[0]).cross(triangle[1] - triangle[0]).normalized()
		if normal.y < 0.0:
			normal = -normal
			triangle.reverse()
		surface.set_normal(normal)
		for point in triangle:
			surface.add_vertex(point)
	var part := MeshInstance3D.new()
	part.name = "FoldedLeaf"
	part.mesh = surface.commit()
	add_child(part)
