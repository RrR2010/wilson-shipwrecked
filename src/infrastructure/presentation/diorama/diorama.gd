class_name Diorama
extends Node3D

## A run to watch: it hosts an AutonomousRun and draws it. The files say which run;
## this scene knows no content by name.
##
## The simulation goes in its own steps, worked out beside the drawing, and the picture
## shows the way from one RunView to the next, a step behind. Speed and pause change
## only how fast steps are taken, so what happens is the same as in a run without a
## picture; no node here is ever read back into it.
##
## Keys of the scene itself: Space pauses, 1 2 4 speed, H the why panel, N mutes,
## 9 and 0 lower and raise the volume, T opens the developer's tuning panel, G the
## statistics of the run (Esc closes them).

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const AutonomousRun = preload("res://src/infrastructure/runtime/autonomous_run.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const IconLibrary = preload("res://src/infrastructure/presentation/thought_icon_library.gd")
const Studio = preload("res://src/infrastructure/presentation/thing_portrait_studio.gd")
const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Ground = preload("res://src/infrastructure/presentation/diorama/diorama_ground.gd")
const Things = preload("res://src/infrastructure/presentation/diorama/diorama_things.gd")
const Figure = preload("res://src/infrastructure/presentation/diorama/diorama_figure.gd")
const Wilson = preload("res://src/infrastructure/presentation/wilson/wilson_figure.gd")
const Eye = preload("res://src/infrastructure/presentation/diorama/diorama_camera.gd")
const Words = preload("res://src/infrastructure/presentation/diorama/diorama_words.gd")
const Overlay = preload("res://src/infrastructure/presentation/diorama/diorama_panel.gd")
const Sound = preload("res://src/infrastructure/presentation/sound/sound_stage.gd")
const Speech = preload("res://src/infrastructure/presentation/speech/speech_lines.gd")
const Markers = preload("res://src/infrastructure/presentation/diorama/diorama_markers.gd")
const Effects = preload("res://src/infrastructure/presentation/effects/diorama_effects.gd")
const Marks = preload("res://src/infrastructure/presentation/diorama/diorama_marks.gd")
const SmallLife = preload("res://src/infrastructure/presentation/effects/small_life.gd")
const Tunables = preload("res://src/infrastructure/presentation/tuning/tunables.gd")
const Tuning = preload("res://src/infrastructure/presentation/tuning/tuning_panel.gd")
const Statistics = preload("res://src/infrastructure/presentation/stats/stats_panel.gd")

const STEP := AutonomousRun.STEP_SECONDS
## Metres around him that stay clear of what stands before the camera.
const CLEARING := 1.7
const HEAD := Vector3(0, 1.95, 0)

@export_file("*.json") var pack_path: String
## One of the changes the pack's scenario lists, or empty for the scenario as it is.
@export var variant := ""
@export_file("*.json") var ground_path: String
@export_file("*.json") var look_path: String
@export_file("*.json") var words_path: String
@export_file("*.json") var sound_path: String = "res://content/sound_look.json"
@export_file("*.json") var speech_path: String = "res://content/wilson_speech.json"
## The model of him; empty, or a missing model, gives the figure of plain solids.
@export_file("*.json") var figure_path: String = "res://content/wilson_look.json"
@export var profile: StringName = &"explorer"
@export var run_seed := 1

var run
var eye := Eye.new()
var speed := 1.0
var things := Things.new()
## A WilsonFigure, or a DioramaFigure without a model.
var figure: Node3D
## How far below a seat the figure stands to sit on it.
var _seat_height := 0.36
var ground := Ground.new()
var panel := Overlay.new()
var markers := Markers.new()
var sound := Sound.new()
var tunables := Tunables.new()
var tuning := Tuning.new()
var statistics := Statistics.new()
var words
var look
var plan
## The view drawn towards, and the one it comes from.
var view: Dictionary = {}
var before: Dictionary = {}
## The one of the two whose thought, act and things show: what the later one holds is
## not yet seen until the way to it is over.
var _standing: Dictionary = {}
## Seconds of the simulation shown of the way between them.
var _shown := 0.0
var _task := -1
## The view last given to the ear, and the footfalls it has had.
var _heard: Dictionary = {}
var _footfalls := 0
var _next: Dictionary = {}
## The statistics sample of the step in `_next`.
var _sample: Dictionary = {}
var _sun := DirectionalLight3D.new()
var _sky := Environment.new()
## What the daylight gives now: the names of a phase in the look.
var _light_now: Dictionary = {}
var effects := Effects.new()
var marks := Marks.new()
## Fireflies, butterflies and fish: decoration only.
var life := SmallLife.new()
var _gloom := 0.0
## How hard it blows now; follows the weather.
var _wind := 1.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			run_seed = int(argument.trim_prefix("--seed="))
		elif argument == "--figure=solids":
			figure_path = ""
		elif argument.begins_with("--pack="):
			pack_path = argument.trim_prefix("--pack=")
		elif argument.begins_with("--variant="):
			variant = argument.trim_prefix("--variant=")
		elif argument.begins_with("--profile="):
			profile = StringName(argument.trim_prefix("--profile="))
	var failure := _start()
	if not failure.is_empty():
		push_error("The run cannot start: %s" % failure)
		set_process(false)


func _start() -> String:
	var pack = ContentPackLoader.read(pack_path)
	if not pack is Dictionary:
		return "no pack at %s" % pack_path
	if variant != "":
		pack = ScenarioLayoutLoader.varied(pack, variant)
		if pack == null:
			return "no variant %s" % variant
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	if not content.ok or not layout.ok:
		return "%s %s" % [content.diagnostics, layout.diagnostics]
	plan = GroundPlan.read(ground_path)
	if plan == null:
		return "no ground at %s" % ground_path
	var mind = content.value.get_wilson_profile_definition(profile)
	if mind == null:
		return "no profile %s" % profile
	run = AutonomousRun.new(plan.motion_maker())
	var failure: String = run.start(content.value, layout.value, run_seed, mind)
	if not failure.is_empty():
		return failure
	var library := IconLibrary.new()
	var studio := Studio.new(content.value, library)
	add_child(studio)
	look = Look.new(JSON.parse_string(FileAccess.get_file_as_string(look_path)), studio)
	studio.look = look
	words = Words.new(JSON.parse_string(FileAccess.get_file_as_string(words_path)))
	_light()
	add_child(ground)
	ground.build(plan, look)
	figure = Wilson.make(figure_path) if figure_path != "" else null
	if figure == null:
		figure = Figure.new()
	else:
		_seat_height = float(figure.cues.look["seat_height"])
	add_child(figure)
	add_child(effects)
	add_child(marks)
	# Rain lands on the island's ground, and on the sea beyond its edge.
	effects.rain.ground_at = func(point: Vector2): return plan.height_at(point) if ground.surface_at(point) != "sea" else Ground.SEA_LEVEL
	effects.air.lay(plan.outline, plan.scenery, Ground.SEA_LEVEL)
	things.built.connect(effects.dress)
	things.landed.connect(func(at: Vector3, size: float): effects.land(at, ground.surface_at(Vector2(at.x, at.z)), size))
	add_child(things)
	add_child(life)
	life.lay(plan, look, Ground.SEA_LEVEL)
	things.build(look, plan, figure.hands, figure.head_top)
	things.surface = ground.surface_at
	add_child(markers)
	var places := {}
	for definition in content.value.place_definitions():
		places[String(definition.id.value)] = definition.point
	markers.build(look.data.get("markers", {}), words, places)
	add_child(panel)
	panel.build(words, library, studio, run.owners.drives.need_ids(), look.data.get("markers", {}))
	panel.speed_asked.connect(set_speed)
	panel.follow_asked.connect(func(): eye.follow())
	panel.everything_asked.connect(func(): eye.show_everything())
	var heard: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sound_path))
	add_child(sound)
	heard["falling"] = Things.FALLING
	sound.build(heard, sound.Bank.find_folder(heard["audio_folder"]), plan, ground.surface_at)
	sound.speech = Speech.read(speech_path)
	sound.said.connect(func(line: Dictionary): panel.show_line(line.pt))
	panel.mute_asked.connect(func(): _mute(not sound.muted))
	panel.show_muted(sound.muted)
	view = RunView.of(run, {})
	before = view
	_stand(view)
	var bounds := Rect2(plan.outline[0], Vector2.ZERO)
	for point in plan.outline:
		bounds = bounds.expand(point)
	eye.everything = bounds
	eye.watched = _on_ground(view.at)
	add_child(eye)
	eye.current = true
	_tune(heard, pack)
	add_child(statistics)
	statistics.build(words, "profile %s, seed %d" % [profile, run_seed])
	statistics.add(statistics.read(run, null, view, {}))
	set_speed(1.0)
	return ""


