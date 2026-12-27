extends SceneTree

## How a run reads to someone watching: how often he changes what he does, whether one
## thing leads to the next, how far apart they are, what he carries, and whether he is
## well. Each line is one run; the last is their mean.
##   <godot> --headless --path . --script res://tools/experience_trace/measure_behaviour.gd -- \
##     --pack=res://content/<pack>.json [--profile=explorer] [--seeds=3] [--first=1] [--seconds=900] [--list=1]
## The ground is read from <pack>_ground.json beside the pack.
## `--list=1` also prints every activity with its times.
## Boredom, places and exposure: boredom (mean, share above 0.8, mean per fifth of the
## run), first visit of each place in seconds, share of activities never done before
## with such things, share of the time in rain with nothing over him, discomfort,
## share of the time walking, hunger and body.
## `pauses`: what a moment held him for and after which act: [times, seconds, and of
## those the seconds of repeats, the same after the same thing again].
## `works`: each work, its state and parts set.
## The day: activities for the body and trips (such activities with nothing else and no
## long pause between them) per day, stretches of 90 s or more awake without one per
## day, and the share of the waking time spent on them and on no activity.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Exposure = preload("res://src/application/simulation/need_exposure_service.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const Explore = preload("res://src/domain/cognition/explore_candidate_source.gd")

## Metres within which two activities are in one spot.
const NEAR := 10.0

## Seconds of one day, for figures "a day" of content without one.
const DAY_SECONDS := 960.0
## Two activities for the body this close are one trip.
const TRIP_GAP := 20.0
## A stretch without the body this long is free.
const FREE_SECONDS := 90.0

## His own acts worth counting as something that happened.
const COUNTED := ["shaken", "kicked", "felt_sick", "ate", "drank", "split_open", "balanced", "slipped_off"]

var _list := false


func _init() -> void:
	var options := {"pack": "", "profile": "", "seeds": "3", "first": "1", "seconds": "900", "list": "0"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if options.pack == "":
		push_error("Usage: -- --pack=<content pack path>")
		quit(1)
		return
	_list = options.list == "1"
	var pack: Dictionary = ContentPackLoader.read(options.pack)
	var content = ContentPackLoader.new().load_dictionary(pack).value
	var maker: Callable = GroundPlan.read("%s_ground.json" % options.pack.get_basename()).motion_maker()
	var profiles: Array = pack.get("profiles", []).map(func(record): return record.id) if options.profile == "" else [options.profile]
	var rows: Array = []
	for profile in profiles:
		for run_seed in range(int(options.first), int(options.first) + int(options.seeds)):
			var rig = ExperienceRig.new(maker)
			var failure: String = rig.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, run_seed,
					content.get_wilson_profile_definition(StringName(profile)), {})
			if failure != "":
				push_error(failure)
				quit(1)
				return
			var row := _measure(rig, float(options.seconds))
			print("%s seed %d: %s" % [profile, run_seed, _text(row)])
			rows.append(row)
	var mean := {}
	for name in rows[0]:
		if rows[0][name] is float:
			mean[name] = rows.reduce(func(total, row): return total + row[name], 0.0) / rows.size()
	print("MEAN %s" % _text(mean))
	quit(0)


