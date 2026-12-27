class_name ThingContents
extends RefCounted
## What is in something: litres, notes. It is poured, drunk, spilt or blown away; only the host changes how much is left.

var left := 0.0
var running := false                 ## it comes out right now (everybody sees it)

var _thing: Thing
var _stream: ThingStream = null


func _init(thing: Thing) -> void:
	_thing = thing
	left = thing.def.amount


func is_empty() -> bool:
	return left <= 0.0


## Takes out so much, or what is left. Returns how much that was.
func take(much: float) -> float:
	var out := minf(much, left)
	left -= out
	return out


## Host, while it is loose: on its side it runs out, and it stays awake for that long.
func step(delta: float) -> void:
	var lies := _thing.solid.global_basis.y.y < Thing.TUNING.lies_from
	show_running(_thing.def.spills > 0.0 and lies and not is_empty())
	if running:
		take(_thing.def.spills * delta)
		_thing.solid.sleeping = false


func blow_away(delta: float) -> void:
	take(_thing.def.blows * delta)
	_thing.solid.sleeping = false
	ThingBurst.notes(_thing, _thing.middle())
	if is_empty():
		Things.here(_thing).take_away(_thing)


func hear(much: float, runs: bool) -> void:
	left = much
	show_running(runs)


func show_running(on: bool) -> void:
	if on == running:
		return
	running = on
	if on and _stream == null:
		_stream = ThingStream.on(_thing)
	if _stream != null:
		_stream.run(on)
