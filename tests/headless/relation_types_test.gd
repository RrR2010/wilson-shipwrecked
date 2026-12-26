extends SceneTree

## The relation traits declared in content/core_relations.json, as the systems read
## them. The lists are the behaviour the systems had before they read traits.

const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

var _failures: Array[String] = []


func _init() -> void:
	_expect(RelationType.LOCATION, [&"held_by", &"carried_by", &"attached_to", &"inside", &"on_top_of", &"hangs_from", &"at_place"])
	_expect(RelationType.STORED, [&"held_by", &"carried_by", &"attached_to", &"inside", &"on_top_of", &"hangs_from"])
	_expect(RelationType.PLACE, [&"at_place"])
	_expect(RelationType.POSSESSION, [&"held_by", &"carried_by"])
	_expect(RelationType.IN_HAND, [&"held_by"])
	_expect(RelationType.EXCLUSIVE_INVENTORY, [&"held_by", &"carried_by", &"inside"])
	_expect(RelationType.BOUND, [&"held_by", &"carried_by", &"attached_to", &"inside"])
	_expect(RelationType.SEEN_WITH_OTHER_END, [&"held_by", &"carried_by", &"attached_to", &"on_top_of", &"hangs_from"])
	_expect(RelationType.LOOSE, [&"on_top_of", &"hangs_from"])
	_expect(RelationType.OUT_OF_REACH, [&"hangs_from"])
	_expect(RelationType.CONCEALS, [&"inside"])
	_expect(RelationType.BINDS_PART, [&"attached_to"])
	if RelationTypes.has_trait(&"undeclared", RelationType.LOCATION):
		_failures.append("an undeclared relation type has no traits")
	if _failures.is_empty():
		print("PASS relation_types_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL relation_types_test: %d failure(s)" % _failures.size())
	quit(1)


func _expect(trait_name: StringName, expected: Array) -> void:
	var actual := RelationTypes.with_trait(trait_name)
	if Array(actual) != expected:
		_failures.append("%s: expected %s, got %s" % [trait_name, expected, actual])
