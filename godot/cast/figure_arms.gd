class_name FigureArms
extends RefCounted
## His arms: they hang and swing loosely, or a hand is somewhere it was asked to be.

enum Busy { HANGS, RESTS, WHEEL, TOLD }

const SIDES := 2
const HANDS_AT := 0.35              ## radians over the middle of a steering wheel
const ON_WHEEL := 1.0               ## and this far they go with it
const LOWEST := 0.1                ## radians under the middle: from there on the rim slides through that hand, or it would be in his belly
const AROUND := 1.28                ## to a wheel his arms go round his belly: this much longer than straight there
const OWN_SEATED := 1.5             ## before his own eyes his body sits further back than his friends see it: his arms get this much longer
const WHEEL_THICK := 0.045           ## metres across the rim he grips
const MOUTH := Vector3(0.0, 0.93, -0.30)            ## between his lips, in the model
const BROOM_THICK := 0.035
const BROOM_APART := 0.17           ## from the middle of his grip to each hand
const SWING_AT: Array[Vector3] = [Vector3(0.26, 0.86, 0.02), Vector3(0.02, 0.84, -0.20), Vector3(-0.22, 0.70, -0.10)]       ## before his belly: drawn back, half way, through
const SWING_ALONG: Array[Vector3] = [Vector3(0.6, 0.75, 0.3), Vector3(0.1, 0.5, -0.9), Vector3(-0.75, -0.1, -0.65)]        ## and where the bristles are from there
const STRETCHES := 5.0              ## how fast an arm he hangs from gets longer, in arms a second
const SHAKES := 0.014               ## metres a hand that holds something shakes, with nothing left in him
const SHAKES_LOOSE := 0.09          ## radians an arm that hangs does
const HELD_OUT := 0.08               ## and what he holds out, if nobody says

var _figure: Figure
var _bones: FigureBones
var _tuning: FigureTuning
var _swing: Array[FigureSpring] = []
var _out: Array[FigureSpring] = []
var _elbow: Array[FigureSpring] = []
var _rest_out := 0.0                ## how far the arms are held out in the model
var _rest_out_low := 0.0
var _grip: Array[Quaternion] = []   ## the hand's own directions in the model: -Z along the fingers, +Y its back
var _palm: Array[Vector3] = []      ## from the wrist
var _wanted := PackedFloat32Array([0.0, 0.0])       ## 1: the hand is somewhere
var _amount := PackedFloat32Array([0.0, 0.0])
var _place: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _in_world: Array[bool] = [false, false]
var _hangs: Array[bool] = [false, false]            ## all of him hangs from that hand
var _stretch := PackedFloat32Array([Figure.TUNING.arm_stretch, Figure.TUNING.arm_stretch])      ## the longest that arm may get now
var _wheel := Transform3D.IDENTITY
var _wheel_radius := 0.0            ## 0: he holds none
var _wheel_side := -1               ## the only hand that holds it. -1: both
var _busy := PackedInt32Array([Busy.HANGS, Busy.HANGS])
var _was: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]      ## where the hand was when it got something else to do
var _drawn: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _moves := PackedFloat32Array([1.0, 1.0])        ## and how far it is on its way from there
var _time := randf() * 20.0
var fingers: FigureFingers


func _init(figure: Figure) -> void:
	_figure = figure
	_bones = figure.bones
	_tuning = Figure.TUNING
	for side in SIDES:
		var arm := side * FigureBones.ARM
		_swing.append(FigureSpring.new())
		_out.append(FigureSpring.new())
		_out[side].at = deg_to_rad(Figure.TUNING.arms_out)
		_elbow.append(FigureSpring.new())
		var along := _bones.offset[FigureBones.MIDDLE_TIP_L + arm].normalized()
		var palm := _bones.offset[FigureBones.PALM_L + arm]
		var faces := (palm - along * palm.dot(along)).normalized()
		_grip.append(Basis((-faces).cross(-along), -faces, -along).orthonormalized().get_rotation_quaternion())
		_palm.append(palm)
	var upper := _bones.offset[FigureBones.FORE_L]
	var lower := _bones.offset[FigureBones.HAND_L]
	_rest_out = atan2(absf(upper.x), -upper.y)
	_rest_out_low = atan2(absf(lower.x), -lower.y)
	fingers = FigureFingers.new(_bones, _grip)


