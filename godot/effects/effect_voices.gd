class_name EffectVoices
extends RefCounted
## Voices on this machine: how high they are, by a bus of their own under Voice, and out of whose mouth they come. And
## everything he hears, if that is warped.

const UNDER := &"Voice"
const LOUDER := 5.4                 ## decibels the pitch shift adds of its own: measured, and taken off again
const PHASED := 5.5                 ## and the phaser
const PLAIN := 0.005                ## less than this off its own pitch, a voice needs no bus

var route := Callable()             ## (player_id, bus): Net.voice.sound_through
var place := Callable()             ## (player_id, mouth: Node3D): Net.voice.speak_from
var tiger_mouth: Node3D = null      ## where the voice goes when only two are aboard

var _buses: Dictionary[int, StringName] = {}
var _warps: Array[AudioEffect] = []  ## on Master, while everything is warped
var _mouths: Dictionary[int, Node3D] = {}        ## only of those who speak out of another


# --- How high ----------------------------------------------------------------------------------------------------------------

func pitch(player_id: int, much: float) -> void:
	if absf(much - 1.0) < PLAIN:
		_drop(player_id)
		return
	if not _buses.has(player_id):
		_buses[player_id] = _make(player_id)
		if route.is_valid():
			route.call(player_id, _buses[player_id])
	var bus := AudioServer.get_bus_index(_buses[player_id])
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectPitchShift).pitch_scale = much


func bus_of(player_id: int) -> StringName:
	return _buses.get(player_id, UNDER)


func _make(player_id: int) -> StringName:
	var called := StringName("Voice of %d" % player_id)
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, called)
	AudioServer.set_bus_send(bus, UNDER)
	AudioServer.set_bus_volume_db(bus, -LOUDER)
	AudioServer.add_bus_effect(bus, _shift())
	return called


func _drop(player_id: int) -> void:
	if not _buses.has(player_id):
		return
	if route.is_valid():
		route.call(player_id, UNDER)
	AudioServer.remove_bus(AudioServer.get_bus_index(_buses[player_id]))
	_buses.erase(player_id)


## Everything there is to hear bends up and down. much: 0 to 1.
func warp(much: float, now: float) -> void:
	if much <= PLAIN:
		_unwarp()
		return
	if _warps.is_empty():
		var softer := AudioEffectAmplify.new()
		softer.volume_db = -LOUDER - PHASED
		var phaser := AudioEffectPhaser.new()
		phaser.rate_hz = 0.3
		phaser.feedback = 0.15
		var echo := AudioEffectReverb.new()
		echo.room_size = 0.75
		echo.predelay_msec = 90.0
		_warps.assign([_shift(), phaser, echo, softer])
		for i in _warps.size():
			AudioServer.add_bus_effect(0, _warps[i], i)
	var tuning := Effect.TUNING
	var bent := tuning.strange_low + (sin(now * 1.1) + 0.5 * sin(now * 2.7)) / 1.5 * tuning.strange_bends
	(_warps[0] as AudioEffectPitchShift).pitch_scale = lerpf(1.0, bent, much)
	(_warps[1] as AudioEffectPhaser).depth = maxf(much, 0.1)
	(_warps[2] as AudioEffectReverb).wet = much * tuning.strange_echo


func _unwarp() -> void:
	if _warps.is_empty():
		return
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) in _warps:
			AudioServer.remove_bus_effect(0, i)
	_warps.clear()


static func _shift() -> AudioEffectPitchShift:
	var shift := AudioEffectPitchShift.new()
	shift.fft_size = AudioEffectPitchShift.FFT_SIZE_1024
	shift.oversampling = 8
	return shift


# --- Whose mouth ----------------------------------------------------------------------------------------------------------------

## swapped: the ids of those whose pill it is. bodies: everybody who can speak, by id. since: a number for each of them that
## changes with every pill, so that it isn't always the same friend.
func swap(swapped: Array[int], bodies: Dictionary[int, Player], since: Dictionary[int, int]) -> void:
	var speaks: Dictionary[int, Node3D] = {}
	for id: int in bodies:
		speaks[id] = bodies[id]
	var ids := bodies.keys()
	ids.sort()
	for id: int in swapped:
		var friend := _friend_of(id, ids, since.get(id, 0))
		if tiger_mouth != null and ids.size() == 2:
			speaks[id] = tiger_mouth
		elif friend != 0:
			var his := speaks[id]
			speaks[id] = speaks[friend]
			speaks[friend] = his
	for id: int in ids:
		var is_own := speaks[id] == bodies[id]
		if (is_own and not _mouths.has(id)) or _mouths.get(id) == speaks[id]:
			continue
		if is_own:
			_mouths.erase(id)
		else:
			_mouths[id] = speaks[id]
		if place.is_valid():
			place.call(id, speaks[id])


## Whoever draws the highest number: the same on every machine, and nobody changes when somebody else comes or goes.
static func _friend_of(id: int, ids: Array, since: int) -> int:
	var best := 0
	var most := -1
	for other: int in ids:
		var draws := posmod(hash([id, other, since]), 1000003)
		if other != id and draws > most:
			most = draws
			best = other
	return best


## Whose voice comes out of this body now: his own id, a friend's, or 0 for nobody's.
func voice_in(player_id: int, body: Node3D) -> int:
	for id: int in _mouths:
		if _mouths[id] == body:
			return id
	return 0 if _mouths.has(player_id) else player_id


func forget() -> void:
	_unwarp()
	for id: int in _buses.keys():
		_drop(id)
	_mouths.clear()