## The developer's panel over the data of the picture, of the sounds and of how he
## behaves (`pack`, whose blocks the run reads live). What was saved from it applies
## here, except without a screen, where no one tuned anything.
func _tune(heard: Dictionary, pack: Dictionary) -> void:
	var definitions := Tunables.read_definitions()
	tunables.add_file(sound_path.trim_prefix("res://"), heard, definitions, sound.retune)
	tunables.add_file(look_path.trim_prefix("res://"), look.data, definitions, _show_tuning)
	if pack.has_all(["boredom", "movement"]):
		tunables.add_file("content/catalogue.json", pack, definitions)
	if DisplayServer.get_name() != "headless":
		tunables.load_saved()
	_show_tuning()
	eye.place_now()
	add_child(tuning)
	tuning.build(tunables)


func _show_tuning() -> void:
	var view_look: Dictionary = look.data["view"]
	eye.set_home(view_look["height"], view_look["tilt"], view_look["lens"])
	panel.balloon_scale = float(look.data["balloon"]["scale"])


func set_speed(value: float) -> void:
	speed = value
	panel.show_speed(speed)


func _process(delta: float) -> void:
	_shown += delta * speed
	if _shown >= STEP and _take_next():
		# A step that came late is not made up for: he would jump.
		_shown = minf(_shown - STEP, STEP)
	_shown = minf(_shown, STEP)
	if speed > 0.0 and _task < 0 and _next.is_empty():
		_task = WorkerThreadPool.add_task(_work, true, "simulation step")
	_draw_between(_shown / STEP, delta)


