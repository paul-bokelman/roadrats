class_name Truck
extends RigidBody3D
## The truck. Its origin is on the ground, in the middle; +Z is its front, so its left (the driver's) is +X.
## It is moved by the machine of whoever drives it (at once, for him), and by the host when nobody does; the others follow.
## Riders and loose things are Travellers: put one on it with traveller.put_on(truck, spot). Everything else about it that
## another system may want: here(), velocity_at(), forward_speed(), felt, shown_transform(), seats, deck_height.

const GROUP := &"the_truck"

@export var tuning: TruckTuning = preload("res://truck/truck_tuning.tres")
@export var wheel_middles: Array[Vector3] = [Vector3(0.94, 0.46, 2.33), Vector3(-0.94, 0.46, 2.33), Vector3(0.94, 0.46, -1.95), Vector3(-0.94, 0.46, -1.95)]
@export var wheel_radius := 0.46
@export var deck_height := 1.1       ## the top of its planks, above its origin

var velocity := Vector3.ZERO        ## of its origin, on every machine
var turning := Vector3.ZERO         ## radians a second, on every machine
var felt := Vector3.ZERO            ## what pushes riders about, in their own level world: braking, bends, slopes, bumps
var before := Transform3D.IDENTITY  ## one physics step ago
var now := Transform3D.IDENTITY     ## and in this one
var handbrake_on := false           ## left pulled: nobody drives it, and it stood still
var script_controls: TruckControls  ## tests and demos: these drive it instead of whoever sits in it

var drive: TruckDrive
var deck := Deck.new()
var synced: Synced

var _controls := TruckControls.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _news: Array = []
var _coasting := false              ## another machine has it now, and nothing has come from there yet
var _slip := Slip.new()
var _really := Transform3D.IDENTITY ## on the other machines: without the slip
var _was_mine := true

@onready var seats: TruckSeats = $Seats
@onready var look: TruckLook = $Look


## The one truck there is, or null.
static func here(node: Node) -> Truck:
	return node.get_tree().get_first_node_in_group(GROUP) as Truck


func _ready() -> void:
	add_to_group(GROUP)
	process_physics_priority = 1        # (after the network, before whoever rides on it)
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	drive = TruckDrive.new(self, wheel_middles, wheel_radius)
	deck.name = "Deck"
	add_child(deck)
	deck.setup(self)
	look.top_level = true
	synced = Synced.make()
	add_child(synced)
	seats.setup(self)
	_was_mine = synced.is_mine()
	freeze = not _was_mine
	now = global_transform
	before = now


## Puts it there, standing still.
func put_at(at: Transform3D) -> void:
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	velocity = Vector3.ZERO
	turning = Vector3.ZERO
	felt = Vector3.ZERO
	now = at
	before = now


# --- What others ask --------------------------------------------------------------------------------------------

## How fast a point of it goes (a place in the world, on or near it).
func velocity_at(place: Vector3) -> Vector3:
	return velocity + turning.cross(place - global_position)


## Metres a second; backwards is less than 0.
func forward_speed() -> float:
	return velocity.dot(global_basis.z)


## Where it is drawn in this frame: between its last two physics steps. Only for what is drawn.
func shown_transform() -> Transform3D:
	return before.interpolate_with(now, Engine.get_physics_interpolation_fraction())


func is_tipped() -> bool:
	return global_basis.y.y < cos(deg_to_rad(tuning.thrown_off_degrees))


# --- Moving ----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if synced.is_mine() != _was_mine:
		_change_hands()
	if _was_mine:
		_lead(delta)
	else:
		_follow(delta)
	before = now
	now = global_transform


func _lead(delta: float) -> void:
	var was := velocity
	turning = angular_velocity
	velocity = linear_velocity + turning.cross(global_position - global_transform * center_of_mass)
	_feel((velocity - was) / delta, delta)
	drive.step(delta, _who_drives())


