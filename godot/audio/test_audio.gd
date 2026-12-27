extends TestSuite

const OLD := "res://assets/audio"
const SOUNDS := "res://audio/sounds"
## The interface's, and those that come before the library: found in assets/audio/sfx.
const OLD_SOUNDS: Array[StringName] = [
	&"footstep", &"jump", &"land", &"land_hard", &"impact_soft", &"impact_hard",
	&"ui_hover", &"ui_click", &"ui_back", &"ui_deny", &"ui_open", &"ui_close",
]


func test_the_old_folder_holds_only_what_is_listed() -> void:
	var library := SoundLibrary.new([OLD.path_join("sfx")])
	for id: StringName in OLD_SOUNDS:
		check(library.has(id), "%s has no sound" % id)
	for id: StringName in library.ids():
		check(id in OLD_SOUNDS, "sfx/%s is not on the list" % id)


func test_every_sound_loads() -> void:
	for id: StringName in Audio._sounds.ids():
		for take: AudioStream in Audio._sounds.takes(id):
			check(take != null and take.get_length() > 0.0, "%s does not load" % id)


func test_the_numbers_name_real_sounds() -> void:
	var tuning := Audio.TUNING
	for numbers: Dictionary[StringName, float] in [tuning.heard_to, tuning.priority, tuning.most, tuning.gap, tuning.wobble]:
		for id: StringName in numbers:
			check(id == &"" or Audio._sounds.has(id) or DirAccess.dir_exists_absolute(SOUNDS.path_join(id)) or id == &"sfx", "no sound is called %s" % id)
	for made_of: StringName in tuning.knocks:
		eq(tuning.knocks[made_of].size(), 3, "%s: soft, hard, broken" % made_of)
		for id: String in tuning.knocks[made_of]:
			check(id == "" or Audio._sounds.has(id), "%s: no sound is called %s" % [made_of, id])
	for id: StringName in Audio._sounds.ids():
		if not Audio.group_of(id) == &"sfx":
			check(tuning.heard_to.has(id) and tuning.priority.has(id), "%s: how far, how important?" % id)


func test_takes_share_an_id() -> void:
	eq(SoundLibrary.id_of("impact_soft_2.ogg"), &"impact_soft", "a numbered take")
	eq(SoundLibrary.id_of("land_hard.ogg"), &"land_hard", "a single sound")
	eq(SoundLibrary.new([OLD.path_join("sfx")]).takes(&"impact_soft").size(), 3, "takes of impact_soft")
	eq(Audio.group_of(&"land"), &"people", "the library's own comes first")
	eq(Audio._sounds.takes(&"land").size(), 3, "and alone")


func test_no_take_twice_running() -> void:
	var before: AudioStream = null
	for i in 40:
		var now := Audio._sounds.pick(&"hitch_clank")
		check(now != before, "the same take again")
		before = now


func test_sounds_play_flat_and_in_the_world() -> void:
	CleanSlate.silence()
	Audio.play(&"ui_click")
	eq(Audio._flat.playing(&"ui_click"), 1, "flat")
	eq(Audio._world.playing(&"ui_click"), 0, "not in the world as well")
	Audio.play(&"land", Vector3(3, 1, 0), 0.5)
	eq(Audio._world.playing(&"land"), 1, "in the world")
	Audio.play(&"pill_strange_on", Vector3(3, 1, 0))
	eq(Audio._flat.playing(&"pill_strange_on"), 1, "one that is heard everywhere is flat")


func test_what_is_too_far_is_not_played() -> void:
	CleanSlate.silence()
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	Audio.play(&"step_ground", Vector3(16, 0, 0))
	eq(Audio._world.playing(), 0, "a step 16 m away")
	Audio.play(&"horn_tap", Vector3(100, 0, 0))
	eq(Audio._world.playing(&"horn_tap"), 1, "a horn 100 m away")
	camera.free()


func test_a_pile_of_sounds_stays_under_the_cap() -> void:
	CleanSlate.silence()
	var ids := Audio._sounds.ids()
	for i in 6:
		for id: StringName in ids:
			Audio.play(id, Vector3.ZERO)
		check(Audio._world.playing(&"step_wood") <= 4, "one sound fills the pool")
		_forget_the_gap()
	eq(Audio._world.get_child_count(), Audio.TUNING.world_players, "no players are added")
	eq(Audio._world.playing(), Audio.TUNING.world_players, "the pile is heard")


func test_what_matters_more_cuts_what_matters_less() -> void:
	CleanSlate.silence()
	var pool := SoundPool.new([AudioStreamPlayer.new()] as Array[Node])
	add_child(pool)
	var player := pool.take(&"wood_soft", 0) as AudioStreamPlayer
	player.stream = Audio._sounds.pick(&"horn")
	player.play()
	check(pool.take(&"tiger_roar", 3) == player, "a roar takes the place of a plank")
	check(pool.take(&"step_wood", 0) == null, "a step doesn't take the roar's")
	pool.free()


