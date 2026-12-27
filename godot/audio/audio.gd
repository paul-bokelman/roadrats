extends Node
## Autoload `Audio`: every sound and all music goes through here. Owner: audio.
## A sound is a file found by its id: audio/sounds/<group>/<id>.ogg (or <id>_1.ogg, <id>_2.ogg: takes), the interface's in
## assets/audio/sfx. How far, how important, how many of each: audio_tuning.tres. Who plays what when: audio/wiring/.
## Only this machine hears them: play a sound where the event reaches every machine.

signal hero_started(id: StringName)         ## the music makes way

const TUNING: AudioTuning = preload("res://audio/audio_tuning.tres")
const BUSES: AudioBusLayout = preload("res://audio/bus_layout.tres")
const SILENT_DB := -80.0
const MUSIC := "res://audio/music"

var room: SoundRoom                         ## where the ears are: in the cab, in a canyon, beside a voice

var _sounds := SoundLibrary.new(["res://audio/sounds", "res://assets/audio/sfx"])
var _tracks := SoundLibrary.new(["res://assets/audio/music"])
var _flat: SoundPool
var _world: SoundPool
var _music: MusicPlayer
var _loops: Array[SoundLoop] = []
var _unknown: Dictionary[StringName, bool] = {}    ## ids already warned about
var _instead: Dictionary[StringName, Callable] = {}
var _answering := false                            ## whoever answers may play the very sound he was asked for
var _heroes: Array[AudioStreamPlayer] = []         ## the one playing or last played, then the one that makes way
var _hero_at := -INF
var _now := 0.0                                    ## seconds of game time


# In _init, not _ready: the buses and players then exist before any other autoload is ready.
func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_layout(BUSES)
	room = SoundRoom.new(TUNING)
	var flat: Array[Node] = []
	for i in TUNING.flat_players:
		flat.append(_flat_player(&"Effects"))
	var world: Array[Node] = []
	for i in TUNING.world_players:
		world.append(_world_player(&"World"))
	_flat = SoundPool.new(flat)
	_world = SoundPool.new(world)
	_music = MusicPlayer.new(_tracks, TUNING)
	for i in 2:
		_heroes.append(_flat_player(&"Effects"))
	for child: Node in [_flat, _world, _music, _heroes[0], _heroes[1]]:
		add_child(child)


func _process(delta: float) -> void:
	_now += delta
	_flat.now = _now
	_world.now = _now
	room.step(delta)
	for i in range(_loops.size() - 1, -1, -1):
		_loops[i].step(delta)
		if not _loops[i].is_alive():
			_loops.remove_at(i)


# --- Once ------------------------------------------------------------------------------------------------------------

## A sound by id, once. With a position (Vector3) it comes from that place in the world; without, it is flat.
## volume: 1 is as recorded, which is right in the mix. pitch: 1 as recorded.
func play(id: StringName, at: Variant = null, volume := 1.0, pitch := 1.0) -> void:
	if _instead.has(id) and not _answering:
		_answering = true
		_instead[id].call(at, volume)
		_answering = false
		return
	if not _known(_sounds, id):
		return
	var reach := _of(TUNING.heard_to, id)
	var is_flat := at == null or reach <= 0.0
	if not is_flat and _is_too_far(at as Vector3, reach):
		return
	var player := (_flat if is_flat else _world).take(id, int(_of(TUNING.priority, id)), int(_of(TUNING.most, id)), _of(TUNING.gap, id))
	if player == null:
		return
	if player is AudioStreamPlayer3D:
		var there := player as AudioStreamPlayer3D
		there.global_position = at
		volume *= TUNING.world_lift
		_carry(there, reach, volume)
		there.bus = &"Effects" if room.cab > 0.5 and _from_ears(at as Vector3) < TUNING.cab_room else &"World"
	player.set(&"stream", _sounds.pick(id))
	player.set(&"volume_linear", volume)
	var wobble := _of(TUNING.wobble, id)
	player.set(&"pitch_scale", pitch * (1.0 + randf_range(-wobble, wobble)))
	player.call(&"play")


## Something made of this was hit. made_of: a ThingDef.Stuff in small letters. strength: 0 to 1.
func knock(made_of: StringName, at: Vector3, strength: float) -> void:
	_knock(made_of, at, 1 if strength >= TUNING.knock_hard else 0, lerpf(TUNING.knock_least, 1.0, clampf(strength, 0.0, 1.0)))


## It broke.
func break_up(made_of: StringName, at: Vector3) -> void:
	_knock(made_of, at, 2, 1.0)


func _knock(made_of: StringName, at: Vector3, which: int, volume: float) -> void:
	var ids: PackedStringArray = TUNING.knocks.get(made_of, TUNING.knocks[&""])
	if ids[which] != "":
		play(StringName(ids[which]), at, volume)


