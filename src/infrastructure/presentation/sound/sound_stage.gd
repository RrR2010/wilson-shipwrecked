class_name SoundStage
extends Node3D

## Plays what the picture shows: the cues of each view, his footfalls, and layers of
## ambience that follow weather and daylight. World sounds are placed; his voice and
## the weather are not. It reads views and the drawing; nothing reads it back.
## With a speech service, his voice says one of his lines where it has one, and `said`
## tells whoever writes it, with or without the recorded sound.

## A line of his was said or thought: {id, key, grade, pt, icon}.
signal said(line: Dictionary)

const Bank = preload("res://src/infrastructure/presentation/sound/sound_bank.gd")
const Resolver = preload("res://src/infrastructure/presentation/sound/cue_resolver.gd")

const SETTINGS := "user://sound.cfg"
## Decibels a layer moves in a second.
const LAYER_FADE := 18.0
const SILENT := -60.0
## Metres between the points a layer may sound from.
const LAYER_SPACING := 4.0

var bank
var resolver
## A SpeechLines, or null: then only the grunts of the look sound.
var speech
## The intention or act last weighed for a line, and when the next such line may come.
var _meant := ""
var _act_free := 0.0
## Since when he stands with nothing to do, and when the next idle thought may come.
var _still_since := 0.0
var _idle_free := 0.0
var muted := false
## 0 to 1.
var volume := 0.8
## The player's own share of each bus, 0 to 1, on top of the level of the look.
var levels: Dictionary = {"World": 1.0, "Voice": 1.0, "Ambience": 1.0}

var _look: Dictionary
var _plan
var _surface_at: Callable
var _ears := AudioListener3D.new()
var _placed: Array = []
var _voice := AudioStreamPlayer.new()
var _layers: Array = []
var _occasional: Array = []
var _waiting: Array = []
var _view: Dictionary = {}
var _draw := RandomNumberGenerator.new()
var _last: Dictionary = {}
var _clock := 0.0
var _voice_free := 0.0
## The voice sounding now: the feeling it sounds like, its kind and when it ends.
var _tone := ""
var _kind: StringName = &""
var _voice_until := 0.0
var _quiet_free := 0.0
## What he has already voiced a feeling or an act about, and when a long line last went.
var _known_about: Dictionary = {}
var _long_at := -1000.0
## feeling -> when it was last voiced.
var _voiced_at: Dictionary = {}
## The groups voiced, in order; for tests.
var spoken: Array[String] = []
var _aloud_free := 30.0
var _step_free := 0.0
var _paused := false


## `plan` is the ground, `surface_at` point -> surface name.
func build(look: Dictionary, folder: String, plan, surface_at: Callable) -> void:
	_look = look
	_plan = plan
	_surface_at = surface_at
	bank = Bank.new(folder, look.get("manifests", []))
	resolver = Resolver.new(look)
	_draw.randomize()
	var saved := ConfigFile.new()
	if saved.load(SETTINGS) == OK:
		muted = bool(saved.get_value("sound", "muted", muted))
		volume = float(saved.get_value("sound", "volume", volume))
		for bus in levels:
			levels[bus] = clampf(float(saved.get_value("sound", bus, 1.0)), 0.0, 1.0)
	_bus("Game", "Master", 0.0)
	for bus in look.get("buses", {}):
		_bus(bus, "Game", float(look["buses"][bus]))
	_apply()
	add_child(_ears)
	_ears.make_current()
	if bank.is_empty():
		return
	for index in int(look.get("voices", 24)):
		var player := _player3d("World", float(look["listener"]["max_distance"]))
		_placed.append(player)
	_voice.bus = &"Voice"
	add_child(_voice)
	for rule in look.get("layers", []):
		_layers.append(_layer(rule))
	for rule in look.get("now_and_then", []):
		var player := AudioStreamPlayer.new()
		player.bus = &"Ambience"
		add_child(player)
		_occasional.append({"rule": rule, "player": player, "left": float(rule["every"][0])})


func _exit_tree() -> void:
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()


## Kept for next time only when asked by hand.
func set_muted(value: bool, keep := true) -> void:
	muted = value
	_apply()
	if keep:
		_keep()


