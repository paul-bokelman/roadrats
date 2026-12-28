extends TripSuite
## What a run sounds like, joined to a real one.

var sounds: SoundWiring


func _wire() -> void:
	sounds = place.get_node_or_null("Sounds") as SoundWiring
	if sounds == null:
		sounds = SoundWiring.create(place)
		place.add_child(sounds)
	CleanSlate.silence()


func test_the_engine_has_gears() -> void:
	var revs := EngineRevs.new(SoundPart.T)
	for i in 120:
		revs.step(1.0 / 60.0, 0.0, 0.0, false, 25.0)
	near(revs.hz, SoundPart.T.idle_hz, "it idles", 0.5)
	var changes := 0
	var highest := 0.0
	for i in 600:
		revs.step(1.0 / 60.0, minf(i / 60.0 * 3.0, 25.0), 0.8, true, 25.0)
		changes += 1 if revs.changed else 0
		highest = maxf(highest, revs.hz)
	eq(changes, SoundPart.T.gears.size() - 1, "up through every gear, once each")
	check(highest < 145.0, "never higher than it was recorded: %.0f" % highest)


func test_steps_sound_like_what_is_underfoot() -> void:
	_wire()
	me.put_at(Transform3D(Basis.IDENTITY, place.stops[0].global_position + Vector3(0.0, 0.3, 0.0)))
	await seconds(0.3)
	CleanSlate.silence()
	Audio.play(&"step_ground", me.global_position, 0.7)
	eq(Audio._world.playing(PeopleSounds.STEPS.get(place.desert.surface(me.global_position), &"step_ground")), 1, "the ground, by what it is")
	me.put_on(place.trailer, Transform3D(Basis.IDENTITY, Vector3(0.0, place.trailer.deck_height, -1.6)))
	await steps(2)
	Audio.play(&"step_ground", me.global_position, 0.7)
	eq(Audio._world.playing(&"step_wood"), 1, "planks")


func test_beer_and_pills_are_heard() -> void:
	_wire()
	var effects := place.get_node("Effects") as Effects
	await seconds(0.1)                       # (until his eyes are in his head)
	CleanSlate.silence()
	effects.hiccuped.emit(me)
	effects.changed_places.emit(me, place.truck)
	eq(Audio._world.playing(&"hiccup"), 1, "a hiccup")
	eq(Audio._world.playing(&"pill_places_on"), 1, "he is somewhere else")
	effects.effect_started.emit(me, &"float")
	me.lift(0.5, 20.0)
	await seconds(2.5)
	check(sounds.people._hover[me.authority].level > 0.9, "he hovers")
	effects.effect_ended.emit(me, &"float")
	me.lift(0.0, 0.0)
	await seconds(0.5)
	check(sounds.people._hover.is_empty(), "and no more")


func test_the_keepers_speak_and_shout() -> void:
	_wire()
	var keepers := place.get_node("Keepers") as Keepers
	var keeper := keepers.of_stop[1]
	me.put_at(Transform3D(Basis.IDENTITY, keeper.global_position + Vector3(0.0, 0.1, 2.0)))
	await seconds(0.1)
	CleanSlate.silence()
	var voice := PeopleSounds.KEEPERS[keeper.kind]
	keepers.mumbled.emit(keeper, false)
	eq(Audio._world.playing(voice), 1, "he mumbles")
	keepers.mumbled.emit(keeper, true)
	eq(Audio._world.playing(StringName("%s_angry" % voice)), 1, "he shouts")


