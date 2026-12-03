extends Node3D
## Low-poly shore dressing; the collision and existing navigation remain separate.

const COAST_POINTS := 64
const LAND_RX := 11.95
const LAND_RZ := 8.75
const CURVE_POWER := 4.5
const DEEP_SEA := Color("#286e84")

const Grove = preload("res://tools/living_simulation/living_simulation_grove.gd")
const ShoreCrab = preload("res://tools/living_simulation/living_simulation_shore_crab.gd")
const COAST_SHADER := preload("res://tools/living_simulation/living_simulation_shore.gdshader")

var _grove: Grove
var _crabs: Array[ShoreCrab] = []
var _terrain_material: ShaderMaterial
var _surface_wetness := 0.0
var _roof_complete := false
var _camp_center := Vector2(3.2, 4.5)


func _ready() -> void:
	_terrain_material = ShaderMaterial.new()
	_terrain_material.shader = COAST_SHADER
	_build_water()
	_build_coast()
	_build_shore_rocks()
	_build_trail_verges()
	_build_shallow_reefs()


func mount_life(palm: Node3D, rocks: Node3D) -> void:
	_grove = Grove.new()
	_grove.name = "IslandGrove"
	add_child(_grove)
	_grove.mount(to_local(palm.global_position), to_local(rocks.global_position))
	# Keep the original anchors addressable and replace only primitive art.
	for anchor in [palm, rocks]:
		for child in anchor.get_children():
			if child is MeshInstance3D:
				child.hide()
	var inner := _coast(LAND_RX, LAND_RZ, 0.0, 0.032, 0.58)
	var sand := _coast(12.30, 9.00, -0.065, 0.048, 0.66)
	for i in [6, 20, 37, 58]:
		var a := inner[i].lerp(inner[(i + 1) % COAST_POINTS], 0.4)
		var b := sand[i].lerp(sand[(i + 1) % COAST_POINTS], 0.4)
		var origin := a.lerp(b, 0.49)
		var tangent := (sand[(i + 1) % COAST_POINTS] - sand[i]).normalized()
		var size := 0.75 if i == 20 else 0.94
		_grove.add_driftwood(origin, atan2(tangent.z, tangent.x) + 0.1, size)
	for i in [12, 53]:
		var home := _sand_point(inner, sand, i, 0.17, 0.31)
		var far := _sand_point(inner, sand, i, 0.83, 0.40)
		var crab := ShoreCrab.new()
		crab.name = "SandCrab%d" % i
		add_child(crab)
		crab.mount(home, far, 0.45 if i == 12 else 0.23, 1.08 if i == 12 else 0.86)
		_crabs.append(crab)


func _sand_point(inner: PackedVector3Array, sand: PackedVector3Array, i: int, along: float, across: float) -> Vector3:
	var j := (i + 1) % COAST_POINTS
	return inner[i].lerp(inner[j], along).lerp(sand[i].lerp(sand[j], along), across)


func project_life(rain: float, real_delta: float) -> void:
	if _grove == null or real_delta <= 0.0:
		return
	_grove.project_wind(rain, real_delta)
	for crab in _crabs:
		crab.project_motion(real_delta, rain)


func project_surface(rain: float, real_delta: float, camp_origin: Vector3, has_roof: bool) -> void:
	# Rain starts staining the ground before it is fully wet; drying lags behind the sky.
	var goal := smoothstep(0.05, 0.83, rain)
	var next := move_toward(_surface_wetness, goal, clampf(real_delta, 0.0, 0.08) * (0.62 if goal > _surface_wetness else 0.20))
	if not is_equal_approx(next, _surface_wetness):
		_surface_wetness = next
		_terrain_material.set_shader_parameter("surface_wetness", next)
	var center := to_local(camp_origin)
	var planar_center := Vector2(center.x, center.z)
	if planar_center != _camp_center:
		_camp_center = planar_center
		_terrain_material.set_shader_parameter("camp_center", _camp_center)
	if has_roof != _roof_complete:
		_roof_complete = has_roof
		_terrain_material.set_shader_parameter("roof_complete", has_roof)


