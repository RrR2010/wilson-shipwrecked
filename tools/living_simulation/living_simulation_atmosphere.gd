extends Node3D
## Read-only dressing: wet-weather palette, rain volume and a shelter finish beat.
## The only input is the public diorama snapshot. None of these nodes affect the
## environment clock, shelter progress, visibility queries, movement or collisions.

const DROP_COUNT := 520
const RIPPLE_COUNT := 58
const FINISH_FLECK_COUNT := 32
const EAVE_POINTS := 11
const FINISH_DURATION := 1.45
const PRECIPITATION_HEIGHT := 9.4
const WIND := Vector3(1.15, 0.0, -0.44)
const DROP_AXIS := Vector3(-1.15, 9.5, 0.44)
# Local limits of the sloped presentation roof, not coverage-query geometry.
const ROOF_WEST := -1.63
const ROOF_EAST := 1.57
const ROOF_BACK := -1.15
const ROOF_FRONT := 1.22
const ROOF_LOW := 2.03
const ROOF_HIGH := 3.0
const CLEAR_SKY := Color("#85aabb")
const RAIN_SKY := Color("#506782")
const CLEAR_AMBIENT := Color("#d1dddf")
const RAIN_AMBIENT := Color("#a0b5d2")
const CLEAR_SUN := Color("#fff0d6")
const RAIN_SUN := Color("#b5cbea")
const CLEAR_FOG := Color("#88b8c0")
const RAIN_FOG := Color("#687e92")

var _environment: Environment
var _sun: DirectionalLight3D
var _clear_sun_rotation := Vector3(-55, -28, 0)
var _weather_mix := 0.0
var _weather_initialized := false
var _visual_time := 0.0
var _previous_contributions := -1
var _finish_age := FINISH_DURATION
var _finish_origin := Vector3.ZERO
var _drops: MultiMeshInstance3D
var _ripples: MultiMeshInstance3D
var _flecks: MultiMeshInstance3D
var _finish_ring: MeshInstance3D
var _eave_runoff: MultiMeshInstance3D
var _eave_splashes: MultiMeshInstance3D
var _eave_material: StandardMaterial3D
var _splash_material: StandardMaterial3D
var _eave_phase: PackedFloat32Array
var _drop_material: StandardMaterial3D
var _ripple_material: StandardMaterial3D
var _fleck_material: StandardMaterial3D
var _finish_material: StandardMaterial3D
var _drop_seeds: Array[Vector4] = []
var _ripple_seeds: Array[Vector4] = []
var _finish_seeds: Array[Vector4] = []
var _headless := false


func mount(world_environment: WorldEnvironment, sun: DirectionalLight3D) -> void:
	name = "DioramaAtmosphere"
	_headless = DisplayServer.get_name() == "headless"
	if world_environment != null and world_environment.environment != null:
		# Each running diorama should have its own palette/interpolation state.
		_environment = world_environment.environment.duplicate() as Environment
		world_environment.environment = _environment
		_environment.fog_enabled = true
		_environment.fog_light_energy = 0.9
		_environment.fog_depth_begin = 16.0
		_environment.fog_depth_end = 48.0
	if sun != null:
		_sun = sun
		_clear_sun_rotation = sun.rotation_degrees
	_build_particles()
	_apply_lighting(0.0)


func project(snapshot: Dictionary, delta: float, shelter_origin: Vector3, shelter_required := 100) -> void:
	if _drops == null:
		return
	var raining: bool = snapshot.get("weather", &"clear") == &"rain"
	var goal := 1.0 if raining else 0.0
	# Keep the weather/finish beat legible at 4× and 16×, but respect pause.
	var visual_delta := clampf(delta / maxf(Engine.time_scale, 1.0), 0.0, 0.08)
	if not _weather_initialized:
		_weather_mix = goal
		_weather_initialized = true
	else:
		_weather_mix = move_toward(_weather_mix, goal, visual_delta * (0.90 if raining else 0.61))
	_visual_time += visual_delta
	var strength := rain_strength()
	_apply_lighting(strength)

	var contributions := int(snapshot.get("project_contributions", 0))
	var complete := shelter_required > 0 and contributions >= shelter_required
	if complete and _previous_contributions >= 0 and _previous_contributions < shelter_required:
		_finish_origin = to_local(shelter_origin)
		_finish_age = 0.0
	_previous_contributions = contributions
	_project_rain(strength, to_local(shelter_origin), complete)
	_project_finish()
	_finish_age = minf(_finish_age + visual_delta, FINISH_DURATION)


func rain_strength() -> float:
	return smoothstep(0.0, 1.0, _weather_mix)


