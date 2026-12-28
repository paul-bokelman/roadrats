extends TestSuite
## What lies at a find (things/loot.tres).


func test_every_row_is_a_thing_and_every_size_has_some() -> void:
	var loot := Things.LOOT
	var sizes: Dictionary[int, int] = {}
	for id: StringName in loot.often:
		var def := Content.find(&"thing", id) as ThingDef
		check(def != null, "'%s' is a thing" % id)
		if def != null:
			sizes[def.size] = sizes.get(def.size, 0) + 1
	for id: StringName in loot.once:
		check(loot.often.has(id), "'%s' can turn up at all" % id)
	check(sizes.get(ThingDef.Size.ONE_HAND, 0) >= 5 and sizes.get(ThingDef.Size.TWO_HANDS, 0) >= 3, "by size: %s" % [sizes])


func test_a_spot_gets_what_fits_it() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for hint: StringName in LootTable.HINTS:
		for i in 60:
			var id := Things.LOOT.pick(hint, rng)
			if id != &"":
				var size := (Content.find(&"thing", id) as ThingDef).size
				check(size <= LootTable.HINTS[hint], "%s at a '%s' spot" % [id, hint])
				if hint != &"heavy":
					eq(size, LootTable.HINTS[hint], "%s at a '%s' spot" % [id, hint])


func test_a_find_is_never_empty_has_one_wad_at_most_and_a_seed_gives_the_same() -> void:
	var hints: Array[StringName] = [&"small", &"small", &"small", &"two_hands", &"two_hands", &"heavy"]
	var seen: Dictionary[StringName, int] = {}
	var empty := 0
	for run in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = run
		var found := Things.LOOT.fill(hints, rng)
		eq(found.size(), hints.size(), "one for each spot")
		check(found.any(func(id: StringName) -> bool: return id != &""), "seed %d: something lies there" % run)
		check(found.count(&"cash") <= 1, "seed %d: one wad at most" % run)
		rng.seed = run
		eq(Things.LOOT.fill(hints, rng), found, "seed %d: the same again" % run)
		for id: StringName in found:
			seen[id] = seen.get(id, 0) + 1
			empty += int(id == &"")
	var one: Array[StringName] = [&"small"]
	for run in 50:
		var rng := RandomNumberGenerator.new()
		rng.seed = run
		check(Things.LOOT.fill(one, rng)[0] != &"", "a find of one spot has something")
	for id: StringName in [&"gas_can", &"beans", &"water_jug", &"plank", &"cash", &"rope", &"beer"]:
		check(seen.get(id, 0) >= 20, "%s turns up: %d in 300 finds" % [id, seen.get(id, 0)])
	check(seen.get(&"gas_can", 0) > seen.get(&"fun_pills", 0) * 2, "gas is commoner than pills")
	print("    loot: in 300 finds of 6 spots %d spots were empty; %s" % [empty, seen])
