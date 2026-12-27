extends Node
## Autoload `Audio`: every sound and all music goes through here. Owner: audio.
## Sounds are files in assets/audio, found by id: sfx/ plays on the Effects bus, ambience/ on Ambience, music/ on Music.
## Only this machine hears them: in co-op, whoever announces an event to everyone plays its sound there.

const TUNING: AudioTuning = preload("res://audio/audio_tuning.tres")
const BUSES: AudioBusLayout = preload("res://audio/bus_layout.tres")
const SILENT_DB := -80.0

var _effects := SoundLibrary.new("res://assets/audio/sfx")
var _ambience := SoundLibrary.new("res://assets/audio/ambience")
var _tracks := SoundLibrary.new("res://assets/audio/music")
var _flat: SoundPool
var _world: SoundPool
var _music: MusicPlayer
var _full_db: Dictionary[StringName, float] = {}   ## each bus's level in bus_layout.tres: a slider's 100%
var _unknown: Dictionary[StringName, bool] = {}    ## ids already warned about


# In _init, not _ready: the buses and players then exist before any other autoload is ready.
func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_layout(BUSES)
	for i in AudioServer.bus_count:
		_full_db[StringName(AudioServer.get_bus_name(i))] = AudioServer.get_bus_volume_db(i)
	var flat: Array[Node] = []
	for i in TUNING.flat_players:
		flat.append(AudioStreamPlayer.new())
	var world: Array[Node] = []
	for i in TUNING.world_players:
		world.append(_world_player())
	for player: Node in flat + world:
		player.set(&"bus", &"Effects")
	_flat = SoundPool.new(flat, TUNING)
	_world = SoundPool.new(world, TUNING)
	_music = MusicPlayer.new(_tracks, TUNING)
	for child: Node in [_flat, _world, _music]:
		add_child(child)


## A sound by id, once. With a position (Vector3) it comes from that place in the world; without, it is a flat UI sound.
## volume: 1 is as recorded.
func play(id: StringName, at: Variant = null, volume := 1.0) -> void:
	if not _known(_effects, id):
		return
	var player := (_flat if at == null else _world).take(id)
	if player == null:
		return
	if player is AudioStreamPlayer3D:
		(player as AudioStreamPlayer3D).global_position = at
	_start(player, _effects.pick(id), volume)
	player.set(&"pitch_scale", 1.0 + randf_range(-TUNING.pitch_variation, TUNING.pitch_variation))


## A sound that repeats until its player is freed: an engine, a siren, the wind. It is a child of `parent`, so it
## follows it and ends with it. Under a Node3D it comes from there; under any other node it is flat.
func loop(id: StringName, parent: Node, volume := 1.0) -> Node:
	var is_ambience := _ambience.has(id)
	var library := _ambience if is_ambience else _effects
	if not _known(library, id):
		return null
	var stream := library.pick(id) as AudioStreamOggVorbis
	stream.loop = true
	var player: Node = _world_player() if parent is Node3D else AudioStreamPlayer.new()
	player.set(&"bus", &"Ambience" if is_ambience else &"Effects")
	parent.add_child(player)
	_start(player, stream, volume)
	return player


## Crossfades to a track. An empty id is silence. Asking for the track that is playing changes nothing.
func music(id: StringName) -> void:
	if id == &"" or _known(_tracks, id):
		_music.change(id)


## How tense the music is (tracks with layers only): 0 calm, 1 tense, 2 all out. A new track starts calm.
func music_tension(level: int) -> void:
	_music.set_tension(level)


## For the settings screen: 0 is silent, 1 is the normal mix. Buses: Master, Music, Effects, Voice, Ambience.
func set_volume(bus: StringName, value: float) -> void:
	if not _full_db.has(bus):
		push_warning("Audio: no bus called '%s'" % bus)
		return
	# Squared, so that the steps of a slider sound even.
	var db := linear_to_db(pow(clampf(value, 0.0, 1.0), 2.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), maxf(_full_db[bus] + db, SILENT_DB))


func _start(player: Node, stream: AudioStream, volume: float) -> void:
	player.set(&"stream", stream)
	player.set(&"volume_linear", volume)
	player.call(&"play")


func _world_player() -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.unit_size = TUNING.full_volume_distance
	player.max_distance = TUNING.silent_distance
	return player


func _known(library: SoundLibrary, id: StringName) -> bool:
	if library.has(id):
		return true
	if not _unknown.has(id):
		_unknown[id] = true
		push_warning("Audio: no sound called '%s'" % id)
	return false
