extends SceneTree

## The speech service: every line can be asked for, a missing name says nothing, the
## routes point at lines there are, and the sound stage says a line with or without
## its recorded sound.

const Speech = preload("res://src/infrastructure/presentation/speech/speech_lines.gd")
const Stage = preload("res://src/infrastructure/presentation/sound/sound_stage.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")

var _failures: Array[String] = []
var _completed := false


func _initialize() -> void:
	await _run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	for failure in _failures:
		push_error(failure)
	print("PASS speech_test" if _failures.is_empty() else "FAIL speech_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _run() -> void:
	await process_frame
	var speech = Speech.read("res://content/wilson_speech.json")
	# 1) The catalogue and the routes.
	_expect(speech.keys().size() >= 40, "the catalogue is read: %d keys" % speech.keys().size())
	for act in speech.routes["acts"]:
		_expect(speech.key_of_act(act) != "", "the act %s has lines" % act)
	for event in speech.routes["events"]:
		_expect(speech.key_of_event(event) != "", "the event %s has lines" % event)
	# 2) Asking for lines: by grade, by alias, never the same twice in a row, quiet when missing.
	_expect(speech.pick("joy", 0.1).grade == 1 and speech.pick("joy", 0.5).grade == 2 and speech.pick("joy", 0.9).grade == 3, "the grade follows the strength")
	_expect(speech.pick("confusion").key == "confused", "an alias finds its lines")
	_expect(speech.pick("no_such_feeling").is_empty() and speech.pick("").is_empty(), "a name without lines says nothing")
	var first: String = speech.pick("shake").id
	_expect(speech.pick("shake").id != first, "not the same line twice in a row")
	_expect(Speech.read("res://content/none.json").keys().is_empty(), "without the files the service is empty")
	# The idle moments: rules by hour, need and feeling, and no line left without a way to be heard.
	var reached: Array = ["thinking"] + speech.routes["acts"].values() + speech.routes["events"].values()
	for rule in speech.routes["idle"]["rules"]:
		reached.append_array(rule["keys"])
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/sound_look.json"))
	reached.append_array(look["reactions"].keys().map(func(name): return speech.key_of(name)))
	var unheard: Array = speech.keys().filter(func(key): return not reached.has(key))
	_expect(unheard.is_empty(), "every key can come up: %s" % [unheard])
	_expect(speech.idle_of({"needs": {&"energy": 0.9}, "daylight": &"day"}).name == "yawn", "a tired idle moment yawns")
	_expect(speech.idle_of({"needs": {&"stimulation": 0.7}}).name == "bored", "a dull one is bored")
	_expect(speech.idle_of({"affect": {"sadness": 0.6}}).name == "low", "a sad one is low")
	_expect(speech.idle_of({"daylight": &"night"}).name in ["yawn", "suspicious", "neutral"], "night has its own")
	# 3) The stage, with no recorded sound at all: the line is still said, in words.
	var stage = Stage.new()
	root.add_child(stage)
	stage.build(look, "", GroundPlan.read("res://content/first_island_ground.json"), func(_point: Vector2) -> String: return "sand")
	var heard: Array = []
	stage.said.connect(func(line: Dictionary): heard.append(line))
	_expect(not stage.say("joy"), "without a service nothing is said")
	stage.speech = speech
	_expect(stage.say("joy", 0.9) and heard.size() == 1 and heard[0].key == "joy" and heard[0].grade == 3, "another system has him speak")
	_expect(not stage.say("fear"), "not while he is still speaking")
	stage.advance(20.0, 1.0, Vector3.ZERO, 10.0, 0.0)
	var calm := {"at": Vector2.ZERO, "weather": "clear", "daylight": "day", "things": {}, "events": [], "moment": {}}
	stage.hear(calm, calm.merged({"moment": {"kind": "fear", "target": ""}}, true))
	stage.advance(0.1, 1.0, Vector3.ZERO, 10.0, 0.0)
	_expect(heard.size() == 2 and heard[1].key == "fear", "a feeling shown is put into words: %s" % [heard])
	# Standing still long enough, he thinks of something on his own.
	speech.routes["idle"]["chance"] = 1.0
	stage.hear(calm, calm)
	stage.advance(30.0, 1.0, Vector3.ZERO, 10.0, 0.0)
	_expect(heard.size() == 3, "an idle moment is put into words: %s" % [heard])
	stage.advance(5.0, 1.0, Vector3.ZERO, 10.0, 0.0)
	_expect(heard.size() == 3, "and not again at once")
	stage.queue_free()
	_completed = true


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
