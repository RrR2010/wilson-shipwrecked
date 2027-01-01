class_name ThoughtRow
extends RefCounted

## Turns a thought record (Thought.to_record) into the row to show, in its fixed
## order. Each place is {place, family, key}, where family is a section of the icon
## map, or "object" or "trait". It knows no picture.


static func of(record: Dictionary) -> Array:
	var row: Array = []
	# What he is after comes first, then what with and how.
	var purpose: String = record.get("purpose", "") if record["mode"] == "thinking" else ""
	if purpose.contains(":"):
		_add(row, "purpose", purpose.get_slice(":", 0), purpose.get_slice(":", 1))
	else:
		_add(row, "purpose", "purpose", purpose)
	var target: Dictionary = record.get("target", {})
	# Where it takes him; a place he has not been to stays unknown.
	if record.has("place"):
		row.append({"place": "where", "family": "place", "key": record["place"]["id"], "known": record["place"]["known"]})
	if record.has("work"):
		row.append({"place": "target", "family": "work", "key": record["work"], "over": record.get("over", false)})
	elif not target.is_empty():
		_add_thing(row, "target", target)
	elif record.has("need") and row.is_empty():
		_add(row, "target", "need", record["need"])
	if record["mode"] == "remembering":
		if record.has("happened"):
			_add(row, "happened", "happened", record["happened"])
		else:
			_add(row, "emotion", "emotion", record.get("emotion", ""))
		return row
	if record.has("held"):
		_add_thing(row, "held", record["held"])
	_add(row, "intent", "intent", record.get("intent", ""))
	if record.has("obstacle"):
		_add(row, "obstacle", "state", "%s:%s" % [record["obstacle"]["axis"], record["obstacle"]["band"]])
	_add(row, "emotion", "emotion", record.get("emotion", ""))
	return row


static func _add(row: Array, place: String, family: String, key: String) -> void:
	if key != "":
		row.append({"place": place, "family": family, "key": key})


static func _add_thing(row: Array, place: String, thing: Dictionary) -> void:
	if thing.has("object"):
		row.append({"place": place, "family": "object", "key": thing["object"], "category": thing.get("category", "")})
	elif thing.has("trait"):
		row.append({"place": place, "family": "trait", "key": thing["trait"], "value": thing["value"]})
	else:
		for family in ["category", "cause"]:
			_add(row, place, family, thing.get(family, ""))
