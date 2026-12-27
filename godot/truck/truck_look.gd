class_name TruckLook
extends RideLook
## The truck's look: a RideLook with what moves in its cab. Whatever isn't set, that model hasn't got.

const WHEEL_TURNS := 2.6                    ## radians of the steering wheel, all the way to one side
const NEEDLE_TURNS := 240.0                 ## degrees of the speed needle, at the truck's top speed
const HANDBRAKE_PULLED := -35.0
const PIN_LIFTS := 0.25                     ## metres the hitch's pin is up, with nothing hitched
const DANGLES := 0.035                      ## radians for each metre per second per second that is felt
const DANGLES_MOST := 0.5
const DANGLES_AT := 9.0                     ## how fast they swing, radians a second
const DANGLES_CALM := 1.6

@export var steering_wheel: Node3D          ## its own Z is the column, towards the driver
@export var speed_needle: Node3D
@export var handbrake: Node3D
@export var hitch_pin: Node3D
@export var dangles: Array[Node3D] = []     ## they swing with the truck, about their origin

var _pin_at := 0.0
var _hangs := Vector2.ZERO
var _swings := Vector2.ZERO


func _ready() -> void:
	if hitch_pin != null:
		_pin_at = hitch_pin.position.y


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	var truck := ride as Truck
	if steering_wheel != null:
		steering_wheel.rotation.z = -ride.wheels.steer * WHEEL_TURNS
	if speed_needle != null:
		speed_needle.rotation_degrees.z = -NEEDLE_TURNS * clampf(absf(ride.forward_speed()) / truck.tuning.top_speed, 0.0, 1.0)
	if handbrake != null:
		handbrake.rotation_degrees.x = move_toward(handbrake.rotation_degrees.x, HANDBRAKE_PULLED if truck.handbrake_is_pulled else 0.0, 200.0 * delta)
	if hitch_pin != null:
		hitch_pin.position.y = move_toward(hitch_pin.position.y, _pin_at + (0.0 if truck.trailer != null else PIN_LIFTS), delta)
	if not dangles.is_empty():
		_dangle(ride.felt, minf(delta, 0.05))


func _dangle(felt: Vector3, delta: float) -> void:
	var to := (Vector2(-felt.z, felt.x) * DANGLES).limit_length(DANGLES_MOST)
	_swings += ((to - _hangs) * DANGLES_AT * DANGLES_AT - _swings * 2.0 * DANGLES_CALM) * delta
	_hangs += _swings * delta
	for one: Node3D in dangles:
		var way := 1.0 if one.position.y > 2.0 else -0.4
		one.rotation = Vector3(_hangs.x * way, one.rotation.y, _hangs.y * way)
