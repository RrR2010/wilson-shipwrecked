extends "res://tests/headless/support/composition_case.gd"

## Block 3 of the composition design, cover: what lies over a thing keeps the rain off
## it as far as it is big and tight enough, as does a roofed place, and what is covered
## still dries.

const RAIN := {"rain": 1.0}


func _run() -> void:
	_a_cover_keeps_the_rain_off()
	_a_small_or_leaky_one_does_less()
	_what_is_no_cover_does_nothing()
	_it_covers_what_lies_in_what_it_covers()
	_a_place_may_be_roofed()
	_what_is_covered_still_dries()
	_he_is_sheltered_there_too()
	_nonsense_does_not_load()
	_completed = true


func _pack(conditions: Dictionary) -> Dictionary:
	return pack_of([thing("rag", "sheet", "cloth", "M"), thing("leaf", "sheet", "leaf", "L"), thing("leaflet", "sheet", "leaf", "S"),
		thing("cloth", "sheet", "cloth", "L"), thing("slab", "plate", "glass", "L"), thing("bead", "sphere", "glass", "M"), thing("tub", "bowl", "wood", "M")], {}, conditions)


## How wet a rag is after a while in the rain with these on it.
func _wet_under(over: Array, holder: String = "", place: Dictionary = {}) -> float:
	var pack := _pack(RAIN)
	pack["places"] = [{"id": "beach", "point": [0, 0]}.merged(place)]
	var placed := {"r": "rag"}
	if holder != "":
		placed["h"] = holder
	for index in over.size():
		placed["o%d" % index] = over[index]
	var run = start(pack, placed)
	if run == null:
		return -1.0
	if holder != "":
		relate(run, "r", "inside", "h")
	for index in over.size():
		relate(run, "o%d" % index, "on_top_of", "h" if holder != "" else "r")
	advance(run, 20)
	return amount(run, "r")


func _a_cover_keeps_the_rain_off() -> void:
	var open := _wet_under([])
	var under := _wet_under(["leaf"])
	expect(open > 0.05 and under < open * 0.5, "under a big leaf it stays drier: %s of %s" % [under, open])


func _a_small_or_leaky_one_does_less() -> void:
	expect(_wet_under(["leaf"]) < _wet_under(["cloth"]), "cloth lets more through than a leaf")
	expect(absf(_wet_under(["leaflet"]) - _wet_under([])) < 0.02, "a leaflet covers next to nothing: %s of %s" % [_wet_under(["leaflet"]), _wet_under([])])


func _what_is_no_cover_does_nothing() -> void:
	expect_equal(_wet_under(["bead"]), _wet_under([]), "a ball on it keeps nothing off")
	expect(_wet_under(["slab"]) < 0.01, "a slab does, though nobody would wear it")


func _it_covers_what_lies_in_what_it_covers() -> void:
	expect(_wet_under(["leaf"], "tub") < _wet_under([], "tub") * 0.6, "a leaf over a tub covers what is in the tub")


func _a_place_may_be_roofed() -> void:
	expect(_wet_under([], "", {"shelters": {"rain": 1.0}}) == 0.0, "no rain falls in a cave")
	expect(_wet_under([], "", {"shelters": {"rain": 0.5}}) < _wet_under([]) * 0.6, "and half of it under an overhang")


func _what_is_covered_still_dries() -> void:
	var run = start(_pack({}).merged({"places": [{"id": "beach", "point": [0, 0], "shelters": {"rain": 1.0}}]}), {"r": "rag", "o": "bead"})
	if run == null:
		return
	set_amount(run, "r", 0.9)
	advance(run, 200)
	expect(amount(run, "r") < 0.6, "the air dries it there: %s" % amount(run, "r"))


func _he_is_sheltered_there_too() -> void:
	var rates: Array = []
	for shelters in [{}, {"rain": 1.0}]:
		var pack := _pack(RAIN)
		pack["places"] = [{"id": "beach", "point": [0, 0], "shelters": shelters}]
		pack["exposures"] = [{"need": "comfort", "condition": "rain", "per_second": 0.01, "recover_per_second": 0.003, "unless_capability": "covering"}]
		var run = start(pack, {})
		if run == null:
			return
		var service = preload("res://src/application/simulation/need_exposure_service.gd").new(
			run.owners.environment, run.owners.wilson_world_state, run.runtime.world_query, run.owners.entities, run.content)
		rates.append(service.rates({&"comfort": 0.0})[&"comfort"])
	expect(rates[0] > 0.0 and rates[1] < 0.0, "rain troubles him outside and not in there: %s" % [rates])


func _nonsense_does_not_load() -> void:
	refused(_pack({}).merged({"places": [{"id": "beach", "point": [0, 0], "shelters": {"rain": 2.0}}]}), "shelters", "sheltering more than wholly")
	refused(_pack({}).merged({"places": [{"id": "beach", "point": [0, 0], "shelters": {"meteors": 1.0}}]}), "meteors", "sheltering from what does not fall")
