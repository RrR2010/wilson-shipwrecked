class_name CapabilityInteractionReport
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

## Derived capability/interaction report (#155; DOMAIN_PROCEDURAL_COMPOSITION.md §4).
## Computed from one sealed ContentRegistry. Never authored, never read by simulation.
##
## Graph: entities provide capabilities, categories and base properties; requirement,
## effect, odds and environmental/derivation/process sites consume them. Tags and
## properties are keyed by DomainId.key() strings, the same keys used in predicates.
##
## Flags:
##   unused_tag              an admitted capability is declared but no site reads it
##                           (reserved capabilities are exempt; they are counted instead)
##   unsatisfiable_requirement  a requirement, outcome condition, assembly slot,
##                           environmental or renewal requirement no entity combination can meet
##   unprovided_term         a capability or category term no entity provides
##   isolated_entity         no tag or base property of the entity is read or written by any site
##
## Transformations link their source, result and by-products, and growth links its
## product, and a hosted assembly links its host, so those are not isolated.
##
## Not evaluated: gaining_cycle. Load already refuses a SCALE above 1, so no transfer
## can raise a quantity or a property. The other rules in DOMAIN_OPERATIONS.md §15 need
## content to say which properties are nutrition, mass, freshness, wear or progress,
## which way is better and what a change consumes; it cannot yet.

const MAX_FREE_LEAVES := 16
const NOT_EVALUATED: Array[String] = ["gaining_cycle"]
const KIND_PREFIX := {"CapabilityId": "capability", "CategoryId": "category", "PropertyId": "property"}
const PROVIDABLE_KINDS := ["CapabilityId", "CategoryId", "PropertyId"]

var _registry
var _providers: Dictionary = {}
var _consumers: Dictionary = {}
var _nodes: Dictionary = {}
var _edges := 0
var _sites := 0
var _unanalysed := 0
var _flags: Dictionary = {}
var _entity_tags: Array = []
var _reserved_awaiting := 0
var _transformed: Dictionary = {}
var _transformations := 0
var _growth_rules := 0


## Returns {flags: Array[{kind, subject, detail}], not_evaluated: Array[String], counts: Dictionary}.
static func analyse(registry) -> Dictionary:
	var report = CapabilityInteractionReport.new()
	return report._run(registry)


func _run(registry) -> Dictionary:
	_registry = registry
	_collect_entities()
	_collect_sites()
	_collect_transformations()
	_collect_growth()
	_check_tags()
	var flags: Array = _flags.values()
	flags.sort_custom(func(a, b): return "%s|%s" % [a.kind, a.subject] < "%s|%s" % [b.kind, b.subject])
	return {
		"flags": flags,
		"not_evaluated": NOT_EVALUATED.duplicate(),
		"counts": _counts(flags),
	}


# --- graph construction -------------------------------------------------------

func _collect_entities() -> void:
	for definition in _registry.entity_definitions():
		var label := "entity:%s" % String(definition.id.value)
		var description: Dictionary = definition.describe()
		var tags: Array = []
		for family in ["capabilities", "categories", "properties"]:
			for key in description.get(family, []):
				tags.append(String(key))
		_add_node(label)
		for key in tags:
			_providers[key] = int(_providers.get(key, 0)) + 1
			_add_node(key)
			_edges += 1
		_entity_tags.append({"label": label, "tags": tags})


