class_name Traveller
extends Node3D
## Something that can be on a Ride (the truck, the trailer) or off it: a player, a loose box, later the cage. THIS NODE is
## where the thing really is, on every machine and wherever it rides: global_position, true_velocity(). Nobody needs to know
## more than that.
##
## Its body, the part that collides, is somewhere else while it rides: on a still copy of the Ride high above the world
## (Deck), where the floor never moves. So walking on it is walking on solid ground at any speed. Never ask the body where it
## is; in_frame() says where it is seen from the Ride.
##
## From Ride to Ride, onto one and off it is one and the same step, change_to(): whoever stands on something else than what he
## is measured from is measured from that, and whoever has nothing of any Ride near him any more is in the world.
##
## To make one: extend this, set `body` before super() in _ready(), give it _own_velocity() and _set_own_velocity(), and in
## _physics_process call begin_step(), move the body, end_step(delta). Draw what is seen of it at shown_transform().

const PRIORITY := 4                 ## after every Ride has moved, and their copies
const GOES_ON := 0.1                ## seconds that somebody walks on when nothing comes from his machine
const ABOVE := 3.0                  ## metres over the top of it: it was thrown off

var ride: Ride = null               ## what it rides on; null: nothing
var body: PhysicsBody3D
var is_mine := true                 ## this machine moves it; the others follow (follow())

var _before := Transform3D.IDENTITY ## in its frame, one step ago
var _now := Transform3D.IDENTITY    ## and now
var _slip := Slip.new()             ## on the other machines
var _known := false                 ## and whether anything has come from its own


func _ready() -> void:
	process_physics_priority = PRIORITY
	body.top_level = true
	put_at(global_transform)


# --- For everybody ------------------------------------------------------------------------------------------------------

func true_velocity() -> Vector3:
	return _velocity_at(global_position)


## Only its own machine: puts it in the world, moving this fast.
func put_at(at: Transform3D, velocity := Vector3.ZERO) -> void:
	ride = null
	_put(at, velocity)


## Only its own machine: puts it on a Ride. at: seen from its origin, so the planks are at y = deck_height.
func put_on(onto: Ride, at: Transform3D) -> void:
	ride = onto
	_put(at, Vector3.ZERO)


## Where it is, seen from what it rides on.
func in_frame() -> Transform3D:
	return _now


## What in_frame(), velocity and yaw are measured from: the Ride as it is now, or the world.
func frame() -> Transform3D:
	return ride.global_transform if ride != null else Transform3D.IDENTITY


## Where it really is at this very moment of a step, also before its own turn has come: what it rides on has moved already, and
## at 25 metres a second that is 20 cm. For whatever measures from one Traveller to another, or to a
## Ride. (global_position of a friend's may still be on its way there for a moment, as he is seen: Slip.)
func place() -> Transform3D:
	return _really()


## Where it is drawn in this frame, for what is drawn: smooth, and together with what it rides on.
func shown_transform() -> Transform3D:
	var at := _before.interpolate_with(_now, Engine.get_physics_interpolation_fraction())
	return _slip.on(at if ride == null else ride.shown_transform() * at)


# --- For whoever extends it ------------------------------------------------------------------------------------------------

func _own_velocity() -> Vector3:
	return Vector3.ZERO


func _set_own_velocity(_velocity: Vector3) -> void:
	pass


## People stand upright whatever they stand on: Player changes this.
func _settled(at: Transform3D) -> Transform3D:
	return at


## It is measured from something else now; by: how far that is turned from the last.
func _turned(_by: float) -> void:
	pass


func begin_step() -> void:
	_before = _now


func end_step(delta: float) -> void:
	_now = _body_at()
	_slip.step(delta)
	global_transform = _slip.on(_really())


## From what it rides on now to another Ride, or to the world (null). Neither where it is nor how fast it goes changes; only
## what it is measured from.
func change_to(onto: Ride) -> void:
	if onto == ride:
		return
	var old := frame()
	var at := old * _body_at()
	var speed := _velocity_at(at.origin)
	var was := _before if ride == null else ride.before * _before
	ride = onto
	if ride != null:
		speed = ride.global_basis.inverse() * (speed - ride.velocity_at(at.origin))
		at = ride.global_transform.affine_inverse() * at
		was = ride.before.affine_inverse() * was
	_before = _settled(was)
	_set_body(_settled(at))
	_set_own_velocity(speed)
	_turned(old.basis.get_euler().y - frame().basis.get_euler().y)


## Whether nothing of any Ride is near it any more: it is past the edge or under everything, or its Ride has tipped over.
## Over the gap to the next one it still rides, and lands there as solidly as here. margin: metres past the edge.
func has_left(margin: float) -> bool:
	if ride.is_tipped():
		return true
	var at := _body_at().origin
	var outline := ride.deck.outline
	if at.y < outline.position.y or at.y > outline.end.y + ABOVE:
		return true
	if ride.deck.holds(at, margin):
		return false
	for other: Deck in ride.deck.beside:
		if not other.ride.is_tipped() and other.holds(at, margin):
			return false
	return true


## On the other machines: its own says it is there.
func follow(on: int, at: Transform3D) -> void:
	var onto := Ride.numbered(on) if on != 0 else null
	if _known and onto != ride:
		var seen := _slip.on(_really())
		ride = onto
		_before = at
		_slip.begin(seen, _really_at(at))
	elif not _known:
		_known = true
		ride = onto
		_before = at
	_set_body(at)


func _really() -> Transform3D:
	return _really_at(_now)


func _really_at(at: Transform3D) -> Transform3D:
	return frame() * at


func _velocity_at(place: Vector3) -> Vector3:
	return _own_velocity() if ride == null else ride.velocity_at(place) + ride.global_basis * _own_velocity()


func _body_at() -> Transform3D:
	var at := body.global_transform
	if ride != null:
		at.origin -= Deck.origin_of(ride)
	return at


func _set_body(at: Transform3D) -> void:
	if ride != null:
		at.origin += Deck.origin_of(ride)
	body.global_transform = at


func _put(at: Transform3D, velocity: Vector3) -> void:
	_slip.stop()
	_set_body(_settled(at))
	_set_own_velocity(velocity)
	_now = _settled(at)
	_before = _now
	global_transform = _really()


# --- The network ---------------------------------------------------------------------------------------------------------------

## A state begins with the number of what it rides on (0: the world), and a place on one says nothing about the next: never glide
## from one to the other as they are.
func net_between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	if a[0] != b[0]:
		var from := Ride.numbered(a[0] as int)
		var to := Ride.numbered(b[0] as int)
		if amount >= 1.0 or from == null or to == null:
			return a if amount < 1.0 else b
		var out := a.duplicate()                # (from one to the next: he is on his way there, seen from the first)
		out[1] = (a[1] as Vector3).lerp(from.now.affine_inverse() * (to.now * (b[1] as Vector3)), amount)
		return out
	return StateBuffer.blend_plain(a, b, amount, Net.TUNING.snap_distance + (a[2] as Vector3).length() * seconds * 1.5)


## A packet is late: it goes on as it went, over the ground.
func net_after(last: Array, seconds: float) -> Array:
	var out := last.duplicate()
	out[1] = (last[1] as Vector3) + (last[2] as Vector3).slide(Vector3.UP) * minf(seconds, GOES_ON)
	return out