func test_the_same_sound_does_not_stack() -> void:
	CleanSlate.silence()
	for i in 10:
		Audio.play(&"impact_soft", Vector3.ZERO)
	eq(Audio._world.playing(&"impact_soft"), 1, "ten at the same moment")


func test_things_sound_like_what_they_are_made_of() -> void:
	CleanSlate.silence()
	Audio.knock(&"metal", Vector3.ZERO, 0.2)
	Audio.knock(&"metal", Vector3.ZERO, 0.9)
	Audio.break_up(&"glass", Vector3.ZERO)
	Audio.knock(&"paper", Vector3.ZERO, 0.9)
	Audio.knock(&"cloth", Vector3.ZERO, 0.9)
	for id: StringName in [&"metal_soft", &"metal_hard", &"glass_break", &"soft_hit"] as Array[StringName]:
		eq(Audio._world.playing(id), 1, id)
	eq(Audio._world.playing(), 4, "paper makes none")


func test_somebody_else_can_answer() -> void:
	CleanSlate.silence()
	var heard: Array[float] = []
	Audio.answer(&"footstep", func(_at: Variant, volume: float) -> void: heard.append(volume))
	Audio.play(&"footstep", Vector3.ZERO, 0.5)
	Audio.answer(&"footstep", Callable())
	eq(heard, [0.5] as Array[float], "asked")
	eq(Audio._world.playing(), 0, "and not played")


func test_a_loop_belongs_to_its_thing_and_fades() -> void:
	var thing := Node3D.new()
	add_child(thing)
	var sound := Audio.loop(&"horn", thing)
	var player := sound.player as AudioStreamPlayer3D
	eq(player.get_parent(), thing, "parent")
	eq(player.bus, &"World", "bus")
	check(not player.playing, "silent, it doesn't play")
	sound.to(1.0, 0.1)
	await seconds(0.05)
	check(player.playing and (player.stream as AudioStreamOggVorbis).loop and sound.level < 0.8, "it comes in and repeats")
	await seconds(0.1)
	near(sound.level, 1.0, "it is there", 0.01)
	sound.to(0.0, 0.1)
	await seconds(0.15)
	check(not player.playing, "gone quiet, it stops")
	thing.free()
	await seconds(0.05)
	check(not is_instance_valid(player) and sound not in Audio._loops, "it ends with its thing")
	sound.to(1.0)


func test_a_blend_crosses_from_one_loop_to_the_next() -> void:
	var thing := Node3D.new()
	add_child(thing)
	var engine := Audio.blend({&"engine_idle": 33.0, &"engine_low": 70.0, &"engine_mid": 105.0}, thing)
	engine.to(33.0, 1.0, 0.0)
	near(engine.loops[0].level, 1.0, "idle alone", 0.001)
	near(engine.loops[1].level, 0.0, "nothing else", 0.001)
	engine.to(48.0, 1.0, 0.0)
	near(pow(engine.loops[0].level, 2.0) + pow(engine.loops[1].level, 2.0), 1.0, "as loud between two", 0.01)
	near(engine.loops[1].pitch, 48.0 / 70.0, "bent to the same note", 0.001)
	engine.to(300.0, 1.0, 0.0)
	near(engine.loops[2].level, 1.0, "above the last, the last", 0.001)
	thing.free()


func test_hero_sounds_are_rationed() -> void:
	Audio._hero_at = -INF
	var told: Array[StringName] = []
	var listen := func(id: StringName) -> void: told.append(id)
	Audio.hero_started.connect(listen)
	check(Audio.hero(&"hero_start"), "the first")
	check(not Audio.hero(&"hero_arrive"), "another right after")
	check(Audio.hero(&"hero_wrong"), "but this one always")
	Audio.hero_started.disconnect(listen)
	eq(told, [&"hero_start", &"hero_wrong"] as Array[StringName], "the music is told")
	await seconds(Audio.TUNING.hero_cut + 0.1)
	eq(Audio._heroes.filter(func(player: AudioStreamPlayer) -> bool: return player.playing).size(), 1, "never two")
	Audio._heroes[0].stop()
	Audio._hero_at = -INF


