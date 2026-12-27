class_name RunStats
extends RefCounted

## Adds up the samples of StatsProbe over a run. Plain data, bounded in size however
## long the run goes: totals by id, a capped log and a needs series that halves its
## resolution when full.
##
## Which events are thefts, blows or worth a line comes from the `config` dictionary
## (content/stats_look.json), so this file names no content.
##
## Example:
##   var stats := RunStats.new(config)
##   stats.add(StatsProbe.read(run, null, view, {}))
##   print(stats.seconds, stats.activity)

const Rhythm = preload("res://src/infrastructure/presentation/stats/run_rhythm.gd")
const LOG_SIZE := 500
## A feeling about the same thing is told again only after this long.
const FELT_AGAIN_SECONDS := 180.0
const SERIES_SIZE := 360

var config: Dictionary
## Seconds of simulation added up.
var seconds := 0.0
var last_seconds := -1.0
var activity: Dictionary = {}  # activity key -> seconds
var actions: Dictionary = {}  # act -> {result event: times}
var places: Dictionary = {}  # place -> {seconds, visits}
var needs: Dictionary = {}  # need -> {sum (value x seconds), high (seconds), max, now}
var feelings: Dictionary = {}  # emotion -> {times, seconds, peak}
var works: Dictionary = {}  # work -> {state, parts, started, completed, abandoned}
var thefts: Dictionary = {}  # "thief|from" -> times
var blows: Dictionary = {}  # thing that hit him -> times
var given: Dictionary = {}  # event of a blow he gave -> times
var health_lost := 0.0
var vitality := -1.0
var weather := ""
var place := ""
## [seconds, kind, data] of what stood out, the oldest dropped first.
var log: Array = []
## [seconds, {need: value}] every `every` seconds.
var series: Array = []
var every := 5.0
## Walking, quiet stretches, repeats and feelings on screen.
var rhythm: Rhythm
var _felt: Dictionary = {}
var _told: Dictionary = {}  # "emotion|about" -> when it was last logged
## His execution seen under way: {id, act, done}.
var _open: Dictionary = {}


func _init(p_config: Dictionary = {}) -> void:
	config = p_config
	rhythm = Rhythm.new(config.get("rhythm", {}), config.get("face", {}))


func add(sample: Dictionary) -> void:
	# 1. The time since the sample before goes to what he was doing and where he was.
	var now: float = sample.seconds
	var elapsed := 0.0 if last_seconds < 0.0 else maxf(0.0, now - last_seconds)
	last_seconds = now
	seconds += elapsed
	if elapsed > 0.0:
		activity[sample.activity] = activity.get(sample.activity, 0.0) + elapsed
	_add_place(sample, elapsed)
	_add_needs(sample, elapsed)
	_add_feelings(sample, elapsed)
	_add_acts(sample)
	rhythm.add(sample, elapsed)
	for event in sample.events:
		_add_event(now, event)
	_add_works(now, sample.works)
	if weather != "" and sample.weather != weather:
		_note(now, "weather", {"weather": sample.weather})
	weather = sample.weather


func _add_place(sample: Dictionary, elapsed: float) -> void:
	var held: Dictionary = places.get_or_add(sample.place, {"seconds": 0.0, "visits": 0})
	held.seconds += elapsed
	if sample.place == place:
		return
	if held.visits == 0 and place != "":
		_note(sample.seconds, "place", {"place": sample.place})
	held.visits += 1
	place = sample.place


func _add_needs(sample: Dictionary, elapsed: float) -> void:
	var high: float = config.get("high_need", 0.7)
	for id in sample.needs:
		var name := String(id)
		var value: float = sample.needs[id]
		var held: Dictionary = needs.get_or_add(name, {"sum": 0.0, "high": 0.0, "max": 0.0, "now": 0.0})
		held.sum += value * elapsed
		held.high += elapsed if value >= high else 0.0
		held.max = maxf(held.max, value)
		held.now = value
	# Health is what goes down; recovering does not undo what was lost.
	if vitality >= 0.0:
		health_lost += maxf(0.0, vitality - sample.vitality)
	vitality = sample.vitality
	if series.is_empty() or sample.seconds - series[-1][0] >= every:
		var point := {}
		for id in sample.needs:
			point[String(id)] = sample.needs[id]
		series.append([sample.seconds, point])
		if series.size() > SERIES_SIZE:
			series = range(0, series.size(), 2).map(func(index): return series[index])
			every *= 2.0


func _add_feelings(sample: Dictionary, elapsed: float) -> void:
	for emotion in sample.affect:
		var held: Dictionary = feelings.get_or_add(emotion, {"times": 0, "seconds": 0.0, "peak": 0.0})
		held.seconds += elapsed
		held.peak = maxf(held.peak, sample.affect[emotion])
		if _felt.has(emotion):
			continue
		held.times += 1
		var about: String = sample.feelings.get(emotion, {}).get("about", "")
		var key := "%s|%s" % [emotion, about]
		if sample.affect[emotion] >= config.get("strong_feeling", 0.6) and sample.seconds - _told.get(key, -INF) >= FELT_AGAIN_SECONDS:
			_told[key] = sample.seconds
			_note(sample.seconds, "feeling", {"emotion": emotion, "about": about})
	_felt = sample.affect


## Counts act x result, and an act that stopped with no outcome as "interrupted".
func _add_acts(sample: Dictionary) -> void:
	for outcome in sample.outcomes:
		if outcome.id == _open.get("id"):
			_open.done = true
		if outcome.result != "":
			_count(actions.get_or_add(outcome.act, {}), outcome.result)
	if sample.running.get("id") == _open.get("id"):
		return
	if not _open.is_empty() and not _open.done:
		_count(actions.get_or_add(_open.act, {}), "interrupted")
	_open = {}
	if not sample.running.is_empty():
		var done: bool = sample.outcomes.any(func(outcome): return outcome.id == sample.running.id)
		_open = {"id": sample.running.id, "act": sample.running.act, "done": done}


func _add_event(now: float, event: Dictionary) -> void:
	# 1. Another being taking or biting something.
	if not event.mine and event.by != "" and config.get("theft_events", []).has(event.event):
		_count(thefts, "%s|%s" % [event.by, event.from])
		_note(now, "theft", event)
	# 2. Something hitting him.
	elif event.on_him and config.get("blow_events", []).has(event.event):
		_count(blows, event.source)
		_note(now, "blow", event)
	# 3. A blow of his own, and the events the data marks as worth a line.
	else:
		if event.mine and config.get("given_events", []).has(event.event):
			_count(given, event.event)
		if config.get("notable_events", []).has(event.event):
			_note(now, "event", event)


func _add_works(now: float, held: Dictionary) -> void:
	for id in held:
		var is_new := not works.has(id)
		var work: Dictionary = works.get_or_add(id, {"state": "", "parts": 0, "started": now, "completed": 0, "abandoned": 0})
		if is_new:
			_note(now, "work", {"work": id, "state": "started"})
		work.parts = held[id].parts
		if work.state == held[id].state:
			continue
		var was: String = work.state
		work.state = held[id].state
		if work.has(work.state):
			work[work.state] += 1
		# Being born active is already told as "started".
		if was != "" or work.state != "active":
			_note(now, "work", {"work": id, "state": work.state})


func _count(into: Dictionary, key: String) -> void:
	into[key] = into.get(key, 0) + 1


func _note(now: float, kind: String, data: Dictionary) -> void:
	log.append([now, kind, data])
	if log.size() > LOG_SIZE:
		log.pop_front()
