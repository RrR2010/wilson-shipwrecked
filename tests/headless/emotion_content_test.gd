extends "res://tests/headless/support/emotion_case.gd"

## Emotions, responses and weakening are content in a closed vocabulary, checked at load.


func _run() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(_pack())
	_expect(loaded.ok, "the island loads: %s" % [loaded.diagnostics])
	if loaded.ok:
		_expect_equal(loaded.value.emotion_definitions().map(func(e): return String(e.id)), ["anger", "fear", "frustration", "joy", "longing"], "emotions in stable order")
	_rejected(func(pack): pack.emotions[0].erase("fade_seconds"), "an emotion without a fade")
	_rejected(func(pack): pack.emotions[0].fade_seconds = 0.0, "a fade that never fades")
	_rejected(func(pack): pack.emotions[0].appraisals[0].appraisal = "bad_mood", "an unknown appraisal")
	_rejected(func(pack): pack.emotions[0].responses[0].response = "sulk", "an unknown response")
	_rejected(func(pack): pack.emotions[1].appraisals[1].events = ["no_such_event"], "an unknown event")
	_rejected(func(pack): pack.emotions[0].appraisals[0].intensity = 1.5, "an intensity above 1")
	_rejected(func(pack): pack.actions[9].responses = ["sulk"], "an action answering an unknown response")
	_rejected(func(pack): pack.weakenings[0].amount = 1.0, "a weakening that takes everything")
	_rejected(func(pack): pack.weakenings[1].need = "joy", "a weakening by an unknown need")
	_completed = true


func _rejected(change: Callable, label: String) -> void:
	var pack := _pack()
	change.call(pack)
	_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "rejected: %s" % label)
