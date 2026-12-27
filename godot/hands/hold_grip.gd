class_name HoldGrip
## How one thing sits in the hands of whoever holds it alone: where it is before his eyes, and where his palms go. It is
## fixed to his view, so it never swings his arms about. Worked out once from the shape of the thing:
##   by its handle:  something thin enough to close a hand round (a bottle, a jar of pills): one fist, upright
##   hanging:        a handle on top of something (a can): one hand over it
##   on his palm:    small, but too thick for a fist (a rock)
##   a lance:        long and thin (a shovel, a plank): both hands, one behind the other
##   between hands:  everything else, low enough to see over
## A ThingDef says it better where the shape misleads: hold_hands, hold_at, hold_up, hold_hangs.
## In view: x to his right, y up, z towards him. side: 1 the right hand, -1 the left; both hands: 1.

const THIN := 0.13                  ## metres across: a hand still goes round it
const SHORT := 0.08                 ## and it has to be at least this long
const LONG := 1.0                   ## longer than this it is a lance, or for two hands
const SLIM := 0.45                  ## a lance is no wider than this
const WIDE := 0.26                  ## half as wide as this: his palms go over its near edge, where he sees them, not on its sides

const FIST_AT := Vector3(0.23, -0.235, -0.52)
const FIST_LEAN := Vector3(-0.30, 0.10, 0.10)    ## radians: the top of it leans away from him, and in
const HANG_AT := Vector3(0.27, -0.26, -0.50)
const LIGHT := 3.0                   ## kilos: what hangs from his hand and weighs less he holds up, to see it
const CUP_AT := Vector3(0.24, -0.24, -0.54)
const CUP_LOW := 0.035               ## metres from there down to his palm
const TINY := 0.04                  ## on an open palm lies what is smaller than this: a pill
const OPEN := 0.24
const BROAD := 0.17                 ## too wide for his fingers to come up round it
const LANCE_AT := Vector3(0.11, -0.30, -0.19)
const NEAREST := 0.39               ## metres from his eyes to the near side of it
const TOP := 0.22                   ## its top is at least so far under his eyes
const TOP_WIDE := 0.30              ## and that of something wide: he looks over it at the road
const EDGE := 0.05                  ## metres its near edge may be from the box round it, to hold it there
const LOWEST := 0.62                ## and its middle no farther
const PALMS_LOW := 0.40             ## and his palms about so far, if it reaches down there

var lance := false                  ## long and thin, in both hands
var one := false                    ## only one hand has it
var on := Transform3D.IDENTITY      ## the thing, in view
var thick := -1.0                   ## metres across what his fingers go round. Below 0: his hands lie flat against it
var far := 0.0                      ## metres before his eyes it reaches

var _left: HoldPose.Palm = null     ## seen from the thing
var _right: HoldPose.Palm = null
var _side := 1.0
var _top := Vector3.ZERO            ## of the thing, seen from it: what comes to his mouth


static func of(thing: Thing, side: float) -> HoldGrip:
	var key := &"grip_left" if side < 0.0 else &"grip_right"
	if not thing.solid.has_meta(key):
		thing.solid.set_meta(key, HoldGrip.new(thing, side))
	return thing.solid.get_meta(key) as HoldGrip


func _init(thing: Thing, side: float) -> void:
	var body := thing.solid
	var all := HoldPose.box(body)
	_side = side
	_top = Vector3(all.get_center().x, all.end.y, all.get_center().z)
	one = thing.def.is_small()
	if one:
		var handle := _handle(thing.def, body)
		if handle.is_empty() or thing.def.hold_on_palm:
			_cup(body, -0.42 if thing.def.hold_on_palm else 0.3)       # (what is written on it faces him)
		elif handle["hangs"]:
			_hang(handle, Vector3(0.0, 0.11, 0.04) if thing.def.mass < LIGHT else Vector3.ZERO)
		else:
			_fist(body, handle)
	elif _is_lance(body):
		_lance(body)
	else:
		_between(body)
	for i in 8:
		far = maxf(far, -(on * all.get_endpoint(i)).z)