func set_roof_bounds(first_corner: Vector2, far_corner: Vector2) -> void:
	_terrain_material.set_shader_parameter("roof_min", first_corner)
	_terrain_material.set_shader_parameter("roof_max", far_corner)


func _build_water() -> void:
	var geometry := PlaneMesh.new()
	geometry.size = Vector2(240, 240)
	var water := MeshInstance3D.new()
	water.name = "Ocean"
	water.position.y = -0.64
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.mesh = geometry
	# The open sea and last shoreline ring use the same lighting and pigment.
	var mat := ShaderMaterial.new()
	mat.shader = COAST_SHADER
	mat.set_shader_parameter("open_water", true)
	var pigment := _coast_vertex_color(DEEP_SEA)
	mat.set_shader_parameter("ocean_tint", Vector3(pigment.r, pigment.g, pigment.b))
	water.material_override = mat
	add_child(water)


func _coast(ring_scale_x: float, ring_scale_z: float, height: float, wiggle: float, around: float) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(COAST_POINTS):
		var a := TAU * float(i) / COAST_POINTS
		var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / CURVE_POWER)
		var z := signf(sin(a)) * pow(absf(sin(a)), 2.0 / CURVE_POWER)
		var shift := 1.0 + wiggle * (0.50 * sin(a * 3.0 + around) + 0.31 * cos(a * 5.0 - .7) + 0.19 * sin(a * 8.0 + 1.3))
		# The outside rings grow around two uneven headlands instead of
		# following the rectangular navigation calibration floor.
		var outward := smoothstep(7.4, LAND_RX, ring_scale_x)
		var north := 0.125 * pow(maxf(0.0, cos(a - 4.97)), 23.0)
		var southwest := 0.075 * pow(maxf(0.0, cos(a - 2.15)), 28.0)
		shift += outward * (north + southwest)
		result.append(Vector3(x * ring_scale_x * shift, height, z * ring_scale_z * shift))
	return result


func _build_coast() -> void:
	var grass_core := Color.html("718a4f")
	var grass_outer := Color.html("859456")
	var dry_sand := Color.html("caad79")
	var dark_sand := Color.html("af8e64")
	var wet_sand := Color.html("97a28d")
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
	var ring_colors: Array[Color] = [
		grass_core, grass_outer, grass_outer.lerp(dry_sand, 0.33), dry_sand,
		dark_sand, wet_sand, lagoon, lagoon.lerp(sea, 0.37), DEEP_SEA,
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_terrain_material)
	for i in range(COAST_POINTS):
		var j := (i + 1) % COAST_POINTS
		_tri(surface, Vector3.ZERO, rings[0][i], rings[0][j], grass_core, _tint(grass_core, i, 0), _tint(grass_core, j, 0))
	for band in range(rings.size() - 1):
		for i in range(COAST_POINTS):
			var j := (i + 1) % COAST_POINTS
			var a := rings[band][i]
			var b := rings[band][j]
			var c := rings[band + 1][i]
			var d := rings[band + 1][j]
			var ci := _tint(ring_colors[band], i, band)
			var cj := _tint(ring_colors[band], j, band)
			var last := band + 1 == rings.size() - 1
			var co := DEEP_SEA if last else _tint(ring_colors[band + 1], i, band + 1)
			var cp := DEEP_SEA if last else _tint(ring_colors[band + 1], j, band + 1)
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