func _apply_lighting(rain: float) -> void:
	if _environment != null:
		_environment.background_color = CLEAR_SKY.lerp(RAIN_SKY, rain)
		_environment.ambient_light_color = CLEAR_AMBIENT.lerp(RAIN_AMBIENT, rain)
		_environment.ambient_light_energy = lerpf(0.69, 0.64, rain)
		_environment.fog_light_color = CLEAR_FOG.lerp(RAIN_FOG, rain)
		_environment.fog_density = lerpf(0.0, 0.012, rain)
	if _sun != null:
		_sun.light_color = CLEAR_SUN.lerp(RAIN_SUN, rain)
		_sun.light_energy = lerpf(1.06, 0.46, rain)
		_sun.shadow_opacity = lerpf(0.96, 0.48, rain)
		_sun.rotation_degrees = _clear_sun_rotation + Vector3(3.0, 7.0, 0.0) * rain


func _build_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 456778

	_drop_material = _mat(Color(0.78, 0.90, 1.0, 0.0))
	var streak := BoxMesh.new()
	streak.size = Vector3(0.026, 0.62, 0.026)
	_drops = _instanced("RainStreaks", streak, _drop_material, DROP_COUNT)
	_drops.custom_aabb = AABB(Vector3(-20.0, -1.0, -17.0), Vector3(40.0, 12.0, 34.0))
	for _i in range(DROP_COUNT):
		_drop_seeds.append(Vector4(rng.randf_range(-16.0, 16.0), rng.randf_range(-12.5, 12.5), rng.randf(), rng.randf_range(0.80, 1.23)))

	_ripple_material = _mat(Color(0.61, 0.83, 0.93, 0.0))
	var ripple := _torus(0.86, 1.0, 12)
	_ripples = _instanced("RainWaterRipples", ripple, _ripple_material, RIPPLE_COUNT)
	_ripples.custom_aabb = AABB(Vector3(-22.0, -1.0, -19.0), Vector3(44.0, 2.0, 38.0))
	for _i in range(RIPPLE_COUNT):
		var polar := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(1.27, 1.64)
		_ripple_seeds.append(Vector4(cos(polar) * 12.0 * radius, sin(polar) * 9.1 * radius, rng.randf(), rng.randf_range(0.15, 0.33)))

	_eave_material = _mat(Color(0.71, 0.86, 0.95, 0.0))
	var trickle := BoxMesh.new()
	trickle.size = Vector3(0.034, 0.31, 0.034)
	_eave_runoff = _instanced("ShelterEaveRunoff", trickle, _eave_material, EAVE_POINTS)
	_splash_material = _mat(Color(0.63, 0.76, 0.77, 0.0))
	_eave_splashes = _instanced("ShelterEaveSplashes", _torus(0.78, 1.0, 8), _splash_material, EAVE_POINTS)
	for i in EAVE_POINTS:
		_eave_phase.append(fposmod(float(i) * 0.618, 1.0))

	_fleck_material = _mat(Color.WHITE)
	var fleck := PrismMesh.new()
	fleck.size = Vector3(0.13, 0.062, 0.098)
	_flecks = _instanced("ShelterFinishFlecks", fleck, _fleck_material, FINISH_FLECK_COUNT, true)
	for i in range(FINISH_FLECK_COUNT):
		_finish_seeds.append(Vector4(rng.randf_range(0.0, TAU), rng.randf_range(0.48, 1.85), rng.randf_range(0.75, 2.8), rng.randf()))
		var tint := Color("#eed8a3") if i % 3 == 0 else (Color("#e1ae68") if i % 3 == 1 else Color("#b9bd79"))
		_flecks.multimesh.set_instance_color(i, tint)
	_finish_material = _mat(Color(0.94, 0.77, 0.47, 0.0))
	_finish_ring = MeshInstance3D.new()
	_finish_ring.name = "ShelterFinishDustRing"
	_finish_ring.mesh = _torus(0.990, 1.0, 42)
	_finish_ring.material_override = _finish_material
	_finish_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_finish_ring.hide()
	add_child(_finish_ring)


