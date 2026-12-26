class_name KnowledgeRecordLoader
extends RefCounted

## Shape of the records of what Wilson believes when a run begins, in a scenario or
## a profile: an action relieves a need, in itself or with whatever shows a
## capability, or a property value, in a role. A low confidence is an intuition. A
## record with "harm" in place of a need says instead that the action hurts, with
## whatever is of a quality (QualityDefinition): what he minds from birth.

const MutationResult = preload("res://src/domain/core/mutation_result.gd")

const KEYS: Array[String] = ["action", "need", "confidence", "expected_relief", "role", "capability", "property", "value"]


const HARM_KEYS: Array[String] = ["action", "role", "quality", "confidence", "harm"]


static func load_records(records) -> MutationResult:
	if not (records is Array):
		return _failure("knowledge must be an Array")
	var result: Array = []
	for record in records:
		if record is Dictionary and record.has("harm"):
			if record.size() != HARM_KEYS.size() or not record.has_all(HARM_KEYS):
				return _failure("knowledge of harm requires exactly %s" % ", ".join(HARM_KEYS))
			for key in ["confidence", "harm"]:
				if not (record[key] is int or record[key] is float) or not (float(record[key]) > 0.0 and float(record[key]) <= 1.0):
					return _failure("knowledge %s must be within (0,1]" % key)
			result.append({
				"action": StringName(record["action"]), "need": &"", "confidence": float(record["confidence"]), "expected_relief": float(record["harm"]),
				"role": StringName(record["role"]), "capability": &"", "property": &"", "value": "", "quality": StringName(record["quality"]),
			})
			continue
		if not (record is Dictionary) or not record.has_all(["action", "need", "confidence", "expected_relief"]) \
				or record.has("property") != record.has("value") \
				or (record.has("capability") and record.has("property")) \
				or record.has("role") != (record.has("capability") or record.has("property")) \
				or record.keys().any(func(key): return not KEYS.has(String(key))):
			return _failure("knowledge requires action, need, confidence, expected_relief and optionally role with capability, or with property and value")
		for key in ["confidence", "expected_relief"]:
			var number = record[key]
			if not (number is int or number is float) or not (float(number) > 0.0 and float(number) <= 1.0):
				return _failure("knowledge %s must be within (0,1]" % key)
		if record.has("value") and (not (record["value"] is String) or String(record["value"]).is_empty()):
			return _failure("knowledge value must be a symbol or a band name")
		result.append({
			"action": StringName(record["action"]), "need": StringName(record["need"]),
			"confidence": float(record["confidence"]), "expected_relief": float(record["expected_relief"]),
			"role": StringName(record.get("role", "")), "capability": StringName(record.get("capability", "")),
			"property": StringName(record.get("property", "")), "value": String(record.get("value", "")), "quality": &"",
		})
	return MutationResult.success(&"knowledge_loaded", result)


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_knowledge_shape", [message])
