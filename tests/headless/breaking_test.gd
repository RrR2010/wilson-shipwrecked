extends "res://tests/headless/support/composition_case.gd"

## Block 3 of the composition design, breaking: a blow or a fall splits a thing into
## pieces, a thing of parts comes apart into them, and nothing it held is lost.

const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")
const ComingApart = preload("res://src/domain/world/coming_apart.gd")

const OBJECTS := [
	["bottle", "flask", "glass", "S"], ["jar", "bowl", "glass", "M"], ["map", "sheet", "paper", "S"], ["pot", "bowl", "ceramic", "L"],
	["trunk", "box", "wood", "L"], ["rag", "sheet", "cloth", "M"], ["coin", "plate", "brass", "S"], ["tray", "plate", "wood", "L"],
	["ball", "sphere", "rubber", "M"], ["lump", "chunk", "coral", "M"],
]
const AXE := {"id": "axe", "parts": [
	{"role": "handle", "form": "rod", "material": "wood", "size": "M"},
	{"role": "head", "form": "shard", "material": "flint", "size": "S", "joined_to": "handle"},
	{"role": "lashing", "form": "cord", "material": "fiber", "size": "S", "joins": ["handle", "head"]}]}


func _run() -> void:
	_a_full_bottle_over_a_map_goes_in_three_steps()
	_an_empty_one_spills_nothing()
	_pieces_are_things_of_their_own()
	_a_fall_does_what_a_blow_does()
	_what_was_in_it_is_let_go()
	_contents_stay_in_what_holds_the_whole()
	_a_state_goes_to_the_pieces_as_its_axis_says()
	_a_thing_of_parts_comes_apart()
	_what_has_its_own_way_of_opening_uses_it()
	_an_object_may_be_what_a_piece_is_called()
	_small_bits_become_one_heap()
	_five_hundred_breaks_stay_within_the_cap()
	_what_does_not_break_does_not()
	_a_save_in_the_middle_changes_nothing()
	_what_is_known_of_contacts_is_never_stale()
	_the_index_is_what_a_rebuild_gives()
	_bits_join_the_heap_in_the_same_holder()
	_a_blow_jolts_what_is_inside()
	_a_new_breaking_material_is_one_entry()
	_nonsense_does_not_load()
	_completed = true


func _pack(extra: Array = [], composition: Dictionary = {}) -> Dictionary:
	return pack_of(OBJECTS.map(func(row): return thing(row[0], row[1], row[2], row[3])) + [AXE] + extra, composition)


func _hit(run: Dictionary, id: String, strength: float = 0.6, stimulus: StringName = &"impact") -> void:
	run.owners.stimuli.wait({"stimulus": stimulus, "strength": strength, "source": null, "target": ref(id)})


## Ids of the things there of a kind, "" for any.
func _of(run: Dictionary, kind: String = "") -> Array:
	return run.owners.entities.entities().filter(func(entity):
		return entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and (kind == "" or String(entity.type_id.value) == kind)
	).map(func(entity): return String(entity.id.value))


func _entity(run: Dictionary, id: String):
	return run.owners.entities.get_entity(DomainId.entity(StringName(id)))


func _names(events: Array) -> Array:
	return events.map(func(event): return String(event.event_type.value))


func _a_full_bottle_over_a_map_goes_in_three_steps() -> void:
	var run = start(_pack(), {"b": "bottle", "m": "map"})
	if run == null:
		return
	_entity(run, "b").quantity = 2
	relate(run, "b", "on_top_of", "m")
	_hit(run, "b")
	expect_equal(_names(advance(run)), ["thing_shattered"], "first the bottle breaks, to be seen and heard")
	expect_equal(_of(run, "shard_of_glass_s").size(), 3, "into three shards")
	expect_equal(band(run, "m"), &"dry", "and the map is dry still")
	advance(run)
	expect_equal(band(run, "m"), &"soaked", "then the map is wet through")
	expect_equal(_names(advance(run)), ["fell_apart"], "then it falls apart")
	expect_equal(_of(run, "map").size(), 0, "and is gone")


