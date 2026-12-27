class_name FigureLounge
extends RefCounted
## How he hangs about when nobody plays him: poses for the menu and the photo, small things he does meanwhile, and a flinch.
## It bends his trunk (FigureGait asks for it), says where his feet are, and puts his hands somewhere (FigureArms).

## SITS, SWINGS (his legs), SITS_BACK (on his hands), LIES (his cap over his face) need a seat; the others stand.
enum Pose { NONE, SITS, SWINGS, SITS_BACK, LIES, LEANS, ARM_ROUND, THUMBS_UP, ARMS_CROSSED, CROUCHES }
enum Does { NOTHING, LOOKS, SCRATCHES, YAWNS }

const LASTS: Array[float] = [0.0, 2.6, 2.2, 2.4]                  ## seconds, by Does
const IDLE := Vector2(1.6, 4.5)     ## seconds between two of them
const FLINCH := 0.55                ## seconds
const LIES_AT := 0.21               ## metres his hips are higher when he lies on his back: he is that thick
const CAP := -0.20                  ## metres a hat goes forward to lie on his face
const COWBOY := -0.13               ## (it sits higher on his head)
const WALL := 0.45
const BACK := 0.30                  ## metres from the middle of him to the skin of his back, at his shoulders
const SHOULDERS := 0.72             ## and how high these are over what he tips from
const SOLE := 0.10                  ## from his ankle to a wall he has his foot against
const FRIEND := 0.80                ## metres to the one he has his arm round

var pose := Pose.NONE
var side := 1                       ## ARM_ROUND: 0 the friend on his left, 1 on his right
var wall := WALL                    ## LEANS: metres from his feet's place to the wall behind his back
var yawns := 0.0                    ## 0 to 1
var winces := 0.0                   ## 0 to 1: his eyes are shut

var _figure: Figure
var _bones: FigureBones
var _hat: int
var _does := Does.NOTHING
var _since := 0.0
var _waits := randf_range(IDLE.x, IDLE.y)
var _much := 0.0                    ## of what he does just now
var _aside := 0.0                   ## where he looks meanwhile: radians to his left
var _flinches := INF
var _time := randf() * 20.0
var _in := 0.0                      ## 0 to 1: how far he is in the pose
var _bend := Vector3.ZERO           ## his trunk: back, round to his left, over to his left
var _head := Vector3.ZERO
var _moves := Vector3.ZERO          ## his hips
var _busy := false


func _init(figure: Figure) -> void:
	_figure = figure
	_bones = figure.bones
	_hat = _bones.find(&"hat")


func take(what: Pose, friend_side: int, wall_behind: float) -> void:
	side = friend_side
	wall = wall_behind
	if what != pose:
		pose = what
		_does = Does.NOTHING
		_much = 0.0


func flinch() -> void:
	_flinches = 0.0


## Before his trunk and legs are placed.
func step(delta: float) -> void:
	_time += delta
	_flinches += delta
	winces = smoothstep(0.0, 0.07, _flinches) * (1.0 - smoothstep(FLINCH * 0.55, FLINCH, _flinches))
	_idle(delta)
	_in = move_toward(_in, 0.0 if pose == Pose.NONE else 1.0, delta / 0.4)
	var bend := Vector3.ZERO
	var head := Vector3.ZERO
	var moves := Vector3.ZERO
	var slow := sin(_time * 0.9)
	match pose:
		Pose.SITS:
			head.z = 0.06 * sin(_time * 0.5)
		Pose.SWINGS:
			bend = Vector3(0.05 + 0.03 * sin(_time * 3.4), 0.0, 0.05 * slow)
			head.z = -0.08 * slow
		Pose.SITS_BACK:
			bend = Vector3(0.34 + 0.015 * slow, 0.0, 0.0)
			head = Vector3(-0.12, 0.0, 0.1 * sin(_time * 0.37))
		Pose.LIES:
			bend = Vector3(1.42 + 0.012 * slow, 0.0, 0.0)
			head.x = -0.05
			moves = Vector3(0.0, LIES_AT, 0.0)
		Pose.LEANS:
			var tips := asin(clampf((wall - BACK) / SHOULDERS, 0.05, 0.55))
			bend = Vector3(tips, 0.0, 0.0)
			moves.z = clampf(0.03 + (wall - 0.4) * 0.3, 0.0, 0.1)          # (his hips go back too, until his back is on the wall)
			head = Vector3(-tips * 0.6, 0.0, 0.05 + 0.04 * slow)
		Pose.ARM_ROUND:
			bend.z = 0.12 if side == 0 else -0.12
			head.z = bend.z
		Pose.THUMBS_UP:
			bend = Vector3(0.10, 0.12, 0.06)
			head = Vector3(0.05, -0.12, -0.12)
		Pose.ARMS_CROSSED:
			bend = Vector3(0.13, -0.10, 0.0)
			head = Vector3(0.05, 0.08, 0.0)
		Pose.CROUCHES:
			head.x = 0.16
	if _does == Does.LOOKS:
		head += Vector3(0.04, _aside, 0.0) * _much
		bend.y += _aside * 0.2 * _much
	elif _does == Does.SCRATCHES:
		head += Vector3(-0.10, 0.12, 0.10) * _much
	elif _does == Does.YAWNS:
		head.x += 0.30 * _much
		bend.x += 0.10 * _much
	yawns = _much if _does == Does.YAWNS else 0.0
	head += Vector3(-0.16, 0.5, 0.15) * winces
	bend.x += 0.16 * winces
	var part := 1.0 - exp(-(30.0 if winces > 0.0 else 7.0) * delta)
	_bend = _bend.lerp(bend, part)
	_head = _head.lerp(head, part)
	_moves = _moves.lerp(moves, part)


