extends "res://tests/headless/support/emotion_case.gd"

## The closed appraisals turn perceived evidence into emotions about a subject.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ObservedEvent = preload("res://src/domain/cognition/observed_event.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const AssociationImpact = preload("res://src/domain/cognition/association_impact.gd")


func _run() -> void:
	_own_acts()
	_another_actor()
	_completed = true


func _own_acts() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var mushroom = _ref(rig, "mushroom_1")
	var coconut = _ref(rig, "coconut_1")
	_appraise(rig, _act(&"eat", &"red_mushroom", mushroom, &"felt_sick", {"harm": 0.35}))
	_expect_equal(_emotions(rig), ["fear:harm_expected:red_mushroom"], "harm raises fear of the kind")
	rig.emotions.clear()
	_appraise(rig, _act(&"strike", &"coconut", coconut, &"attempt_missed", {"times": 1}))
	_expect_equal(_emotions(rig), [], "one miss is nothing")
	_appraise(rig, _act(&"strike", &"coconut", coconut, &"attempt_missed", {"times": 2}))
	_expect_equal(_emotions(rig), ["frustration:goal_failed:coconut"], "failing again frustrates him: no one did it to him")
	rig.emotions.clear()
	_appraise(rig, _act(&"strike", &"coconut", coconut, &"split_open", {"relief": {&"stimulation": 0.5}, "failures": 2}))
	_expect_equal(_emotions(rig), ["joy:better_than_expected:coconut"], "one joy per subject, the stronger cause")
	rig.emotions.clear()
	_appraise(rig, _act(&"drink", &"spring", _ref(rig, "spring_1"), &"drank", {"relief": {&"thirst": 0.5}, "expected": true}))
	_expect_equal(_emotions(rig), [], "what he expected is no joy")


func _another_actor() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var gull = RuntimeWorldRef.entity(DomainId.entity(&"gull_1"))
	var stone = _ref(rig, "stone_1")
	_snatch(rig, gull, stone)
	_expect_equal(_emotions(rig), [], "a thing he does not care about")
	rig.owners.associations.apply_impact(AssociationImpact.new(stone, 0.5, 0.8, 1.0, &"seen"))
	_snatch(rig, gull, stone)
	_expect_equal(_emotions(rig), ["anger:lost_something_valued:gull_1"], "anger is about the culprit")
	var first: float = rig.emotions.active()[0].intensity()
	rig.emotions.clear()
	_snatch(rig, gull, stone)
	_expect(rig.emotions.active()[0].intensity() > first, "a repeated thief angers him more")


func _snatch(rig, actor, target) -> void:
	var observed = ObservedEvent.new(DomainId.event_definition(&"snatched"), null, &"snatch", {&"actor": actor, &"target": target}, [&"vision"] as Array[StringName])
	rig.appraisal.appraise(PerceptionResult.new([observed]), [], 0.0)


func _act(action: StringName, kind: StringName, subject, outcome: StringName, extra: Dictionary) -> Dictionary:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", subject)
	var record := {
		"action": action, "kinds": {&"target": kind}, "bindings": bindings, "outcome": outcome,
		"relief": {}, "harm": 0.0, "expected": false, "times": 1, "failures": 0,
	}
	record.merge(extra, true)
	# The lesson of the try: any relief surprised him unless he expected it.
	var lesson := Lesson.new()
	for need_id in record["relief"]:
		var expected := 1.0 if record["expected"] else 0.0
		lesson.effects.append({"effect": "feels:%s" % need_id, "expected": expected, "occurred": true, "surprise": 1.0 - expected})
	record["lesson"] = lesson
	return record


func _appraise(rig, record: Dictionary) -> void:
	rig.appraisal.appraise(PerceptionResult.new(), [record], 0.0)


func _emotions(rig) -> Array:
	return rig.emotions.active().map(func(state):
		var subject: String = String(state.kind) if state.subject == null or state.emotion == &"joy" else String(state.subject.id.value)
		if state.emotion == &"frustration" and state.kind != &"":
			subject = String(state.kind)
		return "%s:%s:%s" % [state.emotion, state.appraisal, subject]
	)
