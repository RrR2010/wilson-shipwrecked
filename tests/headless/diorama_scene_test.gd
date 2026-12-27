extends SceneTree

## The first scene without a renderer: it starts, its run goes exactly as one without
## a scene, pause stops it, the camera answers, and everything the content may show
## has a look and words.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const SCENE := "res://scenes/first_island.tscn"
const STEPS := 160

var _failures: Array[String] = []


func _initialize() -> void:
	await _run()
	if _failures.is_empty():
		print("PASS diorama_scene_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL diorama_scene_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	_expect(not scene.view.is_empty(), "the scene starts its run")
	if scene.view.is_empty():
		return
	_everything_has_a_look_and_words(scene)
	_goes_as_without_a_scene(scene)
	_the_camera_answers(scene)
	_the_litter_is_always_the_same(scene)
	_water_moves(scene)
	_places_are_named_only_once_visited(scene)
	_creatures_move_their_joints(scene)
	await _the_balloon_shows_points_of_interest(scene)
	_what_is_balanced_is_on_his_head(scene)
	await _the_tuning_panel_keeps_the_mouse(scene)
	await _time_obeys(scene)
	scene.free()


func _everything_has_a_look_and_words(scene) -> void:
	var pack: Dictionary = ContentPackLoader.read(scene.pack_path)
	for entity in pack.entities:
		_expect(scene.look.knows(entity.id), "%s has a look" % entity.id)
		_expect(not scene.look.pieces(entity.id, 0).is_empty(), "%s shows something" % entity.id)
		scene.words.of("things", entity.id)
	for kind in scene.look.data.kinds:
		for path in scene.look.data.kinds[kind].get("models", []):
			_expect(ResourceLoader.exists(path), "%s: the model %s is there" % [kind, path])
	for item in scene.plan.scenery:
		_expect(scene.look.knows(item.kind), "the scenery %s has a look" % item.kind)
	for patch in scene.plan.patches:
		_expect(scene.look.data.ground.has(patch.ground), "the ground %s has a colour" % patch.ground)
	for record in [["acts", pack.actions], ["places", pack.places], ["weather", pack.weather], ["emotions", pack.emotions]]:
		for item in record[1]:
			scene.words.of(record[0], item.id)
	for id in ["go_look", "search_place", "keep_away", "idle"]:
		scene.words.of("acts", id)
	for need in scene.run.owners.drives.need_ids():
		scene.words.of("needs", String(need))
	_expect(scene.words.missing.is_empty(), "words for everything, without: %s" % [scene.words.missing.keys()])


## The drawing changes nothing: the same seed without a scene ends in the same state.
func _goes_as_without_a_scene(scene) -> void:
	scene.settle()
	scene.step_now()
	var pack: Dictionary = ContentPackLoader.read(scene.pack_path)
	var content = ContentPackLoader.new().load_dictionary(pack).value
	var rig = ExperienceRig.new(scene.plan.motion_maker())
	rig.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, scene.run_seed, content.get_wilson_profile_definition(scene.profile), {})
	while scene.view.seconds < STEPS * ExperienceRig.STEP_SECONDS:
		scene.step_now()
		_expect(scene.view.at == scene.run.motion.body_point() or scene.run.motion.body_point() == null, "he is drawn where the walk has him")
	for index in scene.run.composition.clock:
		rig.step()
	_expect(_state(scene.run) == _state(rig), "the run in the scene goes as the one without")
	var shown: Vector3 = scene.figure.position
	_expect(Vector2(shown.x, shown.z).distance_to(scene.view.at) < 3.0, "the figure stands near his point: %s and %s" % [shown, scene.view.at])