func set_volume(value: float, keep := true) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply()
	if keep:
		_keep()


## The volume of one bus of `levels`.
func set_level(bus: String, value: float, keep := true) -> void:
	levels[bus] = clampf(value, 0.0, 1.0)
	_apply()
	if keep:
		_keep()


## A view begins to show; `before` is the one shown until now, or empty.
func hear(before: Dictionary, view: Dictionary) -> void:
	_view = view
	var cues: Array = resolver.cues(before, view, _surface_at)
	for cue in cues:
		if speech != null and cue.voice:
			_mean(cue, view)
		_weigh(cue)
		if _draw.randf() <= cue.chance:
			_waiting.append(cue)
	var aloud: Dictionary = _look.get("thinking_aloud", {})
	if cues.is_empty() and not aloud.is_empty() and _clock >= _aloud_free and view.get("thought", {}) != before.get("thought", {}) \
			and resolver.shown_reaction(view) == "" and view.get("moment", {}).is_empty():
		_aloud_free = _clock + float(aloud["gap"])
		if _draw.randf() <= float(aloud["chance"]):
			_waiting.append({"groups": aloud["groups"], "at": null, "delay": 0.0, "voice": true, "chance": 1.0, "db": -3.0, "kind": Resolver.QUIET, "tone": "",
				"line": "" if speech == null else _first_key(speech.key_of_act(_act_of(view)), "thinking")})
	if speech != null:
		_intend(cues, view)


## For any other system: has him say or think something about `name` (a key, alias of
## SpeechLines), if his voice is free. False when there is no line or no room for it.
func say(name: String, strength := 0.5) -> bool:
	if speech == null or speech.key_of(name) == "" or _clock < _voice_free:
		return false
	_say({"groups": [], "db": 0.0, "kind": Resolver.PLAIN, "tone": "", "line": name, "force": strength})
	return true


## What a voice cue of the picture is about, for the lines: what happened, else the
## feeling it sounds like, else what he is quietly after.
func _mean(cue: Dictionary, view: Dictionary) -> void:
	var name: String = speech.key_of_event(cue.get("event", ""))
	cue["line"] = _first_key(name, cue.tone if cue.tone != "" else speech.key_of_act(_act_of(view)))
	cue["force"] = float(view.get("feelings", {}).get(cue.tone, {}).get("strength", 0.5))


## A new intention or act is put into words now and then, when nothing else speaks.
func _intend(cues: Array, view: Dictionary) -> void:
	var act := _act_of(view)
	if act == _meant:
		return
	_meant = act
	var name: String = speech.key_of_act(act)
	if name == "" or _clock < _act_free or cues.any(func(cue): return cue.voice) or resolver.shown_reaction(view) != "":
		return
	if _draw.randf() > float(speech.routes.get("act_chance", 0.6)):
		return
	_act_free = _clock + float(speech.routes.get("act_gap", 20.0))
	_waiting.append({"groups": [], "at": null, "delay": 0.0, "voice": true, "chance": 1.0, "db": -3.0, "kind": Resolver.PLAIN, "tone": "", "line": name})


## Standing with nothing to do or to show, now and then a passing thought.
func _idle() -> void:
	var idle: Dictionary = speech.routes.get("idle", {})
	if idle.is_empty() or _view.is_empty():
		return
	if not _view.get("doing", {}).is_empty() or not _view.get("moment", {}).is_empty() or _view.get("way", []).size() > 1 \
			or resolver.shown_reaction(_view) != "":
		_still_since = _clock
		return
	if _clock - _still_since < float(idle.get("after", 8.0)) or _clock < _idle_free or _clock < _voice_free:
		return
	_idle_free = _clock + float(idle.get("every", 40.0))
	if _draw.randf() > float(idle.get("chance", 0.7)):
		return
	var found: Dictionary = speech.idle_of(_view)
	if not found.is_empty():
		say(found.name, found.strength)


## The intention his balloon shows, else the act under way, or "".
static func _act_of(view: Dictionary) -> String:
	var thought: Dictionary = view.get("thought", {})
	if thought.get("mode", "") == "thinking" and thought.has("intent"):
		return String(thought.intent)
	return String(view.get("doing", {}).get("act", ""))


