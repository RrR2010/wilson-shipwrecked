extends Node3D
## Low-poly shore dressing; the collision and existing navigation remain separate.

const COAST_POINTS := 64
const LAND_RX := 11.95
const LAND_RZ := 8.75
const CURVE_POWER := 4.5

var _terrain_material: StandardMaterial3D


func _ready() -> void:
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_terrain_material.roughness = 0.95
	_build_water()
	_build_coast()
	_build_shore_rocks()


func _build_water() -> void:
	var geometry := PlaneMesh.new()
	geometry.size = Vector2(240, 240)
	var water := MeshInstance3D.new()
	water.name = "Ocean"
	water.position.y = -0.64
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.mesh = geometry
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.html("286e84")
	mat.roughness = 0.67
	water.material_override = mat
	add_child(water)


func _coast(ring_scale_x: float, ring_scale_z: float, height: float, wiggle: float, around: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(COAST_POINTS):
		var a := TAU * float(i) / COAST_POINTS
		var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / CURVE_POWER)
		var z := signf(sin(a)) * pow(absf(sin(a)), 2.0 / CURVE_POWER)
		var shift := 1.0 + wiggle * (0.50 * sin(a * 3.0 + around) + 0.31 * cos(a * 5.0 - .7) + 0.19 * sin(a * 8.0 + 1.3))
		result.append(Vector3(x * ring_scale_x * shift, height, z * ring_scale_z * shift))
	return result


func _build_coast() -> void:
	var grass_core := Color.html("718a4f")
	var grass_outer := Color.html("798f53")
	var dry_sand := Color.html("d8b981")
	var dark_sand := Color.html("ba9a64")
	var wet_sand := Color.html("a68c63")
	var lagoon := Color.html("4ba5a2")
	var sea := Color.html("307c8f")
	var rings: Array[PackedVector3Array] = [
		_coast(3.1, 2.75, 0.0, 0.16, 0.17),
		_coast(8.15, 5.75, 0.0, 0.10, 0.48),
		_coast(LAND_RX, LAND_RZ, 0.0, 0.032, 0.58),
		_coast(12.30, 9.00, -0.065, 0.048, 0.66),
		_coast(13.15, 9.60, -0.29, 0.067, 0.79),
		_coast(13.78, 10.23, -0.53, 0.078, 0.93),
		_coast(14.15, 10.55, -0.56, 0.086, 1.05),
		_coast(15.82, 12.20, -0.60, 0.09, 1.25),
		_coast(18.50, 14.45, -0.632, 0.095, 1.37),
	]
	var band_colors: Array[Color] = [grass_core, grass_outer, grass_outer, dry_sand, dark_sand, wet_sand, lagoon, sea]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_terrain_material)
	for i in range(COAST_POINTS):
		var j := (i + 1) % COAST_POINTS
		_tri(surface, Vector3.ZERO, rings[0][i], rings[0][j], grass_core, _tint(grass_core, i, 0), _tint(grass_core, j, 0))
	for band in range(rings.size() - 1):
		var paint := band_colors[band]
		for i in range(COAST_POINTS):
			var j := (i + 1) % COAST_POINTS
			var a := rings[band][i]
			var b := rings[band][j]
			var c := rings[band + 1][i]
			var d := rings[band + 1][j]
			var ci := _tint(paint, i, band)
			var cj := _tint(paint, j, band)
			var co := _tint(paint, i, band + 1)
			var cp := _tint(paint, j, band + 1)
			if band >= 5:
				var edge := Color.html("e3d9a7") if band == 5 else (lagoon if band == 6 else Color.html("286e84"))
				co = _tint(edge, i, band + 1)
				cp = _tint(edge, j, band + 1)
			_tri(surface, a, c, b, ci, co, cj)
			_tri(surface, b, c, d, cj, co, cp)
	var coast := MeshInstance3D.new()
	coast.name = "FacetedShoreline"
	coast.mesh = surface.commit()
	coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(coast)


func _tint(color: Color, index: int, band: int) -> Color:
	var wave := sin(index * TAU / COAST_POINTS * 3.0 + band * 0.42)
	return color.lightened(wave * 0.046) if wave >= 0 else color.darkened(-wave * 0.056)


func _tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	if normal.y < 0.0:
		normal = -normal
	surface.set_normal(normal)
	surface.set_color(_coast_vertex_color(ca))
	surface.add_vertex(a)
	surface.set_color(_coast_vertex_color(cb))
	surface.add_vertex(b)
	surface.set_color(_coast_vertex_color(cc))
	surface.add_vertex(c)


func _coast_vertex_color(swatch: Color) -> Color:
	# SurfaceTool colors feed albedo directly. Bring the sRGB swatches most of
	# the way to linear so the sun doesn't turn grass and sand fluorescent.
	return swatch.lerp(swatch.srgb_to_linear(), 0.72)


func _build_shore_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40582
	var rim := _coast(12.51, 9.26, -0.13, 0.042, 0.60)
	var shades: Array[Color] = [Color.html("777766"), Color.html("8c8876"), Color.html("656d64")]
	for index in [3, 15, 29, 43, 55]:
		var cluster := Node3D.new()
		cluster.name = "ShoreRockCluster%02d" % index
		cluster.position = rim[index]
		add_child(cluster)
		for i in range(3):
			var rock := MeshInstance3D.new()
			var stone := SphereMesh.new()
			stone.radial_segments = 5 + i
			stone.rings = 3
			stone.radius = 0.32
			stone.height = 0.44
			var mat := StandardMaterial3D.new()
			mat.albedo_color = shades[i]
			mat.roughness = 1.0
			stone.material = mat
			rock.mesh = stone
			rock.position = Vector3(rng.randf_range(-0.46, 0.46), 0.06, rng.randf_range(-0.32, 0.36))
			rock.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), rng.randf_range(-0.24, 0.24))
			rock.scale = Vector3(1.2 + i * 0.2, 0.8 + i * 0.18, 0.84 + i * 0.14)
			cluster.add_child(rock)