func _the_camera_answers(scene) -> void:
	var eye = scene.eye
	eye.place_now()
	var seen: float = _height_seen(eye)
	eye.change_lens(-100.0)
	eye.place_now()
	_expect(absf(_height_seen(eye) - seen) < 0.01, "another lens shows as much")
	eye.move(Vector2(5, 0))
	_expect(not eye.following, "moving it by hand lets him go")
	eye.show_everything()
	eye.place_now()
	_expect(_height_seen(eye) > scene.eye.everything.size.y * 0.8, "the wide view shows the whole map")
	eye.follow()
	eye.place_now()
	_expect(eye.following and eye.distance() > 0.0 and eye.height == eye.home_height, "one key brings it back")


## Scenery the look file strews is fixed and only for the eye.
func _the_litter_is_always_the_same(scene) -> void:
	var first: Array = scene.ground.scattered()
	_expect(not first.is_empty(), "something is strewn over the map")
	_expect(first == scene.ground.scattered(), "and in the same places every time")
	for item in first:
		_expect(scene.look.knows(item.kind), "%s has a look" % item.kind)
		_expect(scene.plan.solid.get(item.kind, 0.0) == 0.0, "%s does not block the way" % item.kind)


func _water_moves(scene) -> void:
	var moving := 0
	for kind in ["spring", "tide_pool", "rain_puddle"]:
		for piece in scene.look.pieces(kind, 0):
			for surface in piece.mesh.get_surface_count():
				var material = piece.mesh.surface_get_material(surface)
				if material is ShaderMaterial and material.shader == scene.look.WaterPaint:
					moving += 1
	_expect(moving >= 3, "standing water moves: %d surfaces" % moving)


## A place he has not been to is never given by name, in the signs or in the panel.
func _places_are_named_only_once_visited(scene) -> void:
	var view: Dictionary = scene.view
	var signs: Dictionary = scene.markers.shown()
	var unknown := 0
	for place in scene.look.data.markers.places:
		var name: String = scene.words.of("places", place)
		var sign: Dictionary = signs.get("place:" + place, {})
		_expect(not sign.is_empty(), "%s has a sign" % place)
		_expect(ResourceLoader.exists("%s%s.svg" % [scene.look.data.markers.folder, sign.icon]), "%s: its picture is there" % place)
		if view.known.has(place):
			_expect(sign.name == name and scene._name({"place": place}) == name, "%s is named: he has been there" % place)
		else:
			unknown += 1
			_expect(sign.name == "" and sign.icon == "unknown", "%s is not named by its sign" % place)
			_expect(scene._name({"place": place}) == scene.words.of("panel", "unknown_place"), "%s is not named by the panel" % place)
	_expect(not view.known.is_empty(), "he knows where he has been")
	_expect(unknown > 0, "there is still something he has not seen")


## A rigged look names joints its model really has, and they move.
func _creatures_move_their_joints(scene) -> void:
	var rigged := 0
	for kind in scene.look.data.kinds:
		var look: Dictionary = scene.look.of(kind)
		if not look.get("rig", false):
			continue
		rigged += 1
		var node: Node3D = scene.look.build(kind, 0)
		var joints: Dictionary = node.get_meta("joints")
		for move in look.idle:
			for name in move.nodes:
				_expect(joints.has(name), "%s has the joint %s" % [kind, name])
		for name in look.get("hide", []):
			_expect(joints.has(name) and not joints[name].node.visible, "%s does not show %s" % [kind, name])
		var blink: Array = look.idle.filter(func(move): return move.move == "blink")
		if not blink.is_empty():
			var lid: Dictionary = joints[blink[0].nodes[0]]
			_expect(float(lid.extras.get("closed_deg", 0.0)) > 0.0, "%s: the model says how far a lid closes" % kind)
			scene.Things.Rig.pose(joints, blink, 0.09)
			_expect(not lid.node.basis.is_equal_approx(lid.rest), "%s blinks" % kind)
		node.free()
		var portrait: Node3D = scene.look._studio._model(kind)
		var meshes: Array = portrait.find_children("*", "MeshInstance3D", true, false)
		_expect(not meshes.is_empty(), "%s has a portrait" % kind)
		# Its own paints outlive it here: the renderer without a screen asks for them as it goes.
		var paints: Array = meshes.map(func(mesh): return range(mesh.mesh.get_surface_count()).map(func(surface): return mesh.get_active_material(surface)))
		portrait.free()
		paints.clear()
	_expect(rigged >= 3, "the creatures are rigged")


