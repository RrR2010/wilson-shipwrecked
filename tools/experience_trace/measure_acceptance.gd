extends SceneTree

## The acceptance figures of the interaction, experience and memory engine, read from
## whole lives without a window (GUARDS_AND_CALIBRATION.md §11.20). One line per life,
## then the mean.
##   <godot> --headless --path . --script res://tools/experience_trace/measure_acceptance.gd -- \
##     --pack=res://content/<pack>.json [--profile=explorer] [--seeds=3] [--first=1] [--seconds=900] [--list=1]
## `--list=1` also prints every long walk, hole, repeat and body effect.
##
## walking: share of the waking time on his feet. long_walks: walks above 15 s a life;
## long_ok: share of them with a reason. holes: stretches of 40 s awake with no feeling
## shown and nothing watched, per 5 minutes; hole_most: the longest. repeats: share of
## acts that are the same on the same thing in a row, eating and drinking to satisfaction
## apart; thirds: third times in a row without a new result. second: of the moments
## that moved him in two ways, the share where both showed. look: share of the time
## taking in how it ended; idle_looks: such looks after an expected repeat. effects:
## kinds of thing done to his body. answered: share of thefts, frights and lost works
## he did something about within 10 s.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")

const DAY_SECONDS := 960.0
const LONG_WALK := 15.0
const LONG_WALK_NEED := 0.45
const HOLE := 40.0
const SHOWS_FROM := 0.3
const ANSWER_SECONDS := 10.0
const BOTH_WITHIN := 8.0

var _list := false


func _init() -> void:
	var options := {"pack": "", "profile": "explorer", "seeds": "3", "first": "1", "seconds": "900", "list": "0"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if options.pack == "":
		push_error("--pack is required")
		quit(1)
		return
	_list = options.list == "1"
	var pack: Dictionary = ContentPackLoader.read(options.pack)
	var content = ContentPackLoader.new().load_dictionary(pack).value
	var maker: Callable = GroundPlan.read("%s_ground.json" % options.pack.get_basename()).motion_maker()
	var rows: Array = []
	for run_seed in range(int(options.first), int(options.first) + int(options.seeds)):
		var rig = ExperienceRig.new(maker)
		var failure: String = rig.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, run_seed,
				content.get_wilson_profile_definition(StringName(options.profile)), {})
		if failure != "":
			push_error(failure)
			quit(1)
			return
		var row := _measure(rig, float(options.seconds))
		print("%s seed %d: %s" % [options.profile, run_seed, _text(row)])
		rows.append(row)
	var mean := {}
	for name in rows[0]:
		if rows[0][name] is float:
			var known: Array = rows.map(func(row): return row[name]).filter(func(value): return value >= 0.0)
			mean[name] = -1.0 if known.is_empty() else known.reduce(func(total, value): return total + value, 0.0) / known.size()
	print("MEAN %s" % _text(mean))
	quit(0)