## One whole step now, drawn to its end; for tools and tests.
func step_now() -> void:
	if _task < 0 and _next.is_empty():
		_work()
	_take_next(true)
	_shown = STEP
	_draw_between(1.0, STEP)


## Waits for the step being worked out, so that `run` may be read.
func settle() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	settle()


func _work() -> void:
	var trace = run.step()
	var seen := RunView.of(run, view, trace.stage_results.get(&"committed_events", []), trace.stage_results.get(&"body_effects", []))
	_sample = statistics.read(run, trace, seen, view)
	_next = seen


func _take_next(wait := false) -> bool:
	if _task >= 0 and not wait and not WorkerThreadPool.is_task_completed(_task):
		return false
	settle()
	if _next.is_empty():
		return false
	before = view
	view = _next
	_next = {}
	statistics.add(_sample)
	_stand(before)
	return true


func _stand(state: Dictionary) -> void:
	_standing = state
	things.show_view(state, view)
	_mark_moments(state)
	panel.show_view(state, _name)
	markers.show_view(state)
	if not is_same(state, _heard):
		effects.air.changes(_heard.get("things", {}), state.things, func(point: Vector2) -> Vector3: return Vector3(point.x, plan.height_at(point), point.y))
		sound.hear(_heard, state)
		_heard = state


## The way from here to the nearest water's edge.
func _to_water(at: Vector2) -> Vector2:
	var nearest := Vector2.INF
	for index in plan.outline.size():
		var edge := Geometry2D.get_closest_point_to_segment(at, plan.outline[index], plan.outline[(index + 1) % plan.outline.size()])
		if edge.distance_squared_to(at) < nearest.distance_squared_to(at):
			nearest = edge
	return nearest - at


## The moment and the idea already marked.
var _felt: Array = ["", ""]


## A new moment or a new idea leaves its mark at his head.
func _mark_moments(state: Dictionary) -> void:
	var felt: Array = [String(state.moment.get("kind", "")), "idea" if state.thought.get("purpose", "") == "idea" else ""]
	for index in felt.size():
		if felt[index] != _felt[index]:
			effects.air.moment(felt[index], figure.head_top.global_position if figure.is_inside_tree() else figure.position + HEAD)
	_felt = felt


