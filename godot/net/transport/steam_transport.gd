class_name SteamTransport
extends NetTransport
## Playing through Steam: a friends-only lobby to find each other, and Valve's relays to carry the packets.
## The plug-in (addons/godotsteam) is only looked up while running, so the game and its tests work without it.
## Targets: "steam:<lobby>" joins that lobby; "steam" waits for a friend who is hosting and joins them.
##
## Clients connect only to the host, never to each other (the plug-in's own lobby calls would connect everyone
## to everyone); the host passes on what clients send one another.

const TARGET := "steam"

# Steam's own numbers (the plug-in's Steam class has the same, but it can't be named here).
const INIT_OK := 0
const RESULT_OK := 1
const LOBBY_FRIENDS_ONLY := 1
const FRIENDS := 4
const OFFLINE := 0
const ENTERED := 1
const LOBBY_GONE := 2
const LOBBY_FULL := 4

enum Step { IDLE, CREATING, SEARCHING, READING, ENTERING, OPEN }

var _steam: Object
var _peer: MultiplayerPeer
var _step := Step.IDLE
var _hosts := false
var _lobby := 0                ## the lobby we are in
var _wanted := 0               ## the lobby we are trying to enter
var _time_left := 0.0
var _name := ""


## Whether the plug-in is there at all.
static func available() -> bool:
	return Engine.has_singleton("Steam") and ClassDB.class_exists("SteamMultiplayerPeer")


## Connects to the Steam app on this computer. Returns what is wrong, or nothing.
func start() -> String:
	if not available():
		return "Steam play isn't available on this computer."
	var steam := Engine.get_singleton("Steam")
	var result: Dictionary = steam.call("steamInitEx", tuning.steam_app, false)
	if int(result.get("status", -1)) != INIT_OK:
		return "Steam isn't ready. Open Steam, log in, then try again. (%s)" % result.get("verbal", "no answer")
	_steam = steam
	_steam.call("initRelayNetworkAccess")
	_steam.connect("lobby_created", _on_lobby_created)
	_steam.connect("lobby_joined", _on_lobby_joined)
	_steam.connect("lobby_data_update", _on_lobby_data)
	_steam.connect("lobby_invite", _on_lobby_invite)
	_steam.connect("join_requested", _on_join_requested)
	return ""


func host(_port: int, name: String) -> void:
	_name = name
	_hosts = true
	_begin(Step.CREATING)
	_steam.call("createLobby", LOBBY_FRIENDS_ONLY, tuning.max_players)


func join(target: String) -> void:
	_hosts = false
	var lobby := target.trim_prefix(TARGET).trim_prefix(":").to_int()
	if lobby > 0:
		_read(lobby)
		return
	_begin(Step.SEARCHING)
	_time_left = 0.0
	progress.emit("Waiting for a friend on Steam to host, or for an invite...")


func close() -> void:
	_step = Step.IDLE
	_wanted = 0
	_peer = null
	if _lobby != 0:
		_steam.call("leaveLobby", _lobby)
		_lobby = 0


func poll(delta: float) -> void:
	if _steam == null:
		return
	_steam.call("run_callbacks")
	if _step == Step.IDLE or _step == Step.OPEN:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	if _step == Step.SEARCHING:
		_time_left = tuning.steam_search_seconds
		for friend: NetFriend in friends():
			if not friend.target.is_empty():
				_steam.call("requestLobbyData", friend.target.trim_prefix(TARGET + ":").to_int())
	else:
		_give_up("Steam took too long to answer. Check your connection and try again.")


## Only people in the lobby: it is friends-only, but anyone on Steam could try to connect directly.
func may_enter(peer_id: int) -> bool:
	if _peer == null or _lobby == 0:
		return false
	var steam_id := int(_peer.call("get_steam_id_for_peer_id", peer_id))
	for i in int(_steam.call("getNumLobbyMembers", _lobby)):
		if int(_steam.call("getLobbyMemberByIndex", _lobby, i)) == steam_id:
			return true
	return false


func set_joinable(on: bool) -> void:
	if _hosts and _lobby != 0:
		_steam.call("setLobbyJoinable", _lobby, on)


func my_name() -> String:
	return str(_steam.call("getPersonaName")) if _steam != null else ""


func player_key(peer_id: int) -> String:
	if _steam == null or _peer == null:
		return ""
	var steam_id := int(_steam.call("getSteamID")) if peer_id == MultiplayerPeer.TARGET_PEER_SERVER \
		else int(_peer.call("get_steam_id_for_peer_id", peer_id))
	return "%s:%d" % [TARGET, steam_id] if steam_id != 0 else ""


## Those who are online, people already in the game first.
func friends() -> Array[NetFriend]:
	var found: Array[NetFriend] = []
	if _steam == null:
		return found
	for i in int(_steam.call("getFriendCount", FRIENDS)):
		var friend := NetFriend.new()
		friend.id = int(_steam.call("getFriendByIndex", i, FRIENDS))
		friend.online = int(_steam.call("getFriendPersonaState", friend.id)) != OFFLINE
		if not friend.online:
			continue
		friend.name = str(_steam.call("getFriendPersonaName", friend.id))
		var game: Dictionary = _steam.call("getFriendGamePlayed", friend.id)
		if int(game.get("id", 0)) == tuning.steam_app and int(game.get("lobby", 0)) != 0:
			friend.target = "%s:%d" % [TARGET, int(game["lobby"])]
		found.append(friend)
	found.sort_custom(func(a: NetFriend, b: NetFriend) -> bool:
		if a.target.is_empty() != b.target.is_empty():
			return b.target.is_empty()
		return a.name.naturalnocasecmp_to(b.name) < 0)
	return found


