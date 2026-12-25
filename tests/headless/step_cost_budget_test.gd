extends SceneTree

## A simulation step on a crowded pack stays within a budget of work done. It
## counts units of work (WorkMeter), never wall time, so it does not depend on
## the machine. A budget is raised only on purpose, with the reason in the PR.

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const STEPS := 40
## Counter -> most units per step, a fifth or so above what was measured.
const BUDGET := {
	&"believed_entries": 900,
	&"growth_checks": 300,
	&"location_claims": 60,
	&"plans": 30,
	&"renewal_checks": 470,
	&"sight_things": 60,
}
## The pack must stay crowded for the budget to mean anything.
const MIN_ENTITIES := 40

var _failures: Array[String] = []


func _init() -> void:
	var first: Dictionary = Probe.measure(PACK, 1, STEPS)
	var second: Dictionary = Probe.measure(PACK, 1, STEPS)
	_expect(not first.is_empty() and not second.is_empty(), "the crowded pack runs")
	if _failures.is_empty():
		_expect(first.counts == second.counts, "the same run does the same work: %s / %s" % [first.counts, second.counts])
		_expect(first.entities >= MIN_ENTITIES, "the pack is crowded: %d entities" % first.entities)
		for counter in BUDGET:
			var per_step: float = first.counts.get(counter, 0) / float(STEPS)
			_expect(per_step > 0.0, "%s is counted" % counter)
			_expect(per_step <= BUDGET[counter], "%s per step %.1f within %d" % [counter, per_step, BUDGET[counter]])
		for counter in first.counts:
			_expect(BUDGET.has(counter), "%s has a budget" % counter)
	if _failures.is_empty():
		print("PASS step_cost_budget_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL step_cost_budget_test: %d failure(s)" % _failures.size())
	quit(1)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