func _an_empty_one_spills_nothing() -> void:
	var run = start(_pack(), {"b": "bottle", "m": "map"})
	_entity(run, "b").quantity = 0
	relate(run, "b", "on_top_of", "m")
	_hit(run, "b")
	advance(run, 5)
	expect_equal(_of(run, "bottle").size(), 0, "an empty bottle breaks too")
	expect_equal(band(run, "m"), &"dry", "and wets nothing")


func _pieces_are_things_of_their_own() -> void:
	var run = start(_pack(), {"j": "jar", "p": "pot"})
	_hit(run, "j")
	_hit(run, "p")
	advance(run)
	for id in _of(run, "shard_of_glass_s"):
		expect(can(run, id, "cutting_edge") and can(run, id, "graspable") and not can(run, id, "container"), "%s cuts, because it is a shard of glass" % id)
		expect_equal(String(_entity(run, id).place_id.value), "beach", "and lies where the jar stood")
	expect_equal(_of(run, "shard_of_ceramic_m").size(), 3, "a bigger thing gives bigger pieces")
	expect(_of(run).has("j"), "the thing itself is the first piece")


func _a_fall_does_what_a_blow_does() -> void:
	var run = start(_pack(), {"j": "jar", "t": "trunk"})
	relate(run, "j", "inside", "t")
	_hit(run, "t", 1.0, &"fall")
	advance(run)
	expect_equal(_of(run, "jar").size(), 1, "the trunk breaks first")
	expect_equal(_of(run, "trunk").size(), 0, "of a hard fall")
	advance(run)
	expect_equal(_of(run, "jar").size(), 0, "and the glass in it falls out and breaks")


func _what_was_in_it_is_let_go() -> void:
	var run = start(_pack(), {"t": "trunk", "r": "rag", "c": "coin", "on": "ball"})
	relate(run, "r", "inside", "t")
	relate(run, "c", "inside", "t")
	relate(run, "on", "on_top_of", "t")
	_hit(run, "t", 1.0)
	advance(run)
	for id in ["r", "c", "on"]:
		expect(_of(run).has(id), "%s is still there" % id)
		expect(run.owners.relations.get_outgoing(ref(id)).is_empty(), "%s is loose" % id)
		expect_equal(String(_entity(run, id).place_id.value), "beach", "%s lies there" % id)


func _contents_stay_in_what_holds_the_whole() -> void:
	var run = start(_pack(), {"t": "trunk", "j": "jar", "c": "coin"})
	relate(run, "j", "inside", "t")
	relate(run, "c", "inside", "j")
	_hit(run, "j")
	advance(run)
	for id in ["c"] + _of(run, "shard_of_glass_s"):
		var held: Array = run.owners.relations.get_outgoing(ref(id))
		expect(held.size() == 1 and held[0].object.equals(ref("t")), "%s is in the trunk: %s" % [id, held.size()])


