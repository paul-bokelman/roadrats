class_name Ride
extends RigidBody3D
## Something that moves and is ridden: the truck, the trailer. Its origin is on the ground, +Z is its front, +X its left.
## All of it (deck, room, roof) is one level, still place for whoever rides on it: Deck. Whoever stands on another Ride
## changes to that one by himself: Traveller.
##
## A new one, or another shape of one, is a scene: the CollisionShape3Ds right under its root are what is solid (boxes and
## convex shapes), RideDoors among them open; wheel_middles, wheel_radius and deck_height say the rest; a "Look" is what
## is seen. One machine moves it (synced.is_mine()), the others follow.
## What anybody may ask, on every machine: velocity, turning, felt, velocity_at(), forward_speed(), shown_transform(), is_tipped().

signal crashed(speed: float)         ## it ran into something, or fell: metres a second lost at once. On every machine
signal tossed(speed: float)          ## on every machine: a bump or a landing kicked its deck up under whoever holds nothing: metres a second upwards

const CRASH_MOST := 40.0             ## metres a second that the host believes
const AROUND := 0.6                  ## metres round it, and over it, that open_air() looks at
const JUMPS := 0.1                   ## metres in one step beside the way it went: nothing drives like that, it was a gap in the news
const CRASH_LATE := 1.0              ## seconds that he may still tell of one after he has let go of the wheel
const TOUCHED := 0.3                 ## seconds that it is known where something last touched it

static var all: Array[Ride] = []

@export var number := 1              ## how the network calls it: 1 the truck, 2 the trailer. 0 is the world
@export var wheel_middles: Array[Vector3] = []
@export var wheel_radius := 0.46
@export var deck_height := 1.1       ## the top of its planks, above its origin

var velocity := Vector3.ZERO         ## of its origin
var turning := Vector3.ZERO          ## radians a second
var felt := Vector3.ZERO             ## what pushes riders about, in their own level world: braking, bends, slopes, bumps
var before := Transform3D.IDENTITY   ## one physics step ago
var now := Transform3D.IDENTITY      ## and in this one

var numbers: RideNumbers
var wheels: RideWheels
var deck := Deck.new()
var doors: Array[RideDoor] = []
var parts: RideParts                 ## what can come off it
var copies: Array[Array] = []        ## [a shape of it, that shape on a still copy]: Deck fills it in
var synced: Synced

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _news: Array = []
var _coasting := false               ## another machine has it now, and nothing has come from there yet
var _slip := Slip.new()
var _really := Transform3D.IDENTITY  ## on the other machines: without the slip
var _heard := false                  ## and whether anything has come yet
var _was_mine := true
var push := RidePush.new()
var _owner := 0                      ## who moves it, and who did until when (seconds)
var _owner_was := 0
var _owned_until := 0.0
var _crashed_at := -INF              ## host
var _righting := Righting.new()
var _blows: Blows
var _touched := Vector3.ZERO         ## where something last touched it, seen from it, and when (seconds)
var _touched_at := -INF
var tossed_step := -1                ## the physics step it last tossed in, and how fast
var tossed_speed := 0.0
var _rode := Vector3.ZERO            ## how fast the middle of its deck went, one step ago
var _air := AABB()                   ## open_air(), and the step it was looked at in
var _air_at := -1
var _air_shape := BoxShape3D.new()
var _air_looks := PhysicsShapeQueryParameters3D.new()

@onready var look: RideLook = $Look


## The Ride a body belongs to, itself or its still copy; or null.
static func of(hit: Object) -> Ride:
	if hit is Deck:
		return (hit as Deck).ride
	return hit as Ride


static func numbered(which: int) -> Ride:
	for one: Ride in all:
		if one.number == which:
			return one
	return null


func _enter_tree() -> void:
	if numbered(number) != null:
		push_error("Ride: %s and %s have the same number" % [name, numbered(number).name])
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


