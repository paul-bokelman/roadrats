extends TripSuite
## The truck's radio and the stops' music in a real run: the knobs, retuning, and that somebody who comes late hears the same bar.

var radio: TruckRadio
var clock: MusicClock


func _ready() -> void:
	super()
	radio = place.music.radio
	clock = place.music.clock


func _sit(seat: int) -> void:
	(place.truck.seats._seats[seat] as Seat).door.use(me)
	await steps(3)


func _look_at(knob: int) -> void:
	var to := place.truck.now * radio._marks[knob].position - me.eyes()
	var own := me.frame().basis.inverse() * to
	me.yaw = atan2(-own.x, -own.z)
	me.pitch = atan2(own.y, Vector2(own.x, own.z).length())
	await steps(3)


func _press() -> void:
	wants.use = true
	await steps(3)


func test_the_knobs_from_both_seats() -> void:
	eq(radio.power, TruckRadio.Power.OFF, "off when a run starts")
	for seat in 2:
		await _sit(seat)
		check(me.seat != null, "seat %d" % seat)
		eq(me.local.at_hand, null, "looking ahead he looks at no knob")
		await _look_at(1)
		check(me.local.at_hand != radio.uses[1], "nothing to tune while it is off")
		await _look_at(0)
		eq(me.local.at_hand, radio.uses[0], "the left knob")
		await _press()
		eq(radio.power, TruckRadio.Power.ON, "on")
		eq((me.look as PlayerFigure)._touched, radio._knobs[0], "his hand goes to it")
		await _look_at(1)
		eq(me.local.at_hand, radio.uses[1], "the right one")
		var was := radio.station
		await _press()
		eq(radio.station, (was + 1) % radio.on_dial, "another station")
		eq((me.look as PlayerFigure)._touched, radio._knobs[1], "his hand on the dial")
		await _look_at(0)
		await _press()
		eq(radio.power, TruckRadio.Power.QUIET, "turned down")
		check(radio.sound.source.level < -3.0, "is quieter")
		await _press()
		eq(radio.power, TruckRadio.Power.OFF, "off")
		check(me.seat != null, "and he never got out")
		me.yaw = PI
		me.pitch = 0.0
		await steps(3)
		await _press()
		check(me.seat == null, "looking ahead, use gets him out")
		await steps(60)


func test_the_knobs_at_full_speed() -> void:
	await _sit(1)
	place.put_rig(400.0)
	place.truck.handbrake_on = false
	for ride: Ride in [place.truck, place.trailer] as Array[Ride]:
		ride.set_off(place.truck.global_basis.z * 20.0)
	await _look_at(0)
	for i in 30:
		await steps(1)
		eq(me.local.at_hand, radio.uses[0], "still the left knob")
	check(place.truck.forward_speed() > 12.0, "it goes: %.1f" % place.truck.forward_speed())


func test_only_from_the_cab() -> void:
	radio.uses[0].use(me)
	await steps(2)
	eq(radio.power, TruckRadio.Power.OFF, "nobody turns it from outside")


func test_retuning() -> void:
	await _sit(1)
	radio.hear(TruckRadio.Power.ON, 0, 0, radio.on_dial, me)
	var sound := radio.sound
	await seconds(0.7)
	eq(sound._tune, 0.0, "switched on, first there is only static")
	check(sound.source.noise_level > 0.0, "all of it")
	await seconds(1.6)
	eq(sound._tune, 1.0, "then the station")
	near(sound.source.noise_level, -14.0, "with a little static", 1.0)
	radio.hear(TruckRadio.Power.ON, 1, 1, radio.on_dial, me)
	await seconds(0.3)
	eq([sound._tune, sound._playing], [0.0, 1], "the old one is gone at once")
	await seconds(2.2)
	eq(sound._tune, 1.0, "and the next is there")
	radio.hear(TruckRadio.Power.OFF, 1, 1, radio.on_dial, me)
	await steps(3)
	check(not sound.source._tune.playing and not sound.source._noise.playing, "off is silent at once")


func test_the_stations_go_on_without_anybody() -> void:
	for station: Station in radio.stations:
		var a := station.programme.at(100.0)
		var round_ := station.programme.at(100.0 + station.programme.length)
		check(a == null or a.stream == round_.stream and absf(a.from - round_.from) < 0.01, "%s goes round and round" % station.group)
		var nothing := 0
		for second in int(station.programme.length):
			nothing += 1 if station.programme.at(second) == null else 0
		check(nothing < 15, "%s is hardly ever silent" % station.group)
	eq(radio.stations[0].programme._pieces.size(), 9, "six tracks and a host after every second")
	var again := Station.all(place.the_seed, RadioTuning.standard())
	var other := Station.all(place.the_seed + 1, RadioTuning.standard())
	for i in radio.stations.size():
		eq(again[i].programme.starts_at, radio.stations[i].programme.starts_at, "the same for everybody in a run")
		check(other[i].programme.starts_at != radio.stations[i].programme.starts_at, "and not in the next run")


## What a copy that joins late is told is all it needs.
func test_who_comes_late_hears_the_same_bar() -> void:
	clock.seconds = 300.0
	radio.hear(TruckRadio.Power.ON, 2, 5, radio.on_dial, me)
	await seconds(3.0)
	var late_clock := MusicClock.new()
	add_child(late_clock)
	var late := RadioSound.new()
	add_child(late)
	late.setup(RadioTuning.standard(), late_clock, Station.all(place.the_seed, RadioTuning.standard()))
	late_clock.hear(clock.seconds)
	late.retune(2, 5, true)
	late.switch_on(true, true)
	await seconds(1.2)
	eq([late._playing, late._tune], [2, 1.0], "the station, and no search for it")
	var here := radio.stations[2].programme.at(clock.seconds)
	var there := late._stations[2].programme.at(late_clock.seconds)
	eq(there.stream, here.stream, "the same piece")
	near(there.from, here.from, "the same bar", 0.02)


