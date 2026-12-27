class_name VoiceChat
extends Node
## Talking to the crew: Net.voice. Your voice comes out of your character for the others, and fades with distance.
##   speak_from(player_id, head)   every machine, for every character it creates (also your own): where they are
##   sound_through(player_id, bus)  a voice through a bus of its own (effects/)
##   muted, muted_changed                             your own microphone is off: the mute key, read here
##   push_to_talk, talk_held                          the player's setting, and the talk key: both read here
##   is_talking(player_id), loudness_of(player_id), level, mic.status             what the screen can show
## The microphone is only open in a session with somebody else in it, and never while muted. While nobody talks, what it
## hears only gets a quick look. How loud voices are is the Voice bus: Audio.set_volume.

signal talking_changed(player_id: int, talking: bool)
signal muted_changed

const TUNING: VoiceTuning = preload("res://net/voice/voice_tuning.tres")
const BUS := &"Voice"

var muted := false:
	set(value):
		if value != muted:
			muted = value
			muted_changed.emit()
var push_to_talk := false
var talk_held := false             ## with push_to_talk: whether the key is down
var gate := TUNING.gate            ## without it: how loud counts as talking
var level := 0.0                   ## how loud you are now, for a meter
var mic := VoiceMic.new(TUNING.sample_rate)

var _track := VoiceCodec.Track.new()
var _number := 0
var _hold_left := 0
var _sending := false
var _speakers: Dictionary[int, Node3D] = {}
var _talkers: Dictionary[int, VoiceTalker] = {}
var _buses: Dictionary[int, StringName] = {}      ## only of those who have one of their own
var _talking: Dictionary[int, bool] = {}


func _ready() -> void:
	push_to_talk = Settings.push_to_talk
	Settings.changed.connect(func(key: StringName) -> void:
		if key == &"push_to_talk":
			push_to_talk = Settings.push_to_talk)


## Both keys work without a body too (dead, or taken away), but not while typing: a text field keeps its letters.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action(&"push_to_talk"):
		talk_held = event.is_pressed()
	elif event.is_action_pressed(&"mute_mic"):
		muted = not muted


## Letting go of the key in another window goes unheard.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		talk_held = false


## Where this player's voice comes from. It is forgotten when that node goes away.
func speak_from(player_id: int, head: Node3D) -> void:
	_speakers[player_id] = head
	if _talkers.has(player_id):
		_talkers[player_id].speak_from(head)


## Without a bus: as everybody.
func sound_through(player_id: int, bus := BUS) -> void:
	if bus == BUS:
		_buses.erase(player_id)
	else:
		_buses[player_id] = bus
	if _talkers.has(player_id):
		_talkers[player_id].sound_through(bus)


## Of what he says now, 0 to 1: for his mouth.
func loudness_of(player_id: int) -> float:
	if player_id == Net.my_id():
		return level if is_talking(player_id) else 0.0
	return _talkers[player_id].level if _talkers.has(player_id) else 0.0


func is_talking(player_id: int) -> bool:
	return _talking.has(player_id)


func talker(player_id: int) -> VoiceTalker:
	return _talkers.get(player_id)


func forget(player_id: int) -> void:
	_speakers.erase(player_id)
	_buses.erase(player_id)
	_set_talking(player_id, false)
	if _talkers.has(player_id):
		_talkers[player_id].queue_free()
		_talkers.erase(player_id)


func forget_everyone() -> void:
	for player_id: int in _speakers.keys() + _talkers.keys():
		forget(player_id)


func _process(delta: float) -> void:
	var wanted := Net.is_online() and Net.players.size() > 1 and not muted
	if wanted != mic.is_open():
		if wanted:
			mic.open()
		else:
			mic.close()
			level = 0.0
			_sending = false
			_set_talking(Net.my_id(), false)
	if mic.is_open():
		mic.listen(delta, TUNING.no_sound_seconds, _worth_hearing())
		if not _sending:
			level = mic.loudness
		var frame := mic.take(frame_samples())
		while not frame.is_empty():
			say(frame)
			frame = mic.take(frame_samples())
	for player_id: int in _talkers:
		if _now() - _talkers[player_id].last_heard > TUNING.talking_ms / 1000.0:
			_set_talking(player_id, false)


## How loud it has to be before it is worth any work.
func _worth_hearing() -> float:
	if _sending or (push_to_talk and talk_held):
		return 0.0
	return INF if push_to_talk else gate * TUNING.worth_a_look


static func frame_samples() -> int:
	return TUNING.sample_rate * TUNING.frame_ms / 1000


## One frame of your own voice: sent to whoever is near enough, if you are talking.
func say(frame: PackedFloat32Array) -> void:
	level = VoiceCodec.loudness(frame)
	if level >= gate:
		_hold_left = TUNING.hold_ms / TUNING.frame_ms
	else:
		_hold_left = maxi(_hold_left - 1, 0)
	var talking := talk_held if push_to_talk else _hold_left > 0
	if talking and not _sending:
		_track = VoiceCodec.Track.new()
	_sending = talking
	_set_talking(Net.my_id(), talking)
	if not talking:
		return
	var packet := VoiceCodec.encode(_track, frame, _number)
	_number = (_number + 1) & 0xFFFF
	for player_id: int in Net.players:
		if player_id != Net.my_id() and _in_earshot(player_id):
			_said.rpc_id(player_id, packet)


func _in_earshot(player_id: int) -> bool:
	var mine := _speaker(Net.my_id())
	var theirs := _speaker(player_id)
	if mine == null or theirs == null:
		return true
	return mine.global_position.distance_to(theirs.global_position) <= TUNING.max_distance


func _speaker(player_id: int) -> Node3D:
	var head: Variant = _speakers.get(player_id)
	return head as Node3D if is_instance_valid(head) and (head as Node3D).is_inside_tree() else null


@rpc("any_peer", "call_remote", "unreliable", 2)
func _said(packet: PackedByteArray) -> void:
	var player_id := multiplayer.get_remote_sender_id()
	if not Net.players.has(player_id) or VoiceCodec.samples_in(packet) != frame_samples():
		return
	if not _talkers.has(player_id):
		var talker_new := VoiceTalker.new().setup(TUNING, _buses.get(player_id, BUS))
		add_child(talker_new)
		_talkers[player_id] = talker_new
	_talkers[player_id].speak_from(_speaker(player_id))
	_talkers[player_id].hear(packet, _now())
	_set_talking(player_id, true)


func _set_talking(player_id: int, on: bool) -> void:
	if on == _talking.has(player_id):
		return
	if on:
		_talking[player_id] = true
	else:
		_talking.erase(player_id)
	talking_changed.emit(player_id, on)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
