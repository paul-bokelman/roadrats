class_name Righting
extends Interactable
## Pushing a tipped Ride back onto its wheels, for whoever stands beside it: every press is one heave, and heaves of
## several people at the same time add up. One alone gets there, slowly. The host counts, the machine that moves it turns it.

var _ride: Ride
var _pushes: Dictionary[int, float] = {}     ## host: whose heave lasts until when (seconds of _time)
var _time := 0.0
var _left := 0.0                             ## seconds
var _strong := 0


func setup(ride: Ride) -> void:
	_ride = ride
	name = "Righting"
	prompt = "Push it up"
	reach = 2.4
	used.connect(func(by: Node) -> void: _on_used(by as Player))


func can_use(by: Node) -> bool:
	return super(by) and _ride.is_tipped()


func _physics_process(delta: float) -> void:
	_time += delta


func _on_used(by: Player) -> void:
	if by == null or by.ride != null:
		return
	_pushes[by.authority] = _time + _ride.numbers.heave_seconds
	var strong := 0
	for id: int in _pushes:
		strong += 1 if _pushes[id] > _time else 0
	Net.tell(_ride.synced.owned_by(), self, &"heave", [strong])


## On the machine that moves it.
func heave(strong: int) -> void:
	_strong = maxi(strong, 1)
	_left = _ride.numbers.heave_seconds


## Turns it about its length, the shorter way, as fast as so many people can.
func step(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	var numbers := _ride.numbers
	var up := _ride.global_basis.y
	if up.y > cos(deg_to_rad(numbers.heave_until_degrees)):
		_left = 0.0
		return
	var way := up.cross(Vector3.UP).slide(_ride.global_basis.x)      # (not head over heels)
	if way.length() < 0.05:
		way = _ride.global_basis.z                                    # (flat on its roof: either way)
	way = way.normalized()
	var off := numbers.heave_turns * _strong - _ride.angular_velocity.dot(way)
	var most := numbers.heave_strength * _ride.mass
	_ride.apply_torque(way * clampf(off * _ride.mass * 40.0, -most * 0.3, most))
