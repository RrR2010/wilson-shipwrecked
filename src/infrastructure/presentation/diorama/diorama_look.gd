class_name DioramaLook
extends RefCounted

## How each kind of thing looks, from a data file: a model, or a plain shape written
## as a few solids, or, for a kind the file does not know, the shape its parts give.
## Nothing here knows a kind by name.
##
## File: {"kinds": {kind: {"models": [paths] or "shape": [solids], "scale", "sway",
## "seat": [x, y, z], "perch": [x, y, z], "always": [parts no quantity hides]}},
## A kind with "rig": true keeps the nodes of its model, turned by "turn" degrees, so
## that named joints can move: "idle": [{"nodes", "move": "look"|"beat"|"burst"|"blink"|
## "wave"|"dips"|"teeter", "axis", "deg", "every" (seconds), "base", "phase"}], and
## "moving": the same for while it walks. "sidle": degrees it turns from its way,
## "flight": {"lift", "open", "folded"}, "floats": rides the sea, "flutter": falls like a leaf.
## "water": [names of materials or colours that move as water], "colours": {name: "#hex"},
## "perches": [starts of the names of anchors on which another thing may rest or hang,
## the preferred first], ...}
## A solid is {"mesh", "size", "at" (its foot), "turn" (degrees), "colour", "rough",
## "ring": {"count", "radius", "lean", "from", "to"}, "part"}.

const Paint = preload("res://src/infrastructure/presentation/diorama/solid_paint.gdshader")
const WaterPaint = preload("res://src/infrastructure/presentation/diorama/diorama_water.gdshader")

const Surface = preload("res://src/infrastructure/presentation/diorama/surface_state.gd")

const SEAT := "ANCHOR_SIT"
## A part that shows only while there are that many left, or anything at all.
const UNIT_PART := "PART_UNIT_"
const FILL_PART := "PART_FILL"

var data: Dictionary
var _studio
## "colour|sway" -> ShaderMaterial, all of them lit and cleared together.
var _paints: Dictionary = {}
## kind|variant -> [{"part", "mesh", "at": Transform3D}]
var _pieces: Dictionary = {}
var _anchors: Dictionary = {}
var _wind := 1.0


## `studio` gives plain_shape(kind) for kinds without a look.
func _init(p_data: Dictionary, studio) -> void:
	data = p_data
	_studio = studio


func knows(kind: String) -> bool:
	return data["kinds"].has(kind)


func of(kind: String) -> Dictionary:
	return data["kinds"].get(kind, {})


func colour(name: String) -> Color:
	return Color(data["colours"].get(name, name))


## A node of this kind; `variant` picks one of its models, always the same one.
func build(kind: String, variant: int) -> Node3D:
	var root := Node3D.new()
	if of(kind).get("rig", false):
		_rigged(root, kind, variant)
		return root
	for piece in pieces(kind, variant):
		var shown := MeshInstance3D.new()
		shown.mesh = piece.mesh
		shown.transform = piece.at
		shown.set_meta("part", piece.part)
		root.add_child(shown)
	return root


## The model itself under `root`, painted, with its joints by name for DioramaRig.
func _rigged(root: Node3D, kind: String, variant: int) -> void:
	var look := of(kind)
	var model: Node3D = load(look["models"][posmod(variant, look["models"].size())]).instantiate()
	var held := Node3D.new()
	held.rotation_degrees.y = float(look.get("turn", 0.0))
	held.scale = Vector3.ONE * float(look.get("scale", 1.0))
	held.add_child(model)
	root.add_child(held)
	var joints := {}
	var waiting: Array[Node] = [model]
	while not waiting.is_empty():
		var node: Node = waiting.pop_back()
		waiting.append_array(node.get_children())
		if look.get("hide", []).has(String(node.name)):
			node.visible = false
		if node is MeshInstance3D:
			for surface in node.mesh.get_surface_count():
				var was = node.mesh.surface_get_material(surface)
				if was is BaseMaterial3D and was.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
					node.set_surface_override_material(surface, paint(was.albedo_color))
		if node is Node3D:
			joints[String(node.name)] = {"node": node, "rest": node.basis, "extras": node.get_meta("extras", {})}
	root.set_meta("joints", joints)