## Where he means to go shows in the balloon as on the map.
func _the_balloon_shows_points_of_interest(scene) -> void:
	var balloon = scene.panel.balloon
	for record in [[{"place": {"id": "cave_mouth", "known": true}}, "cave"], [{"place": {"id": "cave_mouth", "known": false}}, "unknown"],
			[{"target": {"object": "spring", "category": "thing"}}, "spring"]]:
		var thought: Dictionary = {"mode": "thinking", "thought_id": "t%s" % record[1], "intent": "go_look"}.merged(record[0])
		await balloon.show_thought(thought)
		var paths: Array = balloon.shown().map(func(place): return "" if place.picture == null else place.picture.resource_path)
		_expect(paths.has("%s%s.svg" % [scene.look.data.markers.folder, record[1]]), "the balloon shows the %s sign: %s" % [record[1], paths])
	await balloon.show_thought({})


func _what_is_balanced_is_on_his_head(scene) -> void:
	var id: String = scene.view.things.keys()[0]
	var thing: Dictionary = scene.view.things[id].duplicate()
	thing.shows = scene.Things.RunView.HAND
	for act in scene.look.data.on_head:
		var view: Dictionary = scene.view.duplicate()
		view.things = scene.view.things.merged({id: thing}, true)
		view.doing = {"act": act, "target": id}
		scene.things.show_view(view, view)
		_expect(scene.things.node_of(id).get_parent() == scene.figure.head_top, "%s: it is on his head" % act)
		_expect(scene.look.data.poses[act] != "arms_out", "%s: with a pose of its own" % act)
		view.doing = {}
		scene.things.show_view(view, view)
		_expect(scene.things.node_of(id).get_parent() != scene.figure.head_top, "%s: and back in his hand after" % act)
	scene.things.show_view(scene.view, scene.view)


## Hidden until asked for; over it the wheel does not zoom; what it tunes applies.
func _the_tuning_panel_keeps_the_mouse(scene) -> void:
	_expect(not scene.tuning.visible, "the panel is hidden until asked for")
	scene.tuning.toggle()
	await process_frame
	await process_frame
	var height: float = scene.eye.height
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = scene.tuning.panel.get_global_rect().get_center()
	root.push_input(wheel)
	await process_frame
	_expect(scene.eye.height == height, "the wheel over the panel leaves the camera alone")
	var away := wheel.duplicate()
	away.position = Vector2(4, root.get_visible_rect().size.y * 0.5)
	root.push_input(away)
	await process_frame
	_expect(scene.eye.height != height, "and elsewhere it zooms (the check above means something)")
	scene.tunables.set_value("view_height", 12.0)
	_expect(scene.eye.height == 12.0 and scene.eye.home_height == 12.0, "a tuned view applies at once")
	scene.tunables.reset()
	scene.tuning.toggle()


func _height_seen(eye) -> float:
	return 2.0 * eye.distance() * tan(deg_to_rad(eye.fov * 0.5))


func _time_obeys(scene) -> void:
	scene.set_speed(0.0)
	var clock: float = scene.view.seconds
	for frame in 30:
		scene._process(0.1)
		await process_frame
	_expect(scene.view.seconds - clock <= ExperienceRig.STEP_SECONDS, "nothing goes on in a pause")
	clock = scene.view.seconds
	scene.set_speed(4.0)
	for frame in 40:
		scene._process(0.05)
		scene.settle()
	_expect(scene.view.seconds - clock > 5.0, "at 4x time runs: %.1f s" % (scene.view.seconds - clock))
	scene.settle()


func _state(run) -> String:
	return JSON.stringify(SimulationSnapshotService.new().capture_owners(run.owners))


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
