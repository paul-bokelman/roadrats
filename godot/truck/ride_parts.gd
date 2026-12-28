class_name RideParts
extends Node3D
## What can come off a Ride: its wheels, doors, hood, tailgate, bumper. A node "Parts" in its scene with a RidePart for each.
## The host decides: a blow takes off what was nearest to it, by how hard it was; hard jolts work a part loose first, which is
## seen and heard, and then it goes. Off, a part is a Thing lying where it fell, and goes back on through its Socket (or,
## dragged, when it is brought to its place). Every machine shows it; a late joiner sees it as it is.
##   ride.parts.is_on(&"wheel_fl")     ride.parts.off()     host: lose(id, velocity), fit(id), blow(speed, at), jolt(...)

signal lost(id: StringName)                     ## on every machine
signal fitted(id: StringName)
signal rattles(id: StringName, amount: float)   ## on every machine: it is this loose now, 0 to 1

const LOOKS_EVERY := 0.25            ## seconds between two looks for a part that is dragged to its place
const CLEAR := 0.6                   ## seconds a part that has just come off goes through the Ride

var parts: Array[RidePart] = []

var _ride: Ride
var _numbers: RideNumbers
var _truly: PackedFloat32Array = []  ## host: how loose each is, exactly
var _time := 0.0
var _looks := Timer.new()


func setup(ride: Ride) -> void:
	_ride = ride
	_numbers = ride.numbers
	for child: Node in get_children():
		var part := child as RidePart
		if part != null:
			parts.append(part)
			part.setup(ride)
			part.socket.filled.connect(func(_thing: Thing, _by: Player) -> void: fit(part.name))
	_truly.resize(parts.size())
	set_process(false)
	_looks.wait_time = LOOKS_EVERY
	_looks.timeout.connect(_look_for_parts)
	add_child(_looks)
	Net.player_ready.connect(_tell_newcomer)


func find(id: StringName) -> RidePart:
	for part: RidePart in parts:
		if part.name == id:
			return part
	return null


## Also true of what it never had.
func is_on(id: StringName) -> bool:
	var part := find(id)
	return part == null or part.is_on


func off() -> Array[StringName]:
	var out: Array[StringName] = []
	for part: RidePart in parts:
		if not part.is_on:
			out.append(part.name)
	return out


# --- The host decides ---------------------------------------------------------------------------------------------------

## It comes off, and flies this fast (in the world).
func lose(id: StringName, velocity := Vector3.ZERO) -> void:
	var part := find(id)
	if part == null or not part.is_on:
		return
	var at := part.thing_place()
	Net.tell_all(self, &"set_on", [parts.find(part), false])
	var things := get_tree().root.find_child("Things", true, false) as Things
	if things == null:
		return
	var thing := things.put_out(part.kind, at, velocity)
	if not part.wheels.is_empty():
		thing.solid.angular_velocity = _ride.global_basis.x * _ride.forward_speed() / _ride.wheel_radius
	for one: Ride in Ride.all:
		thing.solid.add_collision_exception_with(one)
	get_tree().create_timer(CLEAR).timeout.connect(_let_touch.bind(thing.get_instance_id()))


## What has just come off is clear of the Ride now.
func _let_touch(which: int) -> void:
	var thing := instance_from_id(which) as Thing
	if thing != null and not thing.is_queued_for_deletion():
		for one: Ride in Ride.all:
			thing.solid.remove_collision_exception_with(one)


func fit(id: StringName) -> void:
	var part := find(id)
	if part != null and not part.is_on:
		_truly[parts.find(part)] = 0.0
		Net.tell_all(self, &"set_on", [parts.find(part), true])


## Host: every part that is on sits tight again.
func tighten() -> void:
	for i in parts.size():
		if parts[i].is_on and _truly[i] > 0.0:
			_truly[i] = 0.0
			Net.tell_all(self, &"shake", [i, 0.0])


