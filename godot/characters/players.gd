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
	of_id[who.id] = player
	if not player.is_mine:
		Net.voice.speak_from(who.id, player)


func _remove(who: NetPlayer) -> void:
	if of_id.has(who.id):
		of_id[who.id].queue_free()
		of_id.erase(who.id)
