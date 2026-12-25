class_name RoleBinding
extends RefCounted

## Local action/pattern role bindings. These bindings are transient and never
## become persistent world identity.

var _values: Dictionary = {}
## Derived from _values; bind() drops them.
var _names: Array[StringName] = []
var _key := ""
var _derived := false


func bind(role_name: StringName, subject) -> void:
	assert(role_name != &"", "RoleBinding role cannot be empty")
	assert(subject != null, "RoleBinding subject cannot be null")
	_values[role_name] = subject
	_derived = false


func has(role_name: StringName) -> bool:
	return _values.has(role_name)


func get_subject(role_name: StringName):
	return _values.get(role_name)


func duplicate_binding():
	var copy = new()
	for role_name in _values.keys():
		copy.bind(role_name, _values[role_name])
	return copy


func role_names() -> Array[StringName]:
	_derive()
	return _names.duplicate()


func stable_key() -> String:
	_derive()
	return _key


func _derive() -> void:
	if _derived:
		return
	_names.assign(_values.keys())
	_names.sort_custom(func(a, b): return String(a) < String(b))
	var parts: Array[String] = []
	for role_name in _names:
		parts.append("%s=%s" % [String(role_name), _values[role_name].sort_key()])
	_key = "|".join(parts)
	_derived = true
