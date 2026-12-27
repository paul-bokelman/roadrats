class_name TigerBody
extends Node3D
## The tiger as it is seen, on every machine. Whoever drives it says plain things (where it is, how fast it goes, what it
## watches, what it is doing); how it moves is worked out here, in code, from those: no clips.
##
##   body.stand_on(frame)                               what it is on, as drawn: a Ride, the cage, the world
##   body.pose(place, velocity, turning, bend, delta)   every picture, seen from that
##
## The parts: TigerGait the feet, TigerHead the face and where it looks, TigerTail, TigerActs what it does.

const MODEL := preload("res://tiger/models/tiger.glb")
const CHEST_AT := 0.08              ## where its back bends: ahead of its origin,
const BACK := 0.3                   ## and again this far behind that
const MIDDLE := Vector3(0.0, 0.6, -0.1)
const LIES := 0.372                 ## how far down its trunk comes
const WRIST := Vector3(0.0, 0.125, -0.055)     ## from the ball of a fore paw
const ANKLE := Vector3(0.0, 0.065, -0.12)      ## from the ball of a hind paw
const HOCK := Vector3(0.0, 0.17, -0.06)        ## and up from there
const HEAD_MIDDLE := Vector3(0.0, 0.02, 0.1)       ## from the head bone
const HEAD_ROUND := 0.25
const PAW := 0.08                                 ## half as wide as it is
const RUMP := Vector3(0.0, 0.0, -0.42)            ## from the hips'
const NOSE := Vector3(0.0, -0.02, 0.37)

static var TUNING: TigerTuning = preload("res://tiger/tiger_tuning.tres")

# --- Set these when they change ---
var watches := Vector3.ZERO         ## where it looks, seen from what it stands on
var temper := 0.0                   ## 0 calm, 0.5 restless, 1 angry
var lies := false
var low := 0.0                      ## how much it slinks, 0 to 1
var curl := 0.0                     ## how much its tail keeps close to it, and to which side: + left (the cage is short)
var in_air := false
var room := Vector3.ZERO            ## half the room it is in, seen from what it stands on, and how high it is; zero: the open
var room_open := false              ## towards +Z

var bones: TigerBones
var gait: TigerGait
var head: TigerHead
var tail: TigerTail
var asks := TigerPose.new()
var lying := 0.0                    ## 0 up, 1 down

var _frame := Transform3D.IDENTITY
var _shown_low := 0.0
var _faces: Array[MeshInstance3D] = []
var _snarl := -1.0
var _time := randf() * 20.0
var _lean := Vector3.ZERO           ## what speeding up and turning do to it