func _measure(rig, seconds: float) -> Dictionary:
	var dt: float = ExperienceRig.STEP_SECONDS
	var steps := int(seconds / dt)
	var awake := 0
	var walking := 0
	var walk := {}
	var walks: Array = []
	var quiet_for := 0.0
	var holes: Array = []
	var acts: Array = []
	var open = null
	var looks := {"time": 0.0, "count": 0, "idle": 0}
	var met := 0
	var last_lesson = null
	var was_kind: StringName = &""
	var shown: Array = []
	var pairs := {"due": [], "both": 0, "all": 0}
	var effects := {}
	var harm := 0.0
	var troubles: Array = []
	var answered := 0
	var needs := {}
	for need in rig.owners.drives.need_ids():
		needs[need] = 0.0
	var odd := 0
	var rare := {}
	var was := {}
	for index in steps:
		var trace = rig.step()
		var now: float = rig.clock * dt
		var asleep: bool = rig.runtime.action_execution.active_states().any(func(state): return "asleep" in state.action_definition and state.action_definition.asleep)
		for need in needs:
			needs[need] += rig.owners.drives.value(need) / steps
		var current = rig.owners.current_intention.current()
		var moment = rig.owners.attention.moment()
		var kind: StringName = &"" if moment == null else moment.kind
		var is_feeling: bool = kind != &"" and rig.content.get_emotion_definition(kind) != null
		# Walks.
		var moving: bool = rig.motion.get_status(RuntimeWorldRef.wilson()) == MotionPort.MotionStatus.MOVING
		if not asleep:
			awake += 1
			walking += int(moving)
		var id: StringName = &"" if current == null else current.selected_step_id
		if moving and (walk.is_empty() or walk.id != id):
			if not walk.is_empty():
				walks.append(walk)
			walk = {"id": id, "seconds": 0.0, "from": now, "act": "" if current == null else String(current.intention_id.value),
				"why": rig.owners.attention.intent.purpose, "ok": _good_reason(rig, current)}
		if moving:
			walk.seconds += dt
		elif not walk.is_empty():
			walks.append(walk)
			walk = {}
		# What moved him, and whether it showed.
		var raised: Array = []
		for state in rig.owners.emotions.active():
			if state.intensity() >= SHOWS_FROM and state.appraisal != Emotion.REMINDED and state.intensity() > float(was.get(state.key(), 0.0)) + 0.01 and state.age <= 0.5:
				raised.append(state.emotion)
		was = {}
		for state in rig.owners.emotions.active():
			was[state.key()] = state.intensity()
		var kinds := {}
		for emotion in raised:
			kinds[emotion] = true
		if kinds.size() >= 2:
			pairs.due.append({"until": now + BOTH_WITHIN, "kinds": kinds.keys(), "seen": {}})
			pairs.all += 1
		for due in pairs.due:
			if is_feeling:
				due.seen[kind] = float(due.seen.get(kind, 0.0)) + dt
		pairs.due = pairs.due.filter(func(due):
			if due.seen.keys().filter(func(one): return due.kinds.has(one) and due.seen[one] >= 0.5).size() >= 2:
				pairs.both += 1
				return false
			return now < due.until)
		# Stretches where nothing shows on him.
		if asleep or is_feeling or not raised.is_empty() or kind in [AttentionStore.WATCH, AttentionStore.LOOK_AROUND, AttentionStore.NOTICE]:
			if quiet_for >= HOLE:
				holes.append(quiet_for)
				if _list:
					print("  hole %.0f s until %.0f" % [quiet_for, now])
			quiet_for = 0.0
		else:
			quiet_for += dt
		# What came of what he did.
		for entry in trace.stage_results.get(&"experience", []):
			harm += entry.harm
			if entry.harm > 0.0:
				effects["hurt:%s" % entry.outcome] = true
			if entry.lesson.origin != Lesson.SUFFERED:
				last_lesson = entry
				if open != null:
					open.new = open.new or entry.new
		for felt in trace.stage_results.get(&"body_effects", []):
			effects[String(felt.effect)] = int(effects.get(String(felt.effect), 0)) + 1
			if _list:
				print("  %.0f body %s" % [now, felt])
		# One of them may bring several things down.
		var came := {}
		for event in trace.stage_results.get(&"committed_events", []):
			if "rare_id" in event and event.rare_id != &"" and not came.has(event.rare_id):
				came[event.rare_id] = true
				rare[String(event.rare_id)] = int(rare.get(String(event.rare_id), 0)) + 1
		met += int(kind == AttentionStore.NOTICE and was_kind != kind)
		if kind == AttentionStore.LOOK:
			looks.time += dt
			if was_kind != kind:
				looks.count += 1
				if last_lesson != null and not last_lesson.new and absf(last_lesson.lesson.surprise()) < 0.5:
					looks.idle += 1
		was_kind = kind
		# One activity after another.
		if open != null and open.id != id:
			acts.append(open)
			open = null
		if current != null and open == null:
			open = {"id": id, "from": now, "act": String(current.intention_id.value), "about": _about(current.bindings), "why": rig.owners.attention.intent.purpose, "new": false, "asleep": asleep}
			odd += int("odd" in rig.owners.attention and rig.owners.attention.odd)
			for trouble in troubles:
				if not trouble.done and now <= trouble.until and (trouble.id != id):
					if String(open.why).begins_with(Purpose.EMOTION) or String(open.why) in ["need:comfort", Purpose.BUILD, Purpose.SEARCH]:
						trouble.done = true
						answered += 1
		# Troubles that ask for an answer.
		for state in rig.owners.emotions.active():
			if state.age <= dt and state.intensity() >= SHOWS_FROM and state.appraisal in [Emotion.HARM_EXPECTED, Emotion.LOST_VALUED, Emotion.SUSPECTED] \
					and not troubles.any(func(old): return now - old.from < ANSWER_SECONDS):
				troubles.append({"from": now, "until": now + ANSWER_SECONDS, "id": id, "done": false, "what": state.emotion, "appraisal": state.appraisal})
	if quiet_for >= HOLE:
		holes.append(quiet_for)
	var repeats := 0
	var thirds := 0
	var row := 0
	var plain_acts := 0
	for index in acts.size():
		var one: Dictionary = acts[index]
		var body: bool = String(one.why) in ["need:hunger", "need:thirst"]
		plain_acts += int(not body)
		var again: bool = index > 0 and acts[index - 1].act == one.act and acts[index - 1].about == one.about and one.about != ""
		row = row + 1 if again else 0
		if again and not body:
			repeats += 1
			var idle: bool = row >= 2 and not acts[index - 1].new and not acts[index - 2].new
			thirds += int(idle)
			if _list:
				print("  repeat %d %s %s at %.0f%s" % [row + 1, one.act, one.about, one.from, " IDLE" if idle else ""])
	var long: Array = walks.filter(func(each): return each.seconds > LONG_WALK)
	if _list:
		for each in long:
			print("  walk %.0f s at %.0f %s for %s%s" % [each.seconds, each.from, each.act, each.why, "" if each.ok else " WEAK"])
		for trouble in troubles:
			print("  trouble %.0f %s %s" % [trouble.from, trouble.what, "answered" if trouble.done else "IGNORED"])
	var days := seconds / DAY_SECONDS
	var row_of := {
		"walking": walking / maxf(1.0, awake), "long_walks": float(long.size()),
		"long_ok": -1.0 if long.is_empty() else long.filter(func(each): return each.ok).size() / float(long.size()),
		"holes": holes.size() / (seconds / 300.0), "hole_most": holes.reduce(func(most, each): return maxf(most, each), 0.0),
		"repeats": repeats / maxf(1.0, acts.size()), "thirds": float(thirds),
		"second": -1.0 if pairs.all == 0 else pairs.both / float(pairs.all), "two_felt": float(pairs.all),
		"look": looks.time / seconds, "looks": float(looks.count), "idle_looks": float(looks.idle), "encounters": float(met),
		"effects": float(effects.size()), "harm_day": harm / days,
		"answered": -1.0 if troubles.is_empty() else answered / float(troubles.size()), "troubles": float(troubles.size()),
		"odd": odd / maxf(1.0, acts.size()), "rare_day": rare.values().reduce(func(total, each): return total + each, 0) / days,
		"acts": float(acts.size()), "body_end": rig.owners.wilson_body_state.vitality,
		"kinds": effects.keys(), "rares": rare,
	}
	for need in needs:
		row_of[String(need)] = needs[need]
	return row_of


## A body need that asks for it, a work, a place he has not been to, or a danger.
func _good_reason(rig, current) -> bool:
	if current == null:
		return false
	var why: String = rig.owners.attention.intent.purpose
	if why == Purpose.BUILD or why.begins_with(Purpose.EMOTION + "fear"):
		return true
	if why.begins_with(Purpose.NEED):
		return rig.owners.drives.value(StringName(why.trim_prefix(Purpose.NEED))) >= LONG_WALK_NEED
	for role in current.bindings.role_names():
		var subject = current.bindings.get_subject(role)
		if subject.kind == RuntimeWorldRef.Kind.PLACE and not rig.owners.attention.has_met("place|" + String(subject.key())):
			return true
	return false


func _about(bindings) -> String:
	var result: Array = []
	for role in bindings.role_names():
		result.append(bindings.get_subject(role).key())
	result.sort()
	return ",".join(result)


func _text(row: Dictionary) -> String:
	var said: Array = []
	for name in row:
		said.append("%s=%s" % [name, "%.2f" % row[name] if row[name] is float else str(row[name])])
	return " ".join(said)
