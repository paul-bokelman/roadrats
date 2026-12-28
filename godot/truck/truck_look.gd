class_name TruckLook
extends RideLook
## The truck's look: a RideLook with what moves in its cab. Whatever isn't set, that model hasn't got.

const HOOTER_SQUEEZED := 0.72               ## of its size, while the horn sounds
const STUMBLE_SHAKES := 0.8                 ## of the most it rattles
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
@export var hangs: Array[Node3D] = []       ## they hang by a wire, wherever they are (the dead headlight)
@export var gas_needle: Node3D              ## modelled at empty
@export var gas_turns := 120.0              ## degrees it turns to full
@export var lamp: SpotLight3D               ## the one headlight that works
@export var lamp_at: Node3D                 ## and the part of the model it shines from
@export var dash_lamp: OmniLight3D          ## on with it: the gas dial can be read at night
@export var dash_lamp_at: Node3D
@export var hooter: Node3D                  ## its rubber bulb is squeezed while the horn sounds

var gas := 1.0                              ## what the needle shows, 0 to 1
var gas_from := Callable()                  ## whoever knows how full the tank is: asked as it is drawn

var _pin_at := 0.0
var _hangs := Vector2.ZERO
var _swings := Vector2.ZERO


func _ready() -> void:
	if hitch_pin != null:
		_pin_at = hitch_pin.position.y
	if lamp != null and lamp_at != null:
		lamp.position = (global_transform.affine_inverse() * lamp_at.global_transform).origin
	if dash_lamp != null and dash_lamp_at != null:
		dash_lamp.position = (global_transform.affine_inverse() * dash_lamp_at.global_transform).origin
	light(false)


func light(on: bool) -> void:
	super(on)
	if lamp != null:
		lamp.visible = on
	if dash_lamp != null:
		dash_lamp.visible = on


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	var truck := ride as Truck
	if steering_wheel != null:
		steering_wheel.rotation.z = -ride.wheels.steer * WHEEL_TURNS
	if speed_needle != null:
		speed_needle.rotation_degrees.z = -NEEDLE_TURNS * clampf(absf(ride.forward_speed()) / truck.tuning.top_speed, 0.0, 1.0)
	if gas_from.is_valid():
		gas = gas_from.call()
	if gas_needle != null:
		gas_needle.rotation_degrees.z = move_toward(gas_needle.rotation_degrees.z, -gas_turns * clampf(gas, 0.0, 1.0), 60.0 * delta)
	if handbrake != null:
		handbrake.rotation_degrees.x = move_toward(handbrake.rotation_degrees.x, HANDBRAKE_PULLED if truck.handbrake_is_pulled else 0.0, 200.0 * delta)
	if hitch_pin != null:
		hitch_pin.position.y = move_toward(hitch_pin.position.y, _pin_at + (0.0 if truck.trailer != null else PIN_LIFTS), delta)
	if hooter != null:
		hooter.scale = hooter.scale.move_toward(Vector3.ONE * (HOOTER_SQUEEZED if truck.horn_is_on else 1.0), 6.0 * delta)
	if not dangles.is_empty() or not hangs.is_empty():
		_dangle(ride.felt, minf(delta, 0.05))


func _dangle(felt: Vector3, delta: float) -> void:
	var to := (Vector2(-felt.z, felt.x) * DANGLES).limit_length(DANGLES_MOST)
	_swings += ((to - _hangs) * DANGLES_AT * DANGLES_AT - _swings * 2.0 * DANGLES_CALM) * delta
	_hangs += _swings * delta
	for one: Node3D in dangles:
		var way := 1.0 if one.position.y > 2.0 else -0.4
		one.rotation = Vector3(_hangs.x * way, one.rotation.y, _hangs.y * way)
	for one: Node3D in hangs:
		one.rotation = Vector3(_hangs.x * 1.6, one.rotation.y, _hangs.y * 1.6)


## A stumble of the engine shakes all of it too.
func rattled(ride: Ride, delta: float) -> Transform3D:
	if (ride as Truck).stumbles:
		_rattle = maxf(_rattle, STUMBLE_SHAKES)
	return super(ride, delta)
