class_name ThingStream
extends CPUParticles3D
## What runs out of a can, a jug or a bottle: out of the highest point of it, down.

const SCENE := preload("res://things/thing_stream.tscn")
const COLOURS: Dictionary[StringName, Color] = {&"gas": Color(0.93, 0.62, 0.20), &"water": Color(0.62, 0.82, 0.94), &"beer": Color(0.95, 0.78, 0.36)}


static func on(thing: Thing) -> ThingStream:
	var made := SCENE.instantiate() as ThingStream
	made.color = COLOURS.get(thing.def.holds, Color.WHITE)
	var box := HoldPose.box(thing.solid)
	var middle := box.get_center()
	made.position = Vector3(box.end.x * 0.6 if thing.def.hold_hangs else middle.x, box.end.y, middle.z)
	thing.look.add_child(made)
	return made


func run(on_now: bool) -> void:
	emitting = on_now
