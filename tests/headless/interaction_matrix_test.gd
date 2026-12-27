extends "res://tests/headless/support/composition_case.gd"

## The page of what every act does to every thing: a thing that comes by data alone gets
## its answers, each flag catches its own mistake, and in the pack that is played no
## flag may count more than it did (tests/architecture/interaction_flags.json).

const InteractionMatrix = preload("res://src/domain/composition/interaction_matrix.gd")

const PACK := "res://content/first_island.json"
const BASELINE := "res://tests/architecture/interaction_flags.json"

var _pack: Dictionary
var _words: Dictionary


func _run() -> void:
	_pack = ContentPackLoader.read(PACK)
	_words = JSON.parse_string(FileAccess.get_file_as_string("res://content/words_pt.json"))["results"]
	_counts_only_shrink()
	_a_new_thing_gets_its_answers()
	_each_flag_catches_its_mistake()
	_completed = true


func _matrix(pack: Dictionary) -> Dictionary:
	var content = load_pack(pack)
	expect(content.ok, "the pack loads: %s %s" % [content.code, content.diagnostics])
	return InteractionMatrix.of(content.value, _words) if content.ok else {"things": [], "acts": [], "flags": {}}


func _counts_only_shrink() -> void:
	var known: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	var data := _matrix(_pack)
	for flag in InteractionMatrix.FLAGS:
		var found: Array = data.flags.get(flag, [])
		expect(found.size() <= int(known[flag]), "%s: %d, no more than %d: %s" % [flag, found.size(), known[flag], found])
		expect(found.size() >= int(known[flag]), "%s fell to %d: lower it in %s" % [flag, found.size(), BASELINE])


func _a_new_thing_gets_its_answers() -> void:
	var pack: Dictionary = _pack.duplicate(true)
	pack["entities"].append(thing("odd_bell", "bowl", "iron", "S"))
	pack["entities"].append(thing("razor", "shard", "flint", "S"))
	var answers := {}
	for one in _matrix(pack).things:
		answers[one.id] = one.answers.map(func(answer): return "%s:%s" % [answer.act, answer.rule])
	expect(answers.get("odd_bell", []).any(func(one): return one.begins_with("shake:hollow_metal_rings")), "a new metal bowl rings: %s" % [answers.get("odd_bell")])
	expect(answers.get("razor", []).any(func(one): return one.begins_with("lick:sharp_things_cut")), "a new flint edge cuts: %s" % [answers.get("razor")])
	expect(not answers.get("razor", []).any(func(one): return one.contains("rings")), "and does not ring")


func _each_flag_catches_its_mistake() -> void:
	var pack: Dictionary = _pack.duplicate(true)
	pack["entities"].append(thing("nothing_much", "tuft", "fiber", "S"))
	pack["entities"].append({"id": "false_fruit", "parts": [{"role": "body", "form": "sphere", "material": "leather", "size": "S"}], "capabilities": ["edible"]})
	pack["events"].append({"id": "hummed", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]})
	pack["events"].append({"id": "prodded", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "prod", "strength": 1.0, "to": "target"}]})
	for act in [["hum", "hummed"], ["prod", "prodded"]]:
		pack["actions"].append({"id": act[0], "roles": ["actor", "target"], "requirements": {"kind": "all_of"}})
		pack["resolutions"].append({"id": "%s_default" % act[0], "action": act[0], "duration": 1.0, "commit_fraction": 0.5, "event": act[1], "effects": []})
	pack["composition"]["stimuli"] = pack["composition"].get("stimuli", []) + [{"id": "prod", "channel": "contact", "unit": "once"}]
	pack["composition"]["rules"] = pack["composition"].get("rules", []) + [
		{"id": "same_for_all", "stimulus": "prod", "receiver": {"size": {"min": "S"}}, "wilson": [{"effect": "hurt", "amount": 0.0001}]},
		{"id": "never", "stimulus": "prod", "receiver": {"form": {"id": "net"}, "material": {"id": "feather"}, "size": "L"}, "wilson": [{"effect": "startle", "amount": 0.5}]}]
	var flags: Dictionary = _matrix(pack).flags
	for wanted in [["silent_act", "hum"], ["flat_act", "prod"], ["poor_thing", "nothing_much"], ["dead_rule", "never"], ["no_words", "hummed"],
			["unfelt_effect", "same_for_all"], ["empty_food", "false_fruit"], ["untouched_trait", "material.rusts"]]:
		expect(flags.get(wanted[0], []).has(wanted[1]), "%s catches %s: %s" % [wanted[0], wanted[1], flags.get(wanted[0])])