func step(delta: float) -> void:
	_time += delta
	var chest := _bones.pose_of(FigureBones.CHEST)
	for side in SIDES:
		_hang(side, delta)
		_stretch[side] = move_toward(_stretch[side], _tuning.arm_hangs if _hangs[side] and _wanted[side] == 1.0 else _tuning.arm_stretch, STRETCHES * delta)
		var rests := _figure.gait.seat >= 0.0 and _wanted[side] == 0.0
		var steers := rests and _wheel_radius > 0.0 and (_wheel_side < 0 or _wheel_side == side)
		_change(side, Busy.WHEEL if steers else (Busy.RESTS if rests else (Busy.TOLD if _wanted[side] > 0.0 else Busy.HANGS)), delta)
		if steers:
			_hold_wheel(side)
		elif rests:
			_rest(side)
		_amount[side] = move_toward(_amount[side], 1.0 if rests else _wanted[side], delta / _tuning.hand_seconds)
		if _amount[side] > 0.0:
			_reach(side, chest, smoothstep(0.0, 1.0, _amount[side]))
		else:
			var arm := side * FigureBones.ARM
			_bones.shift[FigureBones.FORE_L + arm] = _bones.offset[FigureBones.FORE_L + arm]
			_bones.shift[FigureBones.HAND_L + arm] = _bones.offset[FigureBones.HAND_L + arm]
		fingers.step(side, -WHEEL_THICK if steers else 0.35 + 0.25 * _figure.gait.run * _figure.gait.going, delta)


# --- Asked for (Figure) ----------------------------------------------------------------------------------------------------------

func carry(width: float, height: float) -> void:
	for side in SIDES:
		var out := -1.0 if side == 0 else 1.0
		var back := Vector3(out * 0.45, -1.0, 0.0).normalized()
		var along := Vector3(-out * 0.3, 0.0, -1.0)
		_put(side, Vector3(out * width * 0.42, height - 0.03, -_tuning.belly - _tuning.carry_clear), along, back)
		fingers.shut(side, 0.25)


func hold_out(side: int, height: float) -> void:
	var out := -1.0 if side == 0 else 1.0
	if height < 0.0:
		height = _bones.rest[FigureBones.UPPER_L].y - 0.02
	_put(side, Vector3(out * 0.13, height, -_tuning.belly - 0.3), Vector3(-out * 0.25, 0.1, -1.0), Vector3(out, 0.25, 0.0))
	fingers.close_round(side, HELD_OUT)


## Seen from his head, so that it goes along as that tips back. His own eyes get to see it: there it stays before his face.
func to_mouth(side: int, thickness: float) -> void:
	var out := -1.0 if side == 0 else 1.0
	var head := _bones.pose_of(FigureBones.HEAD)
	var lips := head * (MOUTH - _bones.rest[FigureBones.HEAD]) + (Vector3(0.0, 0.0, -0.14) if _figure.gait.is_own else Vector3.ZERO)
	lips.y -= _figure.gait.rise
	if thickness > 0.0:
		_put(side, lips + Vector3(out * thickness * 0.5, 0.05, -0.15), Vector3(-out * 0.5, 0.25, -0.8), Vector3(out, 0.3, -0.2))
		fingers.close_round(side, thickness)
	else:
		var hand := Basis.looking_at(Vector3(-out * 0.75, 0.35, 0.55), Vector3(out * 0.3, 0.5, -0.8))
		_put(side, lips - hand * (Figure.PINCHES * Vector3(out, 1.0, 1.0)), -hand.z, hand.y)
		fingers.shape(side, HandPoses.Pose.RELAXED, HandPoses.Pose.PINCH, 1.0)