func _init() -> void:
	name = "Look"
	top_level = true


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	for player: Node in model.find_children("*", "AnimationPlayer", true, false):
		player.free()
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var shown := part as MeshInstance3D
		shown.extra_cull_margin = 0.8
		if shown.find_blend_shape_by_name(&"Snarl") >= 0:
			_faces.append(shown)
	bones = TigerBones.new(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	gait = TigerGait.new(TUNING)
	head = TigerHead.new(self)
	tail = TigerTail.new(self)


## What it is on now, as drawn. Where it was seen doesn't change if that is another thing than before.
func stand_on(frame: Transform3D, changed := false) -> void:
	if changed:
		gait.change_floor(frame.affine_inverse() * _frame)
	_frame = frame


## act: what it does (Tiger.Act), for so many seconds already, towards its left (1) or right (-1).
func pose(place: Transform3D, velocity: Vector3, turning: float, bend: float, act: Tiger.Act, acted: float, side: float, delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	global_transform = _frame * place
	lying = move_toward(lying, 1.0 if lies else 0.0, delta / 0.75)
	_shown_low = lerpf(_shown_low, low, 1.0 - exp(-5.0 * delta))
	asks.clear()
	asks.ears = maxf(temper - 0.45, 0.0) * 1.1
	TigerActs.add(asks, act, acted, side, self)
	gait.room = Vector3(room.x - PAW, room.z - PAW, 9.0 if room_open else room.z - PAW) if room != Vector3.ZERO else room
	gait.step(place, Vector3.ZERO if in_air else velocity, turning, bend, lying, asks, delta)
	_carry(velocity, turning, bend, delta, place)
	head.step(delta)
	if room != Vector3.ZERO:
		_keep_in()
	for leg in 4:
		_stand_leg(leg)
	tail.step(turning, bend, delta)
	bones.write()
	if absf(asks.snarl - _snarl) > 0.004:
		_snarl = asks.snarl
		for part: MeshInstance3D in _faces:
			part.set_blend_shape_value(0, _snarl)


## A place seen from what it stands on, seen from it.
func from_floor(at: Vector3) -> Vector3:
	return global_transform.affine_inverse() * (_frame * at)


func down() -> float:
	return smoothstep(0.0, 1.0, lying)


# --- The trunk: chest, back and hips, bent where they meet ---------------------------------------------------------------------------------

func _carry(velocity: Vector3, turning: float, bend: float, delta: float, place: Transform3D) -> void:
	var down_now := down()
	var up := 1.0 - down_now
	var ahead := (place.basis.inverse() * velocity).z
	var before := _lean.y
	_lean.y = lerpf(_lean.y, ahead, 1.0 - exp(-8.0 * delta))
	_lean.x = lerpf(_lean.x, clampf((_lean.y - before) / maxf(delta, 0.001), -12.0, 12.0) * 0.014, 1.0 - exp(-10.0 * delta))
	_lean.z = lerpf(_lean.z, clampf(turning * ahead, -9.0, 9.0) * 0.03, 1.0 - exp(-6.0 * delta))
	var breath := sin(_time * lerpf(1.7, 3.4, temper)) * TUNING.breath
	var walk := gait.going * (1.0 - gait.run)
	var crouch := _shown_low * up

	var move := asks.move
	move.y += gait.bob() - TUNING.sinks * gait.going - crouch * 0.07 - LIES * down_now + breath * 0.4
	move.x += gait.side(false) * -0.012 + sin(_time * 0.7) * 0.004 * up
	var trunk := Quaternion.from_euler(Vector3(asks.pitch + gait.pitch() - _lean.x, 0.0, -asks.roll - _lean.z))
	var hunch := asks.hunch + gait.hunch() + breath
	var chest := trunk * Quaternion.from_euler(Vector3(asks.chest_pitch + hunch * 0.45 + crouch * 0.06, asks.chest_yaw + gait.side(true) * 0.05, -asks.chest_roll + gait.side(false) * 0.035))
	var spine := trunk * Quaternion(Vector3.UP, bend * 0.5 + asks.chest_yaw * 0.4)
	var hips := trunk * Quaternion.from_euler(Vector3(-hunch * 0.55 - crouch * 0.04, bend + asks.hips_yaw - gait.side(true) * 0.06, -asks.hips_roll - gait.side(true) * 0.06))
	var joint := MIDDLE + trunk * (bones.rest[TigerBones.CHEST] - MIDDLE) + move
	var back := joint - spine * bones.offset[TigerBones.CHEST]
	bones.turn[TigerBones.ROOT] = spine
	bones.shift[TigerBones.ROOT] = back - spine * bones.offset[TigerBones.SPINE]
	bones.place(TigerBones.ROOT)
	bones.turn[TigerBones.SPINE] = Quaternion.IDENTITY
	bones.place(TigerBones.SPINE)
	bones.face_to(TigerBones.CHEST, chest)
	bones.face_to(TigerBones.HIPS, hips)
	head.stalk = 0.34 * walk + 0.42 * crouch


## Its head, chest and hips stay inside the bars: whatever it does, it is pressed against them, not through them.
func _keep_in() -> void:
	var back := global_transform.basis.inverse() * _frame.basis
	for part: Array in [[TigerBones.HIPS, Vector3.ZERO, 0.2], [TigerBones.CHEST, Vector3.ZERO, 0.2], [TigerBones.HEAD, HEAD_MIDDLE, HEAD_ROUND], [TigerBones.HEAD, NOSE, 0.0]]:
		var bone := part[0] as int
		var radius := part[2] as float
		var at := _frame.affine_inverse() * (global_transform * (bones.at[bone] + bones.face[bone] * (part[1] as Vector3)))
		var most := Vector3(room.x - radius, room.y - radius, room.z - radius)
		var to := Vector3(clampf(at.x, -most.x, most.x), minf(at.y, most.y), clampf(at.z, -most.z, 9.0 if room_open else most.z))
		if to == at:
			continue
		var by := back * (to - at)
		bones.shift[TigerBones.ROOT] += by
		for moved: int in [TigerBones.ROOT, TigerBones.HIPS, TigerBones.SPINE, TigerBones.CHEST, TigerBones.NECK, TigerBones.HEAD]:
			bones.at[moved] += by
	_tuck_in()


## Its behind goes round where there is room.
func _tuck_in() -> void:
	var up := _frame.affine_inverse() * global_transform
	for i in 3:
		var hips := up * bones.at[TigerBones.HIPS]
		var rump := up * (bones.at[TigerBones.HIPS] + bones.face[TigerBones.HIPS] * RUMP)
		var over := Vector2(rump.x - clampf(rump.x, 0.2 - room.x, room.x - 0.2), rump.z - clampf(rump.z, 0.2 - room.z, 9.0 if room_open else room.z - 0.2))
		if over.length_squared() < 0.0001:
			return
		var off := Vector2(rump.x - hips.x, rump.z - hips.z)
		var turns := (off.x * over.y - off.y * over.x) / off.length_squared()
		bones.face_to(TigerBones.HIPS, Quaternion(Vector3.UP, clampf(turns * 1.3, -0.6, 0.6)) * bones.face[TigerBones.HIPS])


# --- Legs --------------------------------------------------------------------------------------------------------------------------------------

func _stand_leg(leg: int) -> void:
	var hind := leg >= TigerPose.Leg.HIND_L
	var upper: int = [TigerBones.UPARM_L, TigerBones.UPARM_R, TigerBones.THIGH_L, TigerBones.THIGH_R][leg]
	var on := asks.free[leg]
	var ball := gait.ball[leg].lerp(asks.paw[leg], on)
	if on > 0.0 and not hind:
		ball = _off_its_face(ball)
	var pitched := lerpf(gait.heel[leg], asks.toes[leg], on)
	var yaw := lerpf(wrapf(gait.facing[leg] - _heading(), -PI, PI), 0.0, on)
	var paw := Quaternion.from_euler(Vector3(pitched, yaw, 0.0))
	bones.shift[upper] = bones.offset[upper]
	if hind:
		var flat := down() * -1.15
		var shank := Quaternion.from_euler(Vector3(pitched * 0.55 + flat, yaw, 0.0))
		var ankle := ball + paw * ANKLE
		var hock := ankle + shank * HOCK
		bones.bend(upper, hock, Vector3(TigerGait.SIDES[leg] * (0.12 + 0.5 * down()), 0.15, 1.0), TUNING.stretches)
		bones.shift[upper + 2] = bones.face[upper + 1].inverse() * (hock - bones.at[upper + 1])
		bones.face_to(upper + 2, shank)
		bones.face_to(upper + 3, paw)
		return
	var blade := gait.blade(leg)
	bones.shift[upper] += bones.face[TigerBones.CHEST].inverse() * blade
	bones.bend(upper, ball + paw * WRIST, Vector3(TigerGait.SIDES[leg] * 0.12, 0.0, -1.0), TUNING.stretches)
	bones.face_to(upper + 2, paw)


## A paw it lifts goes round its own head, never through it.
func _off_its_face(ball: Vector3) -> Vector3:
	var middle := bones.at[TigerBones.HEAD] + bones.face[TigerBones.HEAD] * HEAD_MIDDLE
	var off := ball - middle
	var least := HEAD_ROUND + PAW
	return ball if off.length() >= least or off.is_zero_approx() else middle + off.normalized() * least


func _heading() -> float:
	return (_frame.affine_inverse() * global_transform).basis.get_euler().y
