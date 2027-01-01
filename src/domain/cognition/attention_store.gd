class_name AttentionStore
extends "res://src/domain/core/state_owner.gd"

## Wilson cognition owner of where his attention is: the moments he is giving to what
## just happened, what he has been busy with lately, how his latest tries went and how
## often he has seen each kind of thing happen. All of it is bounded and fades
## (GUARDS_AND_CALIBRATION.md §11.19).

## Following something still going on.
const WATCH: StringName = &"watch"
## Taking in how it ended when nothing about it moved him.
const LOOK: StringName = &"look"
## Looking around where he has just arrived.
const LOOK_AROUND: StringName = &"look_around"
## Stopped before something unlike what he knows.
const NOTICE: StringName = &"notice"
## He looks at a work of his and lets it go.
const GIVE_UP: StringName = &"give_up"
## Nothing is the matter after a good meal: he lets the world be.
const PAUSE: StringName = &"pause"

const MAX_MOMENTS := 3
const MOMENT_SECONDS := 8.0
const TRAIL := 5
const TRAIL_SECONDS := 180.0
const TRY_SECONDS := 120.0
const HOPE_AFTER_TRY := 0.6
const MAX_TRIES := 6
const MAX_SEEN := 48
## After an odd act, this many others come first.
const ODD_APART := 9
## So long something new stays on his mind, and so long he then lets others be.
const ENCOUNTER_SECONDS := 30.0
const ENCOUNTER_APART := 60.0
const MAX_STRANGE := 12
## So long after one pause before he takes another.
const PAUSE_APART := 240.0

## What he is giving a moment to, the present one first: {kind, left, subject}. `kind`
## is one of the above or an emotion; `subject` a RuntimeWorldRef or null.
var _moments: Array = []
## What he did lately, the latest first: {action, subjects, kinds, purpose, regard, age}.
var _trail: Array = []
## What he tried and got nothing from, the latest last: what -> [times in a row, age].
var _tries: Dictionary = {}
## "event|kind" -> how often he saw it, the one seen longest ago first.
var _seen: Dictionary = {}
## What he saw something begin to happen to, or null.
var watching = null
## What the activity under way is for: {of: its key, purpose}; see Purpose.
var intent := {"of": "", "purpose": ""}
## How much of a look at how it ends the activity under way has earned, 0 to 1.
var regard := 0.0
## Whether the activity under way is an odd one, and how many he took up since the last.
var odd := false
var since_odd := ODD_APART
## Seconds since he last just looked at the world.
var leisure_age := 3600.0
## Things of kinds he has not been near yet, the latest seen last.
var strange: Array = []
## The new thing on his mind, or null, whether he still senses it or tries (FirstEncounter),
## and the seconds since he came upon it.
var encounter = null
var encounter_stage := 0
var encounter_age := ENCOUNTER_APART
## The spot he keeps to, or null without points, and the seconds he has kept to it.
var stay_at = null
var stay_seconds := 0.0
## The place he was last found in, by id name.
var place := ""
## "place|id" or "thing|kind" -> times met. Bounded by what content holds.
var _met: Dictionary = {}
## Need -> the highest band (DriveState) it has shown since it was last calm, whether he
## has just been eased enough for a pause, and the seconds since the last one.
var shown_needs: Dictionary = {}
var eased := false
var pause_age := PAUSE_APART
## The site of a work he has just given up, or null, and whether he let go of what he was
## only after: each waits for his hands to be free, then has its moment.
var giving_up = null
var dropping := false


func moment():
	return null if _moments.is_empty() else _moments[0]


func moments() -> Array:
	return _moments.duplicate(true)


func give(moments: Array) -> void:
	_moments = []
	for one in moments.slice(0, MAX_MOMENTS):
		assert(one.kind != &"" and is_finite(one.left) and one.left > 0.0, "A moment has a kind and lasts")
		_moments.append({"kind": one.kind, "left": minf(one.left, MOMENT_SECONDS), "subject": one.subject})
		# The goal a pause brought to mind.
		if one.has("thought"):
			_moments[-1]["thought"] = one.thought


func drop_moments() -> void:
	_moments = []


## True when the last of his moments ended in this time.
func pass_moment(elapsed: float) -> bool:
	if _moments.is_empty():
		return false
	_moments[0].left -= elapsed
	if _moments[0].left > 0.00001:
		return false
	_moments.pop_front()
	return _moments.is_empty()


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	leisure_age = minf(leisure_age + elapsed, 3600.0)
	encounter_age = minf(encounter_age + elapsed, ENCOUNTER_APART)
	pause_age = minf(pause_age + elapsed, PAUSE_APART)
	if encounter_age >= ENCOUNTER_SECONDS:
		encounter = null
	for done in _trail:
		done.age += elapsed
	_trail = _trail.filter(func(done): return done.age < TRAIL_SECONDS)
	for what in _tries.keys():
		_tries[what][1] += elapsed
		if _tries[what][1] >= TRY_SECONDS:
			_tries.erase(what)


