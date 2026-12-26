class_name EpisodeMemory
extends RefCounted

## What stays with Wilson of one strong moment: how it felt, what it was about and
## how much of that he still has. It loses strength and detail apart from each other
## (GUARDS_AND_CALIBRATION.md §11.18). `traits` keeps the first look of the thing so
## that living it again can bring it back; everything he does with a memory goes by
## `recalled`, which holds only what is left.

const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")

## Seconds since he last lived it after which each level of detail goes.
const DETAIL_SECONDS: Array[float] = [600.0, 1800.0, 3600.0]
const VAGUEST := 3
## What goes at the second loss: he no longer knows just what it was.
const CLOSE_DETAIL: Array[StringName] = [ThingLikeness.KIND, &"size", &"form", &"material"]
const HALF_LIFE := 5400.0
## A memory that will never go keeps at least this share of what it was.
const LASTING_FLOOR := 0.5
## How much of the feeling a memory this vague still wakes.
const CLARITY: Array[float] = [1.0, 0.9, 0.7, 0.45]
const STRENGTH_STEP := 0.000001

var emotion: StringName
## What happened: the id of the perceived event, or of the appraisal without one.
var happening: StringName
var harm := 0.0
## How strongly it was felt.
var felt: float
## characteristic -> value, as it was
var traits: Dictionary
## Its detail when it was made: what it can come back to and no further.
var first_level := 0
var level := 0
## The one characteristic left at the vaguest level.
var kept: StringName = &""
var lived_at := 0.0
## Strength at `touched_at`; what it is now follows from the two.
var strength: float
var touched_at := 0.0
## Negative until it first comes to mind.
var recalled_at := -1.0
var lasting := false
var _recalled = null


static func of(p_emotion: StringName, p_happening: StringName, p_felt: float, p_harm: float, p_traits: Dictionary, now: float):
	assert(p_emotion != &"" and p_happening != &"" and not p_traits.is_empty(), "A memory is of a feeling about something")
	var result = new()
	result.emotion = p_emotion
	result.happening = p_happening
	result.felt = snappedf(clampf(p_felt, 0.0, 1.0), STRENGTH_STEP)
	result.harm = clampf(p_harm, 0.0, 1.0)
	result.traits = p_traits.duplicate()
	result.strength = result.felt
	result.lived_at = now
	result.touched_at = now
	return result


## How many times slower than usual this one fades. The one place where what kind of
## Wilson he is may one day make good or bad memories last.
func pace() -> float:
	return 1.0


func strength_at(now: float) -> float:
	var left: float = strength * pow(0.5, (now - touched_at) / (HALF_LIFE * pace()))
	return maxf(left, felt * LASTING_FLOOR) if lasting else left


## What is left of the thing: characteristic -> value. Read only.
func recalled() -> Dictionary:
	if _recalled == null:
		_recalled = {}
		for name in traits:
			if _is_left(name):
				_recalled[name] = traits[name]
	return _recalled


func _is_left(name: StringName) -> bool:
	if level >= VAGUEST:
		return name == kept
	if level >= 1 and (name == ThingLikeness.INDIVIDUAL or String(name).begins_with(ThingLikeness.BAND)):
		return false
	if level < 2 or not CLOSE_DETAIL.has(name):
		return true
	# What it was stays when nothing else would tell it from any other thing.
	return name == ThingLikeness.KIND and not traits.keys().any(func(other):
		return not CLOSE_DETAIL.has(other) and other != ThingLikeness.CATEGORY \
				and other != ThingLikeness.INDIVIDUAL and not String(other).begins_with(ThingLikeness.BAND))


func is_due_to_blur(now: float) -> bool:
	return level < VAGUEST and now - lived_at >= DETAIL_SECONDS[level] * pace()


## `rarity` says of [name, value] how many things he knows share it; only asked when
## a single characteristic is to stay.
func blur(rarity: Callable) -> void:
	assert(level < VAGUEST, "Nothing vaguer than the vaguest")
	if level + 1 == VAGUEST:
		kept = _rarest(rarity)
	level += 1
	_recalled = null


func _rarest(rarity: Callable) -> StringName:
	# What says least only stays when there is nothing else.
	var names: Array = recalled().keys().filter(func(name): return name != ThingLikeness.CATEGORY)
	if names.is_empty():
		return ThingLikeness.CATEGORY
	var ranked: Array = names.map(func(name): return [int(rarity.call(name, traits[name])), -ThingLikeness.weight_of(name), String(name)])
	ranked.sort()
	return StringName(ranked[0][2])


## Brought to mind: stronger again, up to what it was, and no clearer.
func recall(now: float, share: float) -> void:
	var held := strength_at(now)
	strength = snappedf(held + (felt - held) * clampf(share, 0.0, 1.0), STRENGTH_STEP)
	touched_at = now
	recalled_at = now


## Lived again: as clear and as strong as it ever was, or stronger.
func relive(now: float, p_felt: float, p_harm: float) -> void:
	felt = maxf(felt, snappedf(clampf(p_felt, 0.0, 1.0), STRENGTH_STEP))
	harm = maxf(harm, p_harm)
	strength = felt
	touched_at = now
	lived_at = now
	if level != first_level:
		level = first_level
		_recalled = null
