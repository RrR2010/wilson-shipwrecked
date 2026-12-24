extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")

const FIXTURE := "res://tests/headless/fixtures/step_executor_island.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run_slice()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS action_outcome_ordering_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL action_outcome_ordering_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_slice() -> void:
	var text := FileAccess.get_file_as_string(FIXTURE)
	var loaded = ContentPackLoader.new().load_json(text)
	_expect(loaded.ok, "fixture loads: %s" % str(loaded.diagnostics))
	if not loaded.ok:
		return
	var content = loaded.value

	# The soft tool fails the success condition: nothing useful happens, every seed.
	for run_seed in range(20):
		_expect_equal(_strike(content, run_seed, &"soft_thing"), &"nothing", "soft tool never opens (seed %d)" % run_seed)

	# Odds come from properties: 0.25 + 0.5 * 0.9 - 0.5 * 0.4 = 0.5.
	var opened := 0
	for run_seed in range(200):
		if _strike(content, run_seed, &"hard_thing") == &"opened":
			opened += 1
	_expect(opened > 70 and opened < 130, "hard tool opens about half the time, got %d/200" % opened)

	# Keyed: same seed and execution id give the same outcome.
	for run_seed in range(10):
		_expect_equal(_strike(content, run_seed, &"hard_thing"), _strike(content, run_seed, &"hard_thing"), "replay is stable (seed %d)" % run_seed)

	_check_rejected(text, func(outcomes): outcomes.pop_back(), "a list without a fallback outcome is rejected")
	_check_rejected(text, func(outcomes): outcomes.reverse(), "a fallback before another outcome is rejected")
	_check_rejected(text, func(outcomes): outcomes[0]["odds"]["terms"][0]["role"] = "nobody", "odds on an unknown role are rejected")
	_check_rejected(text, func(outcomes): outcomes[0]["odds"]["terms"][0]["property"] = "missing", "odds on an unknown property are rejected")
	_check_rejected(text, func(outcomes): outcomes[0]["odds"]["terms"] = [], "constant odds without a property are rejected")
	_check_rejected(text, func(outcomes): outcomes[0]["event"] = "never_declared", "an unknown outcome event is rejected")
	_completed = true


## Runs one strike through commit and returns the chosen outcome id.
func _strike(content, run_seed: int, tool_type: StringName) -> StringName:
	var entities = EntityStore.new()
	var relations = WorldRelationStore.new()
	var place = DomainId.place(&"beach")
	entities.add_entity(EntityInstance.new(DomainId.entity(&"tool_1"), DomainId.entity_type(tool_type), place))
	entities.add_entity(EntityInstance.new(DomainId.entity(&"closed_1"), DomainId.entity_type(&"closed_thing"), place))
	var wilson = RuntimeWorldRef.wilson()
	var tool_ref = RuntimeWorldRef.entity(DomainId.entity(&"tool_1"))
	var target = RuntimeWorldRef.entity(DomainId.entity(&"closed_1"))
	relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), tool_ref, wilson))
	var composed = RunRuntimeComposer.new().compose(
		entities, relations, WilsonWorldState.new(place), BeliefStore.new(), CurrentIntentionStore.new(),
		content, null, null, RunRandomState.new(run_seed)
	)
	var runtime = composed.composition
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", wilson)
	bindings.bind(&"tool", tool_ref)
	bindings.bind(&"target", target)
	var state = runtime.action_execution.start(
		&"exec_1",
		content.get_action_definition(DomainId.action(&"strike")),
		content.get_action_resolution_definition(&"strike_default"),
		bindings
	)
	if state == null:
		_failures.append("strike did not start")
		return &""
	var progress = runtime.action_execution.advance(&"exec_1", 1.0)
	var commit = runtime.world_commands.apply_outcome(progress.new_outcome)
	_expect(commit.ok, "chosen outcome commits: %s" % str(commit.diagnostics))
	_expect_equal(commit.events.size(), 1, "the chosen outcome emits its event")
	var is_open: bool = runtime.world_query.get_instance_property(target, DomainId.property(&"opened"))
	_expect_equal(is_open, progress.new_outcome.outcome_id == &"opened", "only the chosen outcome's effects apply")
	return progress.new_outcome.outcome_id


func _check_rejected(text: String, mutate: Callable, label: String) -> void:
	var pack: Dictionary = JSON.parse_string(text)
	mutate.call(pack["resolutions"][1]["outcomes"])
	_expect(not ContentPackLoader.new().load_dictionary(pack).ok, label)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
