class_name FigureBrace
extends RefCounted
## In a bend or a hard stop his hands go to the wall he is pushed against: whoever rides on the truck, and the passenger.
## Hands that do something else are left alone.

const FROM := 3.2                   ## metres a second per second that make him reach out
const UNTIL := 1.6                  ## and below this he lets go
const LOOKS_EVERY := 0.12           ## seconds
const REACH := 0.92                 ## metres from the middle of him to a wall
const HEIGHTS: Array[float] = [0.86, 0.62, 0.42]        ## where he tries to find it, over his feet
const APART := 0.17                 ## metres from the middle to each hand on a wall before him
const OFF := 0.02                   ## his palm from the wall

var _figure: Figure
var _holds: Array[bool] = [false, false]
var _at: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]     ## on the wall, seen from what he rides on
var _looks := 0.0


func _init(figure: Figure) -> void:
	_figure = figure


## may: he rides on something, and is neither limp nor steering.
func step(may: bool, delta: float) -> void:
	var push := Vector3(_figure.pushed.x, 0.0, _figure.pushed.z)
	var strong := push.length()
	if not may or strong < UNTIL:
		for side in 2:
			_leave(side)
		return
	_looks -= delta
	if strong > FROM and _looks <= 0.0:
		_looks = LOOKS_EVERY
		_look(push / strong)
	for side in 2:
		if _holds[side] and _figure.arms.is_told(side) and not _figure.arms.is_told(side, _shown(side)):     # (somebody sent it elsewhere)
			_holds[side] = false
		if _holds[side]:
			_figure.reach(side as Figure.Hand, _shown(side))
			_figure.shape_hand(side as Figure.Hand, HandPoses.Pose.FLAT)


func _look(way: Vector3) -> void:
	var body := _figure.shown().affine_inverse() * _figure.global_transform
	var across := body.basis.x.normalized().dot(way)
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		if across * out < -0.35:                  # (the wall is on his other side)
			_leave(side)
			continue
		if _holds[side] or _figure.arms.is_told(side):
			continue
		var start := body.origin + body.basis.x.normalized() * out * (APART if absf(across) < 0.8 else 0.0)
		for height: float in HEIGHTS:
			var from := start + Vector3.UP * height * _figure.size
			var hit := _wall(from, from + way * REACH * _figure.size)
			if not hit.is_empty():
				_hold(side, hit["position"], hit["normal"])
				break


func _hold(side: int, at: Vector3, normal: Vector3) -> void:
	var into := _figure.solid().affine_inverse()
	normal = (into.basis * normal).normalized()
	if absf(normal.y) > 0.6:
		return
	_at[side] = Transform3D(Basis.looking_at((Vector3.UP - normal * normal.y).normalized(), normal), into * at + normal * OFF)
	_holds[side] = true
	_figure.reach(side as Figure.Hand, _shown(side))


func _wall(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(_figure.solid() * from, _figure.solid() * to, Layers.DECK)
	return _figure.get_world_3d().direct_space_state.intersect_ray(ray)


func _shown(side: int) -> Transform3D:
	return _figure.shown() * _at[side]


func _leave(side: int) -> void:
	if _holds[side]:
		_holds[side] = false
		if _figure.arms.is_told(side, _shown(side)):
			_figure.let_go(side)
