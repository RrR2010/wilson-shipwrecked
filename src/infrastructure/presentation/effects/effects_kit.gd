extends RefCounted

## Shared building blocks of the visual effects: low-poly meshes, one unshaded paint
## and a CPUParticles3D factory. CPU particles, no textures, no shadows: the same code
## runs on Forward+, Mobile and the Compatibility renderer used by web exports.
##
## How it is kept compact: every effect is one call to `particles()` with a dictionary
## of the CPUParticles3D properties that differ from the calm defaults set here.
##
## Example: a puff that rises for one second
##   add_child(Kit.particles(Kit.puff(0.1), {"amount": 8, "lifetime": 1.0,
##       "direction": Vector3.UP, "initial_velocity_max": 0.5}))


## A faceted blob: an octahedron by default, rounder with more sides.
static func puff(radius: float, sides := 4, rings := 1) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = rings
	return _faceted(mesh)


## Gives each triangle its own brightness, as if lit from above, so that an unshaded
## blob still shows its facets. The particle's colour multiplies it.
static func _faceted(source: PrimitiveMesh) -> Mesh:
	var arrays := source.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for first in range(0, corners.size(), 3):
		var face := [points[corners[first]], points[corners[first + 1]], points[corners[first + 2]]]
		# The blob is centred, so the middle of a face points the way the face looks.
		var out: Vector3 = (face[0] + face[1] + face[2]).normalized()
		var shade := 0.72 + 0.28 * maxf(out.dot(Vector3(-0.35, 0.8, 0.5).normalized()), 0.0)
		for point in face:
			tool.set_color(Color(shade, shade, shade))
			tool.add_vertex(point)
	var mesh := tool.commit()
	mesh.surface_set_material(0, _paint())
	return mesh


## A thin flat ring of radius 1 lying on XZ; size it with the particle scale.
static func ring(width := 0.16) -> Mesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.0 - width
	mesh.outer_radius = 1.0
	mesh.rings = 14
	mesh.ring_segments = 3
	return _painted(mesh)


## A thin upright box: a raindrop streak.
static func streak(width: float, length: float) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, length, width)
	return _painted(mesh)


## A pointed tongue of flame standing on its wide end.
static func tongue(radius: float, height: float) -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 5
	mesh.rings = 0
	return _painted(mesh)


## Unshaded, coloured by the particle's own colour and alpha.
static func _painted(mesh: PrimitiveMesh) -> Mesh:
	mesh.material = _paint()
	return mesh


static func _paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


## Colours over a particle's life, evenly spaced.
static func fade(colours: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(range(colours.size()).map(func(i): return i / float(colours.size() - 1)))
	gradient.colors = PackedColorArray(colours)
	return gradient


## Size over a particle's life, from `from` to `to` (both within 0..1).
static func grow(from: float, to: float) -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, from))
	curve.add_point(Vector2(1, to))
	return curve


## A CPUParticles3D with no gravity, spread or speed until `options` gives them.
static func particles(mesh: Mesh, options: Dictionary) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.mesh = mesh
	node.gravity = Vector3.ZERO
	node.spread = 0.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Each option is a property name of CPUParticles3D.
	for key in options:
		node.set(key, options[key])
	return node
