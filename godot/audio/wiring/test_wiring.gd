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
	eq(Audio._world.playing(&"step_ground"), 1, "ground")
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
	effects.changed_places.emit(me, place.tiger)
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


func test_the_cage_bursting_is_heard_and_the_music_told() -> void:
	_wire()
	Audio._hero_at = -INF
	var told: Array[StringName] = []
	var listen := func(id: StringName) -> void: told.append(id)
	Audio.hero_started.connect(listen)
	await rig_to(1)                          # (at the start the tiger waits too)
	Audio._hero_at = -INF
	run.tiger.hunger = 0.99
	check(run.set_latch(false), "unbolted")
	await seconds(3.0)
	Audio.hero_started.disconnect(listen)
	check(&"hero_wrong" in told, "it is out: %s" % [told])


func test_a_loose_cage_is_heard_going() -> void:
	_wire()
	var part := sounds.tiger
	place.cargo.load_on(place.trailer)
	while place.run.tiger.straps > 0:
		place.run.undo_strap()
	var creeps := _scrape(part, 0.1)
	check(_scrape(part, 0.02) == 0.0, "it stands")
	check(creeps >= 1.0, "it creeps: %.2f" % creeps)
	check(_scrape(part, 0.8) > creeps, "louder as it goes faster")
	place.run.fasten_strap()
	eq(_scrape(part, 0.1), 0.0, "on a strap it only gives")


## How loud the scrape is meant to be when the cage goes this fast, in metres a second.
func _scrape(part: TigerSounds, fast: float) -> float:
	part._cage_at = place.cargo.in_frame().translated(Vector3(0.0, 0.0, fast * 0.25))
	part._mind_sliding(0.25)
	return part._slide._to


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
	check(sounds.road._tyres.values().any(func(sound: SoundLoop) -> bool: return sound.level > 0.05), "its tyres roll")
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
