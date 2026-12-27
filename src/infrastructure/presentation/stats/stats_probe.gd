class_name StatsProbe
extends RefCounted

## Reads one finished step of a run into plain data for the statistics panel.
##
## It only reads the run, the step's trace and the views before and after it, so the
## simulation goes exactly the same with or without it. It runs on the thread that
## took the step, as RunView does. Ids are passed on as they are: a need, act, event
## or work added to the content shows up without a change here.
##
## Example: var sample := StatsProbe.read(run, run.step(), view, before)

const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const ThoughtRow = preload("res://src/infrastructure/presentation/thought_row.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

## Metres walked in one step under which he counts as standing.
const STILL := 0.05


## `trace` is null for the state a run starts in; `before` is the view of the step before.
static func read(run, trace, view: Dictionary, before: Dictionary) -> Dictionary:
	# 1. What the view already tells: time, activity, needs, mood and place.
	var results: Dictionary = {} if trace == null else trace.stage_results
	var sample := {
		"seconds": view.seconds, "activity": activity(view), "needs": view.needs, "vitality": view.vitality,
		"affect": view.affect, "feelings": view.feelings, "weather": String(view.weather),
		"place": String(run.owners.wilson_world_state.place_id.value),
		"running": _running(run), "outcomes": [], "events": [], "works": _works(run.owners.projects),
		# What the screen tells and why he goes where he goes.
		"balloon": _balloon(view.thought), "moment": view.moment.get("kind", ""),
		"purpose": view.why.get("purpose", ""), "hurried": view.hurried,
	}
	# 2. The outcome his act gave in this step; a refused commit counts below, as an event.
	var progress = results.get(&"action_progress")
	if progress != null and progress.new_outcome != null:
		var commit = results.get(&"world_commit")
		var outcome = progress.new_outcome
		sample.outcomes.append({"id": String(outcome.execution_id), "act": String(outcome.action_id.value),
			"target": _target(outcome.bindings),
			"result": String(outcome.event_type.value) if commit != null and commit.ok else ""})
	# 3. Acts that could not start or were refused by the World.
	var advance = results.get(&"intention_execution_progression")
	for event in [] if advance == null else advance.get("events", []):
		sample.outcomes.append({"id": String(event.execution_id), "act": String(event.action_id.value), "result": String(event.event_type.value)})
	# 4. Everything that happened, by him or to him or around him.
	for event in results.get(&"committed_events", []):
		sample.events.append(_event(run, event, before))
	return sample


## "act:<id>" while an act is under way, else "walk", "moment:<kind>" (looking, reacting) or "idle".
static func activity(view: Dictionary) -> String:
	if not view.doing.is_empty():
		return "act:" + String(view.doing.act)
	var walked := 0.0
	for index in range(1, view.way.size()):
		walked += view.way[index].distance_to(view.way[index - 1])
	if walked > STILL:
		return "walk"
	return "idle" if view.moment.is_empty() else "moment:" + String(view.moment.kind)


## {id, act, target} of his execution under way, or empty.
static func _running(run) -> Dictionary:
	for state in run.runtime.action_execution.active_states():
		if state.bindings.has(&"actor") and state.bindings.get_subject(&"actor").equals(RuntimeWorldRef.wilson()):
			return {"id": String(state.execution_id), "act": String(state.action_definition.id.value), "target": _target(state.bindings)}
	return {}


## The one thing or place an act is aimed at, or "".
static func _target(bindings) -> String:
	return String(bindings.get_subject(&"target").sort_key()) if bindings.has(&"target") else ""


## {id, mode, emotion} of the thought over his head as the balloon draws it, or empty.
static func _balloon(thought: Dictionary) -> Dictionary:
	if thought.is_empty():
		return {}
	var emotion := ""
	for item in ThoughtRow.of(thought):
		if item.family == "emotion":
			emotion = item.key
	return {"id": thought.thought_id, "mode": thought.mode, "emotion": emotion}


## work id -> {state: see RunView.work_state, parts: contributions so far}.
static func _works(projects) -> Dictionary:
	var result := {}
	for instance in [] if projects == null else projects.instances():
		var parts = instance.get(&"contribution_count")
		result[String(instance.id.value)] = {
			"state": RunView.work_state(instance), "parts": 0 if parts == null else int(parts),
		}
	return result


## {event, mine, by, target, source, on_him, from ("hand", "work" or "")}, with kinds for names.
static func _event(run, event, before: Dictionary) -> Dictionary:
	# 1. The roles an event may bind; any of them may be absent.
	var wilson = RuntimeWorldRef.wilson()
	var held: Dictionary = {}
	for role in [&"actor", &"target", &"source"]:
		held[role] = event.bindings.get_subject(role) if event.bindings.has(role) else null
	var target = held[&"target"]
	# 2. Where the aimed thing was taken from, as seen in the step before.
	var from := ""
	if held[&"source"] != null:
		from = "work"
	if target != null and target.kind == RuntimeWorldRef.Kind.ENTITY \
			and before.get("things", {}).get(String(target.id.value), {}).get("shows") == RunView.HAND:
		from = "hand"
	return {
		"event": String(event.event_type.value),
		"mine": held[&"actor"] != null and held[&"actor"].equals(wilson),
		"by": _kind(run, held[&"actor"], before), "target": _kind(run, target, before), "source": _kind(run, held[&"source"], before),
		"on_him": target != null and target.equals(wilson), "from": from,
	}


## The content kind of a subject, "wilson", or "" (none, or a place).
static func _kind(run, subject, before: Dictionary) -> String:
	if subject == null:
		return ""
	if subject.equals(RuntimeWorldRef.wilson()):
		return "wilson"
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return ""
	# A thing eaten or broken in this step is gone from the World but not from the view before.
	var entity = run.owners.entities.get_entity(subject.id)
	if entity != null:
		return String(entity.type_id.value)
	return String(before.get("things", {}).get(String(subject.id.value), {}).get("kind", ""))