func _collect_sites() -> void:
	for action in _registry.action_definitions():
		var site := "action:%s" % String(action.id.value)
		_check_predicate(site, action.requirements)
	for resolution in _registry.action_resolution_definitions():
		var base := "resolution:%s" % String(resolution.definition_id)
		if resolution.outcomes.is_empty():
			_consume_effects(base, resolution.effects)
			continue
		for outcome in resolution.outcomes:
			var site := "%s/outcome:%s" % [base, String(outcome.id)]
			if outcome.condition != null:
				_check_predicate(site, outcome.condition)
			if outcome.odds != null:
				for term in outcome.odds.terms:
					_consume(site, term.property_id.key())
			_consume_effects(site, outcome.effects)
	for assembly in _registry.assembly_definitions():
		for slot in assembly.slots:
			var site := "assembly:%s/%s" % [String(assembly.id.value), String(slot.id.value)]
			_check_predicate(site, slot.accepted_component_predicate, slot.optional)
		# The whole stands for its parts, so it is connected through its slots.
		if assembly.host != null:
			_transformed["entity:%s" % String(assembly.host.value)] = true
	for response in _registry.environmental_response_definitions():
		var site := "environmental_response:%s" % String(response.id)
		if response.required_capability != null:
			_check_predicate(site, RequirementPredicate.has_capability(&"subject", response.required_capability))
		_consume(site, response.target_property.key())
		if response.susceptibility_property != null:
			_consume(site, response.susceptibility_property.key())
	for renewal in _registry.quantity_replenishment_definitions():
		var site := "renewal:%s" % String(renewal.id)
		if renewal.required_capability != null:
			_check_predicate(site, RequirementPredicate.has_capability(&"subject", renewal.required_capability))
		if renewal.requirement != null:
			_check_predicate(site, renewal.requirement)
		if renewal.partner_requirement != null:
			_check_predicate(site + "/partner", renewal.partner_requirement)
		_consume(site, renewal.capacity_property.key())
	for derivation in _registry.property_derivation_definitions():
		var site := "derivation:%s" % String(derivation.id)
		for selector in derivation.input_selectors:
			_consume(site, selector.property_id.key())
		_consume(site, derivation.output_property.key())
	for process in _registry.dynamic_process_definitions():
		_consume("dynamic_process:%s" % String(process.id), process.target_property.key())
	for rule in _registry.protection_rule_definitions():
		var site := "protection_rule:%s" % String(rule.id)
		_consume(site, rule.coverage_property.key())
		_consume(site, rule.strength_property.key())
	for failure in _registry.relation_failure_definitions():
		_consume("relation_failure:%s" % String(failure.id), failure.monitored_property.key())


func _collect_transformations() -> void:
	for transformation in _registry.transformation_definitions():
		var site := "transformation:%s" % String(transformation.id)
		var source := "entity:%s" % String(transformation.source_type.value)
		var result := "entity:%s" % String(transformation.result_type.value)
		if transformation.requirement != null:
			_check_predicate(site, transformation.requirement)
		_add_node(site)
		_edges += 2
		_transformed[source] = true
		_transformed[result] = true
		for by_product in transformation.by_products:
			_edges += 1
			_transformed["entity:%s" % String(by_product["result_type"].value)] = true
		_transformations += 1


func _collect_growth() -> void:
	for growth in _registry.growth_definitions():
		var site := "growth:%s" % String(growth.id)
		_check_predicate(site, RequirementPredicate.has_capability(&"subject", growth.required_capability))
		if growth.requirement != null:
			_check_predicate(site, growth.requirement)
		_edges += 1
		_transformed["entity:%s" % String(growth.product_type.value)] = true
		_growth_rules += 1


func _consume_effects(site: String, effects: Array) -> void:
	for effect in effects:
		if effect.kind == ActionEffect.Kind.SET_PROPERTY or effect.kind == ActionEffect.Kind.CHANGE_PROPERTY:
			_consume(site, String(effect.semantic_id.key()))


func _consume(site: String, domain_key) -> void:
	var key: String = String(domain_key)
	_add_node(site)
	_add_node(key)
	if not _consumers.has(key):
		_consumers[key] = []
	if not _consumers[key].has(site):
		_consumers[key].append(site)
	_edges += 1


func _add_node(name: String) -> void:
	_nodes[name] = true


# --- requirement satisfiability -----------------------------------------------

func _check_predicate(site: String, predicate, optional: bool = false) -> void:
	_sites += 1
	_add_node(site)
	if predicate == null:
		return
	var leaves: Array = []
	_collect_leaves(predicate, site, leaves)
	var unprovided: Dictionary = {}
	var free_keys: Array = []
	var free_index: Dictionary = {}
	for leaf in leaves:
		if _is_forced_false(leaf):
			unprovided[_term_key(leaf)] = true
		elif not free_index.has(leaf.key):
			free_index[leaf.key] = free_keys.size()
			free_keys.append(leaf.key)
	for term in unprovided.keys():
		_add_flag("unprovided_term", site, "no entity provides %s" % _display(term))
	if free_keys.size() > MAX_FREE_LEAVES:
		_unanalysed += 1
		return
	if not _is_satisfiable(predicate, free_index, free_keys.size()):
		var detail := "no combination of entities meets this requirement"
		if optional:
			detail += " (slot is optional; it can never be filled)"
		_add_flag("unsatisfiable_requirement", site, detail)