## One of the few big moments (audio/sounds/hero): flat, never two at once, and not soon after another. Whether it is heard.
func hero(id: StringName) -> bool:
	if not _known(_sounds, id):
		return false
	var always := id in TUNING.hero_always
	if not always and _now - _hero_at < TUNING.hero_apart:
		return false
	if _heroes[0].playing:
		_heroes.reverse()
		var leaves := _heroes[1]
		var fade := create_tween()
		fade.tween_property(leaves, ^"volume_linear", 0.0, TUNING.hero_cut)
		fade.tween_callback(leaves.stop)
	_hero_at = _now
	_heroes[0].stream = _sounds.pick(id)
	_heroes[0].volume_linear = 1.0
	_heroes[0].play()
	hero_started.emit(id)
	return true


## Whoever knows more about it answers for this id from now on: what.call(at, volume). Callable(): no longer.
func answer(id: StringName, what: Callable) -> void:
	if what.is_valid():
		_instead[id] = what
	else:
		_instead.erase(id)


# --- For as long as it lasts ---------------------------------------------------------------------------------------------

## A sound that repeats: an engine, the wind. It is a child of `parent`, so it follows it and ends with it. Under a Node3D it
## comes from there; under any other node it is flat. Say how loud with to(): it begins silent unless volume says otherwise.
## bus: Bed for what goes on and on (it gives way to voices), World for what happens outside, Ambience for the air.
func loop(id: StringName, parent: Node, volume := 0.0, bus := &"World") -> SoundLoop:
	if not _known(_sounds, id):
		return null
	var stream := _sounds.takes(id)[0] as AudioStreamOggVorbis
	stream.loop = true
	var reach := _of(TUNING.heard_to, id)
	var player := source(parent, bus)
	if player is AudioStreamPlayer3D:
		_carry(player as AudioStreamPlayer3D, reach if reach > 0.0 else 150.0, 1.0)
	player.set(&"stream", stream)
	var out := SoundLoop.new(player)
	out.lift = TUNING.world_lift if player is AudioStreamPlayer3D else 1.0
	out.to(volume)
	_loops.append(out)
	return out


## Several loops as one, by a value: {id: the value it was made at}, rising.
func blend(made_at: Dictionary[StringName, float], parent: Node, bus := &"Bed") -> SoundBlend:
	var made_of: Array[SoundLoop] = []
	for id: StringName in made_at:
		made_of.append(loop(id, parent, 0.0, bus))
	return SoundBlend.new(made_of, made_at.values())


## A player for whoever drives it himself (the radio). It is freed with its parent.
func source(parent: Node, bus := &"Music") -> Node:
	var player: Node = _world_player(bus) if parent is Node3D else _flat_player(bus)
	parent.add_child(player)
	return player


## From now on a wall between it and the ears dulls it. Once for each source; leave its bus alone afterwards.
func muffle(what: Node) -> void:
	var wall := SoundWall.new()
	wall.setup(what as AudioStreamPlayer3D, TUNING)
	what.add_child(wall)


# --- Music ---------------------------------------------------------------------------------------------------------------

## audio/music/<group>_1.ogg, _2... in order; a name without a number: only that one.
func tracks(called: StringName) -> Array[AudioStream]:
	return SoundLibrary.new([MUSIC]).takes(called)


## Crossfades to a track. An empty id is silence. Asking for the track that is playing changes nothing.
func music(id: StringName) -> void:
	if id == &"" or _known(_tracks, id):
		_music.change(id)


## How tense the music is (tracks with layers only): 0 calm, 1 tense, 2 all out. A new track starts calm.
func music_tension(level: int) -> void:
	_music.set_tension(level)


## For the settings screen: 0 is silent, 1 is the normal mix. Buses: Master, Music, Effects, Voice, Ambience.
func set_volume(bus: StringName, value: float) -> void:
	if not room.has_bus(bus):
		push_warning("Audio: no bus called '%s'" % bus)
		return
	room.set_slider(bus, value)


# --- Inside ----------------------------------------------------------------------------------------------------------------

func group_of(id: StringName) -> StringName:
	return _sounds.group(id)


func _of(which: Dictionary[StringName, float], id: StringName) -> float:
	return TUNING.of(which, id, group_of(id))


func _flat_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	return player


func _world_player(bus: StringName) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = bus
	return player


## As loud as recorded up to a share of its reach, and never louder.
func _carry(player: AudioStreamPlayer3D, reach: float, volume: float) -> void:
	player.unit_size = reach * TUNING.near_share
	player.max_distance = reach
	player.max_db = linear_to_db(clampf(volume, 0.0001, 1.9))


func _is_too_far(at: Vector3, reach: float) -> bool:
	return get_viewport().get_camera_3d() != null and _from_ears(at) > reach


func _from_ears(at: Vector3) -> float:
	var ears := get_viewport().get_camera_3d()
	return ears.global_position.distance_to(at) if ears != null else INF


func _known(library: SoundLibrary, id: StringName) -> bool:
	if library.has(id):
		return true
	if not _unknown.has(id):
		_unknown[id] = true
		push_warning("Audio: no sound called '%s'" % id)
	return false