## The words for {"thing" or "place": id} of the view.
func _name(about: Dictionary) -> String:
	if about.has("place"):
		return words.of("places", about.place) if _standing.known.has(about.place) else words.of("panel", "unknown_place")
	var thing = _standing.things.get(about.thing)
	return "" if thing == null else words.of("things", thing.kind)


func _draw_between(share: float, delta: float) -> void:
	if share >= 1.0 and not is_same(_standing, view):
		_stand(view)
	# The things are still while time is.
	things.show_between(0.0 if is_same(_standing, view) else share, delta * speed)
	var at: Vector2 = view.at
	var heading := Vector2.ZERO
	var pace := 0.0
	if view.way.size() > 1:
		var found := _along(view.way, share)
		at = found[0]
		heading = found[1]
		pace = found[2]
	var pose: StringName = &"stand"
	var stands := _on_ground(at)
	var busy: Dictionary = _standing.doing if not _standing.doing.is_empty() else _standing.moment
	if not busy.is_empty() and pace == 0.0:
		pose = StringName(look.data["poses"].get(busy.act, "use") if busy.has("act") else look.data["moments"].get(busy.kind, "stand"))
		var target = things.point_of(busy.target)
		if target != null and target.distance_to(at) > 0.05:
			heading = target - at
		elif look.data.get("faces_water", []).has(busy.get("act", "")):
			heading = _to_water(at)
		var seat = things.seat_of(busy.target) if pose == &"sit" else null
		if seat != null:
			stands = seat - Vector3(0, _seat_height, 0)
			heading = Vector2.from_angle(PI * 0.5 - things.facing_of(busy.target))
		var hollow = things.hollow_of(busy.get("target", "")) if pose == &"lie" else null
		if hollow != null:
			# He lies along it, a little towards his feet so that his body is centred.
			heading = Vector2.from_angle(-things.facing_of(busy.target))
			stands = hollow + Vector3(heading.x, 0, heading.y) * 0.3
	var rains: bool = look.data["weather"].get(String(view.weather), {}).get("falls", false)
	things.tend(busy.get("target", "") if pace == 0.0 else "", busy.get("act", ""), pose, pace > 0.0, rains)
	var jump := figure.position.distance_to(stands)
	figure.position = stands if jump > 4.0 or pace > 0.0 else figure.position.lerp(stands, 1.0 - exp(-9.0 * delta))
	if figure.has_method(&"cue"):
		var acted: String = busy.get("target", "") if busy.has("act") else view.doing.get("target", "")
		figure.cue(_standing, view, _shown, _middle_of(acted))
	figure.show_as(pose, heading, pace, delta * maxf(speed, 0.0))
	figure.rotation.z = effects.air.tremor()
	eye.watched = figure.position + Vector3(0, 0.8, 0)
	look.clear_view(eye.global_position if eye.is_inside_tree() else Vector3.UP, figure.position + Vector3(0, 0.9, 0), 0.0 if eye.wide else CLEARING)
	if eye.is_inside_tree():
		var seen := get_viewport().get_visible_rect().size
		# Near and fine when close, all of the picture when far.
		_sun.directional_shadow_max_distance = eye.distance() + eye.height * 2.0 + 10.0
		markers.place(eye, plan, eye.wide)
		panel.place_balloon(eye.unproject_position(figure.position + HEAD), seen)
		panel.face.follow(figure, delta)
	_show_weather(delta)
	if figure.footfalls != _footfalls:
		_footfalls = figure.footfalls
		sound.footfall(Vector2(figure.position.x, figure.position.z))
		marks.print_at(figure.position, figure.rotation.y, ground.surface_at(Vector2(figure.position.x, figure.position.z)))
	marks.acting(String(busy.get("act", "")) if pace == 0.0 else "", _on_ground(at), look.data.get("leaves", {}), func(kind: String): return look.build(kind, 0))
	marks.advance(delta * speed, bool(look.data["weather"].get(String(view.weather), {}).get("falls", false)))
	sound.advance(delta, speed, eye.focus(), eye.height, eye.shown_turn())


## Half way up what stands on the ground at `id`, or null.
func _middle_of(id: String):
	var thing = _standing.things.get(id)
	if thing == null or thing.shows != RunView.GROUND:
		return null
	return _on_ground(thing.at) + Vector3(0, look.top_of(thing.kind, id.hash()) * 0.5, 0)