static func _first_key(name: String, other: String) -> String:
	return other if name == "" else name


## Read after the data it was built from has changed: levels apply at once.
func retune() -> void:
	_apply()


## A long line is for what weighs: a feeling raised very strongly, or a fairly strong
## one the first time he has it about such a thing; an act, the first time.
func _weigh(cue: Dictionary) -> void:
	if not cue.has("long"):
		return
	var weight: Dictionary = _look.get("weight", {})
	var first: bool = not _known_about.has(cue.about)
	_known_about[cue.about] = true
	var strength: float = cue.get("strength", 0.0)
	if cue.kind == Resolver.ACT:
		strength = maxf(strength, float(weight.get("first_from", 1.0)))
	cue["big"] = strength >= float(weight.get("long_from", 1.0)) or (first and strength >= float(weight.get("first_from", 1.0)))


func footfall(point: Vector2) -> void:
	if _clock < _step_free:
		return
	var step: Dictionary = _look.get("step", {})
	_step_free = _clock + float(step.get("gap", 0.2))
	_play(resolver.step_groups(_surface_at.call(point)), point, float(step.get("db", 0.0)), float(step.get("pitch", 0.05)))


## Every frame: `delta` real seconds, `speed` of the simulation, the point the camera
## looks at, the height of its picture and its turn in degrees.
func advance(delta: float, speed: float, focus: Vector3, height: float, turn: float) -> void:
	_clock += delta
	var listener: Dictionary = _look["listener"]
	_ears.position = focus + Vector3.UP * minf(height * float(listener.get("lift", 0.35)), float(listener.get("lift_max", 12.0)))
	_ears.rotation = Vector3(0, deg_to_rad(turn), 0)
	_pause(speed <= 0.0)
	# A cue waits in the time of the simulation, so that it meets the picture.
	for cue in _waiting.duplicate():
		cue.delay -= delta * speed
		if cue.delay <= 0.0 and speed > 0.0:
			_waiting.erase(cue)
			if cue.voice:
				_say(cue)
			else:
				_play(cue.groups, cue.at, cue.db, 0.04)
	if speech != null and speed > 0.0:
		_idle()
	for layer in _layers:
		_sound_layer(layer, delta)
	if not _paused:
		for held in _occasional:
			if not Resolver.fits(held.rule, _view):
				continue
			held.left -= delta * speed
			if held.left <= 0.0:
				held.left = _draw.randf_range(held.rule["every"][0], held.rule["every"][1])
				var group: String = bank.first(held.rule["groups"])
				if group != "":
					held.player.stream = bank.stream(group, _pick(group))
					held.player.volume_db = float(held.rule.get("db", 0.0)) + _offset(held.rule)
					held.player.play()


## Where one player stands for the many places a layer comes from: as far as the
## nearer ones are, and on the side most of them are. It moves smoothly as the listener
## does; taking the nearest place would leap from one side to the other.
static func emitter_for(places: PackedVector3Array, ears: Vector3) -> Vector3:
	var nearest := INF
	for place in places:
		nearest = minf(nearest, ears.distance_to(place))
	nearest = maxf(nearest, 0.5)
	var total := 0.0
	var distance := 0.0
	var side := Vector2.ZERO
	for place in places:
		var away := place - ears
		var length := maxf(away.length(), 0.5)
		var weight := pow(nearest / length, 8.0)
		total += weight
		distance += weight * length
		side += weight * Vector2(away.x, away.z) / length
	distance /= total
	side = (side / total).limit_length(1.0) * distance
	return ears + Vector3(side.x, -sqrt(maxf(0.0, distance * distance - side.length_squared())), side.y)


## How loud each layer is meant to be now, by its first group; SILENT when not.
func layer_levels(view: Dictionary) -> Dictionary:
	var result := {}
	for rule in _look.get("layers", []):
		var level := float(rule.get("db", 0.0)) + _offset(rule) if Resolver.fits(rule, view) else SILENT
		if level > SILENT and rule.has("kind"):
			var best := 0.0
			for thing in view.get("things", {}).values():
				if thing.kind == rule["kind"]:
					best = maxf(best, clampf(float(thing.quantity), 0.0, 1.0) if rule.get("by_quantity", false) else 1.0)
			level = SILENT if best <= 0.01 else level + linear_to_db(best)
		result[_name_of(rule)] = level
	return result