func test_the_cab_and_a_voice_change_the_buses() -> void:
	var world := AudioServer.get_bus_index(&"World")
	var music := AudioServer.get_bus_index(&"Music")
	var was := AudioServer.get_bus_volume_db(music)
	Audio.room.in_cab(1.0)
	Audio.room.voice_near(true)
	await seconds(1.0)
	check(AudioServer.is_bus_effect_enabled(world, SoundRoom.FILTER), "dull in the cab")
	near(AudioServer.get_bus_volume_db(world), Audio.TUNING.cab_db, "and quieter", 0.01)
	near(AudioServer.get_bus_volume_db(music), was - 6.0, "the music makes way", 0.01)
	Audio.room.in_cab(0.0)
	Audio.room.voice_near(false)
	await seconds(2.0)
	check(not AudioServer.is_bus_effect_enabled(world, SoundRoom.FILTER), "clear outside")
	near(AudioServer.get_bus_volume_db(music), was, "and it is back", 0.01)


func test_a_wall_dulls_a_source_and_its_bus_goes_with_it() -> void:
	var buses := AudioServer.bus_count
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var box := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	box.collision_layer = Layers.WORLD
	box.position.z = -3.0
	box.add_child(shape)
	add_child(box)
	var radio := Node3D.new()
	radio.position.z = -6.0
	add_child(radio)
	var player := Audio.source(radio) as AudioStreamPlayer3D
	eq(player.bus, &"Music", "on the music's bus")
	Audio.muffle(player)
	await seconds(0.8)
	var index := AudioServer.get_bus_index(player.bus)
	near(AudioServer.get_bus_volume_db(index), Audio.TUNING.wall_db, "behind the wall", 0.01)
	box.position.x = 20.0
	await seconds(0.8)
	near(AudioServer.get_bus_volume_db(index), 0.0, "the wall is gone", 0.01)
	radio.free()
	eq(AudioServer.bus_count, buses, "no bus is left")
	box.free()
	camera.free()


func test_tracks_come_in_order() -> void:
	var stub := SoundLibrary.new([SOUNDS])
	var steps := stub.takes(&"step_ground")
	for i in steps.size():
		check(steps[i].resource_path.ends_with("_%d.ogg" % (i + 1)), "take %d" % (i + 1))
	eq(Audio.tracks(&"no_such_music").size(), 0, "none")


## With effects for tracks, until there is music. (Layers can't be tried without a track that has them.)
func test_music_crossfades() -> void:
	var library := SoundLibrary.new([OLD.path_join("sfx")])
	var music := MusicPlayer.new(library, Audio.TUNING)
	add_child(music)
	music.change(&"land")
	music.change(&"land_hard")
	var players := music._players
	check(players[0].playing and players[1].playing, "both play during the crossfade")
	await seconds(Audio.TUNING.crossfade + 0.2)
	check(players[0].playing and not players[1].playing, "only the new one is left")
	near(players[0].volume_linear, 1.0, "at full volume", 0.01)
	music.change(&"")
	await seconds(Audio.TUNING.crossfade + 0.2)
	check(not players[0].playing and not players[1].playing, "silence")
	for id: StringName in [&"land", &"land_hard"] as Array[StringName]:
		(library.pick(id) as AudioStreamOggVorbis).loop = false


## Voices come through the network code, but their volume is this autoload's alone.
func test_the_saved_voice_volume_is_what_plays() -> void:
	var index := AudioServer.get_bus_index(&"Voice")
	near(Audio.room._full_db[&"Voice"], 4.0, "voices are lifted over the game")
	var before: float = Settings.volume_voice
	Settings.volume_voice = 0.5
	var chat := VoiceChat.new()                  # (starts after the settings were applied, as at launch)
	add_child(chat)
	near(AudioServer.get_bus_volume_db(index), 4.0 + linear_to_db(0.25), "the saved volume")
	eq(AudioServer.get_bus_index(&"Voice"), index, "the same bus")
	Settings.volume_voice = before
	chat.queue_free()


func test_volume_sliders() -> void:
	for bus: StringName in [&"Master", &"Music", &"Effects", &"Voice", &"Ambience"]:
		var index := AudioServer.get_bus_index(bus)
		check(index >= 0, "no bus %s" % bus)
		var before := AudioServer.get_bus_volume_db(index)  # (the player's own setting may already be applied)
		Audio.set_volume(bus, 1.0)
		var normal := AudioServer.get_bus_volume_db(index)
		Audio.set_volume(bus, 0.5)
		check(AudioServer.get_bus_volume_db(index) < normal, "%s is quieter" % bus)
		Audio.set_volume(bus, 0.0)
		near(AudioServer.get_bus_volume_db(index), Audio.SILENT_DB, "%s silent" % bus)
		Audio.set_volume(bus, 1.0)
		near(AudioServer.get_bus_volume_db(index), normal, "%s back to normal" % bus)
		AudioServer.set_bus_volume_db(index, before)
		Audio.room._slider_db.erase(bus)


func _forget_the_gap() -> void:
	Audio._flat._last_start.clear()
	Audio._world._last_start.clear()