## In the skeleton's space: the middle of his grip, the bristles along -Y.
func hold_broom(ready: float, swing: float) -> Transform3D:
	var sweeps := sin(_time * 3.2)
	var middle := Vector3(0.03 + sweeps * 0.06, 0.74, -_tuning.belly - 0.14)
	var along := Vector3(-0.30 + sweeps * 0.28, -0.90, -0.30).normalized()
	var strikes := SWING_ALONG[1].normalized().slerp(SWING_ALONG[0 if swing < 0.0 else 2].normalized(), absf(swing))
	var there := SWING_AT[1].lerp(SWING_AT[0 if swing < 0.0 else 2], absf(swing))
	middle = middle.lerp(there + Vector3(0.0, 0.0, -_tuning.belly), ready)
	along = along.slerp(strikes, ready)
	for side in SIDES:
		var out := -1.0 if side == 0 else 1.0
		var back := Vector3(out, 0.45, 0.35)
		back = (back - along * back.dot(along)).normalized()
		var goes := back.cross(along)
		_put(side, middle - along * out * BROOM_APART + back * BROOM_THICK * 0.5, goes if goes.z < 0.0 else -goes, back)
		fingers.close_round(side, BROOM_THICK)
	middle.y += _figure.gait.rise
	return Transform3D(Basis(Quaternion(Vector3.DOWN, along)), middle)


func wipe(height: float) -> void:
	var at := Vector3(0.12 + 0.13 * cos(_time * 5.0), height + 0.03, -_tuning.belly - 0.20 + 0.06 * sin(_time * 5.0))
	_put(1, at, Vector3(-0.35, 0.0, -1.0), Vector3.UP)
	fingers.shape(1, HandPoses.Pose.RELAXED, HandPoses.Pose.FLAT, 1.0)


func reach(side: int, palm_at: Transform3D, hangs := false) -> void:
	_place[side] = palm_at
	_hangs[side] = hangs
	_in_world[side] = true
	_wanted[side] = 1.0


func drive(wheel: Transform3D, radius: float, only := -1) -> void:
	_wheel = wheel
	_wheel_radius = radius
	_wheel_side = only


func leave_wheel() -> void:
	_wheel_radius = 0.0


## -1: a passenger leans over to a wheel on his left; 1: on his right.
func leans_to() -> float:
	if _wheel_radius == 0.0 or _wheel_side < 0:
		return 0.0
	return -1.0 if _wheel_side == 0 else 1.0


func jolt(much: float) -> void:
	for side in SIDES:
		_out[side].speed += 5.0 * much
		_elbow[side].speed += 6.0 * much


## Whether that hand has been sent somewhere; or, with a place: to about there.
func is_told(side: int, there := Transform3D(Basis.IDENTITY, Vector3.INF)) -> bool:
	if _wanted[side] == 0.0 or not there.origin.is_finite():
		return _wanted[side] > 0.0
	return _in_world[side] and _place[side].origin.distance_to(there.origin) < 0.4


func let_go(which: int) -> void:
	for side in SIDES:
		if which < 0 or which == side:
			_wanted[side] = 0.0
			fingers.let_go(side)


## In the skeleton's space.
func palm(side: int) -> Transform3D:
	var hand := _bones.pose_of(FigureBones.HAND_L + side * FigureBones.ARM)
	return Transform3D(hand.basis * Basis(_grip[side]), hand * _palm_now(side))


## From the wrist: where what he holds touches his hand.
func _palm_now(side: int) -> Vector3:
	return _palm[side] + _grip[side] * Vector3(0.0, 0.0, -fingers.out[side])


