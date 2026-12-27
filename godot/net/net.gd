extends NetSession
## Autoload `Net`: who is in the game and how messages travel. Gameplay never touches ENet or Steam. Owner: net.
##
## THE HOST DECIDES, CLIENTS ASK. Solo is simply a host with nobody else, so everything below also works alone.
##   Net.ask_host(self, &"ask_open")          anyone: runs ask_open() on the host only. The name must start with
##                                            "ask_"; there Net.asking is the id of the player who asked, also when
##                                            answering it asks for something else.
##   Net.tell_all(self, &"open", [true])      host only: runs open(true) on every machine, the host included.
##   Net.tell(player_id, self, &"stun", [2])  host only: runs it on one player's machine.
## Arguments are plain values, nodes, and arrays of these. Nodes are found by their path, which must be the same on every machine.
## Things that move are not told: they carry a `Synced` block (net/sync/synced.gd).
##
## CHANGING PLACE. The host calls go_to(). Every machine gets `place_requested`, loads it and calls place_ready();
## once all have, `place_started` comes everywhere. Calls that arrive while loading wait until place_ready().
## Someone who joins later (only where joinable) gets the same signals; then the host gets `player_ready(id)`:
## tell them there what has changed since the place started.

signal place_requested(place: StringName, data: Dictionary)
signal place_started(place: StringName)
signal player_ready(id: int)

var asking := HOST                                      ## inside an ask_ method: who asked
var place: StringName = &""
var place_number := 0                                   ## counts places, so late messages about an old one are dropped

var _place_data: Dictionary = {}
var _here_ready := false
var _started := false
var _ready_players: Dictionary[int, bool] = {}
var _waiting_calls: Array[Callable] = []
var _load_left := 0.0


func _process(delta: float) -> void:
	super(delta)
	if _load_left <= 0.0:
		return
	_load_left -= delta
	if _load_left <= 0.0:
		for id: int in players.keys():
			if not _ready_players.has(id):
				kick(id, "Loading took too long.")


# --- Changing place ------------------------------------------------------------------------------

## Host: everybody goes to this place (its id: game/game.gd). data: anything it needs to build the same
## everywhere, such as a random seed. joinable: whether others may still join there (a stop, not the road).
func go_to(next: StringName, data: Dictionary = {}, joinable := false) -> void:
	if not is_host():
		push_error("Net.go_to: only the host changes place")
		return
	_joinable = joinable
	if is_online():
		_transport.set_joinable(joinable)
		_place.rpc((place_number + 1) & 0xFFFF, next, data)
	_load_left = TUNING.load_seconds if is_online() else 0.0
	_enter((place_number + 1) & 0xFFFF, next, data)


## Host: whoever comes later is told this about the place, too (what go_to said may have changed).
func remember(key: StringName, value: Variant) -> void:
	_place_data[String(key)] = value


## Every machine, once the place it was asked to load is built.
func place_ready() -> void:
	if _here_ready:
		return
	_here_ready = true
	var calls := _waiting_calls
	_waiting_calls = []
	for call_now: Callable in calls:
		call_now.call()
	if is_host():
		_player_is_ready(HOST)
	else:
		_ready_here.rpc_id(HOST, place_number)


func is_place_ready() -> bool:
	return _here_ready


func _forget_place() -> void:
	place = &""
	_here_ready = false
	_started = false
	_ready_players.clear()
	_waiting_calls.clear()
	_load_left = 0.0


func _bring_in(id: int) -> void:
	if not place.is_empty():
		_load_left = TUNING.load_seconds
		_place.rpc_id(id, place_number, place, _place_data)


func _someone_left() -> void:
	for id: int in _ready_players.keys():
		if not players.has(id):
			_ready_players.erase(id)
	_start_when_all_ready()


func _enter(number: int, next: StringName, data: Dictionary) -> void:
	place_number = number
	place = next
	_place_data = data
	_here_ready = false
	_started = false
	_ready_players.clear()
	_waiting_calls.clear()
	sync.forget_senders()
	place_requested.emit(next, data)


@rpc("authority", "call_remote", "reliable", EVENTS)
func _place(number: int, next: StringName, data: Dictionary) -> void:
	_enter(number, next, data)


