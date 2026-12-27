extends Node3D
## What things cost: tools/godot.sh --headless --path godot res://things/measure.tscn
## Microseconds of script for each of them, a step and a picture, and what sending its state takes: the best of many rounds,
## so that it doesn't matter what else this computer does. What is asleep in the world gets no step and no picture at all.

const ROUNDS := 200

@onready var lab: ThingsLab = $Lab


func _enter_tree() -> void:
	($Lab as ThingsLab).lays_out = false


func _ready() -> void:
	await _wait(1.0)
	var yard := _heap(60, 0.05)
	await _wait(6.0)
	_say("60 asleep in the yard", yard)
	var truck := lab.track.truck
	var aboard: Array[Thing] = []
	for i in 20:
		aboard.append(lab.things.put_out([&"crate", &"hay_bale", &"rock"][i % 3] as StringName, Transform3D(Basis.IDENTITY, Vector3(-0.7 + (i % 3) * 0.7, truck.deck_height + 0.05 + floorf(i / 12.0) * 0.5, -2.8 + floorf(i % 12 / 3.0) * 0.7)), Vector3.ZERO, truck))
	await _wait(6.0)
	_say("20 at rest on the truck", aboard)
	for thing: Thing in yard + aboard:
		lab.things.take_away(thing)
	await _wait(0.5)
	var loose := _heap(20, 0.05)
	for thing: Thing in loose:
		thing.fly(Vector3(randf_range(-2, 2), 3.5, randf_range(-2, 2)), Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), null)
	await _wait(0.2)
	_say("20 tumbling", loose)
	get_tree().quit()


func _heap(many: int, high: float) -> Array[Thing]:
	var out: Array[Thing] = []
	for i in many:
		out.append(lab.things.put_out([&"crate", &"hay_bale", &"rock", &"cooler"][i % 4] as StringName, Transform3D(Basis.IDENTITY, Vector3(6 + (i % 10) * 1.4, high, 30 - floorf(i / 10.0) * 1.4))))
	return out


func _wait(time: float) -> void:
	for i in roundi(time * 120.0):
		await get_tree().physics_frame


func _say(what: String, all: Array[Thing]) -> void:
	var awake := all.filter(func(thing: Thing) -> bool: return thing.is_physics_processing())
	var moving := all.filter(func(thing: Thing) -> bool: return not thing.solid.sleeping)
	var step := _best(func() -> void:
		for thing: Thing in awake:
			thing._physics_process(0.0))
	var picture := _best(func() -> void:
		for thing: Thing in awake:
			thing._process(0.0))
	var send := _best(func() -> void:
		for thing: Thing in all:
			StateCodec.encode(thing.net_state()))
	print("[measured] %s: %d get a step, %d bodies move; all together %d us a step, %d us a picture, %d us each time states are sent" % [what, awake.size(), moving.size(), step, picture, send])


func _best(what: Callable) -> int:
	var least := 1 << 30
	for i in ROUNDS:
		var from := Time.get_ticks_usec()
		what.call()
		least = mini(least, Time.get_ticks_usec() - from)
	return least