## His palm on it, seen from the thing. Null: that hand has nothing to do with it.
func palm(side: float) -> HoldPose.Palm:
	return _left if side < 0.0 else _right


## Metres across, for a hand that reaches out for it.
func across() -> float:
	return clampf(thick, 0.03, THIN) if thick < OPEN else 0.03


## Where it is in view. All from 0 to 1 but swung (-1 drawn back, 1 all the way through): he has wound up, has it at his
## mouth, pours it out, swings it.
func drawn(wind: float, sip := 0.0, tips := 0.0, swung := 0.0) -> Transform3D:
	var out := on
	if wind > 0.0:
		var much := smoothstep(0.0, 1.0, wind)
		if one:
			var fist := on * palm(_side).at
			out = Transform3D(Basis.IDENTITY, fist + Vector3(0.05 * _side, 0.16, 0.16) * much) * Transform3D(Basis(Vector3.RIGHT, 0.75 * much), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -fist) * on
		elif lance:
			out = on.translated(Vector3(0.0, 0.14, 0.32) * much)
		else:
			out = Transform3D(Basis(Vector3.RIGHT, 0.22 * much), Vector3(0.0, 0.17, 0.09) * much) * on
	if swung != 0.0:
		var about := Vector3(0.10, -0.30, 0.05)
		var turn := Basis(Vector3.UP, 0.95 * minf(swung, 0.0) + 1.15 * maxf(swung, 0.0)) * Basis(Vector3.FORWARD, 0.35 * swung)
		out = Transform3D(Basis.IDENTITY, about + Vector3(0.0, 0.10, -0.12) * maxf(swung, 0.0)) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -about) * out
	if sip > 0.0:
		var up := (out.basis * Vector3.UP).normalized()
		var to_mouth := Basis(Quaternion(up, Vector3(-0.05 * _side, 0.25, 1.0).normalized()))
		var turned := to_mouth * out.basis
		out = out.interpolate_with(Transform3D(turned, Vector3(0.02 * _side, -0.135, -0.20) - turned * _top), smoothstep(0.0, 1.0, sip))
	if tips > 0.0:
		var hold := out * (palm(_side).at if one else (_left.at + _right.at) * 0.5)
		out = Transform3D(Basis.IDENTITY, hold + Vector3(-0.08 * _side, 0.02, -0.10) * tips) * Transform3D(Basis(Vector3.RIGHT, -1.95 * tips), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -hold) * out
	return out


# --- Which part of it a hand goes round ----------------------------------------------------------------------------------

## {at, up, thick (metres, from its middle to its skin), ahead, hangs}, seen from the thing. Empty: there is none.
static func _handle(def: ThingDef, body: RigidBody3D) -> Dictionary:
	if def.hold_hands == 1:
		var said := def.hold_up.normalized()
		var thick := 0.0
		while thick < 0.08 and HoldPose.gap(body, def.hold_at + _across(said) * thick) < 0.0:
			thick += 0.004
		return {"at": def.hold_at, "up": said, "thick": minf(thick, 0.03) if def.hold_hangs else thick, "ahead": _ahead(body, def.hold_at, said, false), "hangs": def.hold_hangs}
	var best := {}
	var longest := 0.0
	var all := HoldPose.box(body)
	var parts := body.get_meta(&"hold_parts") as Array
	for part: Array in parts:
		var size := (part[1] as AABB).size
		var axis := Vector3.AXIS_Y if part[4] is CylinderShape3D else size.max_axis_index()
		var thick := maxf(size[(axis + 1) % 3], size[(axis + 2) % 3])
		if part[4] is SphereShape3D or size[axis] < SHORT or thick > THIN or size[axis] <= longest:
			continue
		var place := part[0] as Transform3D
		var up := place.basis[axis].normalized()
		var at := place * (part[1] as AABB).get_center()
		longest = size[axis]
		var along := (all.get_center() - at).dot(up)
		if absf(up.y) > 0.8:                # (upright it stays upright; what lies is held at the end away from its head)
			up *= signf(up.y)
			along = 0.0
		elif along < -0.01:
			up = -up
			along = -along
		if along > 0.015 or (parts.size() == 1 and longest > 0.3):
			at -= up * maxf(0.0, longest * 0.5 - 0.085)
		best = {"at": at, "up": up, "thick": minf(size[(axis + 1) % 3], size[(axis + 2) % 3]) * 0.5, "ahead": _ahead(body, at, up, parts.size() == 1), "hangs": false}
	return best