## His trunk, once the gait has bent it.
func bend_trunk() -> void:
	if _in == 0.0 and _bend.is_zero_approx() and _head.is_zero_approx():
		return
	_turn(FigureBones.PELVIS, _bend * (0.85 if pose == Pose.LIES else 0.55))
	_turn(FigureBones.SPINE, _bend * (0.1 if pose == Pose.LIES else 0.25))
	_turn(FigureBones.CHEST, _bend * (0.05 if pose == Pose.LIES else 0.2))
	_turn(FigureBones.NECK, _head * 0.5)
	_turn(FigureBones.HEAD, _head * 0.5)
	_bones.shift[FigureBones.PELVIS] += _moves
	if _hat >= 0:
		var over := _in if pose == Pose.LIES else 0.0
		_bones.turn[_hat] = Quaternion(Vector3.RIGHT, -1.45 * over)
		_bones.shift[_hat] = _bones.offset[_hat] + Vector3(0.0, -0.19, COWBOY if _figure.outfit.worn(WearDef.Place.HAT).mesh == &"Hat_cowboy" else CAP) * over


## Where a foot is instead, and how far its toes are up. was: where it would be.
func foot(which: int, was: Vector3) -> Vector3:
	var out := -1.0 if which == 0 else 1.0
	match pose:
		Pose.SWINGS:
			return was + Vector3(0.0, 0.03, -0.10) * _in * (1.0 + sin(_time * 3.4 + which * PI) * 1.5)
		Pose.LIES:
			var up := 0.10 + 0.05 * sin(_time * 2.2) if which == 1 else 0.0         # (one over the other, and it keeps time)
			return was.lerp(Vector3(out * (0.13 if which == 0 else 0.06), _figure.gait.seat + 0.02 + up, -0.56), _in)
		Pose.LEANS:
			return was.lerp(Vector3(0.15, 0.20, wall - SOLE), _in) if which == 1 else was + Vector3(0.03, 0.0, -0.05) * _in
		Pose.CROUCHES:
			return was + Vector3(out * 0.03, 0.0, -0.06 if which == 0 else 0.05) * _in
	return was


func toes(which: int, was: float) -> float:
	match pose:
		Pose.SWINGS: return was - 0.3 * sin(_time * 3.4 + which * PI) * _in
		Pose.LIES: return lerpf(was, 1.15, _in)
		Pose.LEANS: return lerpf(was, -1.45, _in) if which == 1 else was
	return was


## His hands, once his trunk is where it is.
func place_hands() -> void:
	var arms := _figure.arms
	var was := _busy
	_busy = pose not in [Pose.NONE, Pose.SITS, Pose.SWINGS] or _does in [Does.SCRATCHES, Does.YAWNS] or winces > 0.02
	if not _busy:
		if was:
			arms.let_go(-1)
		return
	for which in 2:
		if not _hand(which):
			arms.let_go(which)