func _build_trail_verges() -> void:
	# Deliberately leave the clearing, chest, cot and both approach points unobstructed.
	var sites: Array[Vector3] = [
		Vector3(2.40, 0, 6.87), Vector3(3.22, 0, 7.19),
		Vector3(4.10, 0, 7.71), Vector3(6.28, 0, 8.04),
		Vector3(8.52, 0, 7.55), Vector3(9.03, 0, 7.03),
		Vector3(9.53, 0, 5.64), Vector3(8.78, 0, 4.98),
		Vector3(0.72, 0, 5.92), Vector3(-0.10, 0, 6.17),
	]
	var plant_colors: Array[Color] = [Color("#5e7746"), Color("#7e9751"), Color("#98a761"), Color("#5d8270")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 105343
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	blades.set_material(_dressing_material())
	for i in sites.size():
		var center := sites[i]
		var spread := rng.randf_range(0.29, 0.68)
		for j in rng.randi_range(5, 10):
			var angle := j * 2.39996 + rng.randf_range(-0.25, 0.25)
			var radial := Vector3(cos(angle), 0, sin(angle))
			var cross := Vector3(-radial.z, 0, radial.x)
			var base := center + radial * rng.randf_range(0.015, spread * 0.64)
			base.y = 0.013
			var height := rng.randf_range(0.19, 0.51) * (1.17 if i == 4 or i == 9 else 1.0)
			var width := rng.randf_range(0.085, 0.14)
			var middle := base + radial * height * 0.34 + Vector3.UP * height * 0.65
			var tip := base + radial * height * 1.16 + Vector3.UP * height * 0.96
			var paint := plant_colors[(i + j) % plant_colors.size()]
			_tri(blades, base, middle - cross * width, middle + Vector3.UP * width * 0.6, paint.darkened(0.25), paint, paint)
			_tri(blades, base, middle + Vector3.UP * width * 0.6, middle + cross * width, paint.darkened(0.24), paint, paint.darkened(0.17))
			_tri(blades, middle - cross * width, tip, middle + Vector3.UP * width * 0.6, paint, paint.lightened(0.20), paint)
			_tri(blades, middle + Vector3.UP * width * 0.6, tip, middle + cross * width, paint, paint.lightened(0.1), paint.darkened(0.18))
		if i % 2 == 0:
			var pebble := center + Vector3(0.22, 0.008, -0.20)
			_add_flat_stone(blades, pebble, Vector3(0.31, 0.12, 0.24), Color("#8b8870"), rng)
			_add_flat_stone(blades, pebble + Vector3(0.32, 0.0, 0.12), Vector3(0.19, 0.065, 0.15), Color("#999077"), rng)
	var cluster := MeshInstance3D.new()
	cluster.name = "BeachTrailVerges"
	cluster.mesh = blades.commit()
	add_child(cluster)


func _build_shallow_reefs() -> void:
	var inner := _coast(14.15, 10.55, -0.56, 0.086, 1.05)
	var outer := _coast(15.82, 12.20, -0.60, 0.09, 1.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = 118771
	var patches := SurfaceTool.new()
	patches.begin(Mesh.PRIMITIVE_TRIANGLES)
	patches.set_material(_dressing_material())
	var tones: Array[Color] = [Color("#3f918d"), Color("#438f88"), Color("#54a298")]
	for i in [4, 8, 13, 19, 29, 39, 48, 57]:
		var center := inner[i].lerp(outer[i], 0.46)
		for j in 3:
			var offset := Vector3(rng.randf_range(-0.67, 0.67), 0, rng.randf_range(-0.23, 0.23))
			_add_flat_stone(patches, center + offset, Vector3(rng.randf_range(0.4, 0.82), 0.039, rng.randf_range(0.25, 0.5)), tones[j], rng)
	var reef := MeshInstance3D.new()
	reef.name = "ShallowReefSilhouettes"
	reef.mesh = patches.commit()
	reef.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(reef)


func _add_flat_stone(surface: SurfaceTool, center: Vector3, dimensions: Vector3, paint: Color, rng: RandomNumberGenerator) -> void:
	var rim := PackedVector3Array()
	var top := center + Vector3(0.08 * dimensions.x, dimensions.y, -0.11 * dimensions.z)
	var angle_offset := rng.randf_range(0.0, TAU)
	for i in 6:
		var angle := angle_offset + i * TAU / 6.0
		var irregular := rng.randf_range(0.76, 1.17)
		rim.append(center + Vector3(cos(angle) * dimensions.x, 0.0, sin(angle) * dimensions.z) * irregular)
	for i in 6:
		_tri(surface, top, rim[i], rim[(i + 1) % 6], paint.lightened(0.05), paint.darkened(0.10), paint.darkened(0.10))


func _dressing_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.92
	return mat