func _a_state_goes_to_the_pieces_as_its_axis_says() -> void:
	for policy in ["share", "copy", "reset"]:
		var axis := {"id": "grime", "min": 0, "max": 1, "initial": 0, "applies_when": {"material": {"hardness": {"min": 0.0}}},
			"bands": [{"id": "clean", "from": 0}, {"id": "grimy", "from": 0.5}], "perceived_by": ["look"], "on_split": policy, "changes_over_time": false}
		if policy == "share":
			axis["capacity"] = "density"
		var run = start(_pack([], {"state_axes": [axis]}), {"tray": "tray"})
		if run == null:
			return
		set_amount(run, "tray", 0.8, "grime")
		set_amount(run, "tray", 0.6)
		var whole := 0.6 * _room(run, "tray", &"moisture")
		_hit(run, "tray", 1.0)
		advance(run)
		var pieces := _of(run)
		expect(pieces.size() >= 2 and pieces.size() <= 4, "a tray gives two to four pieces: %d" % pieces.size())
		var water := 0.0
		for id in pieces:
			water += amount(run, id) * _room(run, id, &"moisture")
			var expected: float = {"copy": 0.8, "reset": 0.0, "share": 1.0}[policy]
			expect(absf(amount(run, id, "grime") - expected) < 0.000001, "%s: %s has %s" % [policy, id, amount(run, id, "grime")])
			expect(band(run, id, "grime") == (&"clean" if policy == "reset" else &"grimy"), "and the band goes with it")
		var room := 0.0
		for id in pieces:
			room += _room(run, id, &"moisture")
		expect(absf(water - minf(whole, room)) < 0.02, "the water is shared by what each holds: %s of %s" % [water, whole])


func _room(run: Dictionary, id: String, axis: StringName) -> float:
	return run.runtime.world_query.state_capacity(ref(id), run.content.composition.axis(axis))


func _a_thing_of_parts_comes_apart() -> void:
	var run = start(_pack(), {"a": "axe"})
	set_amount(run, "a", 0.5)
	_hit(run, "a", 1.0, &"impact")
	var events := _names(advance(run))
	expect(_of(run, "axe").is_empty(), "a blow the flint cannot bear undoes the axe")
	expect(events.has("thing_shattered"), "%s" % [events])
	expect_equal(_of(run, "rod_of_wood_m").size(), 1, "the handle is a rod")
	expect_equal(_of(run, "cord_of_fiber_s").size(), 1, "the lashing is a cord")
	var rod: String = _of(run, "rod_of_wood_m")[0]
	expect(can(run, rod, "structural_member") and not can(run, rod, "cutting_edge"), "each does what it does alone")
	expect(band(run, rod) == &"damp" and band(run, _of(run, "cord_of_fiber_s")[0]) == &"damp", "each keeps the state")
	# A binding that gives way leaves every part whole.
	var tough := AXE.duplicate(true)
	tough.id = "mallet"
	tough.parts[1] = {"role": "head", "form": "block", "material": "rubber", "size": "S", "joined_to": "handle"}
	tough.parts[2]["material"] = "leaf"
	tough.parts[0]["material"] = "bone"
	var other = start(_pack([tough]), {"m": "mallet"})
	_hit(other, "m", 0.35)
	expect_equal(_names(advance(other)), ["thing_came_apart"], "the leaf gives first")
	for kind in ["rod_of_bone_m", "block_of_rubber_s", "cord_of_leaf_s"]:
		expect_equal(_of(other, kind).size(), 1, "one %s" % kind)


func _what_has_its_own_way_of_opening_uses_it() -> void:
	var pack := _pack([thing("nut", "flask", "husk", "S"), thing("nut_half", "bowl", "husk", "S")])
	pack["transformations"] = [{"id": "open_nut", "source": "nut", "trigger": "split", "result": "nut_half", "quantity": "copy", "properties": {}, "relations": {},
		"by_products": [{"result": "nut_half", "quantity": "copy", "properties": {}}]}]
	var run = start(pack, {"n": "nut"})
	if run == null:
		return
	_hit(run, "n", 1.0)
	advance(run)
	expect_equal(_of(run, "nut_half").size(), 2, "an object that says what it opens into does so")


func _an_object_may_be_what_a_piece_is_called() -> void:
	var board := thing("board", "plate", "wood", "M")
	board["canonical"] = true
	board["base_properties"] = {}
	var run = start(_pack([board]), {"t": "trunk"})
	if run == null:
		return
	_hit(run, "t", 1.0)
	advance(run)
	expect_equal(_of(run, "board").size(), 3, "a wooden trunk gives boards")
	expect(run.content.get_entity_definition(DomainId.entity_type(&"plate_of_wood_m")) == null, "and no second name for them")


