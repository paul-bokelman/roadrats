class_name RoadEvent
extends Node3D
## Something that happens once on the way, at its place on the road, and is over after so many seconds. The host begins it;
## everything in it follows from a seed and the seconds since, so every machine works out the same by itself and only its
## beginning is told, to late joiners too. Before and after, it costs nothing.

signal started                              ## on every machine
signal knocked(ride: Ride, speed: float, at: Vector3)     ## host: it struck a ride there (the world), so hard

const T: EventsTuning = preload("res://events/events_tuning.tres")

var desert: Desert
var truck: Truck
var trailer: Trailer
var metres := 0.0                           ## of its middle, along the road
var seconds := -1.0                         ## since it began; below 0: it hasn't
var is_over := false
var seed_ := 0


func setup(new_desert: Desert, new_truck: Truck, new_trailer: Trailer, at: float) -> void:
	desert = new_desert
	truck = new_truck
	trailer = new_trailer
	metres = at
	process_physics_priority = 5            # (after the rides, the players and the things)
	set_physics_process(false)
	set_process(false)
	Net.player_ready.connect(_tell_newcomer)


func is_running() -> bool:
	return seconds >= 0.0 and not is_over


## Host. Once.
func begin() -> void:
	if seconds < 0.0 and not is_over:
		Net.tell_all(self, &"goes_on", [randi() & 0xffffff, 0.0])


## Every machine: it has been going for so long already.
func goes_on(with_seed: int, since: float) -> void:
	if seconds >= 0.0 or is_over:
		return
	seconds = since
	seed_ = with_seed
	_start(with_seed)
	set_physics_process(true)
	set_process(true)
	started.emit()


func was_over() -> void:
	is_over = true


func _physics_process(delta: float) -> void:
	seconds += delta
	if seconds >= _lasts():
		is_over = true
		set_physics_process(false)
		set_process(false)
		_stop()
		return
	_step(delta)


func _tell_newcomer(id: int) -> void:
	if is_over:
		Net.tell(id, self, &"was_over")
	elif seconds >= 0.0:
		Net.tell(id, self, &"goes_on", [seed_, seconds])


## Of the truck and the trailer, those that this machine moves: only here may something push them.
func _my_rides() -> Array[Ride]:
	var out: Array[Ride] = []
	for ride: Ride in [truck, trailer]:
		if ride != null and ride.synced.is_mine():
			out.append(ride)
	return out


## Host: a blow from outside on a ride, there in the world, so many metres a second. It counts like a crash at that place:
## the part that is there comes off, the load's ropes feel it, riders are thrown (all of it the ride's own rules). The body
## itself is pushed by whoever moves it, with apply_impulse: this is only the telling.
func _knock(ride: Ride, speed: float, at: Vector3) -> void:
	if not Net.is_host() or ride == null:
		return
	knocked.emit(ride, speed, at)
	if ride.has_method(&"knock"):
		ride.call(&"knock", speed, at)


# --- For whoever extends it ------------------------------------------------------------------------------------------------

func _start(_with_seed: int) -> void:
	pass


func _step(_delta: float) -> void:
	pass


func _stop() -> void:
	pass


func _lasts() -> float:
	return 0.0
