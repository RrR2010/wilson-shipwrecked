class_name KnowledgeRecordLoader
extends RefCounted

## Shape of the records of what Wilson believes when a run begins, in a scenario or
## a profile: an action relieves a need, in itself or with whatever shows a
## capability, or a property value, in a role. A low confidence is an intuition.

const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")

const KEYS: Array[String] = ["action", "need", "confidence", "expected_relief", "role", "capability", "property", "value"]


static func load_records(records) -> MutationResult:
	if not (records is Array):
		return _failure("knowledge must be an Array")
	var result: Array = []
	for record in records:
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
		if record.has("capability") and not CapabilityCatalog.is_known(StringName(record["capability"])):
			return _failure("knowledge names an unknown capability: %s" % record["capability"])
		if record.has("value") and (not (record["value"] is String) or String(record["value"]).is_empty()):
			return _failure("knowledge value must be a symbol or a band name")
		result.append({
			"action": StringName(record["action"]), "need": StringName(record["need"]),
			"confidence": float(record["confidence"]), "expected_relief": float(record["expected_relief"]),
			"role": StringName(record.get("role", "")), "capability": StringName(record.get("capability", "")),
			"property": StringName(record.get("property", "")), "value": String(record.get("value", "")),
		})
	return MutationResult.success(&"knowledge_loaded", result)


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_knowledge_shape", [message])
