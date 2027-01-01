extends RefCounted

## Runs the decision map in two layers. A scenario (world, history, profile) is
## layer 1: the run is bootstrapped and its options are derived once. Its points
## (one variable at a time, pairs, seeded random variations) are layer 2: each
## asks the real candidate sources and DecisionCore about each
## state and writes the data. It reads exact probabilities; it draws nothing, tunes
## nothing and passes no time.
##
## Every scenario gets the same variations. Sweep and pair points are planned from
## the config; a random one is a pure function of its number, so a large random run
## is never held as a plan.

const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionParts = preload("res://src/application/simulation/decision_parts.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const GoalMotives = preload("res://src/domain/projects/goal_motives.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const SuggestedWorthSource = preload("res://src/domain/player/suggested_worth_source.gd")
const PlayerRunState = preload("res://src/domain/player/player_run_state.gd")
const PlayerSuggestion = preload("res://src/domain/player/player_suggestion.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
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


## The run's counter for an asker that draws nothing: probabilities do not depend
## on the draws, and hashing one for every candidate would be most of the cost.
class Undrawn:
	extends RefCounted
	var run_seed: int
	var decision_number: int

	func _init(p_run_seed: int, p_decision_number: int) -> void:
		run_seed = p_run_seed
		decision_number = p_decision_number

	func advance_decision() -> int:
		decision_number += 1
		return decision_number

	func unit(_key: String) -> float:
		return 0.5


class Point:
	extends RefCounted
	var id: int
	var scenario: Dictionary
	## The one decision number asked, or -1: the mean over `rotations` of them.
	var decision := -1
	var layer: String
	## The axis a sweep point varies, or "a+b" for a pair, or the sample number.
	var varied: String
	var history: Dictionary
	var profile: StringName
	## axis id -> value
	var values: Dictionary
	## choice label -> {p, offered, open, worth, rung}; `purposes` and `needs` split p by
	## the weightiest reason, and by each bodily need among the reasons.
	var choices: Dictionary = {}
	var focus: float
	var reach: float
	var switch_share: float
	var switch_to: Dictionary = {}
	## "act|term" -> true for each term an offered act had, and "act|" if offered.
	var terms: Dictionary = {}


var config: Dictionary
var states = MapState.new()
## The points evaluated and kept for the summary, in id order.
var points: Array = []
## Off, every point is bootstrapped and derived from scratch: the reference the
## reuse is checked against.
var reuse := true
## Above this many points only the data tables are written: acts.csv and
## summary.md need every point in memory.
var summary_limit := 50000
var _axes := {}
## Configured, else every history under every profile.
var scenarios: Array = []
## The sweep and pair points of one scenario.
var _planned: Array = []
var _random_samples := 0


## Writes the tables into `directory`; see README.md. Returns "" or why it could
## not.
func run(p_config: Dictionary, directory: String) -> String:
	var failure := prepare(p_config)
	if not failure.is_empty():
		return failure
	var report = MapReport.new()
	failure = report.begin(self, directory)
	if failure.is_empty():
		var share := evaluate_range(0, total())
		failure = share.failure
		if failure.is_empty():
			failure = report.add(report.rows(share.points, axis_ids()))
			points = share.points if keeps_points() else []
	return failure if not failure.is_empty() else report.finish()


## Loads the pack and plans the points. Returns "" or why it could not.
func prepare(p_config: Dictionary) -> String:
	config = p_config
	var failure: String = states.load_pack(config)
	if not failure.is_empty():
		return failure
	for axis in config["axes"]:
		_axes[axis["id"]] = axis
	_plan()
	for scenario in scenarios:
		if history_of(scenario).is_empty():
			return "scenario %s names no configured history" % scenario["id"]
	return ""


func total() -> int:
	return scenarios.size() * _per_scenario()


func keeps_points() -> bool:
	return total() <= summary_limit


func _per_scenario() -> int:
	return _planned.size() + _random_samples


## A new, unevaluated point: the same id always gives the same state.
func point_at(id: int) -> Point:
	var scenario: Dictionary = scenarios[id / _per_scenario()]
	var offset := id % _per_scenario()
	if offset < _planned.size():
		var planned: Array = _planned[offset]
		return _point(id, scenario, planned[0], planned[1], planned[2])
	var sample := offset - _planned.size()
	var seed_value := int(config["random"]["seed"])
	var values := {}
	for axis in config["axes"]:
		if not axis.get("random", false):
			continue
		var draw := RunRandomState.keyed_unit(seed_value, sample, axis["id"])
		if axis.get("continuous", false):
			values[axis["id"]] = snappedf(draw, 0.01)
		else:
			values[axis["id"]] = axis["values"][int(draw * axis["values"].size())]
	var point := _point(id, scenario, "random", str(sample), values)
	# One decision number per variation, spread evenly: an exact distribution of its
	# own, at a fraction of the cost of averaging.
	point.decision = sample % int(config["rotations"])
	return point


## Fills in one point's results. Returns "" or why it could not.
func evaluate(point: Point) -> String:
	return _evaluate(point)


## {points, failure} of the ids in [from, to).
func evaluate_range(from: int, to: int) -> Dictionary:
	var result: Array = []
	for id in range(from, to):
		var point := point_at(id)
		var failure := _evaluate(point)
		if not failure.is_empty():
			return {"points": [], "failure": "point %d: %s" % [id, failure]}
		result.append(point)
	return {"points": result, "failure": ""}


func axis_ids() -> Array:
	return config["axes"].map(func(axis): return axis["id"])


func history_of(scenario: Dictionary) -> Dictionary:
	for history in config["histories"]:
		if history["id"] == scenario["history"]:
			return history
	return {}


func _plan() -> void:
	var layers: Array = config["layers"]
	scenarios = config.get("scenarios", [])
	if scenarios.is_empty():
		scenarios = []
		for history in config["histories"]:
			for profile in config["profiles"]:
				scenarios.append({"id": "%s/%s" % [history["id"], profile], "history": history["id"], "profile": profile})
	_planned = []
	if layers.has("sweep"):
		for axis in config["axes"]:
			for value in axis["values"]:
				_planned.append(["sweep", axis["id"], {axis["id"]: value}])
	if layers.has("pair"):
		for pair in config["pairs"]:
			var first: Dictionary = _axes[pair[0]]
			var second: Dictionary = _axes[pair[1]]
			for left in first.get("coarse", first["values"]):
				for right in second.get("coarse", second["values"]):
					_planned.append(["pair", "%s+%s" % pair, {pair[0]: left, pair[1]: right}])
	_random_samples = int(config["random"]["samples"]) if layers.has("random") else 0


func _point(id: int, scenario: Dictionary, layer: String, varied: String, values: Dictionary) -> Point:
	var point := Point.new()
	point.id = id
	point.scenario = scenario
	point.layer = layer
	point.varied = varied
	point.history = history_of(scenario)
	point.profile = StringName(scenario["profile"])
	point.values = _effective(scenario, point.history, point.profile, values)
	return point


## Every axis's value at a point: the point's own, else the history's or the
## baseline's, else the profile's trait.
func _effective(scenario: Dictionary, history: Dictionary, profile: StringName, values: Dictionary) -> Dictionary:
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
				value = scenario.get(name, history.get(name, baseline.get(name)))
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
		"weather": point.scenario.get("weather", baseline["weather"]),
		"daylight": point.scenario.get("daylight", baseline["daylight"]), "emotions": [], "suggestion": "",
		"world": point.scenario.get("placements", config.get("only_placements", [])),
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


## The offers as today's source gives them, or as the backward planner thinks of them
## when the map is asked for that (`planned`); `without_goal` takes away what the work
## under way is worth and leaves all else.
func _as_planned(offers: Array, mind, content, source, projects) -> Array:
	if not config.get("planned", false):
		return offers
	var wanted: Dictionary = projects.wanted()
	if config.get("without_goal", false):
		wanted.goals = []
	# A dream of his beside the work: waiting, or as if nothing made it wait.
	if config.has("dream"):
		var id := StringName(config["dream"])
		var dream = ProjectInstance.new(DomainId.new(DomainId.Kind.PROJECT_INSTANCE, id), DomainId.new(DomainId.Kind.PROJECT_DEFINITION, id),
				RoleBinding.new(), ProjectInstance.Lifecycle.WAITING)
		if mind.projects.get_instance(dream.id) == null:
			mind.projects.add(dream)
			wanted = projects.wanted()
		if config.get("dream_unruled", false):
			wanted.goals.append_array(GoalMotives.of_dream(dream, content, BelievedWorld.of(mind.beliefs), wanted.fills))
	return PlannedOffers.of(offers, mind.experience, mind.drives, mind.emotions, content, source.surroundings().merged(wanted))


func _evaluate(point: Point) -> String:
	var state := _state_of(point)
	var built: Dictionary = states.view(state) if reuse else states.build(state)
	if built.has("failure"):
		return built.failure
	var owners = built.owners
	var runtime = built.runtime
	var traits = built.traits
	var drives = built.drives
	var experience = built.experience
	var emotions = built.emotions
	var content = states.content
	var shared: Dictionary = built.get("shared", {})
	var labels: Dictionary = shared.get("labels", {})
	var believed = shared.get("memo", {}).get("believed")
	if believed == null:
		believed = BelievedWorld.new(owners.beliefs)
	# The map's own counter: the run's is left alone.
	var random = RunRandomState.new(int(config["seed"]))
	var mind = DecisionParts.Mind.of(owners)
	mind.experience = experience
	mind.drives = drives
	mind.emotions = emotions
	mind.body = built.body
	mind.traits = traits
	mind.run_random = random
	var decisions = DecisionParts.new(content, mind, runtime.world_query)
	var source = decisions.source
	var projects = decisions.project_source
	if reuse:
		source.memo = shared.memo
		projects.memo = shared.memo
	var turns: Array = range(int(config["rotations"])) if point.decision < 0 else [point.decision]
	var busy_act: String = config["busy_act"]
	var busy_asked := 0
	var asked: Array = []
	var planned: Array = []
	var record = null
	for index in range(turns.size()):
		var turn: int = turns[index]
		# Which subjects the source's caps keep depends on the decision number, so
		# the map averages over several.
		random.decision_number = turn
		var candidates: Array = projects.generate() + source.generate() + decisions.explore.generate()
		if state.suggestion != "":
			candidates = _suggested(candidates, state.suggestion, believed, traits, labels)
		# No wants are seeded, so the router needs no agenda.
		var router = DecisionParts.router(
			content, mind, runtime.action_execution, null, Undrawn.new(int(config["seed"]), turn)
		)
		var repeated := reuse and record != null and candidates == asked
		if not repeated:
			planned = _as_planned(candidates, mind, content, source, projects)
			router.resolve(planned)
			record = router.last_record
			asked = candidates
		_keep(point, record, believed, turns.size(), labels)
		# Whether it would interrupt is asked on the first rotations only.
		if index >= int(config["busy_rotations"]):
			continue
		var current = null
		var current_key := ""
		for candidate in planned:
			if _label(candidate, believed, labels) == busy_act and (current == null or candidate.stable_key() < current_key):
				current = candidate
				current_key = candidate.stable_key()
		if current == null:
			continue
		busy_asked += 1
		router.last_record = null
		router.resolve(planned, current)
		if router.last_record != null and router.last_record.verdict != Core.VERDICT_KEEP:
			var to := _label(router.last_record.winner, believed, labels)
			point.switch_to[to] = point.switch_to.get(to, 0) + 1
	var switched := 0
	for to in point.switch_to:
		switched += point.switch_to[to]
	point.switch_share = -1.0 if busy_asked == 0 else float(switched) / busy_asked
	return ""


func _label(candidate, believed, labels: Dictionary) -> String:
	var key: String = candidate.stable_key()
	var label = labels.get(key)
	if label == null:
		label = label_of(candidate, believed)
		labels[key] = label
	return label


## The act and the perceived kind of each participant: individuals of a kind are
## one choice.
static func label_of(candidate, believed) -> String:
	var roles: Array = candidate.bindings.role_names()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var parts: Array = [String(candidate.intention_id.value)]
	for role in roles:
		var bound = candidate.bindings.get_subject(role)
		var kind: StringName = believed.kind_of(bound)
		# A place has no kind: it is named as it is.
		parts.append("%s=%s" % [role, bound.sort_key() if kind == &"" else kind])
	return " ".join(parts)


## The player suggests the first candidate, in key order, with that label.
func _suggested(candidates: Array, wanted: String, believed, traits, labels: Dictionary) -> Array:
	var matching: Array = candidates.filter(func(candidate): return _label(candidate, believed, labels) == wanted)
	if matching.is_empty():
		return candidates
	matching.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	var player = PlayerRunState.new()
	player.set_suggestion(PlayerSuggestion.new(matching[0].intention_id, matching[0].bindings))
	return SuggestedWorthSource.new([Offered.new(candidates)], player, traits.independence, config["trust_factor"]).generate()


func _keep(point: Point, record, believed, rotations: int, labels: Dictionary) -> void:
	point.focus = record.mind.focus
	point.reach = record.mind.reach
	var chances: Dictionary = Core.probabilities(record)
	# Within one rotation several individuals may share a label.
	var seen := {}
	var window := {}
	for entry in record.entries:
		var label := _label(entry.candidate, believed, labels)
		if not point.choices.has(label):
			point.choices[label] = {"p": 0.0, "peak": 0.0, "offered": 0, "worth": -INF, "rung": entry.rung, "excluded": "", "purposes": {}, "needs": {}}
		var choice: Dictionary = point.choices[label]
		var act := String(entry.candidate.intention_id.value)
		point.terms[act + "|"] = true
		for term in entry.terms:
			point.terms[act + "|" + Rules.TERM_NAMES[term]] = true
		var share: float = chances[entry.key] / rotations
		var served := {}
		choice.p += share
		if share > 0.0:
			var purpose := Purpose.of(entry.reasons)
			choice.purposes[purpose] = choice.purposes.get(purpose, 0.0) + share
			for reason in entry.reasons:
				if reason.term == Rules.Term.BODILY_NEED and reason.value > 0.0:
					served[reason.key] = true
			for need_id in served:
				choice.needs[need_id] = choice.needs.get(need_id, 0.0) + share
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
