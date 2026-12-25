extends RefCounted

## The decision core's router for tests that drive the orchestrator with stubs:
## core needs, no history, a fixed run seed.

const DecisionCoreRouter = preload("res://src/application/simulation/decision_core_router.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")


static func make(action_execution):
	return DecisionCoreRouter.new(
		DriveState.new(), ExperienceLedger.new(), RunRandomState.new(1), action_execution, 0.5, NeedSet.core()
	)