## [where, heading, speed] after `share` of a way.
func _along(way: PackedVector2Array, share: float) -> Array:
	var length := 0.0
	for index in range(1, way.size()):
		length += way[index].distance_to(way[index - 1])
	var left := length * share
	var heading := Vector2.ZERO
	for index in range(1, way.size()):
		var stretch := way[index].distance_to(way[index - 1])
		if stretch > 0.0:
			heading = way[index] - way[index - 1]
		if left <= stretch and stretch > 0.0:
			return [way[index - 1].lerp(way[index], left / stretch), heading, length / STEP]
		left -= stretch
	return [way[-1], heading, length / STEP]


func _mute(value: bool) -> void:
	sound.set_muted(value)
	panel.show_muted(value)


func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, plan.height_at(at), at.y)


func _light() -> void:
	var world := WorldEnvironment.new()
	_sky.background_mode = Environment.BG_COLOR
	_sky.background_color = Color("#9fd3d8")
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_sky.ambient_light_color = Color("#cfe0f2")
	_sky.ambient_light_energy = 0.55
	_sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = _sky
	add_child(world)
	_sun.rotation_degrees = Vector3(-52, -38, 0)
	_sun.light_color = Color("#fff0d2")
	_sun.shadow_enabled = true
	_sun.shadow_blur = 1.4
	add_child(_sun)


## The light of the phase of the day, reached little by little in the run's own time;
## at once in the first picture. A phase without a look keeps the light there is.
func _show_daylight(delta: float) -> void:
	var numbers: Dictionary = look.data["daylight"]
	var wanted: Dictionary = numbers["phases"].get(String(view.daylight), {})
	if wanted.is_empty() and _light_now.is_empty():
		wanted = numbers["phases"]["day"]
	var share := 1.0 if _light_now.is_empty() else 1.0 - exp(-3.0 * delta * maxf(speed, 0.0) / float(numbers["fade_seconds"]))
	for name in wanted:
		var to = Color(wanted[name]) if wanted[name] is String else float(wanted[name])
		_light_now[name] = lerp(_light_now.get(name, to), to, share)


func _show_weather(delta: float) -> void:
	var seen: Dictionary = look.data["weather"].get(String(view.weather), {})
	_gloom = move_toward(_gloom, float(seen.get("gloom", 0.0)), delta * 0.4)
	_show_daylight(delta)
	_sun.light_energy = lerpf(1.25, 0.35, _gloom) * _light_now.sun
	_sun.light_color = _light_now.sun_color
	_sun.rotation_degrees = Vector3(_light_now.sun_pitch, -38, 0)
	_sky.background_color = _light_now.sky.lerp(_light_now.sky.darkened(0.25), _gloom)
	_sky.ambient_light_energy = lerpf(0.55, 0.7, _gloom) * _light_now.ambient
	_sky.ambient_light_color = _light_now.ambient_color.lerp(_light_now.ambient_color * Color("#b0b9c2"), _gloom)
	# It rains where the camera looks, which is on him unless it was moved by hand.
	effects.weather(bool(seen.get("falls", false)), _gloom, eye.focus(), speed)
	_wind = move_toward(_wind, float(seen.get("wind", 1.0)), delta * 0.8)
	look.blow(_wind)
	# Their pace never runs ahead of real time, however fast the run goes.
	life.tick(delta * minf(speed, 1.0), eye.focus(), figure.position, view.daylight, bool(seen.get("falls", false)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				set_speed(0.0 if speed > 0.0 else 1.0)
			KEY_1:
				set_speed(1.0)
			KEY_2:
				set_speed(2.0)
			KEY_4:
				set_speed(4.0)
			KEY_T:
				statistics.visible = false
				tuning.toggle()
			KEY_G:
				tuning.visible = false
				statistics.toggle()
			KEY_ESCAPE:
				statistics.visible = false
			KEY_H:
				panel.toggle_why()
			KEY_N:
				_mute(not sound.muted)
			KEY_9:
				sound.set_volume(sound.volume - 0.1)
			KEY_0:
				_mute(false)
				sound.set_volume(sound.volume + 0.1)