func _measure(rig, seconds: float) -> Dictionary:
	var wilson = RuntimeWorldRef.wilson()
	var done: Array = []
	var open = null
	var held_total := 0
	var held_most := 0
	var idle := 0
	# Of the idle steps, those a moment held him in: taking in, reacting, getting up.
	var pausing := 0
	var asleep := 0
	var highest := {&"thirst": 0.0, &"hunger": 0.0}
	var parched := 0
	var took: Array = []
	var weakest := 1.0
	# What the World did, and what he felt of it: name -> times.
	var happened := {}
	var felt := {"was": {}}
	var steps := int(seconds / ExperienceRig.STEP_SECONDS)
	var lived := {"boredom": [0.0, 0.0, 0.0, 0.0, 0.0], "bored": 0, "first": {}, "walking": 0, "wet": 0, "comfort": 0.0, "hunger": 0.0, "hunger_fifths": [0.0, 0.0, 0.0, 0.0, 0.0], "held_by": {}, "near": 0}
	var exposure = Exposure.new(rig.owners.environment, rig.owners.wilson_world_state, rig.runtime.world_query, rig.owners.entities, rig.content)
	for index in steps:
		var started := Time.get_ticks_usec()
		var trace = rig.step()
		_count(rig, trace, happened, felt)
		took.append((Time.get_ticks_usec() - started) / 1000.0)
		var now: float = rig.clock * ExperienceRig.STEP_SECONDS
		var at: Vector2 = rig.owners.wilson_world_state.point
		var current = rig.owners.current_intention.current()
		var id: StringName = &"" if current == null else current.selected_step_id
		if open != null and open.id != id:
			open.until = now
			open.at = at
			done.append(open)
			open = null
		if current != null and open == null:
			open = {"id": id, "act": String(current.intention_id.value), "about": _about(rig, current.bindings), "why": _why(rig), "from": now, "until": now, "at": at}
		lived.hunger_fifths[index * 5 / steps] += rig.owners.drives.value(&"hunger")
		var moment = rig.owners.attention.moment()
		if moment != null:
			_pause(rig, moment, lived)
		else:
			lived.erase("pausing_for")
		if moment != null:
			lived.held_by[String(moment.kind)] = lived.held_by.get(String(moment.kind), 0.0) + 100.0 / steps
		if _is_asleep(rig):
			asleep += 1
			if open != null:
				open.asleep = true
		elif current == null:
			idle += 1
			pausing += int(rig.composition.attention != null and rig.composition.attention.holds())
		var held: int = rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), null, wilson).size()
		held_total += held
		held_most = maxi(held_most, held)
		for need in highest:
			highest[need] = maxf(highest[need], rig.owners.drives.value(need))
		if rig.owners.drives.value(&"thirst") > 0.95 or rig.owners.drives.value(&"hunger") > 0.95:
			parched += 1
		weakest = minf(weakest, rig.owners.wilson_body_state.vitality)
		_live(rig, lived, exposure, now, index * 5 / steps)
	var pairs := {"thing": 0, "kind": 0, "why": 0, "near": 0, "any": 0, "apart": 0.0, "gap": 0.0, "instant": 0, "unrelated_far": 0}
	var repeats := 0
	var longest := 0
	for index in range(1, done.size()):
		var a: Dictionary = done[index - 1]
		var b: Dictionary = done[index]
		var thing: bool = b.about.any(func(item): return a.about.any(func(other): return other[0] == item[0]))
		var kind: bool = b.about.any(func(item): return a.about.any(func(other): return other[1] == item[1]))
		var apart: float = a.at.distance_to(b.at)
		pairs.thing += int(thing)
		pairs.kind += int(kind)
		pairs.why += int(a.why == b.why)
		pairs.near += int(apart < NEAR)
		pairs.any += int(thing or kind or a.why == b.why)
		pairs.unrelated_far += int(not (thing or kind) and apart >= NEAR)
		pairs.apart += apart
		pairs.gap += b.from - a.until
		pairs.instant += int(b.from == a.until)
		repeats = repeats + 1 if thing and a.act == b.act else 0
		longest = maxi(longest, repeats)
	if _list:
		for item in done:
			print("%7.1f-%7.1f %-16s %-45s %-24s (%.0f, %.0f)" % [item.from, item.until, item.act,
				", ".join(item.about.map(func(one): return String(one[0]))), item.why, item.at.x, item.at.y])
	var acts := {}
	var tried := {}
	for item in done:
		acts[item.act] = int(acts.get(item.act, 0)) + 1
		var kinds: Array = item.about.map(func(one): return String(one[1]) if one[1] != "@" else String(one[0]))
		kinds.sort()
		tried["%s %s" % [item.act, kinds]] = true
	if open != null:
		open.until = seconds
		done.append(open)
	var day := _day(done, seconds, asleep * ExperienceRig.STEP_SECONDS)
	var fifths: Array = lived.boredom.map(func(total): return "%.2f" % (total / (steps / 5.0)))
	took.sort()
	var of := maxf(1.0, done.size() - 1.0)
	var pauses: Array = lived.get("pauses", {}).keys().map(func(what): return [what, lived.pauses[what]])
	pauses.sort_custom(func(a, b): return a[1][1] > b[1][1] if a[1][1] != b[1][1] else a[0] < b[0])
	var works: Array = rig.owners.projects.instances().map(func(work):
		return "%s:%s:%d" % [work.id.value, work.Lifecycle.find_key(work.lifecycle), work.contribution_count])
	return {
		"works": works, "works_done": float(works.filter(func(work): return work.contains("COMPLETED")).size()), "works_begun": float(works.size()),
		"pauses": pauses.slice(0, 14).map(func(held): return "%s %d/%.0fs/%.0fs" % [held[0], held[1][0], held[1][1], held[1][2]]),
		"per_minute": done.size() / (seconds / 60.0), "same_thing": pairs.thing / of, "same_kind": pairs.kind / of, "same_reason": pairs.why / of,
		"near": pairs.near / of, "unrelated_far": pairs.unrelated_far / of, "metres_between": pairs.apart / of, "pause_between": pairs.gap / of,
		"at_once": pairs.instant / of, "held_mean": held_total / float(steps), "held_most": float(held_most), "idle": idle / maxf(1.0, steps - asleep), "pausing": pausing / maxf(1.0, steps - asleep),
		"body_acts": day.acts, "body_trips": day.trips, "free_stretches": day.free, "body_time": day.time, "asleep": asleep / float(steps),
		"thirst_most": highest[&"thirst"], "hunger_most": highest[&"hunger"], "parched": parched / float(steps), "body_least": weakest,
		"longest_repeat": float(longest), "ms": took.reduce(func(total, each): return total + each, 0.0) / took.size(),
		"ms95": took[int(took.size() * 0.95)],
		"boredom": lived.boredom.reduce(func(total, each): return total + each, 0.0) / steps, "bored": lived.bored / float(steps),
		"new_share": tried.size() / maxf(1.0, done.size()), "places": float(lived.first.size()), "walking": lived.walking / float(steps),
		"wet": lived.wet / float(steps), "discomfort": lived.comfort / steps, "hunger": lived.hunger / steps, "body_end": rig.owners.wilson_body_state.vitality,
		"near_cave": lived.near / float(steps), "boredom_fifths": fifths,
		"hunger_fifths": lived.hunger_fifths.map(func(total): return "%.2f" % (total / (steps / 5.0))),
		"held_percent": lived.held_by, "first_visit": lived.first,
		"acts": acts, "happened": happened, "felt": felt.count,
	}