func _offset(rule: Dictionary) -> float:
	return float(_look.get("mix", {}).get(rule.get("category", ""), 0.0))


static func _name_of(rule: Dictionary) -> String:
	return String(rule.get("id", rule["groups"][0]))


## A reaction or a sounding act is heard when it is seen: it cuts off what sounds like
## something else. The other voices wait their turn and are dropped if there is none.
func _say(cue: Dictionary) -> void:
	var sounding := _clock < _voice_until
	var shown: bool = cue.kind == Resolver.REACTION or cue.kind == Resolver.ACT
	if shown:
		if sounding and _tone == cue.tone and (_kind == Resolver.REACTION or _kind == Resolver.ACT):
			return
		if cue.kind == Resolver.REACTION and _clock - float(_voiced_at.get(cue.tone, -1000.0)) < float(_look.get("repeat_gap", 6.0)):
			return
	elif sounding or _clock < _voice_free or (cue.kind == Resolver.QUIET and _clock < _quiet_free):
		return
	var long: bool = cue.get("big", false) and _clock - _long_at >= float(_look.get("weight", {}).get("long_gap", 45.0))
	# His own line comes first; its recorded sound when there is one, else the grunt.
	var line: Dictionary = {} if speech == null else speech.pick(cue.get("line", ""), float(cue.get("force", 0.5)))
	var stream: AudioStream = null if line.is_empty() else bank.clip(line.id)
	var group := ""
	if stream == null:
		group = bank.first(cue["long"] + cue.groups if long else cue.groups)
		if long and cue["long"].has(group):
			_long_at = _clock
		if group != "":
			stream = bank.stream(group, _pick(group))
	if stream == null and line.is_empty():
		# A voice that says something else must not stand in for the missing one.
		if shown and sounding and _tone != cue.tone:
			_voice.stop()
			_voice_until = 0.0
		return
	_tone = cue.tone
	_kind = cue.kind
	if shown:
		_voiced_at[cue.tone] = _clock
	# Without any sound the line still takes the time it takes to read.
	var length := 0.0
	if stream != null:
		_voice.stream = stream
		_voice.volume_db = cue.db
		_voice.play()
		length = stream.get_length()
	else:
		length = clampf(String(line.pt).length() * 0.07, 2.0, 6.0)
	_voice_until = _clock + length
	_voice_free = _clock + maxf(length, float(_look.get("voice_gap", 7.0)))
	if cue.kind == Resolver.QUIET:
		_quiet_free = _clock + float(_look.get("quiet", {}).get("gap", 30.0))
	spoken.append(group if group != "" or line.is_empty() else String(line.id))
	if not line.is_empty():
		said.emit(line)


func _play(groups: Array, point, db: float, pitch: float) -> void:
	var group: String = bank.first(groups)
	if group == "" or point == null:
		return
	for player in _placed:
		if player.playing:
			continue
		player.stream = bank.stream(group, _pick(group))
		player.position = Vector3(point.x, _plan.height_at(point) + 0.2, point.y)
		player.volume_db = db + _draw.randf_range(-2.0, 2.0)
		player.pitch_scale = 1.0 + _draw.randf_range(-pitch, pitch)
		player.play()
		return


## A number of the group, never the one just played.
func _pick(group: String) -> int:
	var size: int = bank.size_of(group)
	var number := _draw.randi_range(0, maxi(0, size - 1))
	if size > 1 and number == _last.get(group, -1):
		number = (number + 1) % size
	_last[group] = number
	return number


