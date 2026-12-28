class_name Find
extends Node3D
## A small place beside a side track: a wreck, a shack or a camp on 14 x 14 m of flat ground, +Z towards its track, y 0 the
## ground. It only holds what stands there and the marks where loot lies; it runs nothing.

const PAD := Vector2(14.0, 14.0)
const KINDS: Array[StringName] = [&"wreck", &"shack", &"camp"]

@export var kind: StringName
var id: StringName                 ## its FindDef's
## A lamp was left on here: that is how it is found in the dark.
var lit := false:
	set(value):
		lit = value
		var lamp := get_node_or_null(^"Lamp") as Node3D
		if lamp != null:
			lamp.visible = lit


func _ready() -> void:
	for rail: Node in get_node(^"Rails").get_children():
		rail.add_to_group(HandRail.GROUP)


## Where loot may lie here, four to eight places.
func spots() -> Array[FindSpot]:
	var out: Array[FindSpot] = []
	out.assign(get_node(^"Spots").get_children())
	return out
