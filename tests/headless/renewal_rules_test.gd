extends SceneTree

## Renewal as one content-driven World rule (#128): several definitions, each with its
## own scarcity pool; weather, subject and partner conditions; keyed chance. Every
## object here is declared by data only, through the composed runtime.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const EntityDefinition = preload("res://src/domain/content/entity_definition.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const EnvironmentState = preload("res://src/domain/world/environment_state.gd")
const DynamicProcessStore = preload("res://src/domain/world/dynamic_process_store.gd")
const WeatherDefinition = preload("res://src/domain/world/weather_definition.gd")
const WeatherTransitionDefinition = preload("res://src/domain/world/weather_transition_definition.gd")
const QuantityReplenishmentDefinition = preload("res://src/domain/world/quantity_replenishment_definition.gd")
const RenewalCondition = preload("res://src/domain/world/renewal_condition.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

const DRY := 100.0
const WET := 100.0

var _failures: Array[String] = []
var _completed := false
var _capacity = DomainId.property(&"renewal_capacity")
var _progress = DomainId.property(&"renewal_progress")
var _cycle = DomainId.property(&"renewal_cycle")
var _submerged = DomainId.property(&"submerged")
var _bush_tag = DomainId.capability(&"edible")
var _source_tag = DomainId.capability(&"drinkable")
var _trap_tag = DomainId.capability(&"container")
var _substrate_tag = DomainId.capability(&"absorbent")
var _inside = DomainId.relation_type(&"inside")


func _init() -> void:
	_run_slice()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS renewal_rules_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL renewal_rules_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_slice() -> void:
	_test_rain_refills_the_source_only_while_raining()
	_test_source_scarcity_does_not_touch_bushes()
	_test_weather_can_speed_or_harm()
	_test_long_advance_equals_short_ones_across_weather()
	_test_subject_requirement_gates_renewal()
	_test_partner_gates_renewal()
	_test_chance_is_keyed_and_replay_stable()
	_test_overlapping_definitions_and_inactive_subjects()
	_test_weather_condition_needs_weather_content()
	_test_report_reads_renewal_terms()
	_completed = true


func _test_rain_refills_the_source_only_while_raining() -> void:
	var world = _world([_bush_rule(), _source_rule()], [["source", _source_tag, 0, 4]])
	_advance(world, DRY)
	_expect_equal(_quantity(world, "source"), 0, "nothing refills the source in dry weather")
	_expect_float(_progress_of(world, "source"), 0.0, "dry weather gives no partial refill")
	_advance(world, WET)
	_expect_equal(_quantity(world, "source"), 4, "one rain spell refills the source")


func _test_source_scarcity_does_not_touch_bushes() -> void:
	# The bush pool is well stocked (2/3); the source is empty. A shared pool would
	# read 2/103 and boost the bush.
	var world = _world([_bush_rule(), _source_rule()], [["bush", _bush_tag, 2, 3], ["source", _source_tag, 0, 100]])
	_advance(world, 90.0)
	_expect_float(_progress_of(world, "bush"), 90.0 * 3.0 / 600.0, "bush keeps the base rate while the source is empty")
	# And an empty bush gives the stocked source no boost: 80/100 refills at base rate.
	var other = _world([_bush_rule(), _source_rule()], [["bush", _bush_tag, 0, 100], ["source", _source_tag, 80, 100]])
	_advance(other, DRY + 0.25)
	_expect_float(_progress_of(other, "source"), 0.25 * 100.0 / 50.0, "source keeps its own base rate while the bushes are empty")


func _test_weather_can_speed_or_harm() -> void:
	var speeds = _rule(&"speeds", _bush_tag, 600.0, [RenewalCondition.new(&"rain", 1.0, 2.0)])
	var harms = _rule(&"harms", _source_tag, 600.0, [RenewalCondition.new(&"rain", 1.0, 0.0)])
	var world = _world([speeds, harms], [["fast", _bush_tag, 2, 3], ["harmed", _source_tag, 2, 3]])
	_advance(world, DRY)
	_expect_float(_progress_of(world, "fast"), 0.5, "dry rate is the base rate")
	_expect_float(_progress_of(world, "harmed"), 0.5, "dry rate is the base rate for the harmed object")
	_advance(world, 40.0)
	_expect_float(_progress_of(world, "fast"), 0.9, "rain doubles the rate")
	_expect_float(_progress_of(world, "harmed"), 0.5, "rain stops the harmed object and removes nothing")
	_expect_equal(_quantity(world, "harmed"), 2, "harm never removes stock")


func _test_long_advance_equals_short_ones_across_weather() -> void:
	var rows := [["bush", _bush_tag, 0, 8], ["source", _source_tag, 0, 40]]
	var one = _world([_bush_rule(), _source_rule()], rows)
	_advance(one, 370.0)
	var many = _world([_bush_rule(), _source_rule()], rows)
	for i in range(740):
		_advance(many, 0.5)
	for label in ["bush", "source"]:
		_expect_equal(_quantity(many, label), _quantity(one, label), "%s stock is partition invariant" % label)
		_expect_float(_progress_of(many, label), _progress_of(one, label), "%s progress is partition invariant" % label)


func _test_subject_requirement_gates_renewal() -> void:
	var trap = _rule(&"trap", _trap_tag, 100.0, [], RequirementPredicate.property_compare(&"subject", _submerged, RequirementPredicate.CompareOp.EQ, true))
	var world = _world([trap], [["dry", _trap_tag, 0, 1], ["set", _trap_tag, 0, 1, {_submerged.key(): true}]])
	_advance(world, 100.0)
	_expect_equal(_quantity(world, "dry"), 0, "an unmet requirement gives nothing")
	_expect_equal(_quantity(world, "set"), 1, "the same rule renews the object that meets it")


func _test_partner_gates_renewal() -> void:
	var fungus = _rule(&"fungus", _trap_tag, 100.0, [], null, _inside, RequirementPredicate.has_capability(&"partner", _substrate_tag))
	var world = _world([fungus], [["alone", _trap_tag, 0, 1], ["hosted", _trap_tag, 0, 1], ["log", _substrate_tag, 0, 1]])
	_expect_true(world.relations.add_relation(WorldRelation.new(_inside, _ref("hosted"), _ref("log"))).ok, "relation added")
	_advance(world, 100.0)
	_expect_equal(_quantity(world, "alone"), 0, "no partner, no renewal")
	_expect_equal(_quantity(world, "hosted"), 1, "a partner with the required capability renews")


func _test_chance_is_keyed_and_replay_stable() -> void:
	var rows := [["source", _source_tag, 0, 100]]
	var rule := func(): return _rule(&"seep", _source_tag, 1000.0, [], null, null, null, 0.5, _cycle)
	# 100 capacity over 1000 s: one attempt every 10 s, 20 attempts in 200 s.
	var expected := 0
	for index in range(20):
		if RunRandomState.keyed_unit(7, index, "renewal/seep/%s" % DomainId.entity(&"source").sort_key()) < 0.5:
			expected += 1
	var one = _world([rule.call()], rows, 7)
	_advance(one, 200.0)
	_expect_true(expected > 0 and expected < 20, "the seed exercises both outcomes (%d/20)" % expected)
	_expect_equal(_quantity(one, "source"), expected, "each attempt is a keyed draw")
	_expect_equal(int(_property(one, "source", _cycle)), 20, "attempts are counted in World state")
	var split = _world([rule.call()], rows, 7)
	for i in range(400):
		_advance(split, 0.5)
	_expect_equal(_quantity(split, "source"), expected, "partition does not change the draws")
	# Save and restore half way through the real snapshot service.
	var first = _world([rule.call()], rows, 7)
	_advance(first, 95.0)
	var persistence = SimulationSnapshotService.new()
	var snapshot = persistence.capture(first.entities, first.relations, first.wilson, BeliefStore.new(), CurrentIntentionStore.new(), null, null, null, null, null, null, first.environment, DynamicProcessStore.new(), null, null, null, first.random)
	var restored = persistence.restore(JSON.parse_string(JSON.stringify(snapshot)))
	_expect_true(restored != null, "snapshot restores")
	if restored == null:
		return
	var resumed = _compose(first.content, restored.entities, restored.relations, restored.wilson_world_state, restored.environment, restored.run_random)
	_advance(resumed, 105.0)
	_expect_equal(_quantity(resumed, "source"), expected, "restored run draws like the uninterrupted one")


func _test_overlapping_definitions_and_inactive_subjects() -> void:
	var first = _rule(&"a_rule", _source_tag, 100.0)
	var second = _rule(&"b_rule", null, 100.0)
	var world = _world([second, first], [["source", _source_tag, 0, 1], ["gone", _source_tag, 0, 1]])
	world.entities.get_entity(DomainId.entity(&"gone")).lifecycle = EntityInstance.Lifecycle.DESTROYED
	var result = _advance(world, 60.0)
	_expect_float(_progress_of(world, "source"), 0.6, "one rule claims an object")
	_expect_equal(_quantity(world, "gone"), 0, "a destroyed object does not renew")
	_expect_true(str(result.diagnostics).contains("b_rule"), "the second claim is reported")


func _test_weather_condition_needs_weather_content() -> void:
	var content = _content([_source_rule()], false)
	var result = RunRuntimeComposer.new().compose(EntityStore.new(), WorldRelationStore.new(), WilsonWorldState.new(DomainId.place(&"island")), BeliefStore.new(), CurrentIntentionStore.new(), content, EnvironmentState.new(), DynamicProcessStore.new())
	_expect_true(not result.ok, "a weather condition without weather content is rejected")


func _test_report_reads_renewal_terms() -> void:
	var content = _content([_rule(&"trap", _trap_tag, 100.0, [], RequirementPredicate.has_capability(&"subject", _substrate_tag))], true, [_trap_tag, _substrate_tag])
	var unused: Array = []
	for flag in CapabilityInteractionReport.analyse(content).flags:
		if flag.kind == "unused_tag":
			unused.append(flag.subject)
	_expect_true(not unused.has("capability:container") and not unused.has("capability:absorbent"), "capabilities read only by renewal count as used: %s" % str(unused))


# --- content ------------------------------------------------------------------

func _bush_rule():
	return _rule(&"bush_regrowth", _bush_tag, 600.0, [], null, null, null, 1.0, null, 1.5)


func _source_rule():
	return _rule(&"rain_refill", _source_tag, 50.0, [RenewalCondition.new(&"rain", 0.0, 1.0)])


func _rule(id: StringName, selector, seconds: float, conditions: Array = [], requirement = null, partner_relation = null, partner_requirement = null, chance: float = 1.0, cycle = null, max_multiplier: float = 1.0):
	return QuantityReplenishmentDefinition.new(id, _capacity, _progress, seconds, 0.25, max_multiplier, selector, conditions, requirement, partner_relation, partner_requirement, chance, cycle)


func _content(rules: Array, with_weather: bool = true, capabilities: Array = []):
	var content = ContentRegistry.new()
	for property_id in [_capacity, _cycle]:
		_expect_true(content.register_property_definition(PropertyDefinition.new(property_id, PropertyDefinition.ValueFamily.NUMBER, 0.0)).ok, "number property registers")
	_expect_true(content.register_property_definition(PropertyDefinition.new(_progress, PropertyDefinition.ValueFamily.NUMBER, 0.0, 1.0)).ok, "progress registers")
	_expect_true(content.register_property_definition(PropertyDefinition.new(_submerged, PropertyDefinition.ValueFamily.BOOLEAN)).ok, "flag registers")
	var tags: Array = capabilities if not capabilities.is_empty() else [_bush_tag, _source_tag, _trap_tag, _substrate_tag]
	for tag in tags:
		_expect_true(content.register_entity_definition(EntityDefinition.new(DomainId.entity_type(StringName("%s_type" % tag.value)), [], {}, [tag])).ok, "definition registers")
	for rule in rules:
		_expect_true(content.register_quantity_replenishment_definition(rule).ok, "rule registers")
	if with_weather:
		for entry in [[&"clear", DRY, 0.0], [&"rain", WET, 1.0]]:
			_expect_true(content.register_weather_definition(WeatherDefinition.new(entry[0], entry[1], entry[1], {&"rain": entry[2]})).ok, "weather registers")
		_expect_true(content.register_weather_transition_definition(WeatherTransitionDefinition.new(&"clear", &"rain")).ok, "transition registers")
		_expect_true(content.register_weather_transition_definition(WeatherTransitionDefinition.new(&"rain", &"clear")).ok, "transition registers")
	_expect_true(content.seal().ok, "content seals")
	return content


## rows: [label, capability, quantity, capacity, extra_overrides]
func _world(rules: Array, rows: Array, run_seed: int = 0) -> Dictionary:
	var content = _content(rules)
	var entities = EntityStore.new()
	for row in rows:
		var overrides := {_capacity.key(): row[3]}
		if row.size() > 4:
			overrides.merge(row[4])
		_expect_true(entities.add_entity(EntityInstance.new(DomainId.entity(StringName(row[0])), DomainId.entity_type(StringName("%s_type" % row[1].value)), DomainId.place(&"island"), overrides, row[2])).ok, "entity added")
	return _compose(content, entities, WorldRelationStore.new(), WilsonWorldState.new(DomainId.place(&"island")), EnvironmentState.new(), RunRandomState.new(run_seed))


func _compose(content, entities, relations, wilson, environment, random) -> Dictionary:
	var result = RunRuntimeComposer.new().compose(entities, relations, wilson, BeliefStore.new(), CurrentIntentionStore.new(), content, environment, DynamicProcessStore.new(), random)
	_expect_true(result.ok, "runtime composes: %s" % str(result.diagnostics if not result.ok else []))
	return {"content": content, "entities": entities, "relations": relations, "wilson": wilson, "environment": environment, "random": random, "advance": result.composition.world_advance if result.ok else null}


func _advance(world: Dictionary, seconds: float):
	return world.advance.advance(seconds, SimulationStepContext.new(&"step", seconds, seconds, null, []))


func _ref(label: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(label)))


func _property(world: Dictionary, label: String, property_id) -> Variant:
	return world.entities.get_entity(DomainId.entity(StringName(label))).get_property_override(property_id)


func _quantity(world: Dictionary, label: String) -> int:
	return int(world.entities.get_quantity(DomainId.entity(StringName(label))))


func _progress_of(world: Dictionary, label: String) -> float:
	var value = _property(world, label, _progress)
	return 0.0 if value == null else float(value)


func _expect_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _expect_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _expect_float(actual: float, expected: float, message: String) -> void:
	if not is_equal_approx(actual, expected):
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