func _small_bits_become_one_heap() -> void:
	var run = start(_pack(), {"b": "bottle", "l": "lump"})
	_hit(run, "b")
	_hit(run, "l", 1.0)
	advance(run)
	for id in _of(run, "shard_of_glass_s"):
		_hit(run, id)
	advance(run)
	var heaps := _of(run, "heap_of_glass_s")
	expect_equal(heaps.size(), 1, "bits of bits are one heap")
	expect(heaps.size() == 1 and int(_entity(run, heaps[0]).quantity) == 9, "of so many: %s" % [_entity(run, heaps[0]).quantity if heaps.size() == 1 else null])
	expect_equal(_of(run, "heap_of_coral_s").size(), 1, "what crumbles is a heap at once")
	_hit(run, heaps[0], 1.0)
	advance(run)
	expect_equal(_of(run, "heap_of_glass_s"), heaps, "a heap does not break")


func _five_hundred_breaks_stay_within_the_cap() -> void:
	var placed := {}
	for index in 500:
		placed["jar_%03d" % index] = "jar"
	var run = start(_pack(), placed)
	if run == null:
		return
	for id in placed:
		_hit(run, id)
	advance(run, 20)
	expect(_of(run, "jar").is_empty(), "they all broke")
	var pieces := _of(run).size()
	expect(pieces <= ComingApart.MOST_PIECES + 1, "the pieces past the cap are one heap: %d things" % pieces)
	expect(run.owners.entities.entities().size() <= 500 + ComingApart.MOST_PIECES + 1, "and leave no record each: %d" % run.owners.entities.entities().size())
	var count := 0
	for id in _of(run):
		count += 1 if _entity(run, id).quantity == null else int(_entity(run, id).quantity)
	expect_equal(count, 1500, "no piece is lost from the count")


func _what_does_not_break_does_not() -> void:
	var run = start(_pack(), {"ball": "ball", "rag": "rag", "coin": "coin", "trunk": "trunk"})
	for id in ["ball", "rag", "coin"]:
		_hit(run, id, 1.0)
	_hit(run, "trunk", 0.3)
	expect_equal(advance(run, 3).size(), 0, "rubber, cloth and brass bear it, and wood a light knock")
	expect_equal(_of(run).size(), 4, "all is as it was")


func _a_save_in_the_middle_changes_nothing() -> void:
	var run = start(_pack(), {"t": "trunk", "j": "jar", "m": "map", "a": "axe"})
	relate(run, "j", "inside", "t")
	relate(run, "m", "inside", "t")
	_entity(run, "j").quantity = 1.0
	_hit(run, "t", 1.0)
	_hit(run, "a", 1.0)
	advance(run)
	var copy := reloaded(run)
	for played in [run, copy]:
		advance(played, 30)
	expect(JSON.stringify(saved(run)) == JSON.stringify(saved(copy)), "a load between two links goes on the same")


## Things put in, taken out and broken in the rain: following only what changed gives
## what starting over each time does.
func _what_is_known_of_contacts_is_never_stale() -> void:
	var ends: Array = []
	for follows in [true, false]:
		RecomputeShortcuts.enabled = follows
		var run = start(_pack().merged({"weather": [{"id": "clear", "min_duration": 100000, "max_duration": 100000, "conditions": {"rain": 1.0}}]}, true),
			{"t": "trunk", "j": "jar", "m": "map", "r": "rag", "b": "bottle", "a": "axe", "p": "pot"})
		_entity(run, "b").quantity = 1.0
		relate(run, "r", "inside", "j")
		relate(run, "b", "inside", "t")
		advance(run, 15)
		relate(run, "j", "inside", "t")
		relate(run, "m", "on_top_of", "r")
		advance(run, 15)
		_hit(run, "j")
		advance(run, 15)
		_hit(run, "t", 1.0, &"fall")
		_hit(run, "a", 1.0)
		advance(run, 15)
		_hit(run, "p", 1.0)
		advance(run, 40)
		ends.append(JSON.stringify(saved(run)))
	RecomputeShortcuts.enabled = true
	expect(ends[0] == ends[1], "following the changes gives the full result")


