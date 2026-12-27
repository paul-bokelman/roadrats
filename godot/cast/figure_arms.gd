class_name FigureArms
extends RefCounted
## His arms: they hang and swing loosely, or a hand is somewhere it was asked to be.

const SIDES := 2
const HANDS_AT := 0.35              ## radians over the middle of a steering wheel
const ON_WHEEL := 1.0               ## and this far they go with it
const THUMB_DOWN := Vector3(0.1, -0.8, -0.6)         ## where his right thumb points in a fist, in the hand's own directions
const THUMB_ACROSS := Vector3(0.95, -0.15, -0.25)    ## and its end
const AROUND := 1.28                ## to a wheel his arms go round his belly: this much longer than straight there
const RIM := 0.025                  ## metres from the middle of what he grips to his palm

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
var _wheel := Transform3D.IDENTITY
var _wheel_radius := 0.0            ## 0: he holds none
var _close := PackedFloat32Array([0.12, 0.12])
var _closed := PackedFloat32Array([-1.0, -1.0])
var _set_close := PackedFloat32Array([-1.0, -1.0])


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
		var along := _bones.offset[FigureBones.FINGERS_L + arm].normalized()
		var palm := _bones.offset[FigureBones.PALM_L + arm]
		var faces := (palm - along * palm.dot(along)).normalized()
		_grip.append(Basis((-faces).cross(-along), -faces, -along).orthonormalized().get_rotation_quaternion())
		_palm.append(palm)
	var upper := _bones.offset[FigureBones.FORE_L]
	var lower := _bones.offset[FigureBones.HAND_L]
	_rest_out = atan2(absf(upper.x), -upper.y)
	_rest_out_low = atan2(absf(lower.x), -lower.y)


func step(delta: float) -> void:
	var chest := _bones.pose_of(FigureBones.CHEST)
	for side in SIDES:
		_hang(side, delta)
		var rests := _figure.gait.seat >= 0.0 and _wanted[side] == 0.0
		if rests and _wheel_radius > 0.0:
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
		_fingers(side, delta)


# --- Asked for (Figure) ----------------------------------------------------------------------------------------------------------

func carry(width: float, height: float) -> void:
	for side in SIDES:
		var out := -1.0 if side == 0 else 1.0
		var back := Vector3(out * 0.45, -1.0, 0.0).normalized()
		var fingers := Vector3(-out * 0.3, 0.0, -1.0)
		_put(side, Vector3(out * width * 0.42, height - 0.03, -_tuning.belly - _tuning.carry_clear), fingers, back)
		_set_close[side] = 0.15


func hold_out(side: int, height: float) -> void:
	var out := -1.0 if side == 0 else 1.0
	if height < 0.0:
		height = _bones.rest[FigureBones.UPPER_L].y - 0.02
	_put(side, Vector3(out * 0.13, height, -_tuning.belly - 0.3), Vector3(-out * 0.25, 0.1, -1.0), Vector3(out, 0.25, 0.0))
	_set_close[side] = 0.55


func reach(side: int, palm_at: Transform3D) -> void:
	_place[side] = palm_at
	_in_world[side] = true
	_wanted[side] = 1.0


func drive(wheel: Transform3D, radius: float) -> void:
	_wheel = wheel
	_wheel_radius = radius


func leave_wheel() -> void:
	_wheel_radius = 0.0


func let_go(which: int) -> void:
	for side in SIDES:
		if which < 0 or which == side:
			_wanted[side] = 0.0
			_set_close[side] = -1.0


func close(side: int, amount: float) -> void:
	_set_close[side] = clampf(amount, 0.0, 1.0)


## In the skeleton's space.
func palm(side: int) -> Transform3D:
	var hand := _bones.pose_of(FigureBones.HAND_L + side * FigureBones.ARM)
	return Transform3D(hand.basis * Basis(_grip[side]), hand * _palm[side])


## Sitting, with nothing to do: his belly leaves no room on his knees, so his hands lie beside him.
func _rest(side: int) -> void:
	var out := -1.0 if side == 0 else 1.0
	_put(side, Vector3(out * (_tuning.girth.x + 0.1), _figure.gait.seat + 0.03, -0.1), Vector3(out * 0.35, -0.1, -1.0), Vector3.UP)
	_place[side].origin.y -= _figure.gait.rise
	_wanted[side] = 0.0