func test_a_station_only_the_host_has() -> void:
	radio.hear(TruckRadio.Power.ON, radio.stations.size(), 1, radio.stations.size() + 1, me)
	await seconds(3.0)
	check(not radio.sound.source._tune.playing and radio.sound.source.noise_level > 0.0, "is static for a friend")


func test_the_owners_tracks() -> void:
	eq(OwnMusic.all("res://no/such/folder").size(), 0, "a build without the folder")
	var folder := "user://own_music_test"
	DirAccess.make_dir_recursive_absolute(folder)
	DirAccess.copy_absolute("res://audio/music/switch.ogg", folder.path_join("b_radio.ogg"))
	DirAccess.copy_absolute("res://audio/music/tune_1.ogg", folder.path_join("a.ogg"))
	var found := OwnMusic.all(folder)
	eq(found.map(func(stream: AudioStream) -> String: return stream.resource_name), ["a", "b_radio"], "by name")
	check(found[0].get_length() > 0.1, "and they load")
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	check(FileAccess.file_exists("res://audio/music/own/.gdignore"), "Godot keeps out of the folder, so no build has it")


func test_the_places() -> void:
	var marked := place.stops.filter(func(one: Stop) -> bool: return one.spot(StopSpot.JUKEBOX) != null or one.spot(StopSpot.RADIO) != null)
	eq(place.music.places.size(), marked.size(), "music at every stop with a jukebox or a radio on its table, and nowhere else")
	check(not marked.is_empty(), "this seed's run has the diner, the stall or both")
	for music: PlaceMusic in place.music.places:
		check(music.get_parent() in marked, "it plays at its own stop")
	var with_jukebox := place.stops.filter(func(one: Stop) -> bool: return one.spot(StopSpot.JUKEBOX) != null)
	if with_jukebox.is_empty():
		print("    no diner on this seed's road: the jukebox's room is not tried")
		return
	var stop: Stop = with_jukebox[0]
	var diner: PlaceMusic = place.music.places.filter(func(music: PlaceMusic) -> bool: return music.get_parent() == stop)[0]
	diner.silent = false
	diner._programme.starts_at = -clock.seconds         # (its first piece begins)
	var room := stop.get_node("DinerBox") as Node3D
	eq(diner.openness(room.transform * Vector3(0.0, 1.5, 0.0)), 1.0, "inside nothing is in between")
	eq(diner.openness(room.transform * Vector3(0.0, 1.5, 9.0)), 0.0, "outside the walls are")
	var at_door := diner.openness(room.transform * Vector3(2.25, 1.2, 4.5))
	check(at_door > 0.3 and at_door < 0.7, "the doorway gives it back: %.2f" % at_door)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var last := MusicSource.SILENT
	for metres: float in [60.0, 40.0, 25.0, 12.0, 5.0]:
		camera.global_position = diner.global_position + stop.global_basis.z * metres
		await steps(40)
		eq(diner.is_playing(), metres < 45.0, "at %.0f m" % metres)
		if metres < 45.0:
			check(diner.source._tune.volume_db > last + 2.0, "louder at %.0f m: %.1f dB" % [metres, diner.source._tune.volume_db])
			last = diner.source._tune.volume_db
	check(place.music.rare.moment.other_music, "no rare piece while it plays")
	diner.silent = true
	await steps(4)
	check(not diner.is_playing(), "some visits are quiet")


func test_about_half_the_visits_are_quiet() -> void:
	var tuning := RadioTuning.standard()
	var quiet := 0
	for draw in 60:
		var music := PlaceMusic.create(&"stall", tuning.pocket, tuning.pocket_waits, clock, draw, tuning)
		quiet += 1 if music.silent else 0
		music.source.free()
		music.free()
	check(quiet > 18 and quiet < 42, "%d of 60" % quiet)


func test_reception() -> void:
	var worst := 1.0
	var best := 0.0
	for metres in range(0, 900, 5):
		var now := Reception.at(RoadStretch.Kind.CANYON, metres, 2000.0, metres / 20.0)
		worst = minf(worst, now)
		best = maxf(best, now)
	check(worst >= 0.19 and best <= 0.61 and best - worst > 0.2, "in a canyon it comes and goes: %.2f to %.2f" % [worst, best])
	near(Reception.at(RoadStretch.Kind.FLATS, 100.0, 2000.0, 5.0), 1.0, "on the flats it is good")
	eq(Reception.at(RoadStretch.Kind.RAVINE, 100.0, 0.0, 5.0), 0.0, "over the ravine there is nothing")
	var from_all := Reception.at(RoadStretch.Kind.RAVINE, 100.0, 140.0, 5.0)
	check(from_all > 0.7, "and soon after it there is: %.2f" % from_all)


func test_a_crash_does_not_stop_it() -> void:
	radio.hear(TruckRadio.Power.ON, 1, 1, radio.on_dial, me)
	place.people.knock_down(me, 3.0, Vector3.RIGHT)
	await seconds(2.5)
	eq(radio.power, TruckRadio.Power.ON, "it plays on")
	eq(radio.sound._tune, 1.0, "as before")


func test_quietly_in_the_menu() -> void:
	radio.play_quietly()
	await seconds(1.5)
	eq([radio.power, radio.sound._tune], [TruckRadio.Power.QUIET, 1.0], "it plays turned down, without a search")
	await _sit(1)
	radio.uses[0].use(me)
	eq(radio.power, TruckRadio.Power.OFF, "and one turn of the knob ends it")