func _who_drives() -> TruckControls:
	if script_controls != null:
		return script_controls
	_controls.clear()
	seats.fill_in(_controls)
	_controls.handbrake = _controls.handbrake or handbrake_on
	return _controls


## What a level deck doesn't show: that the truck speeds up or slows down, and that it stands on a slope.
func _feel(speeding: Vector3, delta: float) -> void:
	var down := Vector3.DOWN * _gravity
	var feels := global_basis.inverse() * (down - speeding.limit_length(tuning.felt_most * 2.0)) - down
	felt = felt.lerp(feels.limit_length(tuning.felt_most), 1.0 - exp(-delta / tuning.felt_seconds))


func _follow(delta: float) -> void:
	_slip.step(delta)
	if not _news.is_empty():
		var at := Transform3D(Basis(_news[1] as Quaternion), _news[0] as Vector3)
		if _coasting:
			_coasting = false
			_slip.begin(global_transform.translated(velocity * delta), at)
		_really = at
		velocity = _news[2]
		turning = _news[3]
		felt = _news[4]
		drive.steer = _news[5]
		_news = []
	elif _coasting:
		_really.origin += velocity * delta
	global_transform = _slip.on(_really)
	drive.feel(delta)


## Whoever has it now goes on from where it is seen here.
func _change_hands() -> void:
	_was_mine = synced.is_mine()
	_news = []
	_slip.stop()
	_really = global_transform
	_coasting = not _was_mine
	freeze = not _was_mine
	var a_step := velocity * get_physics_process_delta_time()
	if not _was_mine:
		_really.origin -= a_step        # (physics has just moved it, and so will _follow)
	else:
		global_position += a_step       # (nothing has)
		angular_velocity = turning
		linear_velocity = velocity + turning.cross(global_transform * center_of_mass - global_position)


func _process(delta: float) -> void:
	look.global_transform = shown_transform()
	look.show_wheels(drive, delta)


# --- On the other machines ----------------------------------------------------------------------------------------------

func net_state() -> Array:
	return [global_position, global_basis.get_rotation_quaternion(), velocity, turning, felt, drive.steer]


func net_apply(state: Array) -> void:
	_news = state


## Along a curve that has the right speed at both ends: straight lines between packets would jerk.
func net_between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	var from := a[0] as Vector3
	var to := b[0] as Vector3
	var fast := maxf((a[2] as Vector3).length(), (b[2] as Vector3).length())
	if from.distance_to(to) > Net.TUNING.snap_distance + fast * seconds * 1.5:
		return b
	var out: Array = StateBuffer.blend_plain(a, b, amount)
	out[0] = _curve(Vector3.ZERO, to - from, (a[2] as Vector3) * seconds, (b[2] as Vector3) * seconds, amount) + from
	var start := a[1] as Quaternion
	var turn := (b[1] as Quaternion) * start.inverse()
	turn = turn if turn.w >= 0.0 else -turn
	var turned := _curve(Vector3.ZERO, turn.get_axis() * turn.get_angle() if turn.get_angle() > 0.00001 else Vector3.ZERO,
			(a[3] as Vector3) * seconds, (b[3] as Vector3) * seconds, amount)
	out[1] = _by(turned) * start
	return out


## A packet is late: it goes on as it went.
func net_after(last: Array, seconds: float) -> Array:
	var out := last.duplicate()
	out[0] = (last[0] as Vector3) + (last[2] as Vector3) * seconds
	out[1] = _by((last[3] as Vector3) * seconds) * (last[1] as Quaternion)
	return out


static func _by(turn: Vector3) -> Quaternion:
	return Quaternion(turn.normalized(), turn.length()) if turn.length() > 0.00001 else Quaternion.IDENTITY


static func _curve(from: Vector3, to: Vector3, leaves: Vector3, arrives: Vector3, amount: float) -> Vector3:
	var two := amount * amount
	var three := two * amount
	return from * (2.0 * three - 3.0 * two + 1.0) + leaves * (three - 2.0 * two + amount) \
			+ to * (3.0 * two - 2.0 * three) + arrives * (three - two)
