class_name HandsHeavy
extends RefCounted
## Something too heavy for one: physics moves it, and only the host pulls. One alone drags it over the floor, and it comes
## round as he turns; two lift it between them, each at his own end, and pull each other along. It comes down when one lets
## go, and flies only if both throw within a moment.
## Everything is reckoned from what the thing stands on, so one may stand on the truck and the other on the ground.

var thing: Thing = null

var _hands: Hands
var _tuning := Hands.TUNING
var _drag_at := 0.0                 ## how far in front of him it is
var _drag_turn := 0.0               ## and how it stood to him when he took hold
var _palms: Array[HoldPose.Palm] = []      ## where his hands are, seen from it
var _age := 0.0
var _lost := 0.0
var _heave := Vector3.ZERO          ## host: he threw his end; the other has a moment to do the same
var _heave_left := 0.0


func _init(hands: Hands) -> void:
	_hands = hands


func take(what: Thing) -> void:
	if thing != null and is_instance_valid(thing):
		thing.holders.erase(_hands)
		if Net.is_host() and thing.solid.is_inside_tree():
			thing.solid.angular_velocity *= 0.3
	thing = what
	_palms.clear()
	_lost = 0.0
	_heave = Vector3.ZERO
	if what == null:
		return
	what.holders.append(_hands)
	what.leave_socket()
	what.stir()
	var off := _middle() - _feet()
	off.y = 0.0
	var close := HoldPose.reach_to(what.solid, _at().basis, off) + _hands.player.tuning.radius + 0.12
	_drag_at = clampf(off.length(), close, close + 0.25)
	_drag_turn = _at().basis.get_euler().y - _yaw()
	_take_hold()


func is_lifted() -> bool:
	return thing != null and thing.holders.size() > 1


func pace() -> float:
	if thing == null:
		return 1.0
	return _tuning.lift_slow if is_lifted() else _tuning.drag_slow * _ease()


## Where his palm is on it, as drawn; null: nowhere.
func palm(side: int) -> HoldPose.Palm:
	return _palms[side].seen_from(thing.look.global_transform.orthonormalized()) if _palms.size() == 2 else null


# --- Seen from what it stands on -------------------------------------------------------------------------------------------------

func _at() -> Transform3D:
	return thing.in_frame()


func _middle() -> Vector3:
	return _at() * HoldPose.box(thing.solid).get_center()


func _into() -> Transform3D:
	return thing.frame().affine_inverse()


func _feet_of(player: Player) -> Vector3:
	return _into() * player.place().origin


func _feet() -> Vector3:
	return _feet_of(_hands.player)


func _facing_of(player: Player) -> Vector3:
	var way := _into().basis * player.frame().basis * (Basis(Vector3.UP, player.yaw) * Vector3.FORWARD)
	return Vector3(way.x, 0.0, way.z).normalized()


func _yaw() -> float:
	var way := _facing_of(_hands.player)
	return atan2(-way.x, -way.z)


# --- Every step ---------------------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	if thing == null:
		return
	_age += delta
	if _palms.is_empty() or _age > 0.4 and _is_out_of_hand():
		_take_hold()
	if _hands.player.local != null and is_lifted():
		_mind_the_other(delta)
	if not Net.is_host():
		return
	_heave_left -= delta
	if _heave != Vector3.ZERO and _heave_left <= 0.0 or _is_lost(delta):       # (he threw, and nobody the other end)
		Net.tell_all(_hands, &"has_heavy", [null])
		return
	if thing.holders[0] != _hands:          # (one of them does the pulling, for both)
		return
	thing.solid.sleeping = false
	if is_lifted():
		_lift(delta)
	else:
		_drag(delta)


func _take_hold() -> void:
	_age = 0.0
	var found := HoldPose.palms_on_big(thing.solid, _at(), _feet(), _facing_of(_hands.player), is_lifted())
	if not found.is_empty():
		_palms = found


func _is_out_of_hand() -> bool:
	var left := _at() * _palms[0].at - _feet()
	var right := _at() * _palms[1].at - _feet()
	left.y = 0.0
	right.y = 0.0
	return (left + right).normalized().dot(_facing_of(_hands.player)) < 0.6 or maxf(left.length(), right.length()) > 1.15


func _is_lost(delta: float) -> bool:
	var off := _middle() - _feet()
	var gap := Vector2(off.x, off.z).length() - HoldPose.reach_to(thing.solid, _at().basis, off)
	var behind := Vector3(off.x, 0.0, off.z).normalized().dot(_facing_of(_hands.player)) < -0.3
	_lost = _lost + delta if gap > _tuning.slips_at or absf(off.y) > 2.2 or behind else 0.0
	return _lost > _tuning.slips_after


## How easily it comes along (1: as something of drag_mass does).
func _ease() -> float:
	return clampf(sqrt(_tuning.drag_mass / (thing.def.mass * lerpf(0.4, 1.0, clampf(thing.def.friction / 0.6, 0.0, 1.0)))), 0.45, 1.5)


func _follow(delta: float) -> float:
	return 1.0 - pow(0.65, delta * 60.0)


