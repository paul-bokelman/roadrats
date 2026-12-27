class_name NetSession
extends Node
## The lower half of `Net` (net.gd): hosting, joining, leaving, and who is in the crew.

signal session_started                                  ## you are hosting, or the host let you in
signal session_failed(reason: String)                   ## hosting or joining didn't work; you are still solo
signal session_ended(reason: String)                    ## it ended without you asking: the host left, the line broke
signal player_joined(player: NetPlayer)
signal player_left(player: NetPlayer)
signal player_refused(player_name: String, reason: String)   ## host: somebody couldn't come in
signal progress(text: String)                           ## worth showing while connecting
signal invited(by: String, target: String)              ## a friend asks you to join: offer it, then join(target)
signal join_requested(target: String)                   ## the player accepted an invite in Steam: join(target)

const HOST := 1
const EVENTS := 0                                       ## channels: events, moving things, voice
const TUNING: NetTuning = preload("res://net/net_tuning.tres")
const HOST_LEFT := "The host left, or the connection broke."
const GOODBYES := 4                                     ## packets

enum State { SOLO, CONNECTING, ONLINE }

var state := State.SOLO
var players: Dictionary[int, NetPlayer] = {}            ## by id
var my_name := "Player": set = _set_my_name
var kept_slots: Dictionary[String, int] = {}            ## host: NetPlayer.key -> slot, kept for whoever is in the run (the game sets it)
var build: NetBuild                                     ## read when a session starts; null until then
var launch: NetLaunch
var sync: SyncHub
var voice: VoiceChat

var _transport: NetTransport
var _steam: SteamTransport                              ## kept once started, so invites arrive in the menu too
var _hosting := false
var _admitted: Dictionary[int, NetPlayer] = {}          ## host: let in, but not fully connected yet
var _joinable := true
var _connect_left := 0.0

@onready var _api := multiplayer as SceneMultiplayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS             # a pause menu never stops the network
	launch = NetLaunch.read(OS.get_cmdline_user_args(), OS.get_cmdline_args())
	if not launch.name.is_empty():
		my_name = launch.name
	_api.auth_callback = _on_hello
	_api.auth_timeout = TUNING.hello_seconds
	_api.peer_authenticating.connect(_on_peer_authenticating)
	_api.peer_authentication_failed.connect(_on_peer_authentication_failed)
	_api.peer_connected.connect(_on_peer_connected)
	_api.peer_disconnected.connect(_on_peer_disconnected)
	_api.connection_failed.connect(func() -> void: _fail("Couldn't reach that game. Is the address right, and are they hosting?"))
	_api.server_disconnected.connect(func() -> void: _end(HOST_LEFT))
	sync = SyncHub.new()
	sync.name = "Sync"
	add_child(sync)
	voice = VoiceChat.new()
	voice.name = "Voice"
	add_child(voice)
	_become_solo()


func _process(delta: float) -> void:
	if _steam != null:
		_steam.poll(delta)
	if _connect_left > 0.0:
		_connect_left -= delta
		if _connect_left <= 0.0:
			_fail("No answer. Check the address, that they are hosting, and that nothing blocks the game.")


# --- Who is who ----------------------------------------------------------------------------------

## True for the one who decides: the host, and anybody playing solo.
func is_host() -> bool:
	return state == State.SOLO or _hosting


func is_online() -> bool:
	return state == State.ONLINE


## Open to others, and this is a place where they may come in. Only the host knows.
func is_joinable() -> bool:
	return is_online() and _hosting and _joinable


## Nobody else is playing here. (The game may still be open to friends.)
func is_alone() -> bool:
	return players.size() <= 1


func my_id() -> int:
	return _api.get_unique_id() if is_online() else HOST


func me() -> NetPlayer:
	return players[my_id()]


## Everybody, by slot.
func crew() -> Array[NetPlayer]:
	var list: Array[NetPlayer] = players.values()
	list.sort_custom(func(a: NetPlayer, b: NetPlayer) -> bool: return a.slot < b.slot)
	return list


# --- Starting and ending a session ---------------------------------------------------------------

## Opens your game to others: by address, or to Steam friends. Answers with session_started or session_failed.
func host(with_steam := false, port := 0) -> void:
	_close()
	if state != State.SOLO:
		_become_solo()
	_hosting = true
	if _use(with_steam):
		_transport.host(port, my_name)


## target: an address ("100.64.0.2", "192.168.1.20:7777"), "steam" (whichever friend hosts) or one from a friend or invite.
func join(target: String) -> void:
	_close()
	_become_solo()
	if _use(target.begins_with(SteamTransport.TARGET)):
		_transport.join(target)


