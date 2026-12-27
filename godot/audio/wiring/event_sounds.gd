class_name EventSounds
extends SoundPart
## What happens on the way: the herd, the dust devil, the bridge. They say when they begin, and where they are.

var _events: RoadEvents
var _herd := Node3D.new()                  ## where each of the two is heard from
var _whirl := Node3D.new()
var _hooves: SoundLoop
var _roar: SoundLoop
var _moo_in := 0.0


func _ready() -> void:
	set_process(false)
	for place: Node3D in [_herd, _whirl] as Array[Node3D]:
		place.top_level = true
		add_child(place)


func setup(events: RoadEvents) -> void:
	_events = events
	_hooves = Audio.loop(&"stampede", _herd)
	_roar = Audio.loop(&"dust_devil", _whirl)
	events.stampede.started.connect(_wake)
	events.devil.started.connect(_wake)
	events.devil.caught.connect(func(what: Node3D) -> void: Audio.play(&"throw", what.global_position))
	events.bridge.plank_broke.connect(func(at: Vector3) -> void: Audio.play(&"wood_break", at))
	events.bridge.groaned.connect(func(amount: float) -> void:
		Audio.play(&"bridge_groan", events.bridge.global_position, lerpf(0.5, 1.0, amount)))
	events.bridge.gate_hit.connect(func(who: Node) -> void: Audio.play(&"wood_hard", (who as Node3D).global_position))


func _wake() -> void:
	set_process(true)


## Only while one of them goes on.
func _process(delta: float) -> void:
	var runs := _events.stampede.is_running()
	var turns := _events.devil.is_running()
	if runs:
		_herd.global_position = _events.stampede.centre
		_moo_in -= delta
		if _moo_in < 0.0:
			_moo_in = any(T.moos_every)
			Audio.play(&"cattle_moo", _herd.global_position + Vector3(randf_range(-9, 9), 1.0, randf_range(-9, 9)), randf_range(0.6, 1.0))
	if turns:
		_whirl.global_position = _events.devil.centre + Vector3.UP * 3.0
	_hooves.to(1.0 if runs else 0.0, 2.0)
	_roar.to(_events.devil.strength if turns else 0.0, 0.5)
	if not runs and not turns and _hooves.level <= 0.0 and _roar.level <= 0.0:
		set_process(false)