## One step of a moment, under what it is and what he had just done to what.
func _pause(rig, moment, lived: Dictionary) -> void:
	var trail: Array = rig.owners.attention.trail()
	var kinds: String = "" if trail.is_empty() else ",".join(trail[0].kinds.map(func(kind): return String(kind)))
	var what := "%s<%s" % [moment.kind, "" if trail.is_empty() else String(trail[0].action)]
	var pauses: Dictionary = lived.get_or_add("pauses", {})
	var held: Array = pauses.get_or_add(what, [0, 0.0, 0.0])
	var met: Dictionary = lived.get_or_add("met", {})
	if lived.get("pausing_for", "") != what:
		lived["pausing_for"] = what
		held[0] += 1
		lived["again"] = met.has(what + kinds)
		met[what + kinds] = true
	held[1] += ExperienceRig.STEP_SECONDS
	held[2] += ExperienceRig.STEP_SECONDS if lived.again else 0.0


## What his body asked of the waking time. `done` are his activities in order.
func _day(done: Array, seconds: float, asleep: float) -> Dictionary:
	var acts := 0
	var trips := 0
	var free := 0
	var time := 0.0
	var free_from := 0.0
	var last_until := -INF
	var apart := true
	for item in done:
		var sleeping: bool = item.get("asleep", false)
		if not item.why.begins_with("bodily_need:") or item.why == "bodily_need:comfort":
			apart = true
			continue
		if item.from - free_from >= FREE_SECONDS:
			free += 1
		free_from = item.until
		if sleeping:
			apart = true
			continue
		acts += 1
		time += item.until - item.from
		if apart or item.from - last_until > TRIP_GAP:
			trips += 1
		apart = false
		last_until = item.until
	if seconds - free_from >= FREE_SECONDS:
		free += 1
	var days := seconds / DAY_SECONDS
	return {"acts": acts / days, "trips": trips / days, "free": free / days, "time": time / maxf(1.0, seconds - asleep)}