## Does what the command line asked for. False when it asked for nothing.
func start_from_launch() -> bool:
	if launch.steam:
		start_steam()
	if launch.hosts:
		host(launch.steam, launch.port)
	elif not launch.target.is_empty():
		join(launch.target)
	return launch.hosts or not launch.target.is_empty()


## Back to solo. The host leaving ends it for everybody.
func leave() -> void:
	_close()
	_become_solo()


## Host: removes a player and tells them why.
func kick(id: int, reason: String) -> void:
	if is_host() and players.has(id) and id != HOST:
		_kicked.rpc_id(id, reason)
		_cut_soon(id)


## Connects to Steam, so friends() works and invites arrive. Returns what is wrong, or nothing.
func start_steam() -> String:
	if _steam != null:
		return ""
	var steam := SteamTransport.new(TUNING)
	var problem := steam.start()
	if problem.is_empty():
		_steam = steam
		steam.invited.connect(invited.emit)
		steam.join_requested.connect(join_requested.emit)
		_listen(steam)
		if launch.name.is_empty():
			my_name = steam.my_name()
	return problem


## Online friends, those in a game first. Empty without Steam.
func friends() -> Array[NetFriend]:
	return _steam.friends() if _steam != null else ([] as Array[NetFriend])


func invite(friend_id: int) -> bool:
	return is_online() and _transport.invite(friend_id)


## Whether friends are asked in through Steam. If not, they need one of addresses().
func can_invite() -> bool:
	return is_online() and _transport == _steam


## Where this computer can be found by others near it, the private network first. Empty if it is on none.
func addresses() -> PackedStringArray:
	return EnetTransport.near_addresses(IP.get_local_addresses())


func _use(with_steam: bool) -> bool:
	state = State.CONNECTING
	build = NetBuild.current() if build == null else build
	if with_steam:
		var problem := start_steam()
		if not problem.is_empty():
			_fail(problem)
			return false
		_transport = _steam
	else:
		_transport = EnetTransport.new(TUNING)
		_listen(_transport)
	_transport.build = build
	return true


func _listen(transport: NetTransport) -> void:
	transport.opened.connect(_on_opened)
	transport.failed.connect(_fail)
	transport.progress.connect(progress.emit)


func _on_opened(peer: MultiplayerPeer) -> void:
	_api.multiplayer_peer = peer
	if not _hosting:
		_connect_left = TUNING.join_seconds
		return
	state = State.ONLINE
	players = {HOST: NetPlayer.make(HOST, 0, my_name, _key_of(HOST, my_name))}
	_transport.set_joinable(_joinable)
	session_started.emit()


func _fail(reason: String) -> void:
	if state != State.CONNECTING:
		return
	if _hosting:
		_close()
		state = State.SOLO                              # the solo game goes on where it was
	else:
		leave()
	session_failed.emit(reason)


func _end(reason: String) -> void:
	if state == State.CONNECTING:
		_fail(reason)
	elif state == State.ONLINE:
		leave()
		session_ended.emit(reason)


func _close() -> void:
	var peer := _api.multiplayer_peer
	_say_goodbye(peer)
	_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	if peer != null and not peer is OfflineMultiplayerPeer:
		peer.close()
	if _transport != null:
		_transport.close()
		_transport = null
	_connect_left = 0.0
	_hosting = false
	_admitted.clear()
	sync.forget_senders()
	voice.forget_everyone()


## By address the line is closed with one packet. Were it lost, the others would see him stand there, or drive on, until they give
## up on him half a minute later: so he says it a few times, each in a packet of its own.
func _say_goodbye(peer: MultiplayerPeer) -> void:
	if peer == null or _transport == null or state != State.ONLINE or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	for i in GOODBYES:
		_goodbye.rpc()
		_transport.send_now(peer)


@rpc("any_peer", "call_remote", "unreliable")
func _goodbye() -> void:
	var id := _api.get_remote_sender_id()
	if _hosting and players.has(id):
		_on_peer_disconnected.call_deferred(id)          # (not while the engine still reads his packets)
		_api.disconnect_peer.call_deferred(id)
	elif id == HOST and not _hosting:
		_end.call_deferred(HOST_LEFT)


func _become_solo() -> void:
	state = State.SOLO
	players = {HOST: NetPlayer.make(HOST, 0, my_name, _key_of(HOST, my_name))}
	_joinable = true
	_forget_place()


func _set_my_name(value: String) -> void:
	my_name = NetPlayer.clean_name(value, TUNING.name_length)
	if state == State.SOLO and players.has(HOST):
		players[HOST].name = my_name
		players[HOST].key = _key_of(HOST, my_name)


# --- Coming in -----------------------------------------------------------------------------------
# Before the engine counts someone as connected, they say hello with their build and the host answers.