## Sitting, with nothing to do: his belly leaves no room on his knees, so his hands lie beside him.
func _rest(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	_put(side, Vector3(out * (_tuning.girth.x + 0.1), _figure.gait.seat + 0.03, -0.1), Vector3(out * 0.35, -0.1, -1.0), Vector3.UP)
	_place[side].origin.y -= _figure.gait.rise
	_wanted[side] = 0.0


## At a quarter to three and a bit higher (higher still they would hide the gas gauge from him), and along with the wheel as it turns.
func _hold_wheel(side: int) -> void:
	var up := _figure.global_basis.y.normalized()
	var to_him := _wheel.basis.z.normalized()
	if to_him.dot(_figure.global_position + up * _figure.gait.hips_on_seat() - _wheel.origin) < 0.0:
		to_him = -to_him
	up = (up - to_him * up.dot(to_him)).normalized()
	var right := up.cross(to_him)
	var turned := clampf(atan2(-_wheel.basis.y.dot(right), _wheel.basis.y.dot(up)), -ON_WHEEL, ON_WHEEL)
	var angle := (PI - HANDS_AT if side == 0 else HANDS_AT) + turned
	angle = maxf(angle, -LOWEST) if side == 1 else minf(angle, PI + LOWEST)
	if _wheel_side >= 0:                    # (from beside it: where the rim is nearest to him)
		var near := _figure.global_position + _figure.global_basis.y * _figure.gait.hips_on_seat() * 1.6 - _wheel.origin
		angle = atan2(near.dot(up), near.dot(right)) + (0.35 if _wheel_side == 0 else -0.35) + turned * 0.6
	var out := right * cos(angle) + up * sin(angle)
	var back := (out * 0.6 + to_him * 0.8).normalized()
	_place[side] = Transform3D(Basis.looking_at(out * 0.8 - to_him * 0.6, back), _wheel.origin + out * _wheel_radius + back * WHEEL_THICK * 0.5)
	_in_world[side] = true
	_wanted[side] = 0.0


## Exactly there in the skeleton's space, however far his hips are up or down.
func put_at(side: int, at: Vector3, along: Vector3, back: Vector3) -> void:
	_put(side, at - Vector3(0.0, _figure.gait.rise, 0.0), along, back)


func _put(side: int, at: Vector3, along: Vector3, back: Vector3) -> void:
	_place[side] = Transform3D(Basis.looking_at(along, back), at)
	_in_world[side] = false
	_wanted[side] = 1.0


# --- How they move ------------------------------------------------------------------------------------------------------------------

func _hang(side: int, delta: float) -> void:
	var gait := _figure.gait
	var arm := side * FigureBones.ARM
	var mirror := 1.0 if side == 0 else -1.0
	var beat := -cos(TAU * gait.phase) * mirror * gait.going             # against the legs
	var wide := deg_to_rad(_tuning.arms_out)
	var ahead := beat * lerpf(_tuning.swing, _tuning.swing_fast, gait.run) + gait.run * gait.going * 0.25 + clampf(gait.rush.z * 0.03, -0.9, 0.9)
	var bent := _tuning.elbow + gait.run * gait.going * _tuning.elbow_fast * (0.75 + 0.35 * beat)
	var wide_now := wide + 0.3 * gait.run * gait.going
	if gait.seat >= 0.0:
		ahead = 0.75
		bent = 0.75
	elif _figure.floating:
		var wild := 0.65 + 0.35 * sin(_time * 0.8 + side)
		wide_now = 1.35 + 0.55 * wild * sin(_time * 5.3 + side * 2.0)
		ahead = 0.9 * wild * sin(_time * 4.4 + side * 2.6)
		bent = 0.5 + 0.35 * sin(_time * 6.1 + side)
	elif not _figure.on_floor:
		wide_now += clampf(0.55 - gait.fall_speed * 0.2, 0.2, 1.9)
		ahead = 0.35 * sin(TAU * gait.phase + side * 2.4)
		bent = 0.5
	elif _figure.crouching:
		ahead += 0.45
		bent += 0.5
	var tired := _figure.tired
	if tired > 0.0 and gait.seat < 0.0 and not _figure.floating:      # (they hang before him, heavy, and shake)
		ahead += 0.3 * tired + SHAKES_LOOSE * tired * tired * sin(_time * 39.0 + side * 2.0)
		bent += 0.25 * tired + SHAKES_LOOSE * tired * tired * sin(_time * 47.0 + side)
	_swing[side].follow(ahead - gait.trunk_pitch * 0.8, _tuning.arm_spring, _tuning.arm_drag, delta)
	_out[side].follow(wide_now, _tuning.arm_spring, _tuning.arm_drag, delta)
	_out[side].at = maxf(_out[side].at, wide * 0.8)
	_elbow[side].follow(bent - _swing[side].speed * 0.05, _tuning.arm_spring * 0.7, _tuning.arm_drag * 0.8, delta)
	var out := _out[side].at
	var low := lerpf(0.02, out, smoothstep(0.7, 1.3, out))
	var turn := mirror * (_rest_out - out)
	var roll := Quaternion(Vector3.BACK, turn)
	_bones.turn[FigureBones.UPPER_L + arm] = Quaternion(Vector3.RIGHT, _swing[side].at) * roll
	_bones.turn[FigureBones.FORE_L + arm] = roll.inverse() * Quaternion(Vector3.RIGHT, maxf(_elbow[side].at, 0.0)) * Quaternion(Vector3.BACK, mirror * (_rest_out_low - low))
	_bones.turn[FigureBones.HAND_L + arm] = Quaternion(Vector3.RIGHT, clampf(-_elbow[side].speed * 0.05, -0.6, 0.6))


## From one place to another the hand goes there; it doesn't jump.
func _change(side: int, to: Busy, delta: float) -> void:
	_moves[side] = minf(_moves[side] + delta / _tuning.hand_seconds, 1.0)
	if to == _busy[side]:
		return
	if to != Busy.HANGS and _busy[side] != Busy.HANGS:
		_was[side] = _drawn[side]
		_moves[side] = 0.0
	_busy[side] = to


func _reach(side: int, chest: Transform3D, amount: float) -> void:
	var arm := side * FigureBones.ARM
	var upper := FigureBones.UPPER_L + arm
	var place := _place[side]
	if _in_world[side]:
		place = _bones.skeleton.global_transform.affine_inverse() * place
		if _wanted[side] < 1.0:             # (let go: it stays beside him on its way down)
			_place[side] = place
			_in_world[side] = false
	else:
		place.origin.y += _figure.gait.rise
	if _moves[side] < 1.0:
		place = _was[side].interpolate_with(place, smoothstep(0.0, 1.0, _moves[side]))
	_drawn[side] = place
	if _figure.tired > 0.0 and not _figure.gait.is_own:      # (before his own eyes his hands shake with what they hold: HandsMotion)
		place.origin += Vector3(sin(_time * 43.0 + side), sin(_time * 53.0 + side * 2.0), sin(_time * 37.0)) * SHAKES * _figure.tired * _figure.tired
	var hand := place.basis.orthonormalized().get_rotation_quaternion() * _grip[side].inverse()
	var wrist := place.origin - hand * _palm_now(side)
	var turned := chest.basis.get_rotation_quaternion()
	var elbow_goes := Vector3(-0.6 if side == 0 else 0.6, -1.0, 0.3)
	var longest := _stretch[side] * (OWN_SEATED if _figure.gait.is_own and _figure.gait.seat >= 0.0 else 1.0)
	var slack := 1.0
	var steers := _wheel_radius > 0.0 and _wanted[side] == 0.0
	if steers:
		elbow_goes = Vector3(-1.0 if side == 0 else 1.0, 0.25, 0.0)
		slack = AROUND
	var limb := FigureLimb.solve(chest * _bones.offset[upper], wrist, _bones.offset[upper + 1], _bones.offset[upper + 2], turned, elbow_goes, longest * slack, slack)
	# half of the wrist's turn is in the forearm, or the wrist would be wrung
	var axis := _bones.offset[upper + 2].normalized()
	var bend := limb.lower.inverse() * hand
	var part := axis * Vector3(bend.x, bend.y, bend.z).dot(axis)
	var wrung := Quaternion(part.x, part.y, part.z, bend.w)
	if wrung.length_squared() > 0.0001:
		wrung = wrung.normalized()
		limb.lower *= Quaternion.IDENTITY.slerp(wrung if wrung.w >= 0.0 else -wrung, 0.55)
	_bones.turn[upper] = _bones.turn[upper].slerp(turned.inverse() * limb.upper, amount)
	_bones.turn[upper + 1] = _bones.turn[upper + 1].slerp(limb.upper.inverse() * limb.lower, amount)
	_bones.turn[upper + 2] = _bones.turn[upper + 2].slerp(limb.lower.inverse() * hand, amount)
	var long := lerpf(1.0, limb.stretch, amount)
	_bones.shift[upper + 1] = _bones.offset[upper + 1] * long
	_bones.shift[upper + 2] = _bones.offset[upper + 2] * long