## Shows of a thing what its quantity says is there.
static func show_quantity(shown: Node3D, quantity) -> void:
	# A rigged thing keeps its parts as joints, the others as children marked with their part.
	var parts: Array = shown.get_children()
	if shown.has_meta("joints"):
		var joints: Dictionary = shown.get_meta("joints")
		parts = joints.keys().map(func(name: String) -> Node:
			joints[name].node.set_meta("part", name)
			return joints[name].node)
	for piece in parts:
		var part := String(piece.get_meta("part", ""))
		if part.begins_with(UNIT_PART):
			piece.visible = quantity == null or float(quantity) >= float(part.trim_prefix(UNIT_PART).to_int())
		elif part.begins_with(FILL_PART):
			piece.visible = quantity != null and float(quantity) > 0.0


func pieces(kind: String, variant: int) -> Array:
	var look := of(kind)
	var count: int = look.get("models", [1]).size()
	var key := "%s|%d" % [kind, posmod(variant, count)]
	if not _pieces.has(key):
		var found: Array = []
		_anchors[key] = []
		var grown := Transform3D(Basis.from_scale(Vector3.ONE * float(look.get("scale", 1.0))), Vector3.ZERO)
		if look.has("shape"):
			found = _shaped(look["shape"], float(look.get("sway", 0.0)))
		else:
			var root: Node3D = load(look["models"][posmod(variant, count)]).instantiate() if look.has("models") else _studio.plain_shape(kind)
			if not look.has("models"):
				# Shapes worked out from parts are drawn for a portrait, one metre wide.
				grown = Transform3D(Basis.from_scale(Vector3.ONE * float(data["plain_scale"])), Vector3(0, float(data["plain_scale"]) * 0.35, 0))
			_collect(root, Transform3D.IDENTITY, float(look.get("sway", 0.0)), look.get("hide", []), found, _anchors[key])
			root.free()
		for piece in found:
			piece.at = grown * piece.at
			if look.get("always", []).has(piece.part):
				piece.part = ""
		for anchor in _anchors[key]:
			anchor.at = grown * anchor.at
		_pieces[key] = found
	return _pieces[key]


## Where the `index`th thing resting on this kind goes, from its own foot.
func perch(kind: String, variant: int, index: int) -> Vector3:
	var look := of(kind)
	if look.has("perch"):
		return _vector(look["perch"]) + Vector3(0.22, 0, 0).rotated(Vector3.UP, index * 2.4) * minf(index, 3)
	var anchors: Array = _anchors_of(kind, variant)
	for name in data["perches"]:
		var fitting: Array = anchors.filter(func(anchor): return anchor.name.begins_with(name))
		if not fitting.is_empty():
			return fitting[index % fitting.size()].at.origin
	return Vector3(0, top_of(kind, variant), 0) + Vector3(0.2, 0, 0).rotated(Vector3.UP, index * 2.4) * minf(index, 3)


## Where one sits on this kind, or null.
func seat(kind: String, variant: int):
	if of(kind).has("seat"):
		return _vector(of(kind)["seat"])
	for anchor in _anchors_of(kind, variant):
		if anchor.name.begins_with(SEAT):
			return anchor.at.origin
	return null


func top_of(kind: String, variant: int) -> float:
	var top := 0.0
	for piece in pieces(kind, variant):
		top = maxf(top, (piece.at * piece.mesh.get_aabb()).end.y)
	return top


func _anchors_of(kind: String, variant: int) -> Array:
	pieces(kind, variant)
	return _anchors["%s|%d" % [kind, posmod(variant, of(kind).get("models", [1]).size())]]


## How hard the wind bends what sways; 1 is a clear day.
func blow(strength: float) -> void:
	if is_equal_approx(strength, _wind):
		return
	_wind = strength
	for paint_of in _paints.values():
		paint_of.set_shader_parameter(&"wind", strength)


