extends RefCounted

## Builds the states of the decision map. A history situation only supplies
## bootstrap seeds, and every state comes from the common scenario bootstrap: either
## a fresh owner set of its own (`build`), or (`view`) one bootstrapped run shared by
## the states that differ only in needs, body, monotony, emotions, traits and
## suggestion, with those owners made again by the bootstrapper's own rules. The
## shared owners are read only.
## What he knows of comes from one pass of real perception and learning; what he has
## lived is a ledger filled through its own record/teach commands. Nothing else is
## written to an owner and no time passes in the World.

const CoarseView = preload("res://src/application/simulation/coarse_view.gd")
const LocationPerceptionSource = preload("res://src/application/simulation/location_perception_source.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const BeliefBootstrapSeed = preload("res://src/application/bootstrap/belief_bootstrap_seed.gd")
const AssociationBootstrapSeed = preload("res://src/application/bootstrap/association_bootstrap_seed.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const ProjectBootstrapSeed = preload("res://src/application/bootstrap/project_bootstrap_seed.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const StartingKnowledge = preload("res://src/application/bootstrap/starting_knowledge.gd")
const AutonomyComposition = preload("res://src/application/simulation/autonomy_composition.gd")
const DecisionParts = preload("res://src/application/simulation/decision_parts.gd")
const CoarseSightPerceptionSource = preload("res://src/application/simulation/coarse_sight_perception_source.gd")
const PerceivableTagClaimSource = preload("res://src/application/simulation/perceivable_tag_claim_source.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const PlaceVisitPerceptionSource = preload("res://src/application/simulation/place_visit_perception_source.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const EmotionState = preload("res://src/domain/cognition/emotion_state.gd")
const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")
const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const WilsonBodyState = preload("res://src/domain/world/wilson_body_state.gd")

## What `view` makes again for each state. Any other field of a state decides which
## bootstrapped run it shares.
const VARIED: Array[String] = ["needs", "vitality", "monotony", "emotions", "traits", "suggestion"]
## Shared runs kept at once; the oldest is dropped first.
const MAX_SHARED := 24


const Hands = DecisionParts.Hands


var content
var config: Dictionary
var _text: String
var _kinds := {}  # entity id -> entity type
var _looks := {}  # history and world -> belief seeds
var _ledgers := {}  # history and world -> ledger record
var _bases := {}  # fields outside VARIED -> the shared run


## Returns "" or why the pack cannot be loaded.
func load_pack(p_config: Dictionary) -> String:
	config = p_config
	var pack = ContentPackLoader.read(config["pack"])
	var profiles = JSON.parse_string(FileAccess.get_file_as_string(config["profiles_path"]))
	if not (pack is Dictionary) or not (profiles is Dictionary):
		return "cannot read the pack or the profiles"
	pack["profiles"] = profiles["profiles"]
	if config.has("variant"):
		pack = ScenarioLayoutLoader.varied(pack, config["variant"])
	var only: Array = config.get("only_placements", [])
	if not only.is_empty():
		pack["scenario"]["placements"] = pack["scenario"]["placements"].filter(
			func(record): return only.has(record["id"]))
	for record in pack["scenario"]["placements"]:
		_kinds[record["id"]] = record["type"]
	_text = JSON.stringify(pack)
	var loaded = ContentPackLoader.new().load_dictionary(pack)
	if not loaded.ok:
		return "content does not load: %s" % [loaded.diagnostics]
	content = loaded.value
	return ""


func need_ids() -> Array:
	return content.need_set().ids()


## The traits of a profile, with the point's trait values over them.
func traits_for(profile: StringName, values: Dictionary):
	var authored = content.get_wilson_profile_definition(profile)
	var record: Dictionary = authored.create_traits().to_record()
	for name in record.keys():
		if values.has(name):
			record[name] = values[name]
	return TraitProfile.from_record(record)


## A bootstrapped run of its own for one state: {owners, runtime, traits, drives,
## experience, emotions, body} or {failure}. `state` is {history, profile, needs,
## vitality, monotony, weather, daylight, emotions, traits, world}. `world` lists the
## placements of the pack that exist; empty means all of them.
func build(state: Dictionary) -> Dictionary:
	var layout = _layout(state.world, state.history)
	var simulation = layout.simulation
	_declare(simulation, state)
	var boot = _bootstrap(layout, simulation)
	if not boot.ok:
		return {"failure": "%s %s" % [boot.code, boot.diagnostics]}
	var owners = boot.owners
	return {
		"owners": owners, "runtime": boot.runtime, "traits": simulation.traits, "drives": owners.drives,
		"experience": owners.experience, "emotions": owners.emotions, "body": owners.wilson_body_state,
	}


## The same shape as `build`, over the run shared by the states that differ from
## this one only in VARIED, plus `shared`: what the caller may keep with that run.
func view(state: Dictionary) -> Dictionary:
	var fixed := state.duplicate()
	for name in VARIED:
		fixed.erase(name)
	fixed["history"] = state.history["id"]
	var key := var_to_str(fixed)
	if not _bases.has(key):
		var built := build(state)
		if built.has("failure"):
			return built
		# The map asks without wants; a history that seeded one would need them.
		assert(built.owners.current_intention.wants().is_empty(), "The map does not carry wants")
		var declared = _layout(state.world, state.history).simulation
		_declare(declared, state)
		built["definition"] = declared
		built["hunches"] = StartingKnowledge.hunches(declared.knowledge + declared.profile_knowledge, content)
		built["ledgers"] = {}  # monotony -> ledger
		built["shared"] = {"memo": {}, "labels": {}}
		if _bases.size() >= MAX_SHARED:
			_bases.erase(_bases.keys()[0])
		_bases[key] = built
	var base: Dictionary = _bases[key]
	var definition = base.definition
	_declare(definition, state)
	var experience = base.ledgers.get(state.monotony)
	if experience == null:
		experience = ExperienceLedger.new()
		var restored = SimulationOwnerBootstrapper.restore_experience(experience, definition, base.hunches)
		assert(restored.ok, "The history does not restore")
		base.ledgers[state.monotony] = experience
	return {
		"owners": base.owners, "runtime": base.runtime, "traits": definition.traits,
		"drives": SimulationOwnerBootstrapper.drives_from(definition, content.need_set()),
		"experience": experience, "emotions": SimulationOwnerBootstrapper.emotions_from(definition),
		"body": WilsonBodyState.new(definition.wilson_body_vitality), "shared": base.shared,
	}


## Writes one state into a bootstrap definition.
func _declare(simulation, state: Dictionary) -> void:
	var history: Dictionary = state.history
	simulation.traits = traits_for(state.profile, state.traits)
	simulation.profile_knowledge = content.get_wilson_profile_definition(state.profile).knowledge
	simulation.drive_values = {}
	for need_id in state.needs:
		simulation.drive_values[StringName(need_id)] = state.needs[need_id]
	simulation.wilson_body_vitality = state.vitality
	simulation.environment_weather = StringName(state.weather)
	simulation.environment_daylight_phase = StringName(state.daylight)
	simulation.belief_seeds = _look(history, state.world)
	if history.get("felt_needs", false):
		simulation.felt_needs = need_ids()
	var record: Dictionary = _ledger_record(history, state.world).duplicate(true)
	record["since_new"] = state.monotony * ExperienceLedger.MONOTONY_SECONDS
	simulation.experience = record
	simulation.emotion_seeds = state.emotions.map(_emotion)
	simulation.association_seeds = history.get("associations", []).filter(
		func(liked): return _kinds.has(liked["subject"])
	).map(func(liked): return AssociationBootstrapSeed.new(_entity(liked["subject"]), liked["valence"], liked["attachment"], 1))


## A history may start with a site already begun: {id, type, project, interest,
## parts: {slot: placement}}. It is at Wilson's place, with those parts bound to it.
func _layout(world: Array, history: Dictionary = {}):
	var layout = ScenarioLayoutLoader.new().load_json(_text)
	assert(layout.ok, "The map scenario does not load: %s" % [layout.diagnostics])
	if not world.is_empty():
		var simulation = layout.value.simulation
		var placed := func(seed): return world.has(String(seed.id.value))
		simulation.entity_seeds = simulation.entity_seeds.filter(placed)
		simulation.actor_state_seeds = simulation.actor_state_seeds.filter(
			func(seed): return simulation.entity_seeds.any(
				func(entity): return seed.actor.equals(RuntimeWorldRef.entity(entity.id))))
	for site in history.get("sites", []):
		_begin_site(layout.value.simulation, site)
	return layout.value


func _begin_site(simulation, site: Dictionary) -> void:
	_kinds[site["id"]] = site["type"]
	simulation.entity_seeds.append(EntityBootstrapSeed.new(
		DomainId.entity(StringName(site["id"])), DomainId.entity_type(StringName(site["type"])), simulation.wilson_place_id
	))
	for slot in site["parts"]:
		simulation.relation_seeds.append(RelationBootstrapSeed.new(
			DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), _entity(site["parts"][slot]), _entity(site["id"]),
			DomainId.assembly_slot(StringName(slot))
		))
	var bindings = RoleBinding.new()
	bindings.bind(&"site", _entity(site["id"]))
	simulation.project_seeds.append(ProjectBootstrapSeed.new(
		DomainId.new(DomainId.Kind.PROJECT_INSTANCE, StringName(site["project"])), DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(site["project"])),
		bindings, ProjectInstance.Lifecycle.ACTIVE, site["parts"].size()
	))
	simulation.project_seeds[-1].interest = site.get("interest", 1.0)


func _bootstrap(layout, simulation):
	return DeterministicScenarioBootstrapService.new().bootstrap(
		DeterministicScenarioDefinition.new(layout.scenario_name, int(config["seed"]), simulation), content
	)


func _entity(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


## Null subject: the emotion is about a kind.
func _emotion(wanted: Dictionary):
	var definition = content.get_emotion_definition(StringName(wanted["emotion"]))
	var state = EmotionState.new()
	state.emotion = definition.id
	state.appraisal = StringName(wanted["appraisal"])
	state.peak = wanted["intensity"]
	state.fade = definition.fade_seconds
	if wanted.has("subject"):
		state.subject = _entity(wanted["subject"])
		state.kind = StringName(_kinds.get(wanted["subject"], ""))
	else:
		state.kind = StringName(wanted["kind"])
	state.action = StringName(wanted.get("action", ""))
	state.harm = wanted.get("harm", 0.0)
	return state


## One look around through real perception and learning. A history with the
## "handle" route also knows what things show only in the hand.
func _look(history: Dictionary, world_of: Array) -> Array:
	var key := "%s|%s" % [history["id"], ",".join(world_of)]
	if _looks.has(key):
		return _looks[key]
	var layout = _layout(world_of, history)
	var boot = _bootstrap(layout, layout.simulation)
	assert(boot.ok, "The look around does not start: %s" % [boot.diagnostics])
	var owners = boot.owners
	var world = boot.runtime.world_query
	var claims = PerceivableTagClaimSource.new(world, owners.entities, content)
	var learning = AutonomyComposition.learning_for(owners.beliefs)
	learning.process(CoarseSightPerceptionSource.new(world, owners.entities, claims, owners.beliefs).collect(
		SimulationStepContext.new(&"map_look", 0.5, 0.5, null, [], [])))
	# As in the run: with points he also takes in where each thing is, hanging or lying.
	if owners.wilson_world_state.point != null:
		var in_sight = CoarseView.new(world, owners.entities)
		learning.process(LocationPerceptionSource.new(
			in_sight, world, in_sight, RuntimeWorldRef.wilson(), AutonomyComposition.VIEW_DISTANCE
		).collect(SimulationStepContext.new(&"map_look", 0.5, 0.5, null, [], [])))
	learning.process(PlaceVisitPerceptionSource.new(world, owners.beliefs).collect(
		SimulationStepContext.new(&"map_look", 0.5, 0.5, null, [], [])))
	var routes: Array = history.get("routes", ["look"])
	if routes.has("handle"):
		var subjects: Array = BelievedWorld.new(owners.beliefs).known_subjects()
		var handled: Array = claims.collect(subjects, routes.map(func(route): return StringName(route)))
		learning.process(PerceptionResult.new([], handled.map(
			func(claim): return PerceptualEvidence.new(claim, 1.0, &"map_handled", &"vision")), []))
	_looks[key] = owners.beliefs.entries().map(func(entry):
		var seed = BeliefBootstrapSeed.new(
			entry.proposition, entry.confidence, entry.evidence_count, entry.last_source_execution_id,
			entry.last_modality, entry.observed_age, entry.missing, entry.searched)
		seed.point = entry.point
		return seed)
	return _looks[key]


## An experienced history has tried every act on offer, with every kind, `tries`
## times, and felt what the content declares.
func _ledger_record(history: Dictionary, world_of: Array) -> Dictionary:
	var key := "%s|%s" % [history["id"], ",".join(world_of)]
	if _ledgers.has(key):
		return _ledgers[key]
	if not history.get("experienced", false):
		_ledgers[key] = {}
		return {}
	var layout = _layout(world_of, history)
	layout.simulation.belief_seeds = _look(history, world_of)
	var boot = _bootstrap(layout, layout.simulation)
	assert(boot.ok, "The history does not start: %s" % [boot.diagnostics])
	var owners = boot.owners
	var world = boot.runtime.world_query
	var random = RunRandomState.new(int(config["seed"]))
	var source = ExperienceCandidateSource.new(
		owners.beliefs, owners.experience, owners.drives, content, Hands.new(world), random, 1.0, 1.0
	)
	var believed = BelievedWorld.new(owners.beliefs)
	var offered := {}
	for turn in range(int(config["enumeration"])):
		random.decision_number = turn
		for candidate in source.generate():
			var kinds := {}
			for role in candidate.bindings.role_names():
				kinds[role] = believed.kind_of(candidate.bindings.get_subject(role))
			var line := ExperienceLedger.key_of(candidate.intention_id.value, kinds)
			if not offered.has(line):
				offered[line] = [candidate, kinds]
	var ledger = ExperienceLedger.new()
	for hunch in StartingKnowledge.hunches(layout.simulation.knowledge, content):
		ledger.seed_hunch(hunch["action"], hunch["effect"], hunch["cue"], hunch["weight"], hunch["size"])
	var lines: Array = offered.keys()
	lines.sort()
	for turn in range(int(config["tries"])):
		for line in lines:
			_try(ledger, offered[line][0], offered[line][1], believed, world)
	ledger.advance(float(config["rested_seconds"]))
	_ledgers[key] = ledger.to_record()
	return _ledgers[key]


func _try(ledger, candidate, kinds: Dictionary, believed, world) -> void:
	var action = content.get_action_definition_by_name(candidate.intention_id.value)
	if action == null:
		return
	var event: StringName = &""
	var harm := 0.0
	for hurt in config.get("harmful", []):
		if action.id.value == StringName(hurt["action"]) and candidate.bindings.has(&"target"):
			var value = world.get_instance_property(candidate.bindings.get_subject(&"target"), DomainId.property(StringName(hurt["property"])))
			if value != null and value >= hurt["at"]:
				event = StringName(hurt["event"])
				harm = hurt["harm"]
	var relief := {}
	for rule in content.need_relief_definitions():
		if not rule.action_id.equals(action.id) or (event != &"" and rule.event_type.value != event):
			continue
		var drop: float = absf(rule.delta)
		if rule.relief_property_id != null:
			var value = world.get_instance_property(candidate.bindings.get_subject(rule.target_role), rule.relief_property_id)
			drop = 0.0 if value == null else float(value)
		if event == &"":
			event = rule.event_type.value
		if drop > 0.0:
			relief[rule.drive_id] = drop
	if event == &"":
		for resolution in content.action_resolution_definitions():
			if resolution.action_id.equals(action.id):
				event = resolution.outcomes[0].event_type.value
				break
	if event == &"":
		return
	var cues: Array = FeatureCues.derive(action, candidate.bindings, believed, content, &"actor")
	ledger.record(action.id.value, kinds, event, relief, harm)
	ledger.teach(action.id.value, kinds, cues, {"relief": relief, "pressed": relief.keys(), "harm": harm})