func _is_asleep(rig) -> bool:
	return rig.runtime.action_execution.active_states().any(func(state):
		return "asleep" in state.action_definition and state.action_definition.asleep)


## One step of what only a life shows: boredom, places, rain, walking.
func _live(rig, lived: Dictionary, exposure, now: float, fifth: int) -> void:
	var boredom := 0.0
	for need_id in rig.content.need_set().boredom_ids():
		boredom = maxf(boredom, rig.owners.drives.value(need_id))
	lived.boredom[mini(fifth, 4)] += boredom
	lived.bored += int(boredom > 0.8)
	lived.comfort += rig.owners.drives.value(&"comfort")
	lived.hunger += rig.owners.drives.value(&"hunger")
	lived.walking += int(rig.motion.get_status(RuntimeWorldRef.wilson()) == MotionPort.MotionStatus.MOVING)
	lived.wet += int(exposure.rates({}).get(&"comfort", 0.0) > 0.0)
	var at = rig.owners.wilson_world_state.point
	if at == null:
		return
	for definition in rig.content.place_definitions():
		if definition.point != null and at.distance_to(definition.point) <= Explore.VISIT_RADIUS:
			lived.first.get_or_add(String(definition.id.value), roundi(now))
			lived.near += int(definition.id.value == &"cave_mouth")


## Events by name, those of others apart, and blows by who got them; and each emotion
## that began or grew.
func _count(rig, trace, happened: Dictionary, felt: Dictionary) -> void:
	for event in trace.stage_results.get(&"committed_events", []):
		var name := String(event.event_type.value)
		var actor = event.bindings.get_subject(&"actor") if event.bindings.has(&"actor") else null
		if actor != null and not actor.equals(RuntimeWorldRef.wilson()):
			name = "other:" + name
		elif actor != null and not COUNTED.has(name):
			continue
		happened[name] = int(happened.get(name, 0)) + 1
	var now := {}
	var count: Dictionary = felt.get_or_add("count", {})
	for state in rig.owners.emotions.active():
		var key: String = state.key()
		now[key] = state.intensity()
		if now[key] > float(felt.was.get(key, 0.0)) + 0.01:
			count[String(state.emotion)] = int(count.get(String(state.emotion), 0)) + 1
	felt.was = now


## [[thing, kind]] of what he uses.
func _about(rig, bindings) -> Array:
	var result: Array = []
	for role in bindings.role_names():
		var subject = bindings.get_subject(role)
		if subject.kind == RuntimeWorldRef.Kind.ENTITY:
			result.append([String(subject.id.value), String(rig.believed().kind_of(subject))])
		elif subject.kind == RuntimeWorldRef.Kind.PLACE:
			result.append(["@" + String(subject.id.value), "@"])
	return result


## The weightiest reason for the choice.
func _why(rig) -> String:
	var record = rig.router.last_record
	var entry = null if record == null or record.winner == null else record.entry(record.winner.stable_key())
	var best = null
	for reason in [] if entry == null else entry.reasons:
		if reason.term not in [Rules.Term.EFFORT, Rules.Term.DANGER] and (best == null or reason.value > best.value):
			best = reason
	return "" if best == null else "%s:%s" % [Rules.TERM_NAMES[best.term], best.key]


func _text(row: Dictionary) -> String:
	var said: Array = []
	for name in row:
		said.append("%s=%s" % [name, "%.2f" % row[name] if row[name] is float else str(row[name])])
	return " ".join(said)
