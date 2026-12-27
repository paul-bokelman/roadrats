class_name Players
extends Node3D
## Everybody who plays, in a place: add one to the place's scene on every machine, and each member of the crew has a Player
## there, also whoever joins late. The Marker3Ds under it are where they start, by slot.

var of_id: Dictionary[int, Player] = {}       ## by NetPlayer.id


func _ready() -> void:
	for who: NetPlayer in Net.crew():
		_add(who)
	Net.player_joined.connect(_add)
	Net.player_left.connect(_remove)
	Net.session_started.connect(_remember_mine)


## This machine's own player.
func me() -> Player:
	return of_id.get(Net.my_id())


func _add(who: NetPlayer) -> void:
	if of_id.has(who.id):
		return
	var player := Player.create(who.slot, who.id, who.id == Net.my_id())
	var spots := find_children("*", "Marker3D", false, false)
	player.transform = (spots[who.slot % spots.size()] as Marker3D).transform if not spots.is_empty() else Transform3D(Basis.IDENTITY, Vector3(who.slot * 1.2, 0.0, 0.0))
	add_child(player)
	Hands.give(player)
	of_id[who.id] = player
	if not who.outfit.is_empty():
		player.hear_outfit(who.outfit)
	player.dressed.connect(_remember.bind(who.id))
	if not player.is_mine:
		Net.voice.speak_from(who.id, player)


## What he wears goes with him to the next place.
func _remember(id: int) -> void:
	if Net.players.has(id):
		Net.players[id].outfit = of_id[id].outfit.packed()


## Whoever opens his game to others is somebody new to Net, and looks as he did.
func _remember_mine() -> void:
	if Net.is_host() and of_id.has(Net.my_id()):
		_remember(Net.my_id())


func _remove(who: NetPlayer) -> void:
	if of_id.has(who.id):
		of_id[who.id].queue_free()
		of_id.erase(who.id)