## A blow of so many metres a second there (seen from the Ride): what is near comes off or is loosened.
func blow(speed: float, at: Vector3) -> void:
	for i in parts.size():
		var part := parts[i]
		var near := 1.0 - part.position.distance_to(at) / _numbers.part_reach
		if not part.is_on or near <= 0.0:
			continue
		var hurt := speed * near / part.holds
		if hurt >= _numbers.part_off_from:
			lose(part.name, _thrown(part, hurt, at))
		elif hurt > _numbers.part_loose_from:
			_loosen(i, (hurt - _numbers.part_loose_from) / (_numbers.part_off_from - _numbers.part_loose_from))


## A wheel was jolted, so many times harder than a jolt begins: it and what is near it work loose.
func jolt(wheel: int, amount: float) -> void:
	var at := _ride.wheel_middles[wheel]
	for i in parts.size():
		var part := parts[i]
		if not part.is_on:
			continue
		var near := 1.0 if wheel in part.wheels else 0.5 * (1.0 - part.position.distance_to(at) / _numbers.part_reach)
		if near > 0.0:
			_loosen(i, amount * near * _numbers.jolt_loosens / part.holds)


## From the machine that moves it.
func ask_jolted(wheel: int, amount: float) -> void:
	if Net.asking == _ride.synced.owned_by() and wheel >= 0 and wheel < _ride.wheel_middles.size() and is_finite(amount):
		jolt(wheel, clampf(amount, 0.0, RideWheels.MOST_LOAD))


func _loosen(index: int, by: float) -> void:
	var part := parts[index]
	_truly[index] += by
	if _truly[index] >= 1.0:
		lose(part.name, _thrown(part, 3.0, part.position * Vector3(0.0, 1.0, 1.0)))
	elif snappedf(_truly[index], 0.1) != part.loose:
		Net.tell_all(self, &"shake", [index, snappedf(_truly[index], 0.1)])


## As fast as it went there, and away from the blow.
func _thrown(part: RidePart, speed: float, from: Vector3) -> Vector3:
	var out := (part.position - from) * Vector3(1.0, 0.0, 1.0)
	out = out.normalized() if out.length() > 0.05 else Vector3(signf(part.position.x), 0.0, 0.0)
	return _ride.velocity_at(part.global_position) + _ride.global_basis * out * minf(speed, 12.0) * _numbers.part_flies \
			+ Vector3.UP * (1.5 + minf(speed, 12.0) * 0.15)


## A part that is dragged or carried right up to where it belongs goes on.
func _look_for_parts() -> void:
	for part: RidePart in parts:
		if part.is_on:
			continue
		for thing: Thing in Thing.all:
			var held := thing.held_by != null or not thing.holders.is_empty()
			if held and part.socket.fits(thing) and thing.middle().distance_to(part.global_position) < _numbers.part_fits_within:
				part.socket.fill(thing, thing.held_by.player if thing.held_by != null else thing.holders[0].player)
				break


# --- On every machine ---------------------------------------------------------------------------------------------------

func set_on(index: int, on: bool) -> void:
	var part := parts[index]
	if part.is_on == on:
		return
	part.put(on)
	if Net.is_host():
		if off().is_empty():
			_looks.stop()
		elif _looks.is_stopped():
			_looks.start()
	(fitted if on else lost).emit(part.name)


func shake(index: int, amount: float) -> void:
	var part := parts[index]
	part.loose = amount
	part.wobble(Vector2.ZERO, _numbers.part_wobbles)
	set_process(true)
	rattles.emit(part.name, amount)


## What is loose is seen to be, as the Ride goes.
func _process(delta: float) -> void:
	_time += delta
	var shakes := clampf(_ride.velocity.length() / 5.0, 0.0, 1.0)
	var any := false
	for i in parts.size():
		var part := parts[i]
		if part.is_on and part.loose > 0.0 and part.wheels.is_empty():
			any = true
			part.wobble(Vector2(sin(_time * 31.0 + i), sin(_time * 23.0 + i * 2.0)) * shakes, _numbers.part_wobbles)
	set_process(any)


func _tell_newcomer(id: int) -> void:
	if not Net.is_host():
		return
	for i in parts.size():
		if not parts[i].is_on:
			Net.tell(id, self, &"set_on", [i, false])
		elif parts[i].loose > 0.0:
			Net.tell(id, self, &"shake", [i, parts[i].loose])
