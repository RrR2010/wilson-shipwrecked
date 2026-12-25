extends RefCounted

## Runs the decision map: plans points (one variable at a time, pairs, seeded
## random samples), asks the real candidate sources and DecisionCore about each
## state and writes the data. It reads exact probabilities; it draws nothing, tunes
## nothing and passes no time.

const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionCoreRouter = preload("res://src/application/simulation/decision_core_router.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const SiteProjectCandidateSource = preload("res://src/domain/projects/site_project_candidate_source.gd")
const ProjectIdeaService = preload("res://src/domain/projects/project_idea_service.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const SuggestedWorthSource = preload("res://src/domain/player/suggested_worth_source.gd")
const PlayerRunState = preload("res://src/domain/player/player_run_state.gd")
const PlayerSuggestion = preload("res://src/domain/player/player_suggestion.gd")
const MapState = preload("res://tools/decision_map/map_state.gd")
const MapReport = preload("res://tools/decision_map/map_report.gd")


## Candidates already generated, offered again to the suggestion wrapper.
class Offered:
	extends RefCounted
	var candidates: Array

	func _init(p_candidates: Array) -> void:
		candidates = p_candidates

	func generate(_perception_result = null) -> Array:
		return candidates


class Point:
	extends RefCounted
	var id: int
	var layer: String
	## The axis a sweep point varies, or "a+b" for a pair, or the sample number.
	var varied: String
	var history: Dictionary
	var profile: StringName
	## axis id -> value
	var values: Dictionary
	## choice label -> {p, offered, open, worth, rung}
	var choices: Dictionary = {}
	var focus: float
	var reach: float
	var switch_share: float
	var switch_to: Dictionary = {}


var config: Dictionary
var states = MapState.new()
var points: Array = []
var log_every := 0
var _axes := {}


## Writes points.csv, choices.csv, acts.csv and summary.md into `directory`.
## Returns "" or why it could not.
func run(p_config: Dictionary, directory: String) -> String:
	var failure := prepare(p_config)
	if failure.is_empty():
		failure = evaluate_share(0, 1)
	return failure if not failure.is_empty() else write(directory)


## Loads the pack and plans the points. Returns "" or why it could not.
func prepare(p_config: Dictionary) -> String:
	config = p_config
	var failure: String = states.load_pack(config)
	if not failure.is_empty():
		return failure
	for axis in config["axes"]:
		_axes[axis["id"]] = axis
	_plan()
	return ""


## Evaluates every `shards`th point, starting at `shard`.
func evaluate_share(shard: int, shards: int) -> String:
	var started := Time.get_ticks_msec()
	var done := 0
	for index in range(shard, points.size(), shards):
		var failure := _evaluate(points[index])
		if not failure.is_empty():
			return "point %d: %s" % [points[index].id, failure]
		done += 1
		if log_every > 0 and done % log_every == 0:
			print("shard %d: %d points, %.0f s" % [shard, done, (Time.get_ticks_msec() - started) / 1000.0])
	return ""


## The results of one share, for another process to take in.
func save_share(path: String, shard: int, shards: int) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var results: Array = []
	for index in range(shard, points.size(), shards):
		var point = points[index]
		results.append([point.id, point.choices, point.focus, point.reach, point.switch_share, point.switch_to])
	file.store_var(results)
	return true


func load_share(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	for result in file.get_var():
		var point = points[result[0]]
		point.choices = result[1]
		point.focus = result[2]
		point.reach = result[3]
		point.switch_share = result[4]
		point.switch_to = result[5]
	return true


func write(directory: String) -> String:
	if points.any(func(point): return point.choices.is_empty()):
		return "not every point was evaluated"
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return "cannot create %s" % directory
	return MapReport.new().write(self, directory)


func axis_ids() -> Array:
	return config["axes"].map(func(axis): return axis["id"])


func _plan() -> void:
	var layers: Array = config["layers"]
	var profiles: Array = config["profiles"]
	if layers.has("sweep"):
		for axis in config["axes"]:
			for history in config["histories"]:
				for profile in profiles:
					for value in axis["values"]:
						_add("sweep", axis["id"], history, profile, {axis["id"]: value})
	if layers.has("pair"):
		for pair in config["pairs"]:
			var first: Dictionary = _axes[pair[0]]
			var second: Dictionary = _axes[pair[1]]
			for history in config["histories"]:
				for profile in profiles:
					for left in first.get("coarse", first["values"]):
						for right in second.get("coarse", second["values"]):
							_add("pair", "%s+%s" % pair, history, profile, {pair[0]: left, pair[1]: right})
	if layers.has("random"):
		var seed_value := int(config["random"]["seed"])
		var histories: Array = config["histories"]
		for sample in range(int(config["random"]["samples"])):
			var values := {}
			for axis in config["axes"]:
				if not axis.get("random", false):
					continue
				var draw := RunRandomState.keyed_unit(seed_value, sample, axis["id"])
				if axis.get("continuous", false):
					values[axis["id"]] = snappedf(draw, 0.01)
				else:
					values[axis["id"]] = axis["values"][int(draw * axis["values"].size())]
			var history: Dictionary = histories[int(RunRandomState.keyed_unit(seed_value, sample, "history") * histories.size())]
			for profile in profiles:
				_add("random", str(sample), history, profile, values)


func _add(layer: String, varied: String, history: Dictionary, profile: String, values: Dictionary) -> void:
	var point := Point.new()
	point.id = points.size()
	point.layer = layer
	point.varied = varied
	point.history = history
	point.profile = StringName(profile)
	point.values = _effective(history, StringName(profile), values)
	points.append(point)


## Every axis's value at a point: the point's own, else the history's or the
## baseline's, else the profile's trait.
func _effective(history: Dictionary, profile: StringName, values: Dictionary) -> Dictionary:
	var baseline: Dictionary = config["baseline"]
	var authored = states.content.get_wilson_profile_definition(profile).create_traits().to_record()
	var result := {}
	for axis in config["axes"]:
		var name: String = axis.get("name", axis["id"])
		var value
		match axis["kind"]:
			"need":
				value = baseline["needs"][name]
			"trait":
				value = authored[name]
			"emotion":
				value = 0.0
				for held in history.get("emotions", []):
					if _same_emotion(held, axis):
						value = held["intensity"]
			"suggestion":
				value = ""
			_:
				value = history.get(name, baseline[name])
		result[axis["id"]] = values.get(axis["id"], value)
	return result


func _same_emotion(held: Dictionary, axis: Dictionary) -> bool:
	return held["emotion"] == axis["emotion"] and held.get("subject", "") == axis.get("subject", "") \
			and held.get("kind", "") == axis.get("kind_about", "")


func _state_of(point: Point) -> Dictionary:
	var baseline: Dictionary = config["baseline"]
	var state := {
		"history": point.history, "profile": point.profile, "needs": baseline["needs"].duplicate(), "traits": {},
		"vitality": point.history.get("vitality", baseline["vitality"]),
		"monotony": point.history.get("monotony", baseline["monotony"]),
		"weather": baseline["weather"], "daylight": baseline["daylight"], "emotions": [], "suggestion": "",
	}
	var held: Array = point.history.get("emotions", []).duplicate()
	for axis_id in point.values:
		var axis: Dictionary = _axes[axis_id]
		var name: String = axis.get("name", axis_id)
		var value = point.values[axis_id]
		match axis["kind"]:
			"need":
				state.needs[name] = value
			"trait":
				state.traits[name] = value
			"emotion":
				held = held.filter(func(other): return not _same_emotion(other, axis))
				if value > 0.0:
					var felt := {"emotion": axis["emotion"], "appraisal": axis["appraisal"], "intensity": value,
						"action": axis.get("action", ""), "harm": axis.get("harm", 0.0)}
					if axis.has("subject"):
						felt["subject"] = axis["subject"]
					else:
						felt["kind"] = axis["kind_about"]
					held.append(felt)
			_:
				state[name] = value
	state.emotions = held
	return state


func _evaluate(point: Point) -> String:
	var state := _state_of(point)
	var built: Dictionary = states.build(state)
	if built.has("failure"):
		return built.failure
	var owners = built.owners
	var runtime = built.runtime
	var traits = built.traits
	var content = states.content
	var hands = MapState.Hands.new(runtime.world_query)
	var believed = BelievedWorld.new(owners.beliefs)
	# The map's own counter: the run's is left alone.
	var random = RunRandomState.new(int(config["seed"]))
	var source = ExperienceCandidateSource.new(
		owners.beliefs, owners.experience, owners.drives, content, hands, random, traits.curiosity,
		traits.risk_tolerance, &"actor", owners.emotions, owners.wilson_body_state, owners.associations, owners.habits
	)
	var ideas = ProjectIdeaService.new(
		owners.project_ideas, owners.projects, owners.beliefs, owners.experience, owners.drives, content, hands,
		random, traits.curiosity
	)
	var projects = SiteProjectCandidateSource.new(
		owners.projects, owners.beliefs, owners.experience, owners.drives, content, hands, random, ideas,
		owners.wilson_body_state
	)
	var rotations := int(config["rotations"])
	var busy_act: String = config["busy_act"]
	var busy_asked := 0
	for turn in range(rotations):
		# Which subjects the source's caps keep depends on the decision number, so
		# the map averages over several.
		random.decision_number = turn
		var candidates: Array = projects.generate() + source.generate()
		if state.suggestion != "":
			candidates = _suggested(candidates, state.suggestion, believed, traits)
		candidates.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
		var router = DecisionCoreRouter.new(
			owners.drives, owners.experience, RunRandomState.new(int(config["seed"]), turn), runtime.action_execution,
			traits.curiosity, content.need_set(), owners.current_intention, owners.emotions, content
		)
		router.resolve(candidates)
		_keep(point, router.last_record, believed, rotations)
		# Whether it would interrupt is asked on the first rotations only.
		if turn >= int(config["busy_rotations"]):
			continue
		var current: Array = candidates.filter(func(candidate): return label_of(candidate, believed) == busy_act)
		if current.is_empty():
			continue
		busy_asked += 1
		router.last_record = null
		router.resolve(candidates, current[0])
		if router.last_record != null and router.last_record.verdict != Core.VERDICT_KEEP:
			var to := label_of(router.last_record.winner, believed)
			point.switch_to[to] = point.switch_to.get(to, 0) + 1
	var switched := 0
	for to in point.switch_to:
		switched += point.switch_to[to]
	point.switch_share = -1.0 if busy_asked == 0 else float(switched) / busy_asked
	return ""


## The act and the perceived kind of each participant: individuals of a kind are
## one choice.
static func label_of(candidate, believed) -> String:
	var roles: Array = candidate.bindings.role_names()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var parts: Array = [String(candidate.intention_id.value)]
	for role in roles:
		parts.append("%s=%s" % [role, believed.kind_of(candidate.bindings.get_subject(role))])
	return " ".join(parts)


## The player suggests the first candidate, in key order, with that label.
func _suggested(candidates: Array, wanted: String, believed, traits) -> Array:
	var matching: Array = candidates.filter(func(candidate): return label_of(candidate, believed) == wanted)
	if matching.is_empty():
		return candidates
	matching.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	var player = PlayerRunState.new()
	player.set_suggestion(PlayerSuggestion.new(matching[0].intention_id, matching[0].bindings))
	return SuggestedWorthSource.new([Offered.new(candidates)], player, traits.independence, config["trust_factor"]).generate()


func _keep(point: Point, record, believed, rotations: int) -> void:
	point.focus = record.mind.focus
	point.reach = record.mind.reach
	var chances: Dictionary = Core.probabilities(record)
	# Within one rotation several individuals may share a label.
	var seen := {}
	var window := {}
	for entry in record.entries:
		var label := label_of(entry.candidate, believed)
		if not point.choices.has(label):
			point.choices[label] = {"p": 0.0, "peak": 0.0, "offered": 0, "worth": -INF, "rung": entry.rung, "excluded": ""}
		var choice: Dictionary = point.choices[label]
		choice.p += chances[entry.key] / rotations
		window[label] = window.get(label, 0.0) + chances[entry.key]
		choice.worth = maxf(choice.worth, entry.worth)
		choice.rung = mini(choice.rung, entry.rung)
		if not seen.has(label):
			seen[label] = true
			choice.offered += 1
		if entry.exclusion != &"":
			choice.excluded = String(entry.exclusion)
	for label in window:
		point.choices[label].peak = maxf(point.choices[label].peak, window[label])