## Lets the eye through to `watched` from `camera`, `clearing` metres wide; 0 for none.
func clear_view(camera: Vector3, watched: Vector3, clearing: float) -> void:
	for paint in _paints.values():
		paint.set_shader_parameter(&"camera_at", camera)
		paint.set_shader_parameter(&"watched_at", watched)
		paint.set_shader_parameter(&"clearing", clearing)
	Surface.clear_view(camera, watched, clearing)


func paint(tint: Color, sway: float = 0.0) -> ShaderMaterial:
	var key := "%s|%.3f" % [tint.to_html(), sway]
	if not _paints.has(key):
		var made := ShaderMaterial.new()
		made.shader = Paint
		made.set_shader_parameter(&"paint", tint)
		made.set_shader_parameter(&"sway", sway)
		made.set_shader_parameter(&"wind", _wind)
		_paints[key] = made
	return _paints[key]


func water(tint: Color) -> ShaderMaterial:
	var key := "water|%s" % tint.to_html()
	if not _paints.has(key):
		var made := ShaderMaterial.new()
		made.shader = WaterPaint
		made.set_shader_parameter(&"paint", Color(tint, 1.0))
		_paints[key] = made
	return _paints[key]


func _collect(node: Node, at: Transform3D, sway: float, hidden: Array, found: Array, anchors: Array) -> void:
	var here: Transform3D = at * node.transform if node is Node3D else at
	if node is MeshInstance3D and not hidden.has(String(node.name)):
		var mesh: Mesh = node.mesh.duplicate()
		for surface in mesh.get_surface_count():
			var was = mesh.surface_get_material(surface)
			if was is BaseMaterial3D and data.get("water", []).has(was.resource_name):
				mesh.surface_set_material(surface, water(was.albedo_color))
			# Glass keeps its own material.
			elif was is BaseMaterial3D and was.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				mesh.surface_set_material(surface, paint(was.albedo_color, sway))
		found.append({"part": String(node.name), "mesh": mesh, "at": here})
	elif node is Node3D and (String(node.name).begins_with("ANCHOR_") or String(node.name).begins_with("SOCKET_")):
		anchors.append({"name": String(node.name), "at": here})
	for child in node.get_children():
		_collect(child, here, sway, hidden, found, anchors)


## The solids of a shape, joined by part and colour.
func _shaped(solids: Array, sway: float) -> Array:
	var parts := {}  # part -> {colour -> PackedVector3Array}
	for index in solids.size():
		var solid: Dictionary = solids[index]
		var ring: Dictionary = solid.get("ring", {"count": 1})
		var tints: Dictionary = parts.get_or_add(solid.get("part", "body"), {})
		for turn in int(ring["count"]):
			var at := Transform3D.IDENTITY
			var spun := 0.0
			var odd := _odd(Vector3(index, turn, 0.37))
			if solid.has("ring"):
				var from := float(ring.get("from", 0.0))
				var span := float(ring.get("to", from + 360.0)) - from
				var steps: float = ring["count"] if is_equal_approx(span, 360.0) else maxi(1, int(ring["count"]) - 1)
				spun = deg_to_rad(from + span * turn / steps) + (odd.x - 0.5) * float(ring.get("loose", 0.25))
				at = at.rotated(Vector3.RIGHT, deg_to_rad(float(ring.get("lean", 0.0)) * (0.8 + 0.4 * odd.y)))
				at.origin.z = float(ring["radius"]) * (0.92 + 0.16 * odd.z)
				at = at.rotated(Vector3.UP, spun)
			var turned := _vector(solid.get("turn", [0, 0, 0]))
			var own := Transform3D(Basis.from_euler(turned * (PI / 180.0)), _vector(solid.get("at", [0, 0, 0])))
			var size := _vector(solid["size"]) * (1.0 if not solid.has("ring") else 0.8 + 0.4 * odd.y)
			var faces := _faces(solid["mesh"], size, float(solid.get("rough", 0.0)), Vector3(index, turn, 0))
			var tint: String = solid["colour"]
			var held: PackedVector3Array = tints.get(tint, PackedVector3Array())
			for point in faces:
				held.append(at * (own * point))
			tints[tint] = held
	var result: Array = []
	for part in parts:
		var mesh := ArrayMesh.new()
		for tint in parts[part]:
			_add_flat(mesh, parts[part][tint])
			var shown: Material = water(colour(tint)) if data.get("water", []).has(tint) else paint(colour(tint), sway)
			mesh.surface_set_material(mesh.get_surface_count() - 1, shown)
		result.append({"part": part, "mesh": mesh, "at": Transform3D.IDENTITY})
	return result