func _on_peer_authenticating(id: int) -> void:
	if not _hosting:
		_api.send_auth(id, var_to_bytes({"name": my_name, "build": build.to_wire()}))


func _on_hello(id: int, bytes: PackedByteArray) -> void:
	var message: Variant = bytes_to_var(bytes)
	var data: Dictionary = message if message is Dictionary else {}
	if not _hosting:
		var problem := str(data.get("refused", ""))
		if problem.is_empty():
			_api.complete_auth(id)
		else:
			_fail(problem)
		return
	if _admitted.has(id) or not _transport.may_enter(id):
		return                                          # strangers get no answer and are cut when the time is up
	var guest_name := NetPlayer.clean_name(str(data.get("name", "")), TUNING.name_length)
	var wire: Variant = data.get("build")
	var refusal := _refusal(NetBuild.from_wire(wire if wire is Dictionary else {}))
	if refusal.is_empty():
		var key := NetPlayer.own_key(_key_of(id, guest_name), _keys_here())
		_admitted[id] = NetPlayer.make(id, NetPlayer.pick_slot(key, _taken_slots(), kept_slots, TUNING.max_players), guest_name, key)
		_api.send_auth(id, var_to_bytes({}))
		_api.complete_auth(id)
	else:
		_api.send_auth(id, var_to_bytes({"refused": refusal}))
		_cut_soon(id)
		player_refused.emit(guest_name, refusal)


func _refusal(guest: NetBuild) -> String:
	var problem := build.refusal(guest)
	if not problem.is_empty():
		return problem
	if NetPlayer.free_slot(_taken_slots(), TUNING.max_players) == NetPlayer.NOWHERE:
		return "That crew is full (%d players)." % TUNING.max_players
	if not _joinable:
		return "They are on the road. Join when they stop."
	return ""


func _taken_slots() -> Array[int]:
	var taken: Array[int] = []
	for player: NetPlayer in players.values() + _admitted.values():
		taken.append(player.slot)
	return taken


func _keys_here() -> Array[String]:
	var keys: Array[String] = []
	for player: NetPlayer in players.values() + _admitted.values():
		keys.append(player.key)
	return keys


## Their Steam id when they come through Steam, otherwise their name.
func _key_of(id: int, player_name: String) -> String:
	var known := _transport.player_key(id) if _transport != null else ""
	return known if not known.is_empty() else "name:" + player_name


## Cuts the line once the reason had time to arrive.
func _cut_soon(id: int) -> void:
	var api := _api
	var session := _api.multiplayer_peer
	await get_tree().create_timer(TUNING.goodbye_seconds, true, false, true).timeout
	if api.multiplayer_peer == session and (id in api.get_peers() or id in api.get_authenticating_peers()):
		api.disconnect_peer(id)


func _on_peer_authentication_failed(id: int) -> void:
	_admitted.erase(id)
	if not _hosting:
		_fail("The host didn't let you in.")


func _on_peer_connected(id: int) -> void:
	if not _hosting or not _admitted.has(id):
		return
	var player := _admitted[id]
	_admitted.erase(id)
	players[id] = player
	_send_players()
	player_joined.emit(player)
	if not _joinable:
		kick(id, "They just drove off. Join when they stop.")
	else:
		_bring_in(id)


func _on_peer_disconnected(id: int) -> void:
	_admitted.erase(id)
	if not _hosting or not players.has(id):
		return
	_remove(id)
	_send_players()
	_someone_left()


func _remove(id: int) -> void:
	var player := players[id]
	players.erase(id)
	sync.forget(id)
	voice.forget(id)
	player_left.emit(player)


func _send_players() -> void:
	var list: Array = []
	for player: NetPlayer in players.values():
		list.append([player.id, player.slot, player.name])
	_players.rpc(list)


@rpc("authority", "call_remote", "reliable", EVENTS)
func _players(list: Array) -> void:
	var now: Dictionary[int, NetPlayer] = {}
	for entry: Array in list:
		now[int(entry[0])] = NetPlayer.make(int(entry[0]), int(entry[1]), str(entry[2]))
	if state == State.CONNECTING:                       # the first list means we are in
		_connect_left = 0.0
		state = State.ONLINE
		players = {my_id(): now[my_id()]}
		session_started.emit()
	for id: int in players.keys():
		if not now.has(id):
			_remove(id)
	for id: int in now:
		if not players.has(id):
			players[id] = now[id]
			player_joined.emit(now[id])


@rpc("authority", "call_remote", "reliable", EVENTS)
func _kicked(reason: String) -> void:
	_end(reason)


# --- For net.gd ----------------------------------------------------------------------------------

func _forget_place() -> void:
	pass


## Host: somebody new is in; take them to where everyone is.
func _bring_in(_id: int) -> void:
	pass


func _someone_left() -> void:
	pass
