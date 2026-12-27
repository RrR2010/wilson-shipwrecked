class_name OneStepConsequence
extends RefCounted

## What an act may make a thing show is worth what having that would do for a
## bodily need now, times the chance the act gives it, times a discount for the
## extra step (DOMAIN_OPERATIONS.md §13). Exactly one step: the value counts
## only authored acts that need that capability and nothing else of one thing;
## no plan is made and nothing is chained. Reads his ledger, needs, beliefs and
## the authored actions; stores nothing.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")

var _ledger
var _drives
var _content
var _actor_role: StringName
## capability -> the acts that need it and nothing else of one thing, from the
## sealed content, derived on first use.
var _uses: Dictionary = {}
## Null unless kept: capability|need -> the best use, while needs do not change.
var _best = null


func _init(ledger, drives, content, actor_role: StringName = &"actor") -> void:
	assert(ledger != null and drives != null and content != null, "OneStepConsequence requires ledger, needs and content")
	_ledger = ledger
	_drives = drives
	_content = content
	_actor_role = actor_role


## For an asker whose needs and ledger stay as they are from now on.
func keep_uses() -> void:
	if _best == null:
		_best = {}


## True when an act he believes in would turn a thing showing `capability` into
## relief for one of these needs.
func useful(capability: StringName, need_ids: Array) -> bool:
	return need_ids.any(func(need_id): return not _best_use(capability, need_id).is_empty())


## Per bodily need, the best indirect worth of this act with these participants:
## [{need, value, detail}], in need order. Boredom takes none. `chances`, when
## given, keeps for this act and these participants the chance of each thing shown.
func motives(action: StringName, kinds: Dictionary, cues: Array, bindings, believed, chances = null) -> Array:
	var pressing: Array = []
	var boredom: Array = _content.need_set().boredom_ids()
	for need_id in _drives.need_ids():
		if not boredom.has(need_id) and _drives.pressure(need_id) > 0.0:
			pressing.append(need_id)
	if pressing.is_empty():
		return []
	var best := {}
	for line in _ledger.hunches_of(action):
		if not line.effect.begins_with(ExperienceLedger.GIVES):
			continue
		var given := StringName(line.effect.trim_prefix(ExperienceLedger.GIVES))
		var gives_chance: float = -1.0 if chances == null else chances.get(given, -1.0)
		if gives_chance < 0.0:
			# With one in front of him that shows it already, there is nothing to gain.
			if bindings.role_names().any(func(role): return believed.property_value(bindings.get_subject(role), given) == true):
				gives_chance = 0.0
			else:
				gives_chance = _ledger.chance(action, kinds, line.effect, cues)
			if chances != null:
				chances[given] = gives_chance
		if gives_chance <= 0.0:
			continue
		for need_id in pressing:
			var use: Dictionary
			if _best == null:
				use = _best_use(given, need_id)
			else:
				var key := "%s|%s" % [given, need_id]
				if not _best.has(key):
					_best[key] = _best_use(given, need_id)
				use = _best[key]
			if use.is_empty():
				continue
			var value := Rules.consequence_value(gives_chance, use.value)
			if value > 0.0 and (not best.has(need_id) or value > best[need_id].value):
				best[need_id] = {"need": need_id, "value": value, "detail": {
					"gives": String(given), "gives_chance": gives_chance, "via": String(use.via),
					"value": use.value, "chance": use.chance, "share": use.share,
				}}
	return pressing.filter(func(need_id): return best.has(need_id)).map(func(need_id): return best[need_id])


## A thing of the `made` kind he does not have, judged by what using one did in his
## own tries: per pressing bodily need, [{need, value, detail}]. A hunch is not
## enough, and without anything of the kind he used it on it gives nothing.
## `present_kinds` holds the kinds at hand.
func tool_motives(made: StringName, present_kinds: Dictionary) -> Array:
	# Making it is one more step before what it does.
	return _from_tries(func(entry):
		return entry.kinds.keys().any(func(role): return role != Responses.TARGET and role != _actor_role and entry.kinds[role] == made) \
			and (not entry.kinds.has(Responses.TARGET) or present_kinds.has(entry.kinds[Responses.TARGET])),
		Rules.INDIRECT_DISCOUNT, {"makes": String(made)})