## Whether that hand has something to do.
func _hand(which: int) -> bool:
	var out := -1.0 if which == 0 else 1.0
	if winces > 0.02:
		return _put(which, FigureBones.HEAD, Vector3(out * 0.17, 1.12, -0.50), Vector3(-out * 0.35, 1.0, 0.0), Vector3(0.0, 0.1, 1.0), HandPoses.Pose.OPEN)
	if _does == Does.YAWNS and pose not in [Pose.LIES, Pose.SITS_BACK]:
		return _put(which, FigureBones.CHEST, Vector3(out * 0.58, 0.80 + 0.42 * _much, -0.06), Vector3(out * 0.5, 1.0, 0.0), Vector3(out * 0.4, -0.3, 1.0), HandPoses.Pose.FIST)
	if _does == Does.SCRATCHES and which == 1:
		var rub := sin(_since * 21.0) * 0.035
		return _put(which, FigureBones.CHEST, Vector3(0.21, 0.60 + rub, -0.375), Vector3(-0.8, -0.35, -0.1), Vector3(0.45, 0.1, -1.0), HandPoses.Pose.BOTTLE)
	match pose:
		Pose.SITS_BACK:
			return _put(which, -1, Vector3(out * 0.40, _figure.gait.seat + 0.035, 0.30), Vector3(out * 0.7, 0.0, 0.7), Vector3.UP, HandPoses.Pose.FLAT)
		Pose.LIES:
			return _put(which, FigureBones.HEAD, Vector3(out * 0.25, 1.22, 0.17), Vector3(-out * 0.8, 0.35, 0.35), Vector3(out * 0.3, 0.2, 1.0), HandPoses.Pose.RELAXED)
		Pose.LEANS, Pose.ARMS_CROSSED:
			return _put(which, FigureBones.CHEST, Vector3(-out * 0.10, 0.69 + (0.05 if which == 0 else 0.0), -0.42 - (0.045 if which == 0 else 0.0)), Vector3(-out, 0.12, -0.10), Vector3(0.0, 0.15, -1.0), HandPoses.Pose.BOTTLE)
		Pose.ARM_ROUND:
			if which == side:
				return _put(which, FigureBones.CHEST, Vector3(out * FRIEND * 0.86, 0.90, -0.10), Vector3(out * 0.75, -0.35, -0.45), Vector3(0.0, 1.0, -0.4), HandPoses.Pose.JAR)
			return _put(which, FigureBones.PELVIS, Vector3(out * 0.43, 0.52, -0.08), Vector3(-out * 0.2, -0.4, -1.0), Vector3(out, 0.3, 0.0), HandPoses.Pose.FLAT)
		Pose.THUMBS_UP:
			if which == 1:
				return _put(which, FigureBones.CHEST, Vector3(0.47, 0.86, -0.40), Vector3(-0.75, 0.0, -0.65), Vector3(0.65, 0.0, -0.75), HandPoses.Pose.THUMB_UP)
			return _put(which, FigureBones.PELVIS, Vector3(-0.43, 0.52, -0.08), Vector3(0.2, -0.4, -1.0), Vector3(-1.0, 0.3, 0.0), HandPoses.Pose.FLAT)
		Pose.CROUCHES:
			return _put(which, FigureBones.PELVIS, Vector3(out * 0.24, 0.42, -0.46), Vector3(-out * 0.25, -0.25, -1.0), Vector3(out * 0.2, 1.0, 0.0), HandPoses.Pose.FLAT)
	return false


## at: a place on the model at rest, that goes along with this bone (-1: with nothing).
func _put(which: int, bone: int, at: Vector3, along: Vector3, back: Vector3, shape: HandPoses.Pose) -> bool:
	if bone >= 0:
		var now := _bones.pose_of(bone)
		at = now * (at - _bones.rest[bone])
		along = now.basis * along
		back = now.basis * back
	_figure.arms.put_at(which, at, along, back)
	_figure.arms.fingers.shape(which, HandPoses.Pose.RELAXED, shape, 1.0)
	return true


func _turn(bone: int, by: Vector3) -> void:
	_bones.turn[bone] *= Quaternion.from_euler(by)


# --- Meanwhile ---------------------------------------------------------------------------------------------------------------

func _idle(delta: float) -> void:
	if pose == Pose.NONE or pose >= Pose.ARM_ROUND:      # (for a photo they keep still)
		_does = Does.NOTHING
		_much = 0.0
		return
	if _does == Does.NOTHING:
		_waits -= delta
		if _waits <= 0.0:
			does(_choose())
		return
	_since += delta
	var lasts := LASTS[_does]
	_much = smoothstep(0.0, 0.45, _since) * (1.0 - smoothstep(lasts - 0.5, lasts, _since))
	if _since >= lasts:
		_does = Does.NOTHING
		_much = 0.0
		_waits = randf_range(IDLE.x, IDLE.y)


func _choose() -> Does:
	if pose == Pose.LIES:
		return Does.SCRATCHES
	var dice := randf()
	return Does.LOOKS if dice < 0.55 else (Does.SCRATCHES if dice < 0.8 else Does.YAWNS)


func does(what: Does) -> void:
	_does = what
	_since = 0.0
	_aside = randf_range(0.45, 0.85) * (1.0 if randf() < 0.5 else -1.0)
