extends TestSuite

const ROOT := "res://assets/audio"
## The ids gameplay code may count on. Adding a sound means adding its file and its id here.
const SOUNDS: Array[StringName] = [
	&"footstep", &"jump", &"land", &"land_hard", &"impact_soft", &"impact_hard",
	&"ui_hover", &"ui_click", &"ui_back", &"ui_deny", &"ui_open", &"ui_close",
]
const AMBIENCE: Array[StringName] = []
const MUSIC: Array[StringName] = []      ## the layers of a track too: name, name_sus, name_chase


func test_every_id_has_a_sound_and_every_sound_an_id() -> void:
	_same_ids("sfx", SOUNDS)
	_same_ids("ambience", AMBIENCE)
	_same_ids("music", MUSIC)


func test_only_playable_files_are_left() -> void:
	eq(Array(DirAccess.get_directories_at(ROOT)), ["ambience", "music", "sfx"], "folders")
	for folder: String in DirAccess.get_directories_at(ROOT):
		for file: String in DirAccess.get_files_at(ROOT.path_join(folder)):
			var sound := file.trim_suffix(".import")
			check(sound.get_extension() == "ogg", "%s is not a sound" % file)
			check(FileAccess.file_exists(ROOT.path_join(folder).path_join(sound)), "%s has no sound" % file)


func test_takes_share_an_id() -> void:
	eq(SoundLibrary.id_of("impact_soft_2.ogg"), &"impact_soft", "a numbered take")
	eq(SoundLibrary.id_of("land_hard.ogg"), &"land_hard", "a single sound")
	eq(SoundLibrary.new(ROOT.path_join("sfx")).takes(&"impact_soft").size(), 3, "takes of impact_soft")


func test_sounds_play_flat_and_in_the_world() -> void:
	CleanSlate.silence()
	Audio.play(&"ui_click")
	eq(Audio._flat.playing(&"ui_click"), 1, "flat")
	eq(Audio._world.playing(&"ui_click"), 0, "not in the world as well")
	Audio.play(&"land", Vector3(3, 1, 0), 0.5)
	eq(Audio._world.playing(&"land"), 1, "in the world")


func test_a_pile_of_sounds_stays_under_the_cap() -> void:
	CleanSlate.silence()
	for round_number in Audio.TUNING.same_sound_max * 2:
		for id: StringName in SOUNDS:
			Audio.play(id, Vector3.ZERO)
		check(Audio._world.playing(&"land_hard") <= Audio.TUNING.same_sound_max, "one sound fills the pool")
		_forget_the_gap()
	eq(Audio._world.get_child_count(), Audio.TUNING.world_players, "no players are added")
	check(Audio._world.playing() > Audio.TUNING.world_players / 2, "the pile is heard")


func test_the_same_sound_does_not_stack() -> void:
	CleanSlate.silence()
	for i in 10:
		Audio.play(&"impact_soft", Vector3.ZERO)
	eq(Audio._world.playing(&"impact_soft"), 1, "ten at the same moment")


func test_a_loop_belongs_to_its_thing() -> void:
	var thing := Node3D.new()
	add_child(thing)
	var sound := Audio.loop(&"land_hard", thing) as AudioStreamPlayer3D
	eq(sound.get_parent(), thing, "parent")
	eq(sound.bus, &"Effects", "bus")
	check(sound.playing and (sound.stream as AudioStreamOggVorbis).loop, "it repeats")
	(sound.stream as AudioStreamOggVorbis).loop = false      # (the file is shared, and this one isn't a loop)
	thing.free()
	check(not is_instance_valid(sound), "it ends with its thing")


## With effects for tracks, until there is music. (Layers can't be tried without a track that has them.)
func test_music_crossfades() -> void:
	var library := SoundLibrary.new(ROOT.path_join("sfx"))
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
	near(Audio._full_db[&"Voice"], 4.0, "voices are lifted over the game")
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


func _same_ids(folder: String, wanted: Array[StringName]) -> void:
	var library := SoundLibrary.new(ROOT.path_join(folder))
	for id: StringName in wanted:
		check(library.has(id), "%s has no sound" % id)
	for id: StringName in library.ids():
		check(id in wanted, "%s/%s is not on the list" % [folder, id])
		for take: AudioStream in library.takes(id):
			check(take != null and take.get_length() > 0.0, "%s does not load" % id)


## The pool counts real time, and tests run faster.
func _forget_the_gap() -> void:
	Audio._flat._last_start.clear()
	Audio._world._last_start.clear()
