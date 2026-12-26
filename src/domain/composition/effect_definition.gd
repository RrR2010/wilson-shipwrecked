class_name EffectDefinition
extends "res://src/domain/content/content_definition.gd"

## A named change with its parameters and their bounds, over one operation in code
## (DOMAIN_CATALOGS.md §18). The mind never reads the effect, only the traits of the
## event it leaves to see.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const CHANGE_STATE: StringName = &"change_state"
const TRANSFER: StringName = &"transfer"
const EMIT: StringName = &"emit"
const REMOVE: StringName = &"remove"
## The closed set of operations, with the parameters each takes. TYPE_FLOAT has a
## default, a min and a max; the others have a default. All are required.
const OPERATIONS := {
	CHANGE_STATE: {&"axis": TYPE_STRING_NAME, &"amount": TYPE_FLOAT},
	TRANSFER: {&"axis": TYPE_STRING_NAME, &"rate": TYPE_FLOAT},
	&"relate": {&"relation": TYPE_STRING_NAME},
	&"unrelate": {&"relation": TYPE_STRING_NAME},
	&"split": {&"pieces": TYPE_FLOAT, &"piece_form": TYPE_STRING_NAME, &"releases_contents": TYPE_BOOL},
	&"become": {&"form": TYPE_STRING_NAME, &"material": TYPE_STRING_NAME},
	&"create": {&"object": TYPE_STRING_NAME, &"count": TYPE_FLOAT},
	REMOVE: {},
	&"move": {&"distance": TYPE_FLOAT},
	EMIT: {},
	&"change_body": {&"need": TYPE_STRING_NAME, &"amount": TYPE_FLOAT},
}
## Those the World carries out so far. A rule may not use another.
const CARRIED_OUT: Array[StringName] = [CHANGE_STATE, TRANSFER, EMIT, REMOVE]
## Those that use up the thing they happen to, so a chain through them must end.
const CONSUMING: Array[StringName] = [REMOVE, &"split"]
const KEYS: Array[String] = ["id", "operation", "parameters", "event", "event_traits", "perceived_by", "emits"]
const EVENT_TRAITS: Array[StringName] = [&"sudden", &"gradual", &"destroys", &"loud", &"harmful", &"pleasant", &"gives", &"takes"]
const SENSES: Array[StringName] = [&"look", &"handle", &"open", &"hear", &"smell"]

var id: StringName
var operation: StringName
## name -> {default, min, max}
var parameters: Dictionary = {}
## The event it leaves to see, or &"" when only the state shows.
var event: StringName
var event_traits: Array[StringName] = []
var perceived_by: Array[StringName] = []
## [{stimulus, strength}], to what touches the thing.
var emits: Array = []


## Why the record is no effect, or "".
static func problem(record: Dictionary) -> String:
	if not (record.get("operation") is String) or not OPERATIONS.has(StringName(record["operation"])):
		return "unknown operation %s" % record.get("operation")
	var wanted: Dictionary = OPERATIONS[StringName(record["operation"])]
	var given = record.get("parameters")
	if not (given is Dictionary):
		return "parameters must be a Dictionary"
	for name in wanted:
		if not given.has(String(name)):
			return "parameter %s is missing" % name
	for name in given:
		if not wanted.has(StringName(name)):
			return "operation %s takes no parameter %s" % [record["operation"], name]
		var found := _parameter_problem(given[name], wanted[StringName(name)])
		if found != "":
			return "parameter %s %s" % [name, found]
	if record.has("event") != record.has("event_traits") or record.has("event") != record.has("perceived_by"):
		return "event, event_traits and perceived_by go together"
	if record.has("event"):
		if not TraitSchema.is_name(record["event"]):
			return "event must be a name"
		for pair in [["event_traits", EVENT_TRAITS], ["perceived_by", SENSES]]:
			if not (record[pair[0]] is Array) or record[pair[0]].is_empty() \
					or not record[pair[0]].all(func(name): return name is String and pair[1].has(StringName(name))):
				return "%s must be among %s" % pair
	if StringName(record["operation"]) == EMIT and record.get("emits", []) == []:
		return "emits is missing"
	return TraitSchema.emissions_problem(record.get("emits", []))


static func _parameter_problem(parameter: Variant, type: int) -> String:
	if not (parameter is Dictionary) or not parameter.has("default"):
		return "needs a default"
	if type != TYPE_FLOAT:
		if parameter.size() != 1 or (type == TYPE_BOOL) != (parameter["default"] is bool) or (type == TYPE_STRING_NAME) != TraitSchema.is_name(parameter["default"]):
			return "takes only a default of its kind"
		return ""
	if parameter.size() != 3 or not parameter.has_all(["min", "max"]) or not parameter.values().all(func(value): return TraitSchema.is_number(value)):
		return "needs a default, a min and a max"
	if float(parameter["default"]) < float(parameter["min"]) or float(parameter["default"]) > float(parameter["max"]):
		return "has its default out of its bounds"
	return ""


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	operation = StringName(record["operation"])
	for name in record["parameters"]:
		parameters[StringName(name)] = record["parameters"][name].duplicate()
	event = StringName(record.get("event", ""))
	event_traits.assign(record.get("event_traits", []).map(func(name): return StringName(name)))
	perceived_by.assign(record.get("perceived_by", []).map(func(name): return StringName(name)))
	emits = TraitSchema.emissions(record.get("emits", []))


## The state axis it changes, or &"".
func axis_id() -> StringName:
	return StringName(parameters[&"axis"]["default"]) if parameters.has(&"axis") else &""


func stable_key() -> String:
	return String(id)