## Whoever extends it first sets numbers and wheels.
func _ready() -> void:
	_blows = Blows.new(numbers)
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	for child: Node in get_children():
		if child is RideDoor:
			doors.append(child as RideDoor)
	deck.name = "StillCopy"
	add_child(deck)
	deck.setup(self, self)
	for other: Ride in all:
		if other != self and other.deck.ride != null:
			_meet(other)
			other._meet(self)
	look.top_level = true
	look.light(false)
	synced = Synced.make()
	add_child(synced)
	add_child(_righting)
	_righting.setup(self)
	add_child(push)
	push.setup(self)
	parts = get_node_or_null(^"Parts") as RideParts
	if parts == null:
		parts = RideParts.new()
		parts.name = "Parts"
		add_child(parts)
	parts.setup(self)
	var drawn := look.find_children("rail_*", "Node3D", true, false)
	for child: Node in get_children():
		if child is RideRail and not drawn.is_empty():
			child.queue_free()              # (the model has rails of its own)
	for rail: Node3D in drawn:
		RideRail.around(rail, self)
	contact_monitor = true
	max_contacts_reported = 4
	_was_mine = synced.is_mine()
	freeze = not _was_mine
	_owner = synced.owned_by()
	now = global_transform
	before = now


## Its riders can walk over to the other: a copy of that one moves about beside their own.
func _meet(other: Ride) -> void:
	var copy := Deck.new()
	copy.name = "CopyOf" + other.name
	add_child(copy)
	copy.setup(other, self)
	deck.beside.append(copy)
	other.tree_exiting.connect(func() -> void:
		deck.beside.erase(copy)
		copy.queue_free())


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
	_really = at
	_slip.stop()
	_blows.forget()


## Its own machine: goes on from where it is at this speed.
func set_off(speed: Vector3) -> void:
	velocity = speed
	linear_velocity = speed
	_blows.forget()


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


## The room over its planks and a little round it, seen from its origin, if nothing of the world is in it in this step; or an
## empty box. Whatever lies in there needs not look for a low sign or a rock wall itself: one look does for all of them.
func open_air(delta: float) -> AABB:
	var step := Engine.get_physics_frames()
	if step == _air_at:
		return _air
	_air_at = step
	var room := deck.outline.grow(AROUND)
	room.size.y = room.end.y - deck_height + 0.1
	room.position.y = deck_height - 0.1
	_air_shape.size = room.size
	_air_looks.shape = _air_shape
	_air_looks.collision_mask = Layers.WORLD
	_air_looks.transform = global_transform.translated(velocity * delta) * Transform3D(Basis.IDENTITY, room.get_center())
	_air = room if get_world_3d().direct_space_state.intersect_shape(_air_looks, 1).is_empty() else AABB()
	return _air


## The copies of one of its shapes, on the still decks.
func copies_of(shape: CollisionShape3D) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for pair: Array in copies:
		if pair[0] == shape and is_instance_valid(pair[1]):
			out.append(pair[1])
	return out


## Host: a blow from outside (a steer, a whirlwind, a pump going up) of so many metres a second, there in the world. It
## counts like a crash at that place, and not twice when it also pushed the body hard enough to be one.
func knock(speed: float, at: Vector3) -> void:
	if _seconds() - _crashed_at < numbers.crash_wait:     # (the same blow already came as a crash: one blow, counted once)
		return
	_crashed_at = _seconds()
	parts.blow(speed, global_transform.affine_inverse() * at)
	Net.tell_all(self, &"crash", [clampf(speed, 0.0, CRASH_MOST)])


## How hard an engine turns its wheels, 0 to 1, on every machine. None: 0.
func works() -> float:
	return 0.0


func is_tipped() -> bool:
	return global_basis.y.y < cos(deg_to_rad(numbers.thrown_off_degrees))


# --- Moving ----------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if synced.owned_by() != _owner:
		_owner_was = _owner
		_owner = synced.owned_by()
		_owned_until = _seconds()
	if synced.is_mine() != _was_mine:
		_change_hands()
	if _was_mine:
		_lead(delta)
	else:
		_follow(delta)
	_toss()
	before = now
	now = global_transform


func _lead(delta: float) -> void:
	var was := velocity
	turning = angular_velocity
	velocity = linear_velocity + turning.cross(global_position - global_transform * center_of_mass)
	var rides := velocity_at(global_transform * Vector3(0.0, deck_height, deck.outline.position.z * 0.5))
	_feel((velocity - was) / delta, (rides - _rode) / delta, delta)
	_rode = rides
	_roll(delta)
	for jolt: Vector2i in wheels.jolts:
		Net.ask_host(parts, &"ask_jolted", [jolt.x, jolt.y * 0.001])
	_righting.step(delta)
	_touch()
	var lost := _blows.step(delta, velocity)
	if lost > 0.0:
		Net.ask_host(self, &"ask_crashed", [lost, _struck(was - velocity)])


