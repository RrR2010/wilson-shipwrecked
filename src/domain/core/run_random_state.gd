class_name RunRandomState
extends RefCounted

## Persisted gameplay randomness for one run: the run seed and the decision counter.
##
## Decision draws are keyed, not streamed. A draw is a pure function of
## (run seed, decision number, key), so it does not depend on how many other draws
## happened before it, on their order, or on Godot's global RNG. Adding or
## reordering unrelated keys therefore changes no other draw.
##
## The hash is MurmurHash3 x86_32, implemented here with masked 32-bit arithmetic.
## Its output therefore does not depend on Godot's built-in hash() or on signed
## 64-bit overflow. The run seed keeps all 64 bits; persistence stores it as a
## decimal string so JSON number precision cannot alter it.

const MASK32 := 0xFFFFFFFF
const _C1 := 0xCC9E2D51
const _C2 := 0x1B873593
const _LANE_HIGH_SEED := 0x9747B28C
const _UNIT_DENOMINATOR := 9007199254740992.0  # 2^53

var run_seed: int
var decision_number: int


func _init(p_run_seed: int = 0, p_decision_number: int = 0) -> void:
	assert(p_decision_number >= 0, "Decision number must be non-negative")
	run_seed = p_run_seed
	decision_number = p_decision_number


## Advances the decision counter and returns the new decision number.
func advance_decision() -> int:
	decision_number += 1
	return decision_number


## Uniform draw in [0,1) for a key within the current decision.
func unit(key: String) -> float:
	return keyed_unit(run_seed, decision_number, key)


## Uniform integer in [0,count) for a key within the current decision.
func below(key: String, count: int) -> int:
	assert(count > 0, "below requires a positive count")
	return mini(int(floor(unit(key) * float(count))), count - 1)


## Pure keyed draw in [0,1). Two calls with equal arguments always agree.
static func keyed_unit(p_run_seed: int, p_decision_number: int, key: String) -> float:
	var bytes := PackedByteArray()
	_append_int64(bytes, p_run_seed)
	_append_int64(bytes, p_decision_number)
	var key_bytes := key.to_utf8_buffer()
	_append_uint32(bytes, key_bytes.size())
	bytes.append_array(key_bytes)
	var low := murmur3_32(bytes, 0)
	var high := murmur3_32(bytes, _LANE_HIGH_SEED)
	# 53 bits fill a double mantissa exactly, so the result is uniform on [0,1).
	var bits53 := ((high & 0x1FFFFF) << 32) | low
	return float(bits53) / _UNIT_DENOMINATOR


## MurmurHash3 x86_32 over raw bytes. Returns an unsigned 32-bit value.
static func murmur3_32(bytes: PackedByteArray, seed_value: int) -> int:
	var h := seed_value & MASK32
	var length := bytes.size()
	var block_count := length / 4
	for block_index in range(block_count):
		var offset := block_index * 4
		var k := int(bytes[offset]) | (int(bytes[offset + 1]) << 8) | (int(bytes[offset + 2]) << 16) | (int(bytes[offset + 3]) << 24)
		k = _mul32(k, _C1)
		k = _rotl32(k, 15)
		k = _mul32(k, _C2)
		h ^= k
		h = _rotl32(h, 13)
		h = (_mul32(h, 5) + 0xE6546B64) & MASK32

	var tail_offset := block_count * 4
	var tail_length := length & 3
	if tail_length > 0:
		var k1 := 0
		if tail_length >= 3:
			k1 ^= int(bytes[tail_offset + 2]) << 16
		if tail_length >= 2:
			k1 ^= int(bytes[tail_offset + 1]) << 8
		k1 ^= int(bytes[tail_offset])
		k1 = _mul32(k1, _C1)
		k1 = _rotl32(k1, 15)
		k1 = _mul32(k1, _C2)
		h ^= k1

	h ^= length
	h ^= h >> 16
	h = _mul32(h, 0x85EBCA6B)
	h ^= h >> 13
	h = _mul32(h, 0xC2B2AE35)
	h ^= h >> 16
	return h & MASK32


# Returns (a * b) mod 2^32 for a, b in [0, 2^32), splitting b so no intermediate
# product exceeds 2^48.
static func _mul32(a: int, b: int) -> int:
	var low_part := a * (b & 0xFFFF)
	var high_part := ((a * (b >> 16)) & 0xFFFF) << 16
	return (low_part + high_part) & MASK32


static func _rotl32(value: int, shift: int) -> int:
	return ((value << shift) | (value >> (32 - shift))) & MASK32


static func _append_uint32(bytes: PackedByteArray, value: int) -> void:
	for shift in [0, 8, 16, 24]:
		bytes.append((value >> shift) & 0xFF)


static func _append_int64(bytes: PackedByteArray, value: int) -> void:
	for shift in [0, 8, 16, 24, 32, 40, 48, 56]:
		bytes.append((value >> shift) & 0xFF)
