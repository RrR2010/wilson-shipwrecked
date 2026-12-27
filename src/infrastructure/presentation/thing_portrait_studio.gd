class_name ThingPortraitStudio
extends SubViewport

## Takes the picture of a kind of thing for its icon: its own model, or a plain shape
## worked out from its parts while it has none. Nothing here is authored per thing.
## Where a scene has its own look for a thing, that is what is pictured.
## One picture is taken at a time; each is kept.

signal _free

const DomainId = preload("res://src/domain/core/domain_id.gd")

const SIZE := 192
const SIZES := {&"S": 0.55, &"M": 0.8, &"L": 1.0}

## DioramaLook of the scene that shows the balloon, or null.
var look = null
var _busy := false
var _content
var _library
var _pictures: Dictionary = {}
var _stage := Node3D.new()
var _camera := Camera3D.new()


func _init(content, library) -> void:
	assert(content != null and library != null, "ThingPortraitStudio requires content and an icon library")
	_content = content
	_library = library
	size = Vector2i(SIZE, SIZE)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.55
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	add_child(sun)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_camera)
	add_child(_stage)


## Whether there is anything to go by: a model, or parts.
func can_picture(kind: String) -> bool:
	var definition = _definition(kind)
	return (look != null and look.knows(kind)) or _library.model_of(kind) != null or (definition != null and definition.composition != null)


func _definition(kind: String):
	return _content.get_entity_definition(DomainId.entity_type(StringName(kind)))


## Await it. Never null.
func picture_of(kind: String) -> Texture2D:
	while _busy:
		await _free
	if not _pictures.has(kind):
		_busy = true
		var subject := _model(kind)
		_stage.add_child(subject)
		_frame(subject)
		# From a whole frame on, so that what is read back is this subject.
		await get_tree().process_frame
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_pictures[kind] = ImageTexture.create_from_image(get_texture().get_image())
		_stage.remove_child(subject)
		subject.free()
		_busy = false
		_free.emit()
	return _pictures[kind]


## The model, or the plain shape, of a kind of thing.
func _model(kind: String) -> Node3D:
	if look != null and look.knows(kind):
		var shown: Node3D = look.build(kind, 0)
		look.show_quantity(shown, 1.0)
		# A moving thing keeps its meshes inside its model, below joints that have none.
		for piece in shown.find_children("*", "MeshInstance3D", true, false):
			# The scene thins what stands before Wilson; a portrait is never thinned.
			for surface in piece.mesh.get_surface_count():
				var paint = piece.get_active_material(surface)
				if paint is ShaderMaterial:
					paint = paint.duplicate()
					paint.set_shader_parameter(&"clearing", 0.0)
					piece.set_surface_override_material(surface, paint)
		return shown
	var scene: PackedScene = _library.model_of(kind)
	return scene.instantiate() if scene != null else plain_shape(kind)


func plain_shape(kind: String) -> Node3D:
	var root := Node3D.new()
	var definition = _definition(kind)
	if definition == null or definition.composition == null:
		root.add_child(_solid(BoxMesh.new(), Vector3(0.8, 0.8, 0.8), _library.NO_COLOUR))
		return root
	var main = definition.composition.main_part()
	var body := _shape_of(main, _library.colour_of_part(definition, main, _content))
	root.add_child(body)
	var turn := 0
	for part in definition.composition.parts:
		if part == main or not part.is_exposed():
			continue
		# The others go on its front and top, in turn, smaller.
		var added := _shape_of(part, _library.colour_of_part(definition, part, _content))
		added.scale *= 0.6
		added.position = [Vector3(0, 0, 0.55), Vector3(0, 0.6, 0), Vector3(0.55, 0, 0)][turn % 3] * body.get_meta("extent")
		if turn % 3 == 0:
			added.rotation_degrees = Vector3(90, 0, 0)
		root.add_child(added)
		turn += 1
	return root


func _shape_of(part, colour: Color) -> Node3D:
	var traits: Dictionary = part.form.traits
	var scale: float = SIZES[part.size]
	var mesh: PrimitiveMesh = BoxMesh.new()
	var extent := Vector3.ONE
	var tilt := Vector3.ZERO
	match traits[&"axis"]:
		&"compact":
			if traits[&"flatness"] >= 0.5:
				# Big ones stand, small ones lie.
				extent = Vector3(0.75, 1.2, 0.5) if part.size == &"L" else Vector3(1.0, 0.7, 0.7)
			elif traits[&"cavity"] > 0.0 and traits[&"roll"] < 0.5:
				mesh = CylinderMesh.new()
				mesh.bottom_radius = 0.25
				extent = Vector3(1.0, 0.45, 1.0)
			else:
				mesh = SphereMesh.new()
				if traits[&"roll"] < 0.5:
					mesh.radial_segments = 7
					mesh.rings = 3
					extent = Vector3(1.0, 0.7, 0.8)
				elif traits[&"cavity"] > 0.0 and not part.closed:
					extent = Vector3(0.8, 1.05, 0.8)
		&"long":
			mesh = CylinderMesh.new()
			if traits[&"point"] >= 0.6:
				mesh.top_radius = 0.0
			extent = Vector3(0.35 - 0.25 * traits[&"thinness"], 1.3, 0.35 - 0.25 * traits[&"thinness"])
			tilt = Vector3(0, 0, -50)
		&"flat":
			extent = Vector3(1.1, 0.08 + 0.1 * (1.0 - traits[&"thinness"]), 0.8)
			if traits[&"edge"] >= 0.6:
				mesh = PrismMesh.new()
				extent = Vector3(0.8, 1.0, 0.12)
		_:
			mesh = CylinderMesh.new()
			mesh.top_radius = 0.08
			extent = Vector3(1.1, 0.55, 1.1)
	var result := _solid(mesh, extent * scale, colour)
	result.rotation_degrees = tilt
	return result


func _solid(mesh: PrimitiveMesh, extent: Vector3, colour: Color) -> Node3D:
	var result := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.9
	mesh.material = paint
	result.mesh = mesh
	result.scale = extent
	result.set_meta("extent", extent)
	return result


func _frame(subject: Node3D) -> void:
	var box := AABB()
	var first := true
	for node in [subject] + subject.find_children("*", "VisualInstance3D", true, false):
		if not (node is VisualInstance3D):
			continue
		var held: AABB = node.global_transform * node.get_aabb()
		box = held if first else box.merge(held)
		first = false
	var reach := maxf(0.05, box.size.length() * 0.5)
	_camera.size = reach * 2.0
	_camera.position = box.get_center() + Vector3(0.7, 0.6, 1.0).normalized() * reach * 4.0
	_camera.look_at(box.get_center())
	_camera.near = 0.01
	_camera.far = reach * 10.0
