class_name SmokeThing
extends Node3D
## Something for the smoke test to replicate and to call.

var opened_by := 0
var times_told := 0
var shown: Array = []


static func make(thing_name: String, owner_id: int) -> SmokeThing:
	var thing := SmokeThing.new()
	thing.name = thing_name
	thing.add_child(Synced.make(owner_id))
	return thing


func net_state() -> Array:
	return [position, quaternion]


func net_apply(state: Array) -> void:
	position = state[0]
	quaternion = state[1]
	shown.append(position)


func ask_open() -> void:
	Net.tell_all(self, &"open", [Net.asking, self])


func open(by: int, itself: Node) -> void:
	opened_by = by if itself == self else -1
	times_told += 1
