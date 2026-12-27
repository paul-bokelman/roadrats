class_name EnetTransport
extends NetTransport
## Joining by address: the same network, a private network such as Tailscale, and every automated test.

const EXTRA_CONNECTIONS := 2                         ## so that a player too many is told why, not ignored


func host(port: int, _name: String) -> void:
	var peer := ENetMultiplayerPeer.new()
	var use_port := port if port > 0 else tuning.port
	if peer.create_server(use_port, tuning.max_players + EXTRA_CONNECTIONS) != OK:
		failed.emit("Can't host on port %d. Is another copy of the game already hosting?" % use_port)
		return
	opened.emit(peer)


func ends_softly(peer: MultiplayerPeer) -> bool:
	var line := peer as ENetMultiplayerPeer
	if line == null or line.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	for other: ENetPacketPeer in line.host.get_peers():
		if other.is_active():
			other.peer_disconnect()
	line.host.flush()
	return true


func join(target: String) -> void:
	var address := split_address(target, tuning.port)
	var peer := ENetMultiplayerPeer.new()
	var host_name: String = address[0]
	var port: int = address[1]
	if host_name.is_empty() or peer.create_client(host_name, port) != OK:
		failed.emit("Can't find a computer called \"%s\"." % target)
		return
	opened.emit(peer)


## "100.64.0.2:7777" -> ["100.64.0.2", 7777]. Without a port, the usual one. IPv6 with a port needs brackets.
static func split_address(target: String, usual_port: int) -> Array:
	var text := target.strip_edges()
	if text.begins_with("["):
		var end := text.find("]")
		var after := text.substr(end + 1).trim_prefix(":")
		return [text.substr(1, end - 1), after.to_int() if after.is_valid_int() else usual_port]
	if text.count(":") == 1 and text.get_slice(":", 1).is_valid_int():
		return [text.get_slice(":", 0), text.get_slice(":", 1).to_int()]
	return [text, usual_port]


## Of all a computer's addresses, those a friend may type: Tailscale's first, then the home network's.
static func near_addresses(all: PackedStringArray) -> PackedStringArray:
	var private := PackedStringArray()
	var home := PackedStringArray()
	for address: String in all:
		var part := address.split(".")
		if part.size() != 4:
			continue
		var second := part[1].to_int()
		if part[0] == "100" and second >= 64 and second < 128:
			private.append(address)
		elif part[0] == "10" or (part[0] == "192" and second == 168) or (part[0] == "172" and second >= 16 and second < 32):
			home.append(address)
	return private + home