func _a_new_breaking_material_is_one_entry() -> void:
	var ice := {"id": "ice", "family": "mineral", "traits": {"density": 0.5, "hardness": 0.6, "toughness": 0.1, "flexibility": 0.0,
		"absorbency": 0.0, "watertight": 1.0, "breaks": "shatters", "shine": 0.5}}
	var run = start(_pack([thing("ice_cup", "bowl", "ice", "S")], {"materials": [ice]}), {"i": "ice_cup"})
	if run == null:
		return
	_hit(run, "i")
	advance(run)
	expect_equal(_of(run, "shard_of_ice_s").size(), 3, "ice breaks like glass and nobody wrote so")


func _nonsense_does_not_load() -> void:
	var split := func(parameters: Dictionary): return {"id": "smash", "operation": "split", "parameters": {
		"pieces": {"default": 3, "min": 2, "max": 4}, "piece_form": {"default": "chunk"}, "bits_form": {"default": "heap"}, "releases_contents": {"default": true}}.merged(parameters, true)}
	var rule := {"id": "smashing", "stimulus": "impact", "receiver": {"form": {"axis": ["compact"]}, "material": {"breaks": "bends"}}, "effects": [{"effect": "smash"}]}
	refused(_pack([], {"effects": [split.call({"pieces": {"default": 9, "min": 2, "max": 9}})], "rules": [rule]}), "pieces", "more pieces than the cap")
	refused(_pack([], {"effects": [split.call({"piece_form": {"default": "splinter"}})], "rules": [rule]}), "splinter", "an unknown piece form")
	refused(_pack([], {"effects": [split.call({"piece_form": {"default": "cord"}})], "rules": [rule]}), "cannot take the form", "a cord of brass")
	var loose := rule.duplicate(true)
	loose.receiver = {"material": {"breaks": "crumbles"}}
	refused(_pack([], {"effects": [split.call({"piece_form": {"default": "heap"}})], "rules": [loose]}), "loose", "a heap that breaks")
	var twice := [thing("board", "plate", "wood", "M"), thing("slat", "plate", "wood", "M")]
	for record in twice:
		record["canonical"] = true
	refused(_pack(twice), "canonical", "two names for one piece")
	refused(_pack([thing("shard_of_glass_s", "chunk", "wood", "S")]), "shard_of_glass_s", "an object with the name of a piece")
	refused(_pack([], {"effects": [{"id": "undo", "operation": "unrelate", "parameters": {"relation": {"default": "held_by"}}}],
		"rules": [{"id": "undoing", "stimulus": "impact", "receiver": {"form": {"axis": "long"}}, "effects": [{"effect": "undo"}]}]}), "held_by", "loosening what nothing loosens yet")


