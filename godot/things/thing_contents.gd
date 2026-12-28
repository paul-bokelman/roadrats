class_name ThingContents
extends RefCounted
## What is in something: litres, notes, pills. It is poured, drunk, spilt or blown away; only the host changes how much is left.

var left := 0.0:
	set(value):
		if value < left and _thing.is_node_ready():
			_thing.rattle()
			if _thing.held_by != null and _thing.def.food > 0.0:      # (a bite or a gulp: crumbs, drops)
				ThingBurst.at(_thing, _thing.look.global_transform * HoldPose.box(_thing.solid).get_center(),
						ThingDef.Stuff.LIQUID if _thing.def.work == ThingDef.Work.DRINK else _thing.def.stuff, 0.15)
		left = value
		_thing.parts.show_left(left)
var running := false                 ## it comes out right now (everybody sees it)

var _thing: Thing
var _stream: ThingStream = null
var _due := 0.0                      ## how much of the next one has slid out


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


## Nothing keeps in what is in it: no lid, or it is open. A lid that doesn't turn is off once anything has been taken.
func is_open() -> bool:
	if _thing.lid != null:
		return _thing.lid.is_open
	return not _thing.parts.has_cover() or left < _thing.def.amount


## Host, while it is loose: on its side it runs out, and it stays awake for that long.
func step(delta: float) -> void:
	var lies := _thing.solid.global_basis.y.y < Thing.TUNING.lies_from
	if _thing.def.gives != &"":
		if lies and _thing.def.spills > 0.0 and not is_empty() and is_open():
			_thing.solid.sleeping = false
			_due += _thing.def.spills * delta
			if _due >= 1.0:
				_due = 0.0
				Things.here(_thing).take_out(_thing, _thing.frame().basis.inverse() * _thing.global_basis.y * 0.4)
		return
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
	_thing.parts.show_pouring(on)
	if on and _stream == null:
		_stream = ThingStream.on(_thing)
	if _stream != null:
		_stream.run(on)