func test_the_menu_is_a_quiet_morning_until_play() -> void:
	_wire()
	var menu := place.get_node_or_null("Menu") as StartMenu
	if menu == null:
		menu = StartMenu.new()
		menu.name = "Menu"
		place.add_child(menu)
		menu.setup(place, place.get_node("Wardrobe") as Wardrobe)
	await seconds(2.5)
	check(sounds.truck._engine.loops.all(func(sound: SoundLoop) -> bool: return sound.level < 0.01), "the engine rests")
	check(Audio._world._last_start.has(&"metal_tick"), "and ticks")
	check(Audio._world._last_start.has(&"sign_squeak"), "the sign creaks")
	CleanSlate.silence()
	menu.wardrobe.changed.emit()
	eq(Audio._flat.playing(&"outfit_change"), 1, "cloth")
	menu.begin()
	await seconds(1.8)
	check(Audio._world._last_start.has(&"truck_door_close"), "a door")
	check(Audio._world._last_start.has(&"engine_start"), "and it starts")


func test_the_truck_is_heard_and_stops_being() -> void:
	_wire()
	var controls := TruckControls.new()
	await seconds(0.1)
	var horn_was := place.truck.horn_is_on
	place.truck.horn.emit(true)
	check(Audio._world._last_start.has(&"horn_tap"), "the horn")
	place.truck.horn.emit(horn_was)
	controls.go = 1.0
	place.truck.handbrake_on = false
	place.truck.script_controls = controls
	await seconds(3.0)
	check(sounds.truck.revs.hz > SoundPart.T.idle_hz * 1.3, "the revs rise: %.0f" % sounds.truck.revs.hz)
	check(sounds.road._tyres.values().any(func(sides: Array) -> bool: return (sides[0] as SoundLoop).level > 0.05 and (sides[1] as SoundLoop).level > 0.05), "its tyres roll")
	place.truck.script_controls = null
	place.truck.set_engine(false)
	await seconds(1.0)
	check(sounds.truck._engine.loops.all(func(sound: SoundLoop) -> bool: return sound.level == 0.0), "off")


func test_it_falls_silent_at_a_stop_once_nobody_is_at_the_wheel() -> void:
	_wire()
	var part := sounds.truck
	await seconds(3.5)
	check(part._runs(), "before the first drive it waits for them, running")
	var door := (place.truck.seats._seats[0] as Seat).door
	door.use(me)
	await seconds(0.6)
	place.truck.seats.empty(me)
	await seconds(1.5)
	check(part._runs(), "just out of the cab: still running")
	await seconds(3.0)
	check(not part._runs() and place.truck.engine_on, "silent, though the rules know nothing of it")
	check(Audio._world._last_start.has(&"engine_stop"), "switched off")
	door.use(me)
	await seconds(0.6)
	check(part._runs(), "somebody takes the wheel: it runs")
	place.truck.set_engine(false)
	me.controls.go = 1.0
	me.local.input.script_intent.move = Vector2(0.0, -1.0)
	await seconds(1.0)
	check(Audio._world._last_start.has(&"engine_fail"), "without gas the starter only turns")


func test_a_wheel_that_takes_a_hit_is_heard() -> void:
	_wire()
	await seconds(0.1)
	CleanSlate.silence()
	sounds.road._thump(place.truck, 0, 0.8)
	eq(Audio._world.playing(&"susp_thump"), 1, "its spring")
	eq(Audio._world.playing(&"body_knock"), 1, "and the body over it, when it is hard")
	var springs := sounds.road._springs[0]
	springs.aloft = 0.5
	springs.falls = 4.0
	sounds.road._lands(springs)
	eq(Audio._world.playing(&"susp_land"), 1, "it comes down after air")
	eq(sounds.road.thumps, 1, "counted")