## Things of these kinds hang out of reach from a participant: worth what using one
## did in his own tries, times the chance that the act brings one down.
func bringing_down_motives(action: StringName, kinds: Dictionary, down_chance: float, cues: Array, hanging: Dictionary) -> Array:
	var best := {}
	for kind in hanging:
		var chance := down_chance
		for capability in hanging[kind]:
			chance = maxf(chance, _ledger.chance(action, kinds, ExperienceLedger.GIVES + String(capability), cues))
		if chance <= 0.0:
			continue
		for motive in _from_tries(func(entry): return entry.kinds.get(Responses.TARGET) == kind,
				Rules.INDIRECT_DISCOUNT * chance, {"brings_down": String(kind)}):
			if not best.has(motive.need) or motive.value > best[motive.need].value:
				best[motive.need] = motive
	return _drives.need_ids().filter(func(need_id): return best.has(need_id)).map(func(need_id): return best[need_id])


## Per pressing bodily need the best his own tries that `fits` admits did for it,
## times `factor`.
func _from_tries(fits: Callable, factor: float, about: Dictionary) -> Array:
	var boredom: Array = _content.need_set().boredom_ids()
	var pressing: Array = _drives.need_ids().filter(func(need_id):
		return not boredom.has(need_id) and _drives.pressure(need_id) > 0.0)
	var best := {}
	if pressing.is_empty():
		return []
	for entry in _ledger.entries():
		if entry.tries == 0 or not fits.call(entry):
			continue
		var effects: Array = entry.occurred.keys()
		effects.sort()
		for effect in effects:
			var chance: float = float(entry.occurred[effect]) / float(entry.tries)
			for need_id in pressing:
				var value := 0.0
				if effect.begins_with(ExperienceLedger.GIVES):
					var use := _best_use(StringName(effect.trim_prefix(ExperienceLedger.GIVES)), need_id)
					if not use.is_empty():
						value = Rules.consequence_value(chance, use.value)
				elif effect == ExperienceLedger.FEELS + String(need_id):
					var share := Rules.deficit_share(_drives.value(need_id), entry.expected_drop(need_id, 0.0), _drives.calm_below(need_id))
					value = Rules.need_relief(_drives.pressure(need_id), share, chance)
				value *= factor
				if value > 0.0 and (not best.has(need_id) or value > best[need_id].value):
					var detail := {"did": effect, "via": String(entry.action), "chance": chance}
					detail.merge(about)
					best[need_id] = {"need": need_id, "value": value, "detail": detail}
	return pressing.filter(func(need_id): return best.has(need_id)).map(func(need_id): return best[need_id])


## The act he believes in most for this need, among those a thing showing only
## `capability` allows. It is a thing of no known kind, so only hunches speak.
func _best_use(capability: StringName, need_id: StringName) -> Dictionary:
	var effect := ExperienceLedger.FEELS + String(need_id)
	var result := {}
	for name in _acts_using(capability):
		var chance: float = _ledger.predict(name, effect, [HunchTable.BASE])
		var share := Rules.deficit_share(_drives.value(need_id), _ledger.hunch_size(name, effect), _drives.calm_below(need_id))
		var value: float = Rules.need_relief(_drives.pressure(need_id), share, chance)
		if value > 0.0 and (result.is_empty() or value > result.value):
			result = {"via": name, "value": value, "chance": chance, "share": share}
	return result


func _acts_using(capability: StringName) -> Array:
	if not _uses.has(capability):
		var names: Array = []
		for action in _content.action_definitions():
			var roles: Array = action.roles.filter(func(role): return role != _actor_role)
			if roles.size() == 1 \
					and FeatureCues.required_labels(action.requirements).keys() == [FeatureCues.label(roles[0], capability)]:
				names.append(action.id.value)
		_uses[capability] = names
	return _uses[capability]
