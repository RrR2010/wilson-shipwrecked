extends SceneTree

## The skinned figure without a renderer: its file names only clips the model has, a
## contact lands on the commit, moods and hurry follow the feelings and needs, the
## feet keep to the ground covered, and the first scene uses it.

const Figure = preload("res://src/infrastructure/presentation/wilson/wilson_figure.gd")
const Cues = preload("res://src/infrastructure/presentation/wilson/wilson_cues.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const LOOK := "res://content/wilson_look.json"
const SCENE := "res://scenes/first_island.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	await _run()
	if _failures.is_empty():
		print("PASS wilson_figure_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL wilson_figure_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var figure = Figure.make(LOOK)
	_expect(figure != null, "the model is there")
	if figure == null:
		return
	root.add_child(figure)
	_the_file_names_clips_the_model_has(figure)
	_loops_are_set_on_import(figure)
	_contact_lands_on_the_commit(figure)
	_an_act_is_timed_by_the_views()
	_moods_and_hurry(figure)
	_feet_keep_to_the_ground_covered(figure)
	_an_unknown_act_still_shows(figure)
	_holders_follow_the_body(figure)
	_the_face_shows_the_feeling(figure)
	_every_face_can_be_worn(figure)
	_he_sleeps_cries_and_blinks(figure)
	_the_arm_reaches(figure)
	figure.free()
	_expect(Figure.make("res://content/no_such_look.json") == null, "without its file there is no figure")
	await _the_scene_uses_it()


func _the_file_names_clips_the_model_has(figure) -> void:
	var look: Dictionary = figure.cues.look
	var named: Array = []
	for group in ["acts", "moments", "events", "poses"]:
		for entry in look[group].values():
			named.append_array(entry.get("chain", [entry.get("clip")]))
	named.append_array(look["gait"]["walk"].values())
	named.append_array(look["idle"].values())
	named.append_array([look["gait"]["run"], look["gait"]["carry"], look["unmapped_act"]["clip"]])
	for clip in named:
		_expect(figure.body.has(clip), "the model has the clip %s" % clip)
	for entry in look["acts"].values():
		if entry.has("contact"):
			_expect(entry["contact"] < figure.body.lengths[entry["clip"]], "%s: the contact is inside the clip" % entry["clip"])
	var pack: Dictionary = ContentPackLoader.read("res://content/first_island.json")
	for action in pack.actions:
		var timed: bool = pack.resolutions.any(func(resolution): return resolution.action == action.id)
		if timed and action.id not in ["chase", "set_out", "snatch"]:
			_expect(look["acts"].has(action.id), "the act %s has a clip of its own" % action.id)
	for emotion in pack.emotions:
		_expect(look["moments"].has(emotion.id), "%s shows as a moment" % emotion.id)
		_expect(look["faces"].has(emotion.id), "%s has a face" % emotion.id)


func _loops_are_set_on_import(figure) -> void:
	var model: Node = load(figure.cues.look["model"]).instantiate()
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in ["idle_neutral", "idle_happy", "idle_low", "walk_neutral", "walk_happy", "walk_low", "walk_carry", "run", "sit_idle", "sleep", "balance_on_head", "dance"]:
		_expect(player.get_animation(clip).loop_mode == Animation.LOOP_LINEAR, "%s loops" % clip)
	_expect(player.get_animation("take").loop_mode == Animation.LOOP_NONE, "take does not loop")
	model.free()


func _contact_lands_on_the_commit(figure) -> void:
	var lengths: Dictionary = figure.body.lengths
	for act in figure.cues.look["acts"]:
		var entry: Dictionary = figure.cues.of_act(act)
		if not entry.has("contact"):
			continue
		for timing in [[1.0, 0.5], [4.8, 0.64], [0.5, 0.25]]:
			var found := Cues.clip_at(entry, lengths, timing[0] * timing[1], timing[0], timing[1])
			_expect(is_equal_approx(found[1], entry["contact"]), "%s: contact at the commit" % act)
			_expect(is_equal_approx(Cues.clip_at(entry, lengths, timing[0], timing[0], timing[1])[1], lengths[entry["clip"]]), "%s: the clip ends with the act" % act)
	var rest: Dictionary = figure.cues.of_act("sleep")
	_expect(Cues.clip_at(rest, lengths, 0.2)[0] == "sit_down" and Cues.clip_at(rest, lengths, 2.0)[0] == "lie_down"
			and Cues.clip_at(rest, lengths, 4.5)[0] == "sleep", "he sits, lies and sleeps in turn")


func _an_act_is_timed_by_the_views() -> void:
	var idle := {"doing": {}}
	var early := {"doing": {"act": "take", "target": "a", "elapsed": 0.5, "duration": 1.0, "commit": 0.5}}
	_expect(is_equal_approx(Cues.act_at(idle, early, 0.2).elapsed, 0.2), "an act that began within the step is seen from its start")
	_expect(is_equal_approx(Cues.act_at(early, idle, 0.2).elapsed, 0.7), "one under way goes on between views")
	_expect(is_equal_approx(Cues.act_at(early, early, 0.5).elapsed, 0.5), "and stands at its view's time")
	_expect(Cues.act_at(idle, idle, 0.2).is_empty(), "no act, none shown")


func _moods_and_hurry(figure) -> void:
	var cues = figure.cues
	var calm := {"affect": {}, "needs": {"stimulation": 0.0}, "things": {}, "doing": {}}
	_expect(cues.mood(calm).neutral == 1.0 and not cues.urgent(calm), "nothing felt is neutral and calm")
	_expect(cues.mood(calm.merged({"affect": {"joy": 0.9}}, true)).happy == 1.0, "joy is happy")
	_expect(cues.mood(calm.merged({"needs": {"stimulation": 0.95}}, true)).low > 0.8, "boredom bows him")
	_expect(cues.urgent(calm.merged({"hurried": true}, true)), "he looks hurried when the simulation says so")
	var rise: Dictionary = figure.cues.look["moments"]["get_up"]
	_expect(rise["clip"] == "get_up" and is_equal_approx(figure.body.lengths["get_up"], 3.5), "getting up has a clip as long as it takes")
	var played := {}
	for turn in 40:
		played[cues.varied("eat", turn)] = true
	_expect(played.size() == 2 and cues.varied("kick", 3) == "kick", "a clip with variations takes turns with them")
	for clip in cues.look["variations"]:
		for other in cues.look["variations"][clip]:
			_expect(figure.body.has(other) and is_equal_approx(figure.body.lengths[other], figure.body.lengths[clip]), "%s lasts as long as %s" % [other, clip])
	for view in [calm, calm.merged({"affect": {"joy": 0.3, "sadness": 0.2}}, true)]:
		var weights: Dictionary = cues.mood(view)
		_expect(is_equal_approx(weights.neutral + weights.happy + weights.low, 1.0), "mood weights sum to 1")


## A walk clip covers its own speed, so it is played at the rate of the ground covered:
## two footfalls per cycle, a cycle per walk_speed x length metres.
func _feet_keep_to_the_ground_covered(figure) -> void:
	var view := {"seconds": 1.0, "affect": {}, "needs": {}, "things": {}, "doing": {}, "moment": {}, "events": []}
	figure.cue(view, view, 0.0)
	var gait: Dictionary = figure.cues.look["gait"]
	var stride: float = float(gait["walk_speed"]) * figure.body.lengths[gait["walk"]["neutral"]]
	var before: int = figure.footfalls
	for step in 1000:
		figure.show_as(&"stand", Vector2(0, 1), 3.0, 0.01)
	var expected := roundi(30.0 / stride * 2.0)
	_expect(absi(figure.footfalls - before - expected) <= 1, "footfalls follow the ground: %d for %d" % [figure.footfalls - before, expected])
	_expect(figure.playing == "gait:walk", "calm, he walks")
	var hurried := view.merged({"affect": {"fear": 0.8}, "hurried": true}, true)
	figure.cue(hurried, hurried, 0.0)
	figure.show_as(&"stand", Vector2(0, 1), 3.0, 0.01)
	_expect(figure.playing == "gait:run", "frightened, he runs")
	var laden := view.merged({"things": {"a": {"shows": Cues.RunView.HAND}}}, true)
	figure.cue(laden, laden, 0.0)
	figure.show_as(&"stand", Vector2(0, 1), 3.0, 0.01)
	_expect(figure.playing == "gait:carry", "with something in hand, he carries it")


func _an_unknown_act_still_shows(figure) -> void:
	var view := {"seconds": 2.0, "affect": {}, "needs": {}, "things": {}, "moment": {}, "events": [],
		"doing": {"act": "no_such_act", "target": "", "elapsed": 0.5, "duration": 1.0, "commit": 0.5}}
	figure.cue(view, view, 0.0)
	figure.show_as(&"use", Vector2.ZERO, 0.0, 0.02)
	_expect(figure.parts[0][0] == figure.cues.look["unmapped_act"]["clip"], "an act the file does not know shows the plain one")


func _holders_follow_the_body(figure) -> void:
	var view := {"seconds": 3.0, "affect": {}, "needs": {}, "things": {}, "doing": {}, "moment": {}, "events": []}
	figure.cue(view, view, 0.0)
	# Some variations bring a hand across to the other side.
	var variations: Dictionary = figure.cues.look["variations"]
	figure.cues.look["variations"] = {}
	for step in 60:
		figure.show_as(&"stand", Vector2.ZERO, 0.0, 0.05)
	figure.cues.look["variations"] = variations
	_expect(figure.head_top.position.y > 1.6 and figure.head_top.position.y < 1.9, "head_top is on his head: %s" % figure.head_top.position)
	_expect(figure.hands[0].position.x < 0.0 and figure.hands[1].position.x > 0.0, "the first hand is his right")
	var standing: float = figure.head_top.position.y
	for step in 120:
		figure.show_as(&"lie", Vector2.ZERO, 0.0, 0.05)
	_expect(figure.head_top.position.y < standing - 1.0, "and goes down with it when he lies")


func _the_face_shows_the_feeling(figure) -> void:
	var view := {"seconds": 4.0, "affect": {"joy": 0.9}, "needs": {}, "things": {}, "doing": {}, "moment": {}, "events": []}
	figure.cue(view, view, 0.0)
	for step in 40:
		figure.show_as(&"stand", Vector2.ZERO, 0.0, 0.05)
	_expect(figure.body.shape("mouth_smile") > 0.8, "joy smiles")
	view = view.merged({"affect": {"sadness": 0.9}}, true)
	figure.cue(view, view, 0.0)
	for step in 40:
		figure.show_as(&"stand", Vector2.ZERO, 0.0, 0.05)
	_expect(figure.body.shape("mouth_frown") > 0.6 and figure.body.shape("mouth_smile") < 0.1, "sadness does not")


func _every_face_can_be_worn(figure) -> void:
	var look: Dictionary = figure.cues.look
	for name in look["faces"]:
		for key in look["faces"][name]:
			_expect(key in ["brow_lift", "brow_tilt"] or figure.body._body.find_blend_shape_by_name(key) >= 0,
					"the face %s asks for %s, which the model lacks" % [name, key])
	var named: Array = look["clip_faces"].values()
	named.append_array(look["need_faces"].values().map(func(rule): return rule["face"]))
	for group in ["acts", "events", "poses"]:
		named.append_array(look[group].values().filter(func(entry): return entry.has("face")).map(func(entry): return entry["face"]))
	named.append_array(look["flourish"]["happy"] + look["flourish"]["neutral"])
	for name in named:
		_expect(look["faces"].has(name), "there is a face %s" % name)


func _he_sleeps_cries_and_blinks(figure) -> void:
	var cues = figure.cues
	var view := {"seconds": 9.0, "affect": {"sadness": 0.9}, "needs": {}, "things": {}, "doing": {}, "moment": {}, "events": []}
	_expect(cues.face(view, "").get("tear", 0.0) == 1.0, "great sadness cries")
	_expect(cues.face(view, "", {}, "sleep").get("blink_l", 0.0) == 1.0, "asleep the eyes are shut")
	view = view.merged({"affect": {}}, true)
	figure.cue(view, view, 0.0)
	var shut := 0.0
	var open := 1.0
	for step in 300:
		figure.show_as(&"stand", Vector2.ZERO, 0.0, 0.03)
		if step > 60:
			shut = maxf(shut, figure.body.shape("blink_l"))
			open = minf(open, figure.body.shape("blink_l"))
	_expect(shut > 0.8 and open < 0.1, "he blinks and looks again")


func _the_arm_reaches(figure) -> void:
	var body = figure.body
	body.apply(body.sample([["take", 0.5, 1.0]]))
	var grip: Vector3 = figure._grips[0].at
	# Toward the shoulder, so that it is surely within the arm's length.
	var near: Vector3 = (body.bone_at("RightHand") * grip).lerp(body.bone_at("RightArm").origin, 0.25) + Vector3(0.08, 0.0, 0.0)
	var far_before: float = (body.bone_at("RightHand") * grip).distance_to(near)
	body.reach("RightArm", "RightForeArm", "RightHand", grip, near, 1.0)
	var far_after: float = (body.bone_at("RightHand") * grip).distance_to(near)
	_expect(far_after < 0.02, "the hand goes to what is in reach: %.3f from %.3f" % [far_after, far_before])


func _the_scene_uses_it() -> void:
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	_expect(scene.figure.get_script() == Figure, "the scene shows the model")
	var acted := {}
	for index in 400:
		scene.step_now()
		if scene.figure.playing.begins_with("act:") or scene.figure.playing.begins_with("gait:"):
			acted[scene.figure.playing.get_slice(":", 0)] = true
		scene._draw_between(0.5, 0.05)
		if scene.figure.playing.begins_with("gait:"):
			acted["gait"] = true
		# Seen both: the rest of the run would prove nothing more.
		if acted.has("gait") and acted.has("act"):
			break
	_expect(acted.has("gait") and acted.has("act"), "he is seen walking and acting: %s" % [acted.keys()])
	scene.settle()
	scene.free()
	var solids = load(SCENE).instantiate()
	solids.figure_path = ""
	root.add_child(solids)
	await process_frame
	solids.set_process(false)
	_expect(solids.figure.get_script() != Figure and solids.figure != null, "the plain figure can still be chosen")
	solids.step_now()
	solids.settle()
	solids.free()


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