## He is at `point`: the same spot while within `metres` of it.
func stay(point, elapsed: float, metres: float) -> void:
	if point != null and (stay_at == null or stay_at.distance_to(point) > metres):
		stay_at = point
		stay_seconds = 0.0
	else:
		stay_seconds = minf(3600.0, stay_seconds + elapsed)


## How often he had met it before now; counts this time.
func meet(what: String) -> int:
	var before: int = _met.get(what, 0)
	_met[what] = mini(before + 1, 1000)
	return before


func see_strange(subject) -> void:
	if strange.any(func(one): return one.equals(subject)):
		return
	strange.append(subject)
	if strange.size() > MAX_STRANGE:
		strange.pop_front()


## `subject` null when a look at it is all.
func come_upon(subject) -> void:
	encounter = subject
	encounter_stage = 0
	encounter_age = 0.0


func has_met(what: String) -> bool:
	return _met.has(what)


## The latest first. Read-only use.
func trail() -> Array:
	return _trail


func remember_done(action: StringName, subjects: Array, kinds: Array, purpose: String, of_regard: float = 0.0) -> void:
	assert(action != &"", "What he did has a name")
	_trail.push_front({"action": action, "subjects": subjects.duplicate(), "kinds": kinds.duplicate(), "purpose": purpose, "regard": of_regard, "age": 0.0})
	if _trail.size() > TRAIL:
		_trail.pop_back()


## He takes up something new.
func take_up(is_odd: bool) -> void:
	odd = is_odd
	since_odd = 0 if is_odd else mini(since_odd + 1, ODD_APART)


## Times in a row that this came to nothing lately.
func tries(what: String) -> int:
	return _tries[what][0] if _tries.has(what) else 0


## What is left of the hope in it: from the second vain try in a row on, less each time.
func hope(action: StringName, bindings) -> float:
	return pow(HOPE_AFTER_TRY, maxi(0, tries(try_of(action, bindings)) - 1))


## One more try of the same that came to nothing. Returns how many in a row.
func count_try(what: String) -> int:
	var count := tries(what) + 1
	_tries.erase(what)
	_tries[what] = [count, 0.0]
	if _tries.size() > MAX_TRIES:
		_tries.erase(_tries.keys()[0])
	return count


## It worked. Returns how many tries had come to nothing before.
func end_tries(what: String) -> int:
	var before := tries(what)
	_tries.erase(what)
	return before


## What a try is told apart by: the act and the things in it.
static func try_of(action: StringName, bindings) -> String:
	return "%s|%s" % [action, bindings.stable_key()]


## How often he had seen it before now, counting this time from now on.
func see(what: String) -> int:
	var before: int = _seen.get(what, 0)
	_seen.erase(what)
	_seen[what] = mini(before + 1, 1000)
	if _seen.size() > MAX_SEEN:
		_seen.erase(_seen.keys()[0])
	return before


func seen(what: String) -> int:
	return _seen.get(what, 0)


func snapshot_entries() -> Dictionary:
	return {
		"moments": _moments.duplicate(true), "trail": _trail.duplicate(true), "tries": _tries.keys().map(func(what): return [what, _tries[what][0], _tries[what][1]]),
		"seen": _seen.keys().map(func(what): return [what, _seen[what]]), "leisure_age": leisure_age, "regard": regard, "odd": odd, "since_odd": since_odd,
		"watching": watching, "intent": intent.duplicate(),
		"stay_at": stay_at, "stay_seconds": stay_seconds, "place": place,
		"strange": strange.duplicate(), "encounter": encounter, "encounter_stage": encounter_stage, "encounter_age": encounter_age,
		"met": _met.keys().map(func(what): return [what, _met[what]]),
		"shown_needs": shown_needs.keys().map(func(need_id): return [need_id, shown_needs[need_id]]), "eased": eased, "pause_age": pause_age,
		"giving_up": giving_up, "dropping": dropping,
	}


## Puts back what snapshot_entries gave.
func restore(entries: Dictionary) -> void:
	assert(entries.moments.size() <= MAX_MOMENTS and entries.trail.size() <= TRAIL and entries.seen.size() <= MAX_SEEN, "Saved attention exceeds its bounds")
	_moments = entries.moments
	_trail = entries.trail
	_tries = {}
	for held in entries.tries:
		_tries[held[0]] = [held[1], held[2]]
	_seen = {}
	for pair in entries.seen:
		_seen[pair[0]] = pair[1]
	leisure_age = entries.leisure_age
	regard = entries.regard
	odd = entries.odd
	since_odd = entries.since_odd
	watching = entries.watching
	intent = entries.intent
	stay_at = entries.stay_at
	stay_seconds = entries.stay_seconds
	place = entries.place
	strange = entries.strange
	encounter = entries.encounter
	encounter_stage = entries.encounter_stage
	encounter_age = entries.encounter_age
	shown_needs = {}
	for pair in entries.shown_needs:
		shown_needs[pair[0]] = pair[1]
	eased = entries.eased
	pause_age = entries.pause_age
	giving_up = entries.giving_up
	dropping = entries.dropping
	_met = {}
	for pair in entries.met:
		_met[pair[0]] = pair[1]