@rpc("any_peer", "call_remote", "reliable", EVENTS)
func _ready_here(number: int) -> void:
	if _hosting and number == place_number:
		_player_is_ready(_api.get_remote_sender_id())


func _player_is_ready(id: int) -> void:
	if not players.has(id):
		return
	_ready_players[id] = true
	if _ready_players.size() == players.size():
		_load_left = 0.0
	if _started:                                        # somebody who joined late
		_start.rpc_id(id, place_number)
		_send_everything.rpc()
		sync.send_everything()
		player_ready.emit(id)
	else:
		_start_when_all_ready()


func _start_when_all_ready() -> void:
	if _started or place.is_empty():
		return
	for id: int in players:
		if not _ready_players.has(id):
			return
	if is_online():
		_start.rpc(place_number)
	_start(place_number)


@rpc("authority", "call_remote", "reliable", EVENTS)
func _start(number: int) -> void:
	if number != place_number:
		return
	_started = true
	sync.send_everything()
	place_started.emit(place)


@rpc("authority", "call_remote", "reliable", EVENTS)
func _send_everything() -> void:
	sync.send_everything()


# --- The host decides, clients ask ---------------------------------------------------------------

## Runs an "ask_" method on the host only.
func ask_host(node: Node, method: StringName, args: Array = []) -> void:
	if not method.begins_with("ask_"):
		push_error("Net.ask_host: %s must start with \"ask_\" (only those can be asked for)" % method)
	elif is_host():
		_run_ask(asking, node, method, args)                # (inside an ask: still for whoever asked first)
	else:
		_ask.rpc_id(HOST, place_number, node.get_path(), method, _pack(args))


## Host: runs a method on every machine, this one included.
func tell_all(node: Node, method: StringName, args: Array = []) -> void:
	if not is_host():
		push_error("Net.tell_all(%s): only the host tells; use ask_host" % method)
		return
	if is_online():
		_told.rpc(place_number, node.get_path(), method, _pack(args))
	node.callv(method, args)


## Host: runs a method on one player's machine.
func tell(id: int, node: Node, method: StringName, args: Array = []) -> void:
	if not is_host():
		push_error("Net.tell(%s): only the host tells; use ask_host" % method)
	elif id == HOST:
		node.callv(method, args)
	elif players.has(id):
		_told.rpc_id(id, place_number, node.get_path(), method, _pack(args))


@rpc("any_peer", "call_remote", "reliable", EVENTS)
func _ask(number: int, path: NodePath, method: StringName, args: Array) -> void:
	var from := _api.get_remote_sender_id()
	if _hosting and players.has(from) and method.begins_with("ask_"):
		_when_ready(number, func() -> void: _run_ask(from, get_node_or_null(path), method, _unpack(args)))


@rpc("authority", "call_remote", "reliable", EVENTS)
func _told(number: int, path: NodePath, method: StringName, args: Array) -> void:
	_when_ready(number, func() -> void:
		var node := get_node_or_null(path)
		if node != null and node.has_method(method):
			node.callv(method, _unpack(args))
		else:
			push_warning("Net: told %s to %s, which isn't here" % [path, method]))


func _run_ask(from: int, node: Node, method: StringName, args: Array) -> void:
	if node == null or not node.has_method(method):
		return                                          # it was gone by the time the question arrived
	var before := asking
	asking = from
	node.callv(method, args)
	asking = before


func _when_ready(number: int, run: Callable) -> void:
	if number != place_number:
		return
	if _here_ready or place.is_empty():
		run.call()
	else:
		_waiting_calls.append(run)


## Nodes travel as their paths, however deep in arrays they are.
static func _pack(args: Array) -> Array:
	return args.map(func(value: Variant) -> Variant:
		if value is Node:
			return (value as Node).get_path()
		return _pack(value as Array) if _may_hold_nodes(value) else value)


func _unpack(args: Array) -> Array:
	return args.map(func(value: Variant) -> Variant:
		if value is NodePath:
			return get_node_or_null(value as NodePath)
		return _unpack(value as Array) if _may_hold_nodes(value) else value)


## An array of a plain type (Array[int]) keeps its type.
static func _may_hold_nodes(value: Variant) -> bool:
	return value is Array and (value as Array).get_typed_builtin() in [TYPE_NIL, TYPE_OBJECT]
