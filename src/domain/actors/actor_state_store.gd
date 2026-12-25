class_name ActorStateStore
extends "res://src/domain/core/state_owner.gd"

var _states: Dictionary = {}
## Work key -> {"site", "wait"}: seconds before any other actor may take another
## installed part of that work.
var _site_waits: Dictionary = {}


func add(state) -> bool:
	assert(state != null, "ActorStateStore.add requires state")
	var key: String = state.actor.sort_key()
	if _states.has(key):
		return false
	_states[key] = state
	return true


func get_state(actor):
	assert(actor != null, "ActorStateStore.get_state requires actor")
	return _states.get(actor.sort_key())


func states() -> Array:
	var result: Array = _states.values()
	result.sort_custom(func(a, b): return a.actor.sort_key() < b.actor.sort_key())
	return result


func site_wait(site) -> float:
	return _site_waits.get(site.sort_key(), {}).get("wait", 0.0)


func set_site_wait(site, seconds: float) -> void:
	assert(site != null and is_finite(seconds) and seconds >= 0.0, "Site wait requires a site and finite seconds")
	if seconds > 0.0:
		_site_waits[site.sort_key()] = {"site": site, "wait": seconds}
	else:
		_site_waits.erase(site.sort_key())


func pass_time(elapsed: float) -> void:
	for record in _site_waits.values():
		set_site_wait(record["site"], maxf(0.0, record["wait"] - elapsed))


## {"site", "wait"} records, in stable order.
func site_waits() -> Array:
	var keys: Array = _site_waits.keys()
	keys.sort()
	return keys.map(func(key): return _site_waits[key])


func snapshot_entries() -> Array:
	return states()