static func _across(up: Vector3) -> Vector3:
	return up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()


## What points away from him: the head of a hammer. Something flat turns its face to him.
static func _ahead(body: RigidBody3D, at: Vector3, up: Vector3, single: bool) -> Vector3:
	var all := HoldPose.box(body)
	var off := all.get_center() - at
	off -= up * off.dot(up)
	if off.length() > 0.02:
		return off.normalized()
	if absf(up.y) > 0.8:
		return Vector3.FORWARD          # (its front to him, like everything)
	var best := Vector3.ZERO
	var least := INF
	var most := 0.0
	var widest := Vector3.ZERO
	for axis in 3:
		var way := Vector3.ZERO
		way[axis] = 1.0
		if absf(way.dot(up)) > 0.5:
			continue
		if all.size[axis] < least:
			least = all.size[axis]
			best = way
		if all.size[axis] > most:
			most = all.size[axis]
			widest = way
	if single and least < most * 0.9:
		return -best * (1.0 if best.y > -0.5 else -1.0)
	return widest


static func _is_lance(body: RigidBody3D) -> bool:
	var size := HoldPose.box(body).size
	var longest := size.max_axis_index()
	return size[longest] > LONG and maxf(size[(longest + 1) % 3], size[(longest + 2) % 3]) < SLIM


# --- The ways to hold it -------------------------------------------------------------------------------------------------

func _mine(palm_in_view: HoldPose.Palm) -> void:
	var made := palm_in_view.seen_from(on.affine_inverse())
	if _side < 0.0:
		_left = made
	else:
		_right = made


func _sided(way: Vector3) -> Vector3:
	return Vector3(way.x * _side, way.y, way.z)


func _fist(body: RigidBody3D, handle: Dictionary) -> void:
	thick = (handle["thick"] as float) * 2.0
	var up := handle["up"] as Vector3
	var ahead := handle["ahead"] as Vector3
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var own := Basis(ahead.cross(up), up, -ahead)
	var turn := Basis.from_euler(Vector3(FIST_LEAN.x, FIST_LEAN.y * _side, FIST_LEAN.z * _side)) * own.inverse()
	var at := handle["at"] as Vector3
	var above := 0.0                # (what is long he holds a little lower)
	for i in 8:
		above = maxf(above, (HoldPose.box(body).get_endpoint(i) - at).dot(up))
	var fist := _sided(FIST_AT) + Vector3.DOWN * clampf((above - 0.2) * 0.35, 0.0, 0.07)
	on = Transform3D(turn, fist - turn * at)
	var back := _sided(Vector3(0.93, 0.10, 0.34)).normalized()
	_mine(HoldPose.Palm.new(fist + back * (handle["thick"] as float), _sided(Vector3(-0.36, 0.06, -0.93)), back, true))


func _hang(handle: Dictionary, held_up: Vector3) -> void:
	thick = (handle["thick"] as float) * 2.0
	var ahead := handle["up"] as Vector3
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var turn := Basis(-ahead.cross(Vector3.UP), Vector3.UP, -ahead).inverse()         # (the handle runs ahead, beside him)
	turn = turn if turn.determinant() > 0.0 else Basis(ahead.cross(Vector3.UP), Vector3.UP, -ahead).inverse()
	var hand := _sided(HANG_AT) + held_up
	on = Transform3D(turn, hand - turn * (handle["at"] as Vector3))
	var back := _sided(Vector3(0.45, 0.89, 0.05)).normalized()
	_mine(HoldPose.Palm.new(hand + back * (handle["thick"] as float), _sided(Vector3(-0.80, 0.30, -0.52)), back, true))


