class_name SyncHub
extends Node
## Carries every `Synced` (synced.gd): Net.sync. Many times a second it packs what this machine owns and what changed
## into unreliable packets; when something stops changing, its last state goes once more, reliably.
## Things of others are shown a moment behind (NetTuning.delay_seconds), gliding between what arrived.
##
## Packet: when it was sent (tenths of a millisecond on the sender's even clock, 4 bytes; it doubles as the sequence
## number: never older than newer),
## then for each thing its number (4), the size of its state (2) and the state (StateCodec).

const HEADER_BYTES := 4
const ENTRY_BYTES := 6
const TICKS := 10000.0         ## of a packet's time, a second
const CLOCK_FOLLOW := 0.02     ## how much of the difference with the real time is made up each step
const CLOCK_HURRY := 0.5       ## but no more than this part of a step: after a hitch it runs faster, it doesn't jump
const CLOCK_LOST := 1.0        ## seconds off by more than this: start again

var _all: Dictionary[int, Synced] = {}
var _moving: Dictionary[Synced, int] = {}              ## others' things on their way somewhere, with their sender
var _clocks: Dictionary[int, RemoteClock] = {}         ## by sender
var _send_left := 0.0
var _last_sent := 0
var _clock := 0.0                                      ## our clock, going evenly from step to step (see _tick)


func add(thing: Synced) -> void:
	var path := str(thing.get_path())
	thing.number = path.hash()
	thing.past.clear()
	thing.sent = PackedByteArray()
	thing.rested = false
	if _all.has(thing.number):
		push_error("Synced: %s and %s get the same number; rename one" % [path, _all[thing.number].get_path()])
	if Net.is_online() and "@" in path:
		push_error("Synced: %s has a made-up name, so others can't find it; give it one" % path)
	_all[thing.number] = thing


func remove(thing: Synced) -> void:
	if _all.get(thing.number) == thing:
		_all.erase(thing.number)
	_moving.erase(thing)


## Another machine owns it from now on: what arrived from the last one says nothing about it any more.
func start_over(thing: Synced) -> void:
	_moving.erase(thing)
	thing.past.clear()
	thing.sent = PackedByteArray()
	thing.rested = false


## This machine's clock, going evenly from step to step: what states are stamped with.
func clock() -> float:
	return _clock


func forget(player_id: int) -> void:
	_clocks.erase(player_id)


func forget_senders() -> void:
	_clocks.clear()
	_moving.clear()
	for thing: Synced in _all.values():
		thing.past.clear()


## Sends the state of everything we own once more, reliably: somebody new is here.
func send_everything() -> void:
	for thing: Synced in _all.values():
		thing.sent = PackedByteArray()
		thing.rested = false


func _physics_process(delta: float) -> void:
	if not Net.is_online() or not Net.is_place_ready() or Net.players.size() < 2:
		return
	_tick(delta, _now())
	for clock_of: RemoteClock in _clocks.values():
		clock_of.follow(delta)
	_show_others()
	_send_left -= delta
	if _send_left <= 0.0:
		_send_left = maxf(_send_left + 1.0 / Net.TUNING.sends_per_second, 0.0)
		_send_mine()


## The steps of one drawn frame run right after each other. Shown by the real time, things would leap in the first and
## stand still in the next, and whatever they touch would feel that speed.
func _tick(delta: float, now: float) -> void:
	_clock += delta
	var off := now - _clock
	_clock = now if absf(off) > CLOCK_LOST else _clock + clampf(off * CLOCK_FOLLOW, -CLOCK_HURRY * delta, CLOCK_HURRY * delta)


func _send_mine() -> void:
	var changing: Array[Synced] = []
	var stopped: Array[Synced] = []
	for thing: Synced in _all.values():
		if not thing.is_mine() or thing.is_idle():
			continue
		var state := StateCodec.encode(thing.read())
		if state != thing.sent:
			thing.sent = state
			thing.rested = false
			changing.append(thing)
		elif not thing.rested:
			thing.rested = true
			stopped.append(thing)
	if changing.is_empty() and stopped.is_empty():
		return
	_last_sent = maxi(roundi(_clock * TICKS), _last_sent + 1)      # (by the clock on the wall, steps that ran together would lie)
	for packet: PackedByteArray in _pack(changing):
		_changing.rpc(Net.place_number, packet)
	for packet: PackedByteArray in _pack(stopped):
		_stopped.rpc(Net.place_number, packet)


func _pack(things: Array[Synced]) -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	var out: StreamPeerBuffer = null
	for thing: Synced in things:
		if out == null or out.get_size() + ENTRY_BYTES + thing.sent.size() > Net.TUNING.packet_bytes:
			if out != null:
				packets.append(out.data_array)
			out = StreamPeerBuffer.new()
			out.put_u32(_last_sent)
		out.put_u32(thing.number)
		out.put_u16(thing.sent.size())
		out.put_data(thing.sent)
	if out != null:
		packets.append(out.data_array)
	return packets


@rpc("any_peer", "call_remote", "unreliable", 1)
func _changing(place_number: int, packet: PackedByteArray) -> void:
	_receive(multiplayer.get_remote_sender_id(), place_number, packet)


@rpc("any_peer", "call_remote", "reliable", 0)
func _stopped(place_number: int, packet: PackedByteArray) -> void:
	_receive(multiplayer.get_remote_sender_id(), place_number, packet)


func _receive(sender: int, place_number: int, packet: PackedByteArray) -> void:
	if place_number != Net.place_number or not Net.is_place_ready() or packet.size() < HEADER_BYTES:
		return
	var from := StreamPeerBuffer.new()
	from.data_array = packet
	var sent_at := from.get_u32() / TICKS
	if not _clocks.has(sender):
		_clocks[sender] = RemoteClock.new()
	_clocks[sender].hear(sent_at, _now())
	while from.get_available_bytes() >= ENTRY_BYTES:
		var thing: Synced = _all.get(from.get_u32())
		var size := from.get_u16()
		if size > from.get_available_bytes():
			return
		var bytes: PackedByteArray = from.get_data(size)[1] if size > 0 else PackedByteArray()
		if thing != null and thing.get_multiplayer_authority() == sender and thing.past.push(sent_at, StateCodec.decode(bytes)):
			_moving[thing] = sender


func _show_others() -> void:
	for thing: Synced in _moving.keys():
		if not _clocks.has(_moving[thing]) or thing.past.is_empty():
			_moving.erase(thing)
			continue
		var time := _clocks[_moving[thing]].theirs_evenly(_clock) - Net.TUNING.delay_seconds
		if thing.past.is_settled(time):
			_moving.erase(thing)
		thing.show_state(thing.past.at(time))


static func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0
