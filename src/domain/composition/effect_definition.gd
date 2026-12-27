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
const SPLIT: StringName = &"split"
const BECOME: StringName = &"become"
const UNRELATE: StringName = &"unrelate"
## What lies loose on the thing or hangs from it comes down, each by chance.
const LET_FALL: StringName = &"let_fall"
## The thing itself goes some way, away from whoever set it off.
const MOVE: StringName = &"move"
## Whoever struck the thing gets the blow back.
const STRIKE_BACK: StringName = &"strike_back"
## What joins the parts of one thing: the only relation an effect undoes so far.
const PARTS: StringName = &"parts"
## In place of a form or a material: that of the part itself.
const SAME: StringName = &"same"
const FEWEST_PIECES := 2
const MOST_PIECES := 4
## The closed set of operations, with the parameters each takes. TYPE_FLOAT has a
## default, a min and a max; the others have a default. All are required.
const OPERATIONS := {
	CHANGE_STATE: {&"axis": TYPE_STRING_NAME, &"amount": TYPE_FLOAT},
	TRANSFER: {&"axis": TYPE_STRING_NAME, &"rate": TYPE_FLOAT},
	&"relate": {&"relation": TYPE_STRING_NAME},
	UNRELATE: {&"relation": TYPE_STRING_NAME},
	SPLIT: {&"pieces": TYPE_FLOAT, &"piece_form": TYPE_STRING_NAME, &"bits_form": TYPE_STRING_NAME, &"releases_contents": TYPE_BOOL},
	BECOME: {&"form": TYPE_STRING_NAME, &"material": TYPE_STRING_NAME},
	&"create": {&"object": TYPE_STRING_NAME, &"count": TYPE_FLOAT},
	REMOVE: {},
	MOVE: {&"distance": TYPE_FLOAT},
	LET_FALL: {&"share": TYPE_FLOAT, &"reach": TYPE_FLOAT},
	STRIKE_BACK: {},
	EMIT: {},
	&"change_body": {&"need": TYPE_STRING_NAME, &"amount": TYPE_FLOAT},
}
## Those the World carries out so far. A rule may not use another.
const CARRIED_OUT: Array[StringName] = [CHANGE_STATE, TRANSFER, EMIT, REMOVE, SPLIT, BECOME, UNRELATE, LET_FALL, MOVE, STRIKE_BACK]
## Those that use up the thing they happen to, so a chain through them must end.
const CONSUMING: Array[StringName] = [REMOVE, SPLIT, UNRELATE]
## After these the thing is not what it was.
const TURNING: Array[StringName] = [REMOVE, SPLIT, BECOME, UNRELATE]
const KEYS: Array[String] = ["id", "operation", "parameters", "event", "event_traits", "perceived_by", "emits", "unfolds"]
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
## Seconds its event goes on (EventDefinition.unfolds).
var unfolds := 0.0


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
	if StringName(record["operation"]) == SPLIT and (float(given["pieces"]["min"]) < FEWEST_PIECES or float(given["pieces"]["max"]) > MOST_PIECES):
		return "pieces are from %d to %d" % [FEWEST_PIECES, MOST_PIECES]
	if StringName(record["operation"]) == UNRELATE and StringName(given["relation"]["default"]) != PARTS:
		return "undoes %s, and nothing undoes other than %s yet" % [given["relation"]["default"], PARTS]
	if record.has("event") != record.has("event_traits") or record.has("event") != record.has("perceived_by"):
		return "event, event_traits and perceived_by go together"
	if record.has("event"):
		if not TraitSchema.is_name(record["event"]):
			return "event must be a name"
		for pair in [["event_traits", EVENT_TRAITS], ["perceived_by", SENSES]]:
			if not (record[pair[0]] is Array) or record[pair[0]].is_empty() \
					or not record[pair[0]].all(func(name): return name is String and pair[1].has(StringName(name))):
				return "%s must be among %s" % pair
	if record.has("unfolds") and (not record.has("event") or not TraitSchema.is_number(record["unfolds"]) or float(record["unfolds"]) < 0.0 or float(record["unfolds"]) > 8.0):
		return "unfolds takes up to 8 seconds of an event"
	if StringName(record["operation"]) == EMIT and record.get("emits", []) == [] and not record.has("event"):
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
	unfolds = float(record.get("unfolds", 0.0))
	emits = TraitSchema.emissions(record.get("emits", []))


## Whether the thing is gone or another kind of thing after it.
func turns() -> bool:
	return TURNING.has(operation)


## The default of a parameter that is a name.
func name_of(parameter: StringName) -> StringName:
	return StringName(parameters[parameter]["default"])


## The state axis it changes, or &"".
func axis_id() -> StringName:
	return StringName(parameters[&"axis"]["default"]) if parameters.has(&"axis") else &""


func stable_key() -> String:
	return String(id)