func test_a_loose_part_rattles_until_it_goes() -> void:
	_wire()
	var parts := place.truck.parts
	if parts.parts.is_empty():
		return                               # (a truck with nothing that comes off)
	await seconds(0.1)                       # (until his eyes are in his head)
	var hood := 0
	for i in parts.parts.size():
		if parts.parts[i].wheels.is_empty():
			hood = i
	var part := parts.parts[hood]
	parts.set_on(hood, true)
	parts.shake(hood, 0.3)
	check(sounds.parts.loose.has(part), "loose, it has a rattle of its own")
	check(PartsSounds.level_of(0.9, 9.0, 0.0) > PartsSounds.level_of(0.3, 9.0, 0.0) * 1.5, "the looser the louder")
	check(PartsSounds.level_of(0.9, 9.0, 3.0) > PartsSounds.level_of(0.9, 9.0, 0.0), "and louder still over a bump")
	eq(PartsSounds.level_of(0.9, 0.0, 0.0), 0.0, "standing still it is silent")
	CleanSlate.silence()
	parts.set_on(hood, false)
	check(sounds.parts.loose.is_empty(), "off, it rattles no more")
	eq(Audio._world.playing(&"part_tear"), 1, "it tears off")
	parts.set_on(hood, true)
	eq(Audio._world.playing(&"part_fit"), 1, "and goes back on with a clunk")


func test_the_statue_knocks_and_its_ropes_talk() -> void:
	_wire()
	if sounds.cargo.lashings.is_empty():
		var load := place.get_node(^"Things").call(&"put_out", &"statue_body", place.trailer.global_transform.translated_local(Vector3(0.0, place.trailer.deck_height + 0.2, 0.0))) as Thing
		Lashing.give(load, place.trailer, 1)
	await steps(3)
	check(not sounds.cargo.lashings.is_empty(), "the ropes are found wherever they join")
	var lashing := sounds.cargo.lashings[0]
	CleanSlate.silence()
	lashing.knocked.emit(0.9)
	eq(Audio._world.playing(&"marble_knock" if sounds.cargo._is_stone(lashing.load) else &"wood_hard"), 1, "the load comes to the end of its slack")
	lashing.worked.emit(0, 0.5)
	eq(Audio._world.playing(&"rope_slip"), 1, "a rope slips")
	lashing.worked.emit(0, 0.0)
	eq(Audio._world.playing(&"rope_tie"), 1, "and is pulled tight")
	lashing.let_go.emit(0, null)
	eq(Audio._world.playing(&"rope_off"), 1, "it lets go")


func test_breath_tells_how_spent_he_is() -> void:
	_wire()
	await seconds(0.3)                         # (the wiring has looked at him: it listens to his breath now)
	CleanSlate.silence()
	me.breath.emit(0.2)
	check(Audio._world._last_start.has(&"breath_easy") and not Audio._world._last_start.has(&"breath_hard"), "lightly tired, an easy breath")
	me.breath.emit(0.5)
	check(Audio._world._last_start.has(&"breath_hard"), "working, an open-mouthed one")
	me.breath.emit(0.9)
	check(Audio._world._last_start.has(&"breath_ragged"), "nearly spent, he is ragged")


func test_the_air_is_the_hour() -> void:
	near(WorldSounds.share(&"air_midday", 0.0), 1.0, "midday at midday")
	near(WorldSounds.share(&"air_midday", 0.9), 0.0, "and none of it at dusk")
	check(WorldSounds.share(&"air_golden", 0.68) > 0.9, "golden hour")
	check(WorldSounds.share(&"air_dusk", 0.88) > 0.9, "dusk")
	check(WorldSounds.share(&"air_night", 1.0) > 0.9, "night")
	for day: float in [0.0, 0.3, 0.55, 0.7, 0.8, 0.9, 1.0]:
		var all := 0.0
		for id: StringName in WorldSounds.HOURS:
			all += WorldSounds.share(id, day)
		check(all > 0.6 and all < 1.6, "never silent and never two in full at %.2f: %.2f" % [day, all])


