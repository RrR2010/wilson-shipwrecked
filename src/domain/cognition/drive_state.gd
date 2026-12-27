class_name DriveState
extends RefCounted

const DriveAdvanceResult = preload("res://src/domain/cognition/drive_advance_result.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")

enum UrgencyBand { CALM, PRESSING, URGENT }

## Ids of the core needs that code still names; the set of needs itself is data.
const HUNGER: StringName = &"hunger"
const ENERGY: StringName = &"energy"
const COMFORT: StringName = &"comfort"
const STIMULATION: StringName = &"stimulation"

const PRESSING_ENTER := 0.55
const PRESSING_EXIT := 0.45
const URGENT_ENTER := 0.80
const URGENT_EXIT := 0.70

var _need_ids: Array[StringName]
var _values: Dictionary = {}
var _curves: Dictionary
var _bands: Dictionary = {}
## Needs that have pressed him at least once: above PRESSING_EXIT, where urgency starts.
var _felt: Dictionary = {}
## The need he is seeing to, act after act, and how many acts that is; empty for none.
var _relief_need: StringName = &""
var _relief_acts := 0


func _init(initial_values: Dictionary = {}, need_set = null) -> void:
	var needs = need_set if need_set != null else NeedSet.core()
	_need_ids = needs.ids()
	_curves = needs.curves()
	for drive_id in initial_values:
		if not _need_ids.has(drive_id):
			assert(false, "Unknown drive: %s" % String(drive_id))
	for drive_id in _need_ids:
		var value := float(initial_values.get(drive_id, 0.0))
		assert(is_finite(value), "Drive values must be finite")
		assert(value >= 0.0 and value <= 1.0, "Drive values must be within [0,1]")
		_values[drive_id] = value
		_bands[drive_id] = _band_from_value(value)
		_note_felt(drive_id)


func need_ids() -> Array[StringName]:
	return _need_ids.duplicate()


func has_need(drive_id: StringName) -> bool:
	return _values.has(drive_id)


func value(drive_id: StringName) -> float:
	_assert_drive(drive_id)
	return float(_values[drive_id])


func band(drive_id: StringName) -> int:
	_assert_drive(drive_id)
	return int(_bands[drive_id])


func urgency(drive_id: StringName) -> float:
	_assert_drive(drive_id)
	var drive_value := value(drive_id)
	var calm := calm_below(drive_id)
	if drive_value <= calm:
		return 0.0
	return clampf((drive_value - calm) / (1.0 - calm), 0.0, 1.0)


## Where this need stops asking. One he is seeing to asks until it is satisfied.
func calm_below(drive_id: StringName) -> float:
	var satisfied: float = _curves[drive_id]["satisfied_at"]
	return satisfied if drive_id == _relief_need and satisfied >= 0.0 else PRESSING_EXIT


## He takes up an act to relieve this need, one more of a sitting or the first.
func take_up_relief(drive_id: StringName) -> void:
	_assert_drive(drive_id)
	if float(_curves[drive_id]["satisfied_at"]) < 0.0:
		end_relief()
		return
	_relief_acts = _relief_acts + 1 if drive_id == _relief_need else 1
	_relief_need = drive_id


func end_relief() -> void:
	_relief_need = &""
	_relief_acts = 0


func relief_need() -> StringName:
	return _relief_need


func relief_acts() -> int:
	return _relief_acts


## How many acts one sitting for this need may take.
func most_relief_acts(drive_id: StringName) -> int:
	return int(_curves[drive_id]["in_a_row"])


func restore_relief(drive_id: StringName, acts: int) -> void:
	assert(acts >= 0 and (drive_id == &"") == (acts == 0), "A sitting has a need and at least one act")
	if drive_id != &"":
		_assert_drive(drive_id)
	_relief_need = drive_id
	_relief_acts = acts


## Urgency bent by the need's curve: what it weighs in decisions.
func pressure(drive_id: StringName) -> float:
	return pow(urgency(drive_id), _curves[drive_id]["exponent"])


## need id -> NeedSet.curves(), the run's own.
func curves() -> Dictionary:
	return _curves.duplicate(true)


## Wilson's own curves, over the content's: need id -> exponent.
func set_curves(exponents: Dictionary) -> void:
	for drive_id in exponents:
		if _curves.has(drive_id):
			_curves[drive_id]["exponent"] = float(exponents[drive_id])


func set_value(drive_id: StringName, new_value: float) -> void:
	_assert_drive(drive_id)
	assert(is_finite(new_value), "Drive values must be finite")
	assert(new_value >= 0.0 and new_value <= 1.0, "Drive values must be within [0,1]")
	_values[drive_id] = new_value
	_bands[drive_id] = _band_from_value(new_value)
	_note_felt(drive_id)


func advance(elapsed: float, rates_per_second: Dictionary) -> DriveAdvanceResult:
	assert(is_finite(elapsed) and elapsed >= 0.0, "Drive advance elapsed must be finite and non-negative")
	var previous := snapshot_values()
	var crossings: Array[StringName] = []
	for drive_id in _need_ids:
		var rate := float(rates_per_second.get(drive_id, 0.0))
		assert(is_finite(rate), "Drive progression rates must be finite")
		var previous_band := int(_bands[drive_id])
		var next_value := clampf(float(_values[drive_id]) + rate * elapsed, 0.0, 1.0)
		var next_band := _band_with_hysteresis(previous_band, next_value)
		_values[drive_id] = next_value
		_bands[drive_id] = next_band
		_note_felt(drive_id)
		if next_band > previous_band:
			crossings.append(drive_id)
	return DriveAdvanceResult.new(previous, snapshot_values(), crossings)


func has_felt(drive_id: StringName) -> bool:
	return _felt.has(drive_id)


## In need order.
func felt_needs() -> Array:
	return _need_ids.filter(func(drive_id): return _felt.has(drive_id))


func restore_felt(drive_ids: Array) -> void:
	for drive_id in drive_ids:
		_assert_drive(drive_id)
		_felt[drive_id] = true


func snapshot_values() -> Dictionary:
	return _values.duplicate(true)


func restore_values(values: Dictionary) -> void:
	for drive_id in _need_ids:
		assert(values.has(drive_id), "Drive snapshot missing %s" % String(drive_id))
		set_value(drive_id, float(values[drive_id]))


func _note_felt(drive_id: StringName) -> void:
	if float(_values[drive_id]) > PRESSING_EXIT:
		_felt[drive_id] = true


func _band_from_value(drive_value: float) -> int:
	if drive_value >= URGENT_ENTER:
		return UrgencyBand.URGENT
	if drive_value >= PRESSING_ENTER:
		return UrgencyBand.PRESSING
	return UrgencyBand.CALM


func _band_with_hysteresis(previous_band: int, drive_value: float) -> int:
	match previous_band:
		UrgencyBand.CALM:
			if drive_value >= URGENT_ENTER:
				return UrgencyBand.URGENT
			if drive_value >= PRESSING_ENTER:
				return UrgencyBand.PRESSING
		UrgencyBand.PRESSING:
			if drive_value >= URGENT_ENTER:
				return UrgencyBand.URGENT
			if drive_value < PRESSING_EXIT:
				return UrgencyBand.CALM
		UrgencyBand.URGENT:
			if drive_value < PRESSING_EXIT:
				return UrgencyBand.CALM
			if drive_value < URGENT_EXIT:
				return UrgencyBand.PRESSING
	return previous_band


func _assert_drive(drive_id: StringName) -> void:
	if not _values.has(drive_id):
		assert(false, "Unknown drive: %s" % String(drive_id))
