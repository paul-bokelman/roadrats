class_name Traveller
extends Node3D
## Something that can be on the truck or off it: a player, a loose box, later the cage. THIS NODE is where the thing really
## is, on every machine and wherever it rides: global_position, true_velocity(). Nobody needs to know more than that.
##
## Its body, the part that collides, is somewhere else while it rides: on a still copy of the truck high above the world
## (Deck), where the floor never moves. So walking on the truck is walking on solid ground at any speed. Never ask the body
## where it is; in_frame() says where it is seen from the truck.
##
## To make one: extend this, set `body` before super() in _ready(), give it _own_velocity() and _set_own_velocity(), and in
## _physics_process call begin_step(), move the body, end_step(delta). Draw what is seen of it at shown_transform().

const PRIORITY := 2                 ## after the truck has moved
const BELOW := 0.4                  ## metres under the deck's planks: it has fallen off
const GOES_ON := 0.1                ## seconds that somebody walks on when nothing comes from his machine
const ABOVE := 6.0                  ## over the ground: it was thrown off

var truck: Truck = null             ## what it rides on; null: nothing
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
	return _own_velocity() if truck == null else truck.velocity_at(global_position) + truck.global_basis * _own_velocity()


## Only its own machine: puts it in the world, off the truck, moving this fast.
func put_at(at: Transform3D, velocity := Vector3.ZERO) -> void:
	truck = null
	_put(at, velocity)


## Only its own machine: puts it on the truck. at: seen from the truck's origin, so the planks are at y = deck_height.
func put_on(onto: Truck, at: Transform3D) -> void:
	truck = onto
	_put(at, Vector3.ZERO)


## Where it is, seen from what it rides on.
func in_frame() -> Transform3D:
	return _now


## Where it is drawn in this frame, for what is drawn: smooth, and together with the truck.
func shown_transform() -> Transform3D:
	var at := _before.interpolate_with(_now, Engine.get_physics_interpolation_fraction())
	return _slip.on(at if truck == null else truck.shown_transform() * at)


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


## Onto the truck where it is now, or off it. Neither where it is nor how fast it goes changes; only what it is measured from.
func change_to(onto: Truck) -> void:
	if onto == truck:
		return
	var whole := onto if onto != null else truck
	var place := _really_at(_body_at())
	var speed := true_velocity()
	if onto != null:
		speed = whole.global_basis.inverse() * (speed - whole.velocity_at(place.origin))
		place = whole.global_transform.affine_inverse() * place
		_before = _settled(whole.before.affine_inverse() * _before)
	else:
		_before = _settled(whole.before * _before)
	truck = onto
	_set_body(_settled(place))
	_set_own_velocity(speed)
	_turned(whole.global_rotation.y * (-1.0 if onto != null else 1.0))


## Whether it has left the truck: beside it or under its planks with nothing below its feet, or the truck has tipped over.
func has_left(half_width: float) -> bool:
	if truck.is_tipped():
		return true
	var at := _body_at().origin
	var outline := truck.deck.outline
	return at.y < truck.deck_height - BELOW or at.y > ABOVE \
			or at.x < outline.position.x - half_width or at.x > outline.end.x + half_width \
			or at.z < outline.position.z - half_width or at.z > outline.end.z + half_width


## On the other machines: its own says it is there.
func follow(on_truck: bool, at: Transform3D) -> void:
	var onto := Truck.here(self) if on_truck else null
	if _known and onto != truck:
		var seen := _slip.on(_really())
		truck = onto
		_before = at
		_slip.begin(seen, _really_at(at))
	elif not _known:
		_known = true
		truck = onto
		_before = at
	_set_body(at)


func _really() -> Transform3D:
	return _really_at(_now)


func _really_at(at: Transform3D) -> Transform3D:
	return at if truck == null else truck.global_transform * at


func _body_at() -> Transform3D:
	var at := body.global_transform
	if truck != null:
		at.origin -= Deck.ORIGIN
	return at


func _set_body(at: Transform3D) -> void:
	if truck != null:
		at.origin += Deck.ORIGIN
	body.global_transform = at


func _put(at: Transform3D, velocity: Vector3) -> void:
	_slip.stop()
	_set_body(_settled(at))
	_set_own_velocity(velocity)
	_now = _settled(at)
	_before = _now
	global_transform = _really()


# --- The network ---------------------------------------------------------------------------------------------------------------

## A state begins with whether it rides, and a position on the truck says nothing about the world: never glide between them.
func net_between(a: Array, b: Array, amount: float, seconds: float) -> Array:
	if a[0] != b[0]:
		return a if amount < 1.0 else b
	return StateBuffer.blend_plain(a, b, amount, Net.TUNING.snap_distance + (a[2] as Vector3).length() * seconds * 1.5)


## A packet is late: it goes on as it went, over the ground.
func net_after(last: Array, seconds: float) -> Array:
	var out := last.duplicate()
	out[1] = (last[1] as Vector3) + (last[2] as Vector3).slide(Vector3.UP) * minf(seconds, GOES_ON)
	return out
