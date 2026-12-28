class_name Trailer
extends Ride
## What the truck tows: a Ride on wheels of its own, held at the end of its drawbar (a Marker3D "Eye") by the truck's Hitch.
## Hitched, whoever moves the truck moves it too. Somebody at the drawbar can undo it, also while it rolls (then it goes on
## by itself and stops), and do it up again when the truck stands close. The host decides.

signal coupled(on: bool)             ## to the truck, or off it. On every machine
signal swung(amount: float)          ## behind the truck, from one side to the other. 1: as wide as it gets at speed. On every machine

const SWINGS_BACK := 0.02            ## radians it must come back, before that was the end of a swing
const SWINGS_FROM := 0.05            ## radians from side to side that count
const SWINGS_WIDE := 0.5
const ROLLS := 2.0                   ## metres a second: slower than this it only follows

@export var tuning: TrailerTuning = preload("res://truck/trailer_tuning.tres")
@export var coupling: Interactable   ## on the drawbar

var truck: Truck = null              ## what tows it; null: nothing

var _joint := RID()                  ## only where both are moved
var _pull := 0.0                     ## 1: just hitched, the two halves are still apart; 0: together
var _apart := Vector3.ZERO           ## how far then, seen from the trailer

var _turning_point := 0.0            ## radians to the truck, where its last swing ended
var _furthest := 0.0                 ## and how far this one has got

var _nose: RideWheels.Wheel          ## let down while it stands alone, or its drawbar would dig into the road

@onready var eye: Marker3D = $Eye
@onready var nose_wheel: Marker3D = $NoseWheel     ## its middle, let down


static func here() -> Trailer:
	for one: Ride in all:
		if one is Trailer:
			return one as Trailer
	return null


func _ready() -> void:
	process_physics_priority = 2        # (after the truck)
	numbers = tuning
	wheels = RideWheels.new(self)
	_let_down_nose()
	super()
	coupling.used.connect(func(_by: Node) -> void: _on_used())
	Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"couple" if truck != null else &"uncouple"))


func _exit_tree() -> void:
	_let_go()
	if truck != null:
		truck.trailer = null
		truck = null
	super()


## Straight behind the truck and hitched to it, for whoever places them. On every machine.
func put_behind(tows: Truck) -> void:
	put_at(tows.global_transform * Transform3D(Basis.IDENTITY, tows.hitch.position - eye.position))
	velocity = tows.velocity
	couple()


## It carries what the axles don't: how far the weight is ahead of them says how much.
func _let_down_nose() -> void:
	var axles := 0.0
	for middle: Vector3 in wheel_middles:
		axles += middle.z / wheel_middles.size()
	_nose = RideWheels.Wheel.new()
	_nose.at = nose_wheel.position
	_nose.radius = nose_wheel.position.y
	_nose.casters = true
	_nose.share = clampf((center_of_mass.z - axles) / (nose_wheel.position.z - axles), 0.05, 0.5)
	wheels.wheels.append(_nose)


# --- The hitch --------------------------------------------------------------------------------------------------------

func _on_used() -> void:
	if truck != null:
		Net.tell_all(self, &"uncouple")
	elif _can_couple():
		Net.tell_all(self, &"couple")


func _can_couple() -> bool:
	var to := Truck.here(self)
	if to == null or to.trailer != null or is_tipped() or to.is_tipped():
		return false
	return (to.global_transform * to.hitch.position).distance_to(global_transform * eye.position) < tuning.couples_within \
			and (to.velocity - velocity).length() < tuning.couples_below


## On every machine.
func couple() -> void:
	if truck != null:
		return
	truck = Truck.here(self)
	truck.trailer = self
	wheels.towed_by = truck.wheels
	look.light(truck.lit)
	_apart = global_transform.affine_inverse() * (truck.global_transform * truck.hitch.position) - eye.position
	_pull = 1.0
	synced.hand_over(truck.synced.owned_by())
	coupled.emit(true)


## On every machine.
func uncouple() -> void:
	_let_go()
	if truck == null:
		return
	truck.trailer = null
	truck = null
	wheels.towed_by = null
	look.light(false)
	synced.hand_over(Net.HOST)
	coupled.emit(false)


func _physics_process(delta: float) -> void:
	_nose.is_up = truck != null
	super(delta)
	_sway()
	coupling.prompt = "Uncouple" if truck != null else "Couple"
	coupling.enabled = truck != null or _can_couple()


func _sway() -> void:
	if truck == null or velocity.length() < ROLLS:
		_turning_point = 0.0
		_furthest = 0.0
		return
	var ahead := truck.global_basis.inverse() * global_basis.z
	var turned := atan2(ahead.x, ahead.z)
	var way := signf(_furthest - _turning_point)
	if way == 0.0 or (turned - _furthest) * way > 0.0:
		_furthest = turned
	elif absf(turned - _furthest) > SWINGS_BACK:
		var wide := absf(_furthest - _turning_point)
		_turning_point = _furthest
		_furthest = turned
		if wide > SWINGS_FROM:
			swung.emit(minf(wide / SWINGS_WIDE, 1.0))


## Jolt's own ball joint, and no other: it is the only one that behaves. Hitching pulls the halves together gently.
func _hold(delta: float) -> void:
	if truck == null or truck.freeze:
		_let_go()
		return
	_pull = move_toward(_pull, 0.0, delta / tuning.couples_in)
	var end := eye.position + _apart * smoothstep(0.0, 1.0, _pull)
	if not _joint.is_valid():
		_joint = PhysicsServer3D.joint_create()
		PhysicsServer3D.joint_make_pin(_joint, truck.get_rid(), truck.hitch.position, get_rid(), end)
		PhysicsServer3D.joint_disable_collisions_between_bodies(_joint, false)
	elif _pull > 0.0 or _apart != Vector3.ZERO:
		PhysicsServer3D.pin_joint_set_local_b(_joint, end)
		if _pull <= 0.0:
			_apart = Vector3.ZERO


func _let_go() -> void:
	if _joint.is_valid():
		PhysicsServer3D.free_rid(_joint)
		_joint = RID()


## Hitched, it is pushed with the truck.
func pushed_as() -> Array[Ride]:
	if truck != null:
		return []
	return [self]


# --- Moving -------------------------------------------------------------------------------------------------------------

func _roll(delta: float) -> void:
	_hold(delta)
	wheels.feel(delta)
	var stopping := tuning.drag_alone
	if truck != null:
		stopping = tuning.parked_brake if truck.drive.is_parked else tuning.drag + truck.drive.braking * tuning.brakes_with
	elif velocity.length() < tuning.hold_speed:
		stopping = tuning.parked_brake
	var by_hand := push.gives(forward_speed())
	wheels.roll(delta, by_hand, stopping if by_hand == 0.0 else 0.0, false, by_hand != 0.0)


## The other machines hear of both by separate states: whatever they say, the hitch holds.
func _follow(delta: float) -> void:
	_let_go()
	super(delta)
	if truck == null:
		_pull = 0.0
		return
	_pull = move_toward(_pull, 0.0, delta / tuning.couples_in)
	if not truck.freeze:
		return
	var off := truck.global_transform * truck.hitch.position - global_transform * eye.position
	global_position += off * (1.0 - smoothstep(0.0, 1.0, _pull))