## At a quarter to three and a bit higher, and along with the wheel as it turns.
func _hold_wheel(side: int) -> void:
	var up := _figure.global_basis.y.normalized()
	var to_him := _wheel.basis.z.normalized()
	if to_him.dot(_figure.global_position + up * _figure.gait.hips_on_seat() - _wheel.origin) < 0.0:
		to_him = -to_him
	up = (up - to_him * up.dot(to_him)).normalized()
	var right := up.cross(to_him)
	var turned := clampf(atan2(-_wheel.basis.y.dot(right), _wheel.basis.y.dot(up)), -ON_WHEEL, ON_WHEEL)
	var angle := (PI - HANDS_AT if side == 0 else HANDS_AT) + turned
	var out := right * cos(angle) + up * sin(angle)
	var back := (out * 0.6 + to_him * 0.8).normalized()
	_place[side] = Transform3D(Basis.looking_at(out * 0.8 - to_him * 0.6, back), _wheel.origin + out * _wheel_radius + back * RIM)
	_in_world[side] = true
	_wanted[side] = 0.0


func _put(side: int, at: Vector3, fingers: Vector3, back: Vector3) -> void:
	_place[side] = Transform3D(Basis.looking_at(fingers, back), at)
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
	elif not _figure.on_floor:
		wide_now += clampf(0.55 - gait.fall_speed * 0.2, 0.2, 1.9)
		ahead = 0.35 * sin(TAU * gait.phase + side * 2.4)
		bent = 0.5
	elif _figure.crouching:
		ahead += 0.45
		bent += 0.5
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
	var hand := place.basis.orthonormalized().get_rotation_quaternion() * _grip[side].inverse()
	var wrist := place.origin - hand * _palm[side]
	var turned := chest.basis.get_rotation_quaternion()
	var elbow_goes := Vector3(-0.6 if side == 0 else 0.6, -1.0, 0.3)
	var slack := 1.0
	if _wheel_radius > 0.0 and _wanted[side] == 0.0:
		elbow_goes = Vector3(-1.0 if side == 0 else 1.0, 0.25, 0.0)
		slack = AROUND
	var limb := FigureLimb.solve(chest * _bones.offset[upper], wrist, _bones.offset[upper + 1], _bones.offset[upper + 2], turned, elbow_goes, _tuning.arm_stretch * slack, slack)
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


func _fingers(side: int, delta: float) -> void:
	var wanted := _set_close[side]
	if wanted < 0.0 and _wheel_radius > 0.0 and _wanted[side] == 0.0:
		wanted = 0.8
	elif wanted < 0.0:
		wanted = 0.12 + 0.3 * _figure.gait.run * _figure.gait.going
	_close[side] = lerpf(_close[side], wanted, 1.0 - exp(-18.0 * delta))
	if absf(_close[side] - _closed[side]) < 0.004:
		return
	_closed[side] = _close[side]
	var amount := _close[side]
	var arm := side * FigureBones.ARM
	var bends := _grip[side] * Vector3.RIGHT
	# (a bent knuckle would sink in: it comes up as much)
	_bones.shift[FigureBones.FINGERS_L + arm] = _bones.offset[FigureBones.FINGERS_L + arm] + _grip[side] * Vector3(0.0, 0.012, 0.004) * amount
	_bones.turn[FigureBones.FINGERS_L + arm] = Quaternion(bends, -amount * 1.2)
	_bones.turn[FigureBones.TIPS_L + arm] = Quaternion(bends, -amount * 1.5)
	# open, his thumb stands off; shut, it goes down beside the fingers and then across under them
	var mirror := 1.0 if side == 1 else -1.0
	var rest := (_bones.offset[FigureBones.THUMB_TIP_L + arm]).normalized()
	var open := Quaternion(_grip[side] * Vector3.UP, mirror * 0.45)
	var down := Quaternion(rest, _grip[side] * (THUMB_DOWN * Vector3(mirror, 1, 1)).normalized())
	var across := Quaternion(rest, _grip[side] * (THUMB_ACROSS * Vector3(mirror, 1, 1)).normalized())
	var shut := smoothstep(0.1, 1.0, amount)
	_bones.turn[FigureBones.THUMB_L + arm] = open.slerp(down, shut)
	_bones.turn[FigureBones.THUMB_TIP_L + arm] = Quaternion.IDENTITY.slerp(down.inverse() * across, shut)