func _drag(delta: float) -> void:
	var body := thing.solid
	var to := _feet() + _facing_of(_hands.player) * _drag_at - _middle()
	to.y = 0.0
	var his := _hands.player.velocity
	his.y = 0.0
	var want := (to * _tuning.stiffness * 0.6).limit_length(maxf(_tuning.drag_speed * _ease(), his.length() * 1.3 + 0.3))     # (it keeps up with him, however it rubs on the ground)
	var much := _follow(delta)
	body.linear_velocity = Vector3(lerpf(body.linear_velocity.x, want.x, much), body.linear_velocity.y, lerpf(body.linear_velocity.z, want.z, much))
	var turn := clampf(angle_difference(_at().basis.get_euler().y, _yaw() + _drag_turn) * 5.0, -1.0, 1.0) * _tuning.drag_spin
	var steady := pow(0.7, delta * 60.0)        # (he steadies it: it doesn't fall over)
	var tipped := _top().cross(Vector3.UP) * 6.0
	body.angular_velocity = Vector3(lerpf(tipped.x, body.angular_velocity.x, steady), lerpf(body.angular_velocity.y, turn, much), lerpf(tipped.z, body.angular_velocity.z, steady))


## Whichever side of it is up, as it lies.
func _top() -> Vector3:
	var own := _at().basis.inverse() * Vector3.UP
	var axis := own.abs().max_axis_index()
	return _at().basis[axis] * signf(own[axis])


# --- Two of them --------------------------------------------------------------------------------------------------------------------------

func _lift(delta: float) -> void:
	var body := thing.solid
	var to := _between()
	var speed := Vector3.ZERO
	for one: Hands in thing.holders:
		var player := one.player
		speed += _into().basis * (player.true_velocity() - (thing.ride.velocity_at(player.place().origin) if thing.ride != null else Vector3.ZERO)) * 0.5
	var much := _follow(delta)
	var pull := _tuning.stiffness / (1.0 + thing.def.mass * 0.004)
	var want := ((to.origin - _at().origin) * pull).limit_length(_tuning.most_speed) + Vector3(speed.x, 0.0, speed.z)
	body.linear_velocity = body.linear_velocity.lerp(want, much)
	var off := (to.basis.get_rotation_quaternion() * _at().basis.get_rotation_quaternion().inverse()).normalized()
	off = off if off.w >= 0.0 else -off
	var spin := off.get_axis() * off.get_angle() if off.get_angle() > 0.001 else Vector3.ZERO
	body.angular_velocity = body.angular_velocity.lerp((spin * pull).limit_length(_tuning.most_spin), much)


## It hangs between them, one side of it to each, and tips when one stands higher.
func _between() -> Transform3D:
	var one := _feet_of(thing.holders[0].player)
	var two := _feet_of(thing.holders[1].player)
	var ahead := _facing_of(thing.holders[0].player) + _facing_of(thing.holders[1].player)
	var line := two - one
	if Vector2(line.x, line.z).length() < 0.3:
		line = ahead.cross(Vector3.UP) if ahead.length() > 0.1 else Vector3.RIGHT
	var box := HoldPose.box(thing.solid)
	var way := line.normalized()
	way.y = clampf(way.y, -0.5, 0.5)
	way = way.normalized()
	var own := _at().basis.inverse() * way
	var top := _top()
	var axis := Vector3(own.x, own.y, own.z).abs().max_axis_index()      # (what runs from one to the other does so already)
	var up_axis := (_at().basis.inverse() * top).abs().max_axis_index()
	if up_axis == axis:
		up_axis = Vector3.AXIS_Y if axis != Vector3.AXIS_Y else Vector3.AXIS_X
	var columns := Basis.IDENTITY
	columns[axis] = way * signf(own[axis])
	var up := (Vector3.UP - way * way.y).normalized()
	columns[up_axis] = up * (signf(_at().basis[up_axis].y) if absf(_at().basis[up_axis].y) > 0.1 else 1.0)
	var third := 3 - axis - up_axis
	columns[third] = columns[(third + 1) % 3].cross(columns[(third + 2) % 3])
	var middle := (one + two) * 0.5
	var beside := smoothstep(-0.2, 0.6, (one - _middle()).slide(Vector3.UP).normalized().dot((two - _middle()).slide(Vector3.UP).normalized()))
	if beside > 0.0 and ahead.length() > 0.1:      # (side by side they carry it before them)
		middle += ahead.normalized() * (HoldPose.reach_to(thing.solid, _at().basis, ahead) + _hands.player.tuning.radius + 0.3) * beside
	middle.y += _tuning.lift_height + box.size[up_axis] * 0.5 - 0.08 * minf(thing.holders[0].wind, thing.holders[1].wind)
	return Transform3D(columns, middle - columns * box.get_center())


## Whoever carries with a friend goes where the thing goes: pulled along when it leaves, pushed when it comes at him.
func _mind_the_other(delta: float) -> void:
	var player := _hands.player
	var gap := _feet() - _middle()
	gap.y = 0.0
	if gap.length() < 0.05 or not player.on_floor:
		return
	var off := HoldPose.reach_to(thing.solid, _at().basis, gap) + player.tuning.radius + 0.28 - gap.length()
	var much := maxf(0.0, absf(off) - _tuning.end_slack) * signf(off)
	var push := thing.frame().basis * gap.normalized() * clampf(much * _tuning.end_pull, -30.0, 30.0) * delta
	player.velocity += player.frame().basis.inverse() * push


## Host. way: seen from what he stands on.
func heave(way: Vector3) -> void:
	if thing == null:
		return
	if not is_lifted():
		Net.tell_all(_hands, &"has_heavy", [null])
		return
	_heave = _into().basis * _hands.player.frame().basis * way
	_heave_left = _tuning.heave_seconds
	var all := Vector3.ZERO
	for one: Hands in thing.holders:
		if one.heavy._heave == Vector3.ZERO:
			return
		all += one.heavy._heave
	var flies := thing
	for one: Hands in flies.holders.duplicate():
		Net.tell_all(one, &"has_heavy", [null])
		Net.tell_all(one, &"swung", [HandsMotion.Move.FLING, HandsMotion.BOTH, Hands.RIGHT])
	flies.fly(all, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), _hands.player)
