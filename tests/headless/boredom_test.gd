extends SceneTree

## Boredom: the rule of repeating, staying and discovering, and the relief that
## repeating no longer gives while the ledger still learns what the act is worth.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const WorldCommitResult = preload("res://src/domain/world/world_commit_result.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DriveConsequenceDefinition = preload("res://src/domain/cognition/drive_consequence_definition.gd")
const GroundedDriveConsequenceService = preload("res://src/application/simulation/grounded_drive_consequence_service.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const Novelty = preload("res://src/domain/cognition/novelty.gd")
const BoredomDefinition = preload("res://src/domain/content/boredom_definition.gd")
const BoredomService = preload("res://src/application/simulation/boredom_service.gd")
const MovementDefinition = preload("res://src/domain/content/movement_definition.gd")

const RECORD := {
	"stay_metres": 5, "stay_seconds": 10, "stay_gain": 1.0, "continuity_loss": 0.5, "far_discount": 0.5,
	"untried": 0.2, "unvisited": 0.9, "new_place": 0.4, "new_thing": 0.05, "new_result": 0.15, "first_try": 0.2,
}


## Wilson standing where the test puts him.
class Stand:
	extends RefCounted
	var at := Vector2.ZERO

	func get_runtime_point(_ref):
		return at


var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS boredom_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL boredom_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_rule_and_definition()
	_stays_and_discovers()
	_repeating_relieves_less()
	_hurries_only_when_urgent()
	_completed = true


func _rule_and_definition() -> void:
	_expect(Novelty.worth_left(0.0) == 1.0 and Novelty.worth_left(1.0) == 0.5, "each repetition is worth less")
	_expect(BoredomDefinition.problem(RECORD) == "", "a complete record loads")
	var wrong := RECORD.duplicate()
	wrong["untried"] = 2.0
	_expect(BoredomDefinition.problem(wrong) != "", "a value outside its range is refused")
	var live := RECORD.duplicate()
	var definition = BoredomDefinition.new(live)
	live["new_place"] = 0.9
	_expect(definition.new_place == 0.9, "a value changed in the record counts at once")


func _stays_and_discovers() -> void:
	var drives = DriveState.new({&"stimulation": 0.8})
	var attention = AttentionStore.new()
	var stand := Stand.new()
	var service = BoredomService.new(BoredomDefinition.new(RECORD), attention, drives, BeliefStore.new(), stand,
			[&"stimulation"])
	var nothing = PerceptionResult.new()
	service.step(10.0, nothing, [])
	service.step(10.0, nothing, [])
	_expect(is_equal_approx(service.sameness(), 1.0), "long on one spot is all the same")
	_expect(is_equal_approx(service.rates({&"stimulation": 0.005})[&"stimulation"], 0.01), "and boredom rises faster")
	stand.at = Vector2(20, 0)
	service.step(0.5, nothing, [])
	_expect(service.sameness() == 0.0, "another spot starts over")
	var here := PerceptionResult.new([], [_visit(&"beach")], [])
	var there := PerceptionResult.new([], [_visit(&"grove")], [])
	_expect(is_equal_approx(service.step(0.5, here, []), 0.4), "a place for the first time relieves in full")
	_expect(service.step(0.5, here, []) == 0.0, "still being there relieves nothing")
	service.step(0.5, there, [])
	_expect(is_equal_approx(service.step(0.5, here, []), 0.2), "coming back relieves less")
	attention.remember_done(&"tap", [], [&"shell"], "")
	attention.remember_done(&"shake", [], [&"shell"], "")
	attention.remember_done(&"lick", [], [&"shell"], "")
	_expect(is_equal_approx(service.sameness(), 0.5), "busy with one kind of thing is all the same too")


func _visit(place: StringName):
	var claim = EpistemicClaim.property_claim(
			RuntimeWorldRef.place(DomainId.place(place)), DomainId.property(BeliefStore.VISITED_PROPERTY), true)
	return PerceptualEvidence.new(claim, 1.0, &"visit", &"vision")


func _repeating_relieves_less() -> void:
	var act = DomainId.action(&"consume")
	var done = DomainId.event_definition(&"food_consumed")
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	var drives = DriveState.new({&"stimulation": 0.6})
	var service = GroundedDriveConsequenceService.new(
			drives, [DriveConsequenceDefinition.new(act, &"stimulation", -0.4, done)], null,
			func(_need, _outcome): return 0.5)
	var applied = service.apply_grounded(ActionOutcome.new(&"one", act, bindings, [], done), WorldCommitResult.new(true, [], []))
	_expect(is_equal_approx(drives.value(&"stimulation"), 0.4), "a repeated act relieves its share")
	_expect(is_equal_approx(applied.value[0]["whole"], -0.4), "and is felt as worth what it gives when fresh")


## Boredom alone never makes him run.
func _hurries_only_when_urgent() -> void:
	var movement = MovementDefinition.new(
			{"walk": 1.5, "run": 3.0, "hurried_fear": 0.3, "hurried_need": 0.8, "hurried_acts": ["chase"],
			"rises": {"rest": {"moment": "get_up", "seconds": 3.5}}})
	_expect(movement.rise_after(&"rest").get("moment") == "get_up" and movement.rise_after(&"drink").is_empty(), "he gets up only after lying")
	_expect(not movement.hurried({}, 0.5, &"drink"), "a calm errand is walked")
	_expect(movement.hurried({"fear": 0.6}, 0.0, &""), "a fright hurries him")
	_expect(movement.hurried({}, 0.9, &"drink"), "a strong need hurries him")
	_expect(movement.hurried({}, 0.0, &"chase"), "a chase is run")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
