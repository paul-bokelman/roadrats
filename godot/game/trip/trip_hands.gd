class_name TripHands
extends Node
## What everybody holds: one thing each, by name, seen only by himself in the corner of his screen. It stands in for real
## hands and carrying: whoever makes those gives give(), take() and item() a body and throws this away.

signal changed

const WATER := &"water"
const NAMES: Dictionary[StringName, String] = {&"can": "Gas can", &"meat": "Meat", &"water": "Water"}

var _held: Dictionary[int, StringName] = {}          ## by player id


func setup(_place: TripPlace) -> void:
	if Net.is_host():
		Net.player_ready.connect(func(_id: int) -> void: _tell())
		Net.player_left.connect(func(member: NetPlayer) -> void:
			_held.erase(member.id)
			_tell())


## &"" for nothing.
func item(player: Player) -> StringName:
	return _held.get(player.authority, &"") if player != null else &""


## Host.
func give(player: Player, what: StringName) -> void:
	_held[player.authority] = what
	_tell()


## Host: it is used up, or lost.
func take(player: Player) -> void:
	if _held.erase(player.authority):
		_tell()


func _tell() -> void:
	Net.tell_all(self, &"hold", [_held.keys(), _held.values()])


func hold(who: Array, what: Array) -> void:
	_held.clear()
	for i in who.size():
		_held[who[i] as int] = StringName(what[i])
	changed.emit()