func _layer(rule: Dictionary) -> Dictionary:
	var layer := {"rule": rule, "points": PackedVector2Array(), "player": null, "level": SILENT}
	if rule.get("at", "") == "shore":
		var outline: PackedVector2Array = _plan.outline
		for index in outline.size():
			var from := outline[index]
			var to := outline[(index + 1) % outline.size()]
			for part in ceili(from.distance_to(to) / LAYER_SPACING):
				layer.points.append(from.lerp(to, part / float(ceili(from.distance_to(to) / LAYER_SPACING))))
	for patch in _plan.patches:
		if rule.get("patches", []).has(patch.ground):
			var bounds := Rect2(patch.points[0], Vector2.ZERO)
			for point in patch.points:
				bounds = bounds.expand(point)
			var x := bounds.position.x + LAYER_SPACING * 0.5
			while x < bounds.end.x:
				var y := bounds.position.y + LAYER_SPACING * 0.5
				while y < bounds.end.y:
					if Geometry2D.is_point_in_polygon(Vector2(x, y), patch.points):
						layer.points.append(Vector2(x, y))
					y += LAYER_SPACING
				x += LAYER_SPACING
	var placed: bool = not layer.points.is_empty() or rule.has("kind")
	var player
	if placed:
		player = _player3d("Ambience", float(_look["listener"].get("layer_max_distance", 70.0)), "layer_unit_size")
	else:
		player = AudioStreamPlayer.new()
		player.bus = &"Ambience"
		add_child(player)
	player.pitch_scale = float(rule.get("pitch", 1.0))
	layer.player = player
	return layer


func _sound_layer(layer: Dictionary, delta: float) -> void:
	var rule: Dictionary = layer.rule
	var player = layer.player
	var wanted: float = layer_levels(_view).get(_name_of(rule), SILENT) if not _view.is_empty() else SILENT
	layer.level = move_toward(layer.level, wanted, LAYER_FADE * delta)
	if layer.level <= SILENT:
		if player.playing:
			player.stop()
		return
	if player is AudioStreamPlayer3D:
		var points: PackedVector2Array = layer.points
		if rule.has("kind"):
			points = PackedVector2Array()
			for thing in _view.get("things", {}).values():
				if thing.kind == rule["kind"]:
					points.append(thing.at)
		if not points.is_empty():
			var places := PackedVector3Array()
			for point in points:
				places.append(Vector3(point.x, _plan.height_at(point), point.y))
			player.position = emitter_for(places, _ears.position)
	player.volume_db = layer.level
	if not player.playing and not player.stream_paused:
		var group: String = bank.first(rule["groups"])
		if group == "":
			return
		player.stream = bank.stream(group, _draw.randi_range(0, 7), true)
		player.play(_draw.randf() * player.stream.get_length())


## While time stands still so do acts and voice; the ambience goes on, lower.
func _pause(value: bool) -> void:
	if value == _paused:
		return
	_paused = value
	for player in _placed:
		player.stream_paused = value
	_voice.stream_paused = value
	for held in _occasional:
		held.player.stream_paused = value
	_apply()


func _apply() -> void:
	var game := AudioServer.get_bus_index(&"Game")
	AudioServer.set_bus_mute(game, muted or volume <= 0.0)
	AudioServer.set_bus_volume_db(game, linear_to_db(maxf(volume, 0.001)) + float(_look.get("mix", {}).get("master", 0.0)))
	for bus in _look.get("buses", {}):
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var share := float(levels.get(bus, 1.0))
		var held := float(_look.get("paused_ambience_db", -8.0)) if _paused and bus == "Ambience" else 0.0
		AudioServer.set_bus_mute(index, share <= 0.0)
		AudioServer.set_bus_volume_db(index, float(_look["buses"][bus]) + linear_to_db(maxf(share, 0.001)) + held)


func _keep() -> void:
	var saved := ConfigFile.new()
	saved.set_value("sound", "muted", muted)
	saved.set_value("sound", "volume", volume)
	for bus in levels:
		saved.set_value("sound", bus, levels[bus])
	saved.save(SETTINGS)


func _bus(name: String, into: String, db: float) -> void:
	var index := AudioServer.get_bus_index(name)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, name)
		AudioServer.set_bus_send(index, into)
	AudioServer.set_bus_volume_db(index, db)


func _player3d(bus: String, reach: float, size_key := "unit_size") -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = StringName(bus)
	player.unit_size = float(_look["listener"].get(size_key, 5.0))
	# Near things are not louder than their level says, and far ones are not muffled:
	# the distance filter changed their timbre with every move of the camera.
	player.max_db = 0.0
	player.attenuation_filter_cutoff_hz = 20500.0
	player.max_distance = reach
	player.panning_strength = 0.7
	add_child(player)
	return player