func invite(friend_id: int) -> bool:
	return _lobby != 0 and bool(_steam.call("inviteUserToLobby", _lobby, friend_id))


# --- Hosting -------------------------------------------------------------------------------------

func _on_lobby_created(result: int, lobby: int) -> void:
	if _step != Step.CREATING:
		if result == RESULT_OK:
			_steam.call("leaveLobby", lobby)         # the player gave up while Steam was still making it
		return
	if result != RESULT_OK:
		_give_up("Steam couldn't open a lobby (error %d). Check your connection and try again." % result)
		return
	_lobby = lobby
	var peer := _new_peer()
	if int(peer.call("create_host", 0)) != OK:
		_give_up("Steam couldn't open a connection for friends to join.")
		return
	_set_data("protocol", str(build.protocol))
	_set_data("commit", build.commit)
	_set_data("changes", build.changes)
	_set_data("host", str(_steam.call("getSteamID")))
	_set_data("name", _name)
	_set_data("game", tuning.steam_key)              # last: with it, the lobby counts as ready
	_open(peer)


func _set_data(key: String, value: String) -> void:
	_steam.call("setLobbyData", _lobby, key, value)


# --- Joining -------------------------------------------------------------------------------------

func _read(lobby: int) -> void:
	_begin(Step.READING)
	_wanted = lobby
	if not bool(_steam.call("requestLobbyData", lobby)):
		_give_up("Steam isn't connected right now.")


## What a lobby says about itself has arrived: check that it is ours and the same build before going in.
func _on_lobby_data(success: int, lobby: int, about: int) -> void:
	if about != lobby or not (_step == Step.SEARCHING or (_step == Step.READING and lobby == _wanted)):
		return
	var ours := success != 0 and _data(lobby, "game") == tuning.steam_key
	if not ours:
		if _step == Step.READING:
			_give_up("That game isn't there any more.")
		return
	var theirs := NetBuild.from_wire({"protocol": _data(lobby, "protocol").to_int(),
		"commit": _data(lobby, "commit"), "changes": _data(lobby, "changes")})
	var problem := theirs.refusal(build)
	if not problem.is_empty():
		_give_up(problem)
		return
	_begin(Step.ENTERING)
	_wanted = lobby
	progress.emit("Joining %s..." % _data(lobby, "name"))
	_steam.call("joinLobby", lobby)


func _on_lobby_joined(lobby: int, _permissions: int, _locked: bool, response: int) -> void:
	if _hosts:
		return                                       # Steam also reports our own new lobby
	if _step != Step.ENTERING or lobby != _wanted:
		if response == ENTERED:
			_steam.call("leaveLobby", lobby)         # the player gave up meanwhile
		return
	match response:
		ENTERED:
			_lobby = lobby
		LOBBY_FULL:
			_give_up("That crew is full.")
			return
		LOBBY_GONE:
			_give_up("That game isn't there any more.")
			return
		_:
			_give_up("Steam didn't let you in (answer %d). They may be in the middle of a level." % response)
			return
	var host_id := _data(lobby, "host").to_int()
	if host_id == 0 or int(_steam.call("getLobbyOwner", lobby)) != host_id:
		_give_up("The host has left that game.")     # Steam hands an abandoned lobby to somebody else
		return
	var peer := _new_peer()
	if int(peer.call("create_client", host_id, 0)) != OK:
		_give_up("Steam couldn't connect to the host.")
		return
	peer.refuse_new_connections = true               # only the host takes connections
	_open(peer)


func _data(lobby: int, key: String) -> String:
	return str(_steam.call("getLobbyData", lobby, key))


# --- Invites -------------------------------------------------------------------------------------

func _on_lobby_invite(inviter: int, lobby: int, game: int) -> void:
	if game != tuning.steam_app:
		return
	var target := "%s:%d" % [TARGET, lobby]
	if _step == Step.SEARCHING:
		join_requested.emit(target)                  # they are waiting for exactly this
	else:
		invited.emit(str(_steam.call("getFriendPersonaName", inviter)), target)


func _on_join_requested(lobby: int, _friend: int) -> void:
	join_requested.emit("%s:%d" % [TARGET, lobby])


# --- Steps ---------------------------------------------------------------------------------------

func _begin(step: Step) -> void:
	_step = step
	_time_left = tuning.steam_step_seconds


func _new_peer() -> MultiplayerPeer:
	var peer := ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
	peer.set("server_relay", true)                   # off by default; without it clients can't reach each other
	peer.set("no_nagle", true)                       # Steam would hold small packets back
	return peer


func _open(peer: MultiplayerPeer) -> void:
	_peer = peer
	_step = Step.OPEN
	opened.emit(peer)


func _give_up(reason: String) -> void:
	close()
	failed.emit(reason)
