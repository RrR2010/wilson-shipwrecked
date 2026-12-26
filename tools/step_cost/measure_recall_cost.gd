extends SceneTree

## What recall costs in milliseconds, at its worst: a full store of memories and as
## many things to compare as a step takes. Read by a person; tests count work instead.
##   <godot> --headless --path . --script tools/step_cost/measure_recall_cost.gd -- <pack.json>

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const EpisodeCandidate = preload("res://src/domain/cognition/episode_candidate.gd")
const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")
const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")

const PROFILES := "res://content/wilson_profiles.json"
const WARM_UP := 40
const ROUNDS := 300
const MEMORIES := 64
const COMPARED := 4


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Usage: -- <content pack path>")
		quit(1)
		return
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	var rig = ExperienceRig.new()
	if not content.ok or not layout.ok or rig.start(content.value, layout.value, 1, content.value.get_wilson_profile_definition(&"explorer"), {}) != "":
		push_error("The pack does not run")
		quit(1)
		return
	for index in WARM_UP:
		rig.step()
	var things: Array = rig.believed().known_subjects()
	var likeness := ThingLikeness.new(content.value)
	var episodes = rig.owners.episodes
	for index in MEMORIES:
		var subject = things[index % things.size()]
		var memory = EpisodeMemory.of(&"longing", &"long_ago", 0.8, 0.0, likeness.signature(subject, rig.believed()), 0.0)
		episodes.remember(EpisodeCandidate.new(EpistemicClaim.event_claim(subject, DomainId.event_definition(&"long_ago"), &"target"), 0.8, StringName("m%d" % index), &"memory"), memory)
	var nothing := PerceptionResult.new()
	var took: Array = []
	for index in ROUNDS:
		for turn in COMPARED:
			episodes.notice(things[(index * COMPARED + turn) % things.size()])
		var started := Time.get_ticks_usec()
		rig.composition.memory.settle(nothing, [], [], 0.0)
		took.append((Time.get_ticks_usec() - started) / 1000.0)
	took.sort()
	print("%d memories, %d things compared: median %.3f ms, 95%% %.3f ms, worst %.3f ms" % [
		episodes.memories().size(), COMPARED, took[ROUNDS / 2], took[int(ROUNDS * 0.95)], took.back()])
	var started := Time.get_ticks_usec()
	for index in ROUNDS:
		rig.composition.memory.settle(nothing, [], [], 0.0)
	print("nothing new in sight: %.4f ms" % ((Time.get_ticks_usec() - started) / 1000.0 / ROUNDS))
	started = Time.get_ticks_usec()
	for index in ROUNDS:
		rig.composition.thoughts.update(nothing, null, [], null, 0.0)
	print("the thought: %.4f ms" % ((Time.get_ticks_usec() - started) / 1000.0 / ROUNDS))
	# The first round after so long blurs them all; the others settle one each.
	episodes.advance(4000.0)
	rig.composition.memory.settle(nothing, [], [], 10.0)
	took = []
	for index in MEMORIES / 2:
		started = Time.get_ticks_usec()
		rig.composition.memory.settle(nothing, [], [], 10.0)
		took.append((Time.get_ticks_usec() - started) / 1000.0)
	took.sort()
	print("looking memories over, one settling to its last detail: median %.3f ms, worst %.3f ms" % [took[took.size() / 2], took.back()])
	quit(0)