func _project_rain(strength: float, shelter_pos: Vector3, roof_finished: bool) -> void:
	_project_eave_runoff(strength, shelter_pos, roof_finished)
	_drops.visible = strength > 0.015
	_ripples.visible = strength > 0.05
	_drop_material.albedo_color.a = strength * 0.45
	_ripple_material.albedo_color.a = strength * 0.25
	if not _drops.visible or _headless:
		return
	var flow := 1.0 + 0.17 * sin(_visual_time * 1.6)
	var axis := Vector3(DROP_AXIS.x * flow, DROP_AXIS.y, DROP_AXIS.z * flow).normalized()
	var rotation := Basis(Quaternion(Vector3.UP, axis))
	for i in range(DROP_COUNT):
		var seed := _drop_seeds[i]
		var phase := fposmod(seed.z + _visual_time * 1.01 * seed.w, 1.0)
		var blown := WIND * phase * seed.w * flow
		var x := seed.x + blown.x
		var z := seed.y + blown.z
		var at_sea := pow(absf(x) / 12.05, 4.0) + pow(absf(z) / 8.8, 4.0) > 1.0
		var floor_y := -0.38 if at_sea else 0.29
		var y := PRECIPITATION_HEIGHT * (1.0 - phase) + floor_y
		var fade := minf(smoothstep(0.0, 0.075, phase), 1.0 - smoothstep(0.92, 1.0, phase))
		var roof_x := x - shelter_pos.x
		var roof_z := z - shelter_pos.z
		if roof_finished and roof_x > ROOF_WEST and roof_x < ROOF_EAST and roof_z > ROOF_BACK and roof_z < ROOF_FRONT:
			var slope := inverse_lerp(ROOF_BACK, ROOF_FRONT, roof_z)
			var roof_y := shelter_pos.y + lerpf(ROOF_LOW, ROOF_HIGH, slope)
			fade *= smoothstep(roof_y, roof_y + 0.36, y)
		var size := Vector3(maxf(0.001, fade), maxf(0.001, seed.w * fade), maxf(0.001, fade))
		_drops.multimesh.set_instance_transform(i, Transform3D(rotation.scaled_local(size), Vector3(x, y, z)))
	for i in range(RIPPLE_COUNT):
		var s := _ripple_seeds[i]
		var phase := fposmod(s.z + _visual_time * 1.3, 1.0)
		var radius := (0.12 + s.w * phase) * (1.0 - smoothstep(0.74, 1.0, phase))
		var basis := Basis.IDENTITY.scaled(Vector3(radius, 0.12, radius))
		_ripples.multimesh.set_instance_transform(i, Transform3D(basis, Vector3(s.x, -0.53, s.y)))


func _project_eave_runoff(strength: float, shelter_pos: Vector3, roof_finished: bool) -> void:
	var active := roof_finished and strength > 0.08
	_eave_runoff.visible = active
	_eave_splashes.visible = active
	if not active:
		return
	_eave_material.albedo_color.a = strength * 0.57
	_splash_material.albedo_color.a = strength * 0.36
	if _headless:
		return
	_eave_runoff.custom_aabb = AABB(shelter_pos + Vector3(-2.0, -0.06, -2.0), Vector3(4.0, 3.0, 4.0))
	_eave_splashes.custom_aabb = _eave_runoff.custom_aabb
	for i in EAVE_POINTS:
		var seed := _eave_phase[i]
		var t := fposmod(_visual_time * lerpf(1.12, 1.59, seed) + seed, 1.0)
		var x := lerpf(ROOF_WEST + 0.19, ROOF_EAST - 0.18, float(i) / (EAVE_POINTS - 1))
		var edge_z := ROOF_BACK - lerpf(0.008, 0.115, seed)
		var drop := shelter_pos + Vector3(x + 0.064 * t, lerpf(ROOF_LOW, 0.10, pow(minf(t / 0.78, 1.0), 2.0)), edge_z - 0.09 * t)
		var drip_scale := maxf(0.001, (1.0 - smoothstep(0.76, 0.81, t)) * smoothstep(0.0, 0.15, t))
		_eave_runoff.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(drip_scale, drip_scale, drip_scale)), drop))
		var splash_time := smoothstep(0.76, 1.0, t)
		var radius := maxf(0.001, (0.065 + 0.11 * splash_time) * sin(PI * splash_time))
		var landing := shelter_pos + Vector3(x + 0.051, 0.018, edge_z - 0.072)
		_eave_splashes.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(radius, 0.026, radius)), landing))


func _project_finish() -> void:
	var playing := _finish_age < FINISH_DURATION
	_flecks.visible = playing
	_finish_ring.visible = playing
	if not playing:
		return
	var t := clampf(_finish_age / FINISH_DURATION, 0.0, 1.0)
	var fade := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.51, 1.0, t))
	_fleck_material.albedo_color.a = fade * 0.92
	_finish_material.albedo_color.a = (1.0 - smoothstep(0.12, 0.67, t)) * 0.25
	_finish_ring.position = _finish_origin + Vector3.UP * 0.05
	var dust_radius := lerpf(0.62, 3.45, 1.0 - pow(1.0 - t, 3.0))
	_finish_ring.scale = Vector3(dust_radius, 0.32, dust_radius * 0.80)
	if _headless:
		return
	for i in range(FINISH_FLECK_COUNT):
		var k := _finish_seeds[i]
		var radial := Vector3(cos(k.x), 0.0, sin(k.x))
		var age := _finish_age * lerpf(0.86, 1.18, k.w)
		var pos := _finish_origin + radial * (0.48 + age * k.y)
		pos.y += maxf(0.04, lerpf(0.25, 1.48, k.w) + k.z * age - 2.1 * age * age)
		var spin := Basis.from_euler(Vector3(age * 2.3 + k.x, -age * 5.7 + k.y, age * 4.9 + k.z))
		_flecks.multimesh.set_instance_transform(i, Transform3D(spin, pos))


func _instanced(node_name: String, mesh: Mesh, material: Material, count: int, instance_tints := false) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = instance_tints
	instances.mesh = mesh
	instances.instance_count = count
	node.multimesh = instances
	node.hide()
	add_child(node)
	return node


func _torus(inner: float, outer: float, steps: int) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = steps
	mesh.ring_segments = 4
	return mesh


func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	return mat