func test_hands_at_work_are_heard() -> void:
	_wire()
	var hands := Hands.of(me)
	var can := place.get_node(^"Things").call(&"put_out", &"gas_can", me.global_transform.translated(Vector3.UP * 0.5)) as Thing
	await steps(2)
	hands.took(can, 1)
	check(Audio._world._last_start.has(&"jerry_slosh"), "what is in it sloshes")
	can.contents.show_running(true)
	sounds.hands.look(0.25)
	check(sounds.hands._pours.has(can), "it runs out")
	can.contents.show_running(false)
	sounds.hands.look(0.25)
	check(sounds.hands._pours.is_empty(), "and stops")
	me.pushing = true
	for i in 4:
		sounds.hands._heaves(me, hands, 0.25)
	check(Audio._world._last_start.has(&"grunt_effort"), "he groans as he heaves")


func test_the_end_has_the_last_note() -> void:
	_wire()
	await rig_to(1)
	run.stage = Run.Stage.DELIVERED
	Audio._hero_at = -INF
	sounds.run._arrived = 0
	sounds.run._quiet_for = SoundPart.T.arrives_after * 4.0
	sounds.run.look(0.25)
	eq(sounds.run._arrived, 0, "no note of arriving over the results")


func test_the_road_events_are_heard() -> void:
	_wire()
	var events := place.get_node_or_null("Events") as RoadEvents
	if events == null:
		events = RoadEvents.new()
		events.name = "Events"
		place.add_child(events)
		events.setup(place.desert, place.truck, place.trailer)
	await seconds(0.1)
	events.bridge.plank_broke.emit(Vector3.ZERO)
	events.bridge.groaned.emit(0.8)
	events.stampede.begin()
	events.devil.begin()
	await seconds(6.0)
	check(sounds.events._hooves.level > 0.9, "hooves")
	check(sounds.events._herd.global_position.distance_to(events.stampede.centre) < 1.0, "from where the herd is")
	near(sounds.events._roar.level, events.devil.strength, "the whirl as strong as it is", 0.2)


func test_nothing_is_left_behind() -> void:
	_wire()
	sounds.free()
	await seconds(0.1)
	eq(Audio._instead.size(), 0, "nobody answers for a sound any more")


func test_a_rope_nearly_off_creaks_louder_and_higher() -> void:
	check(SoundPart.T.creak_levels.y > SoundPart.T.creak_levels.x * 2.0, "louder")
	check(SoundPart.T.creak_pitches.y > SoundPart.T.creak_pitches.x * 1.3, "and higher")
	check(Audio.TUNING.heard_to[&"rope_creak"] >= 40.0 and Audio.TUNING.heard_to[&"rattle_wheel"] >= 40.0, "a warning carries past the truck")
	check(Audio.TUNING.heard_to[&"breath_ragged"] >= 40.0 and Audio.TUNING.heard_to[&"engine_cough"] >= 40.0, "all four do")


func test_every_place_has_a_voice_that_carries() -> void:
	for file: String in DirAccess.get_files_at("res://finds/defs"):
		var id := StringName(file.get_slice(".", 0))
		check(FindSounds.LOOPS.has(id) or FindSounds.SPEAKS.has(id), "the find %s says something" % id)
	var small: Array[StringName] = [&"flies", &"camp_fire", &"water_pour"]
	var far := false
	for table: Dictionary[StringName, Array] in [FindSounds.LOOPS, FindSounds.SPEAKS] as Array[Dictionary]:
		for id: StringName in table:
			for i in range(0, table[id].size(), 2):
				var sound := table[id][i] as StringName
				check(Audio._known(sound), "%s: there is a %s" % [id, sound])
				check(small.has(sound) or Audio.TUNING.heard_to.get(sound, 0.0) >= 100.0, "%s is heard from the road" % sound)
	_wire()
	eq(sounds.finds._places.size(), place.finds.all().size(), "every find of this run is hung with its sounds")
	for stop: StopSounds in sounds.stops:
		check(not stop._places.is_empty() and not (stop._places[0].loops.is_empty() and stop._places[0].speakers.is_empty()), "the %s says something from far" % stop._kind)
		far = far or not stop._places[0].loops.is_empty()
	check(far, "and at one of them something flaps or turns")
