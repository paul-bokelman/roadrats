class_name NetTransport
extends RefCounted
## One way for computers to reach each other. Net picks one per session; nothing else knows which.
## host() and join() answer later, with `opened` or `failed`.

@warning_ignore_start("unused_signal")
signal opened(peer: MultiplayerPeer)
signal failed(reason: String)
signal progress(text: String)                        ## worth showing while the player waits
signal invited(by: String, target: String)           ## a friend asks you to join; the player decides
signal join_requested(target: String)                ## the player already said yes, outside the game
@warning_ignore_restore("unused_signal")

var tuning: NetTuning
var build: NetBuild


func _init(the_tuning: NetTuning) -> void:
	tuning = the_tuning


func host(_port: int, _name: String) -> void:
	pass


func join(_target: String) -> void:
	pass


func close() -> void:
	pass


## Begins to end this session's connections, if this transport tells the others by itself until they answer. False: just close it.
func ends_softly(_peer: MultiplayerPeer) -> bool:
	return false


## Called every frame.
func poll(_delta: float) -> void:
	pass


## Host: whether this connection may even ask to come in.
func may_enter(_peer_id: int) -> bool:
	return true


## Host: whether the session takes new players now.
func set_joinable(_on: bool) -> void:
	pass


## The player's name here, if this transport knows it.
func my_name() -> String:
	return ""


## Host: who that is, the same every time they play, if this transport can prove it. HOST is this player.
func player_key(_peer_id: int) -> String:
	return ""


func friends() -> Array[NetFriend]:
	return []


func invite(_friend_id: int) -> bool:
	return false