## Where the world touches its body now (its wheels are no body).
func _touch() -> void:
	if get_contact_count() == 0:
		return
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	for i in state.get_contact_count():
		if state.get_contact_collider_object(i) is not Ride:
			_touched = global_transform.affine_inverse() * state.get_contact_collider_position(i)
			_touched_at = _seconds()
			return


## Where a blow that took this much speed off it struck it, seen from it: where it was touched, or else the side that it went
## towards (a fall: underneath, at the end that came down harder).
func _struck(lost: Vector3) -> Vector3:
	if _seconds() - _touched_at < TOUCHED:
		return _touched
	var way := (global_basis.inverse() * lost).normalized()
	var box := deck.outline
	return box.get_center() + way * box.size * 0.5


func ask_crashed(speed: float, at: Vector3) -> void:
	var time := _seconds()
	var had_it := Net.asking == _owner_was and time - _owned_until < CRASH_LATE
	if not (Net.asking == synced.owned_by() or had_it) or not is_finite(speed) or not at.is_finite():
		return
	if time - _crashed_at < numbers.crash_wait:        # (it changed hands meanwhile: both felt the same blow)
		return
	_crashed_at = time
	parts.blow(clampf(speed, 0.0, CRASH_MOST), at.clamp(deck.outline.position, deck.outline.end))
	Net.tell_all(self, &"crash", [clampf(speed, 0.0, CRASH_MOST)])


func _seconds() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func crash(speed: float) -> void:
	crashed.emit(speed)
	if speed >= numbers.crash_tosses_from:            # (a hard one throws whoever holds on to nothing, and the load)
		_throw(minf(speed * numbers.crash_tosses, numbers.tosses_most))


## What moves when people walk against the end of one of these: [] while nobody can push it. (RidePush)
func pushed_as() -> Array[Ride]:
	return []


## Engine, brakes, springs and tyres, on the machine that moves it.
func _roll(_delta: float) -> void:
	pass


## What a level deck doesn't show: that it speeds up or slows down, and that it stands on a slope. Up and down it is what
## the back of the deck does, where people ride: a bump kicks it up harder than the middle.
func _feel(speeding: Vector3, deck_speeding: Vector3, delta: float) -> void:
	var down := Vector3.DOWN * _gravity
	speeding.y = deck_speeding.y
	var feels := global_basis.inverse() * (down - speeding.limit_length(numbers.felt_most * 2.0)) - down
	felt = felt.lerp(feels.limit_length(numbers.felt_most), 1.0 - exp(-delta / numbers.felt_seconds))


## felt is true on every machine, so each sees for itself when the deck throws: it came up under them harder than
## tosses_from, and what holds on to nothing goes on upwards.
func _toss() -> void:
	if -felt.y > numbers.tosses_from and Engine.get_physics_frames() - tossed_step > numbers.tosses_wait * Engine.physics_ticks_per_second:
		_throw(minf(-felt.y * numbers.tosses, numbers.tosses_most))


## What holds on to nothing on it goes up at this speed, in this step (or the next, told between two).
func _throw(speed: float) -> void:
	tossed_step = Engine.get_physics_frames() + (0 if Engine.is_in_physics_frame() else 1)
	tossed_speed = speed
	tossed.emit(speed)


func _follow(delta: float) -> void:
	_slip.step(delta)
	if not _news.is_empty():
		var at := Transform3D(Basis(_news[1] as Quaternion), _news[0] as Vector3)
		if _coasting:
			_coasting = false
			_slip.begin(global_transform.translated(velocity * delta), at)
		elif _heard and _really.origin.distance_to(at.origin - velocity * delta) > JUMPS:
			_slip.begin(global_transform.translated(velocity * delta), at)
		_heard = true
		_really = at
		velocity = _news[2]
		turning = _news[3]
		felt = _news[4]
		wheels.steer = _news[5]
		_news = []
	elif _coasting:
		_really.origin += velocity * delta
	global_transform = _slip.on(_really)
	wheels.feel(delta)


## Whoever has it now goes on from where it is seen here.
func _change_hands() -> void:
	_was_mine = synced.is_mine()
	var hit := _blows.cut_short()
	if hit > 0.0 and not _was_mine:
		Net.ask_host(self, &"ask_crashed", [hit, _struck(global_basis.z)])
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
	look.global_transform = shown_transform() * look.rattled(self, delta)
	look.show_parts(self, delta)


# --- On the other machines ----------------------------------------------------------------------------------------------

func net_state() -> Array:
	return [global_position, global_basis.get_rotation_quaternion(), velocity, turning, felt, wheels.steer]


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