## Things described by parts and things that are not, moved, joined, parted, turned
## into one another and ended at random: what is followed is what a rebuild finds.
func _the_index_is_what_a_rebuild_gives() -> void:
	var random := RandomNumberGenerator.new()
	for run_seed in 12:
		random.seed = run_seed
		var kinds: Array = ["trunk", "jar", "rag", "map", "boulder", "crab_like"]
		var placed := {}
		for index in 14:
			placed["t%02d" % index] = kinds[index % kinds.size()]
		var run = start(_pack([{"id": "boulder"}, {"id": "crab_like", "categories": ["animal"]}]), placed)
		if run == null:
			return
		if run_seed == 0:
			relate(run, "t04", "on_top_of", "t00")
		var reactor = run.runtime.world_advance.reactor
		reactor._refresh_index()
		if run_seed == 0:
			run.owners.entities.transform(DomainId.entity(&"t04"), DomainId.entity_type(&"jar"), {}, null)
			if not _index_holds(reactor, "a thing without parts that turns into one with parts"):
				return
		for change in 60:
			var id := "t%02d" % random.randi_range(0, 13)
			var other := "t%02d" % random.randi_range(0, 13)
			var kind: int = random.randi_range(0, 4)
			var done := ""
			match kind:
				0, 1:
					var relation: String = ["on_top_of", "inside", "attached_to"][random.randi_range(0, 2)]
					if id != other and run.owners.relations.get_outgoing(ref(id)).is_empty():
						run.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(StringName(relation)), ref(id), ref(other)))
						done = "%s %s %s" % [id, relation, other]
				2:
					var held: Array = run.owners.relations.relations()
					if not held.is_empty():
						run.owners.relations.remove_relation(held[random.randi_range(0, held.size() - 1)])
						done = "a relation ends"
				3:
					var wanted: String = kinds[random.randi_range(0, kinds.size() - 1)]
					run.owners.entities.transform(DomainId.entity(StringName(id)), DomainId.entity_type(StringName(wanted)), {}, null)
					done = "%s becomes %s" % [id, wanted]
				4:
					if random.randf() < 0.1:
						run.owners.entities.destroy(DomainId.entity(StringName(id)))
						done = "%s ends" % id
			# Now and then several changes are followed at once.
			if random.randf() < 0.7 and not _index_holds(reactor, "seed %d change %d, %s" % [run_seed, change, done]):
				return


func _index_holds(reactor, label: String) -> bool:
	reactor._refresh_index()
	var followed := _index_text(reactor)
	reactor._index_all()
	var rebuilt := _index_text(reactor)
	expect(followed == rebuilt, "%s: followed %s, rebuilt %s" % [label, followed, rebuilt])
	return followed == rebuilt


func _index_text(reactor) -> String:
	var keys: Array = reactor._things.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	var things: Array = keys.map(func(key):
		var thing: Dictionary = reactor._things[key]
		return [key, thing.composition.get_instance_id(), thing.closed_in, thing.touching, thing.partners.map(func(other): return other.order), thing.group])
	return str([things, reactor._groups.map(func(group): return group.map(func(thing): return thing.order))])


func _bits_join_the_heap_in_the_same_holder() -> void:
	for given in [["inside", false], ["inside", true], ["on_top_of", true]]:
		var relation: String = given[0]
		var beside: bool = given[1]
		var placed := {"box": "trunk"}
		for index in 12:
			placed["in_%02d" % index] = "jar"
			if beside:
				placed["out_%02d" % index] = "jar"
		var run = start(_pack(), placed)
		if run == null:
			return
		for index in 12:
			relate(run, "in_%02d" % index, relation, "box")
		for id in placed:
			if id != "box":
				_hit(run, id)
		advance(run, 10)
		var heaps := {0: 0, 1: 0}
		var count := {0: 0, 1: 0}
		for id in _of(run):
			if id == "box":
				continue
			var held: int = run.owners.relations.get_outgoing(ref(id)).size()
			var quantity = _entity(run, id).quantity
			heaps[held] += 0 if quantity == null else 1
			count[held] += 1 if quantity == null else int(quantity)
		expect_equal(heaps, {0: 1 if beside else 0, 1: 1}, "%s the box and beside it, one heap each" % relation)
		expect_equal(count, {0: 36 if beside else 0, 1: 36}, "and every piece where its jar was")


func _a_blow_jolts_what_is_inside() -> void:
	var run = start(_pack(), {"t": "trunk", "j": "jar"})
	relate(run, "j", "inside", "t")
	_hit(run, "t", 0.45)
	advance(run, 5)
	expect_equal(_of(run, "trunk").size(), 1, "the trunk bears a light blow")
	expect(_of(run, "jar").is_empty(), "and the jar in it does not")