func _collect_leaves(node, site: String, leaves: Array) -> void:
	match node.kind:
		RequirementPredicate.Kind.ALL_OF, RequirementPredicate.Kind.ANY_OF, RequirementPredicate.Kind.NOT:
			for child in node.children:
				_collect_leaves(child, site, leaves)
		RequirementPredicate.Kind.HELD_IF:
			_collect_leaves(node.children[0], site, leaves)
		RequirementPredicate.Kind.HAS_CAPABILITY, RequirementPredicate.Kind.HAS_CATEGORY, RequirementPredicate.Kind.PROPERTY_COMPARE:
			_consume(site, node.semantic_id.key())
			leaves.append({"node": node, "key": _leaf_key(node)})
		_:
			leaves.append({"node": node, "key": _leaf_key(node)})


func _is_forced_false(leaf: Dictionary) -> bool:
	var node = leaf.node
	if node.kind != RequirementPredicate.Kind.HAS_CAPABILITY and node.kind != RequirementPredicate.Kind.HAS_CATEGORY:
		return false
	return int(_providers.get(String(node.semantic_id.key()), 0)) == 0


func _term_key(leaf: Dictionary) -> String:
	return String(leaf.node.semantic_id.key())


func _leaf_key(node) -> String:
	var semantic: String = String(node.semantic_id.key()) if node.semantic_id != null else ""
	return "%d|%s|%s|%s|%d|%s" % [node.kind, node.role_name, node.other_role_name, semantic, node.compare_op, str(node.expected_value)]


func _is_satisfiable(predicate, free_index: Dictionary, count: int) -> bool:
	for mask in range(1 << count):
		if _evaluate(predicate, free_index, mask):
			return true
	return false


func _evaluate(node, free_index: Dictionary, mask: int) -> bool:
	match node.kind:
		RequirementPredicate.Kind.ALL_OF:
			for child in node.children:
				if not _evaluate(child, free_index, mask):
					return false
			return true
		RequirementPredicate.Kind.ANY_OF:
			for child in node.children:
				if _evaluate(child, free_index, mask):
					return true
			return false
		RequirementPredicate.Kind.NOT:
			return not _evaluate(node.children[0], free_index, mask)
		RequirementPredicate.Kind.HELD_IF:
			# Never excludes a thing: it can be taken first, or acted on where it is.
			return true
	if _is_forced_false({"node": node}):
		return false
	return ((mask >> int(free_index[_leaf_key(node)])) & 1) == 1


# --- tag and entity checks ----------------------------------------------------

func _check_tags() -> void:
	for capability in CapabilityCatalog.ADMITTED:
		var key: String = String(DomainId.capability(capability).key())
		var declared := int(_providers.get(key, 0))
		if declared > 0 and not _consumers.has(key):
			_add_flag("unused_tag", "capability:%s" % String(capability), "declared by %d entit%s; no site reads it" % [declared, "y" if declared == 1 else "ies"])
	for capability in CapabilityCatalog.RESERVED:
		var key: String = String(DomainId.capability(capability).key())
		if int(_providers.get(key, 0)) > 0 and not _consumers.has(key):
			_reserved_awaiting += 1
	for entry in _entity_tags:
		var connected := _transformed.has(entry.label)
		for key in entry.tags:
			if _consumers.has(key):
				connected = true
				break
		if not connected:
			_add_flag("isolated_entity", entry.label, "no capability, category or property of this entity is read or written by any site")



func _add_flag(kind: String, subject: String, detail: String) -> void:
	_flags["%s|%s" % [kind, subject]] = {"kind": kind, "subject": subject, "detail": detail}


func _counts(flags: Array) -> Dictionary:
	var isolated := 0
	for flag in flags:
		if flag.kind == "isolated_entity":
			isolated += 1
	return {
		"entities": _entity_tags.size(),
		"transformations": _transformations,
		"growth_rules": _growth_rules,
		"sites": _sites,
		"nodes": _nodes.size(),
		"edges": _edges,
		"unanalysed_sites": _unanalysed,
		"isolated_entities": isolated,
		"reserved_awaiting_consumer": _reserved_awaiting,
	}


static func _display(key: String) -> String:
	var split := key.find(":")
	var kind := key.substr(0, split)
	return "%s:%s" % [KIND_PREFIX.get(kind, kind), key.substr(split + 1)]
