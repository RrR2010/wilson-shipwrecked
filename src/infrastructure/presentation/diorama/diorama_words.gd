class_name DioramaWords
extends RefCounted

## What the player reads, by id, from a data file for one language. An id without
## words shows as itself and is noted in `missing`.

var _data: Dictionary
var missing: Dictionary = {}


func _init(data: Dictionary) -> void:
	_data = data


func of(family: String, id: String) -> String:
	var found = _data.get(family, {}).get(id)
	if found == null:
		missing["%s:%s" % [family, id]] = true
		return id.replace("_", " ")
	return found


## Adds words that a part of the screen keeps beside its own code.
func add(family: String, more: Dictionary) -> void:
	_data.get_or_add(family, {}).merge(more)


func has(family: String, id: String) -> bool:
	return _data.get(family, {}).has(id)


## One reason of a decision (RunView), in words: what it is about, else its kind.
func reason(record: Dictionary) -> String:
	for id in ["%s:%s" % [record.term, record.key], "%s:*" % record.term]:
		if _data["reasons"].has(id):
			return _data["reasons"][id].replace("{need}", _named("needs", record.key)).replace("{emotion}", _named("emotions", String(record.key).get_slice("|", 0))).replace("{work}", _named("works", record.key))
	return of("reasons", record.term)


## What he is after (Purpose), in words.
func purpose(id: String) -> String:
	return of("purposes", id)


func _named(family: String, id: String) -> String:
	return _data[family].get(id, "")