## Its weight on the palm, his thumb and fingers up round it.
func _cup(body: RigidBody3D, turned: float) -> void:
	var all := HoldPose.box(body)
	var turn := Basis(Vector3.UP, turned * _side)
	thick = minf(all.size.x, all.size.z)
	thick = OPEN if thick < TINY else thick
	var middle := _sided(CUP_AT) + Vector3.UP * maxf(0.0, all.size.y * 0.5 - CUP_LOW)       # (what is tall stands on his palm)
	on = Transform3D(turn, middle - turn * all.get_center())
	var back := _sided(Vector3(0.72, -0.66, 0.20) if thick < BROAD else Vector3(0.22, -0.95, 0.20)).normalized()     # (what is broad lies on his flat hand)
	var under := middle + back * 0.5 if thick < BROAD else middle + Vector3(0.0, -0.5, 0.02)
	var skin := on * HoldPose.skin(body, Transform3D.IDENTITY, on.affine_inverse() * under)
	_mine(HoldPose.Palm.new(skin, _sided(Vector3(-0.30, 0.12, -0.95)), back))


func _lance(body: RigidBody3D) -> void:
	lance = true
	var all := HoldPose.box(body)
	thick = maxf(0.045, minf(all.size.x, minf(all.size.y, all.size.z)))
	var turn := Basis.IDENTITY
	match all.size.max_axis_index():
		Vector3.AXIS_X: turn = Basis(Vector3.UP, PI * 0.5)
		Vector3.AXIS_Y: turn = Basis(Vector3.RIGHT, -PI * 0.5)
	turn = Basis.from_euler(Vector3(0.10, 0.16, 0.0)) * turn
	var half := all.size[all.size.max_axis_index()] * 0.5
	var way := Basis.from_euler(Vector3(0.10, 0.16, 0.0)) * Vector3.FORWARD
	on = Transform3D(turn, LANCE_AT + way * (half - 0.32) - turn * all.get_center())
	for side: float in [-1.0, 1.0]:
		var at := LANCE_AT + way * (0.05 if side > 0.0 else 0.27)
		var out := Vector3(side * 0.75, -0.62 if side < 0.0 else 0.62, 0.10)
		var made := HoldPose.Palm.new(on * HoldPose.skin(body, Transform3D.IDENTITY, on.affine_inverse() * (at + out * 0.2)), Vector3(-side * 0.5, 0.15, -0.85), out, true).seen_from(on.affine_inverse())
		if side < 0.0:
			_left = made
		else:
			_right = made


func _between(body: RigidBody3D) -> void:
	var all := HoldPose.box(body)
	var size := all.size
	var round_ := Basis(Vector3.UP, PI * 0.5) if size.z > size.x * 1.15 else Basis.IDENTITY
	var half := (round_ * size).abs() * 0.5
	var turn := Basis(Vector3.RIGHT, 0.10) * round_
	var edge := Vector3(half.x - 0.07, half.y, half.z - 0.03)
	var over := half.x > WIDE and HoldPose.gap(body, all.get_center() + round_.inverse() * edge) < EDGE
	var middle := Vector3(0.0, -(half.y + TOP_WIDE) if over else -minf(half.y + TOP, LOWEST), -(NEAREST + half.z))
	on = Transform3D(turn, middle - turn * all.get_center())
	var tilted := Transform3D(Basis(Vector3.RIGHT, 0.10), middle)
	var back := on.affine_inverse()
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * half.x, clampf(-PALMS_LOW - middle.y, -half.y * 0.6, maxf(half.y - 0.045, -half.y * 0.2)), half.z * 0.55)
		var fingers := Vector3(-side * 0.12, 0.20, -0.95)
		var out := Vector3(side, -0.20, 0.10)
		if over:                            # (a bale: by the twine)
			at = Vector3(side * minf(0.26, half.x - 0.07), half.y, half.z - (0.07 if half.x > 0.4 else 0.03))
			fingers = Vector3(-side * 0.15, -0.12, -1.0)
			out = Vector3(side * 0.12, 1.0, 0.0)
		var made := HoldPose.Palm.new(tilted * at, tilted.basis * fingers, tilted.basis * out)
		made.at = on * HoldPose.skin(body, Transform3D.IDENTITY, back * made.at)
		made = made.seen_from(back)
		if side < 0.0:
			_left = made
		else:
			_right = made
