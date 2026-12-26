class_name SaveTextCodec
extends RefCounted

## The one way saved state becomes text and back: whatever writes or reads a save
## goes through this pair. A value comes back with the same types, the same float
## bits and the same dictionary key order.
##
## It is JSON, but not every value is written as JSON writes it. JSON.parse_string
## gives every number back as a float, and its number parser is not correctly
## rounded: even 17 digits do not return the same double. So an int is written as
## "i:<digits>", a float that is not a small whole number as "f:<16 hex digits>"
## (its IEEE 754 bits, little endian) and a StringName as "n:<name>"; a String that
## looks like one of these is written behind "s:". Dictionary keys must be Strings.

## Whole floats below this have at most 15 digits, which any parser reads exactly.
const PLAIN_LIMIT := 1.0e15
const PREFIXES: Array[String] = ["f:", "i:", "n:", "s:"]


static func encode(value: Variant) -> String:
	return JSON.stringify(_tagged(value), "", false, true)


## Null when the text is not JSON.
static func decode(text: String) -> Variant:
	var parsed = JSON.parse_string(text)
	return null if parsed == null else _untagged(parsed)


static func _tagged(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL:
			return value
		TYPE_INT:
			return "i:%d" % value
		TYPE_FLOAT:
			return value if _is_plain(value) else "f:" + _bits_of(value)
		TYPE_STRING:
			return "s:" + value if PREFIXES.has(value.left(2)) else value
		TYPE_STRING_NAME:
			return "n:" + String(value)
		TYPE_ARRAY:
			return value.map(_tagged)
		TYPE_DICTIONARY:
			var result := {}
			for key in value:
				assert(key is String, "A saved dictionary needs String keys: %s" % [key])
				result[key] = _tagged(value[key])
			return result
	assert(false, "A saved value cannot be of type %d: %s" % [typeof(value), value])
	return null


static func _untagged(value: Variant) -> Variant:
	if value is String:
		match value.left(2):
			"f:":
				return value.substr(2).hex_decode().decode_double(0)
			"i:":
				return value.substr(2).to_int()
			"n:":
				return StringName(value.substr(2))
			"s:":
				return value.substr(2)
		return value
	if value is Array:
		return value.map(_untagged)
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _untagged(value[key])
		return result
	return value


static func _is_plain(value: float) -> bool:
	# The last test tells -0.0 from 0.0.
	return is_finite(value) and absf(value) < PLAIN_LIMIT and value == floorf(value) \
		and not (value == 0.0 and 1.0 / value < 0.0)


static func _bits_of(value: float) -> String:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()