## Triangles of a solid standing on its foot.
static func _faces(name: String, size: Vector3, rough: float, seed_at: Vector3) -> PackedVector3Array:
	var mesh: PrimitiveMesh
	match name:
		"lump":
			mesh = SphereMesh.new()
			mesh.radial_segments = 7
			mesh.rings = 4
		"ball":
			mesh = SphereMesh.new()
			mesh.radial_segments = 10
			mesh.rings = 5
		"post":
			mesh = CylinderMesh.new()
			mesh.radial_segments = 7
			mesh.rings = 2
			mesh.height = 1.0
			mesh.top_radius = 0.4
		"disc":
			mesh = CylinderMesh.new()
			mesh.radial_segments = 14
			mesh.rings = 0
			mesh.height = 1.0
		"cone":
			mesh = CylinderMesh.new()
			mesh.radial_segments = 7
			mesh.rings = 1
			mesh.height = 1.0
			mesh.top_radius = 0.0
		"blade":
			return _blade(size)
		_:
			mesh = BoxMesh.new()
	var arrays := mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var result := PackedVector3Array()
	for index in arrays[Mesh.ARRAY_INDEX]:
		var point := points[index]
		if rough > 0.0:
			# The same corner moves the same way in every face.
			point += (_odd(point.snappedf(0.001) * 7.3 + seed_at * 3.1) - Vector3.ONE * 0.5) * rough
		result.append(Vector3(point.x, maxf(point.y, -0.5) + 0.5, point.z) * size)
	return result


## A leaf from its foot along +z: it rises and droops, folded along the middle, seen
## from both sides.
static func _blade(size: Vector3) -> PackedVector3Array:
	var spine: Array[Vector3] = []
	var widths: Array[float] = [0.12, 0.5, 0.42, 0.0]
	for step in 4:
		var t := step / 3.0
		spine.append(Vector3(0, size.y * (2.6 * t - 1.9 * t * t), size.z * t))
	var result := PackedVector3Array()
	for step in 3:
		for side in [-1.0, 1.0]:
			var a: Vector3 = spine[step]
			var b: Vector3 = spine[step + 1]
			var c: Vector3 = a + Vector3(side * widths[step] * size.x, -0.06 * size.z, 0)
			var d: Vector3 = b + Vector3(side * widths[step + 1] * size.x, -0.06 * size.z, 0)
			for corner in [a, b, c, b, d, c, a, c, b, b, c, d]:
				result.append(corner)
	return result


static func _add_flat(mesh: ArrayMesh, points: PackedVector3Array) -> void:
	var normals := PackedVector3Array()
	for index in range(0, points.size(), 3):
		var normal := (points[index + 2] - points[index]).cross(points[index + 1] - points[index]).normalized()
		for corner in 3:
			normals.append(normal if normal != Vector3.ZERO else Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Three numbers from 0 to 1 that follow from a point alone.
static func _odd(point: Vector3) -> Vector3:
	return Vector3(
		fposmod(sin(point.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0),
		fposmod(sin(point.dot(Vector3(39.346, 11.135, 83.155))) * 24634.6345, 1.0),
		fposmod(sin(point.dot(Vector3(73.156, 52.235, 9.151))) * 31415.9265, 1.0))


static func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
