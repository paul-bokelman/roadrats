class_name OldLine
extends RefCounted
## The line of the session just left. It goes on saying goodbye until the others have heard it, while the game goes on without it.
## Closed at once it would say so in a single packet: were that lost, they would see him stand there, or drive on, for half a minute.

var _peer: MultiplayerPeer
var _left := 0.0                    ## seconds


func end(peer: MultiplayerPeer, transport: NetTransport, at_most: float) -> void:
	cut()
	if transport == null or not transport.ends_softly(peer):
		peer.close()
		return
	_peer = peer
	_left = at_most


func poll(delta: float) -> void:
	if _peer == null:
		return
	_peer.poll()
	_left -= delta
	if _left <= 0.0 or _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		cut()


func cut() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
