class_name FigureFingers
extends RefCounted
## The shape of his hands: each goes to one of HandPoses, or part of the way between two of them.

const POSES: HandPoses = preload("res://cast/hand_poses.tres")
const QUICK := 20.0                 ## how fast they change
const SHUTS := [[0.0, HandPoses.Pose.OPEN], [0.35, HandPoses.Pose.RELAXED], [0.72, HandPoses.Pose.RAIL], [1.0, HandPoses.Pose.FIST]]
const ROUND := [[0.0, HandPoses.Pose.FIST], [0.042, HandPoses.Pose.RAIL], [0.07, HandPoses.Pose.BOTTLE], [0.13, HandPoses.Pose.JAR], [0.24, HandPoses.Pose.OPEN]]

const OUT := 0.6                    ## a thing thicker than SMALL lies further out in his fingers: this much of what it is thicker
const SMALL := 0.06

var out := PackedFloat32Array([0.0, 0.0])          ## metres

var _bones: FigureBones
var _grip: Array[Quaternion]        ## the hands' own directions in the model
var _told: Array[bool] = [false, false]
var _from: Array[HandPoses.Pose] = [HandPoses.Pose.RELAXED, HandPoses.Pose.RELAXED]
var _to: Array[HandPoses.Pose] = [HandPoses.Pose.RELAXED, HandPoses.Pose.RELAXED]
var _much := PackedFloat32Array([0.0, 0.0])
var _out_to := PackedFloat32Array([0.0, 0.0])
var _still: Array[bool] = [false, false]
var _now: Array[Quaternion] = []    ## in the right hand's directions; the left hand after the right


func _init(bones: FigureBones, grip: Array[Quaternion]) -> void:
	_bones = bones
	_grip = grip
	for i in 2 * HandPoses.LINKS:
		_now.append(POSES.link(HandPoses.Pose.RELAXED, i % HandPoses.LINKS))


func shape(side: int, from: HandPoses.Pose, to: HandPoses.Pose, much: float) -> void:
	_told[side] = true
	_out_to[side] = 0.0
	_go(side, from, to, much)


func shut(side: int, amount: float) -> void:
	_told[side] = true
	_out_to[side] = 0.0
	_between(side, SHUTS, amount)


func close_round(side: int, thickness: float) -> void:
	_told[side] = true
	_between(side, ROUND, thickness)
	_out_to[side] = clampf(thickness - SMALL, 0.0, 0.09) * OUT


func let_go(side: int) -> void:
	_told[side] = false
	_out_to[side] = 0.0


## idle: how far a hand nobody asks for anything is shut; below zero: round a steering wheel.
func step(side: int, idle: float, delta: float) -> void:
	if not _told[side]:
		if idle < 0.0:
			_between(side, ROUND, -idle)
		else:
			_between(side, SHUTS, idle)
	out[side] = lerpf(out[side], _out_to[side], 1.0 - exp(-QUICK * delta))
	if _still[side]:
		return
	var part := 1.0 - exp(-QUICK * delta)
	var off := 0.0
	var grip := _grip[side]
	var back := grip.inverse()
	var first := FigureBones.INDEX_L + side * FigureBones.ARM
	for link in HandPoses.LINKS:
		var i := side * HandPoses.LINKS + link
		var goal := POSES.link(_from[side], link).slerp(POSES.link(_to[side], link), _much[side])
		off = maxf(off, 1.0 - absf(_now[i].dot(goal)))
		_now[i] = _now[i].slerp(goal, part)
		var turn := _now[i] if side == 1 else Quaternion(_now[i].x, -_now[i].y, -_now[i].z, _now[i].w)
		_bones.turn[first + link] = grip * turn * back
	_still[side] = off < 0.00002


func _between(side: int, steps: Array, at: float) -> void:
	for i in range(1, steps.size()):
		if at <= steps[i][0] or i == steps.size() - 1:
			_go(side, steps[i - 1][1], steps[i][1], clampf(inverse_lerp(steps[i - 1][0], steps[i][0], at), 0.0, 1.0))
			return


func _go(side: int, from: HandPoses.Pose, to: HandPoses.Pose, much: float) -> void:
	if from != _from[side] or to != _to[side] or absf(much - _much[side]) > 0.003:
		_from[side] = from
		_to[side] = to
		_much[side] = much
		_still[side] = false
