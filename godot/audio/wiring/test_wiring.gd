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
	Audio.play(&"footstep", me.global_position, 0.7)
	eq(Audio._world.playing(&"step_ground"), 1, "ground")
	me.put_on(place.trailer, Transform3D(Basis.IDENTITY, Vector3(0.0, place.trailer.deck_height, -1.6)))
	await steps(2)
	Audio.play(&"footstep", me.global_position, 0.7)
	eq(Audio._world.playing(&"step_wood"), 1, "planks")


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


func test_the_truck_is_heard_and_stops_being() -> void:
	_wire()
	var controls := TruckControls.new()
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


func test_nothing_is_left_behind() -> void:
	_wire()
	sounds.free()
	await seconds(0.1)
	eq(Audio._instead.size(), 0, "nobody answers for a sound any more")
