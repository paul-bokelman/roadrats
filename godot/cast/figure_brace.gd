class_name FigureBrace
extends RefCounted
## In a bend or a hard stop his hands go to the wall he is pushed against: whoever rides on the truck, and the passenger.
## And they go flat on the end of a truck or trailer that he pushes along. Hands that do something else are left alone.

const FROM := 3.2                   ## metres a second per second that make him reach out
const UNTIL := 1.6                  ## and below this he lets go
const LOOKS_EVERY := 0.12           ## seconds
const REACH := 0.92                 ## metres from the middle of him to a wall
const HEIGHTS: Array[float] = [0.86, 0.62, 0.42]        ## where he tries to find it, over his feet
const APART := 0.17                 ## metres from the middle to each hand on a wall before him
const PUSHES_AT: Array[float] = [1.02, 1.08, 1.15, 0.92, 0.80, 0.66]      ## heights again, on what he pushes
const PUSHES_NEAR := 0.75           ## metres from the middle of him to it
const MISSES := 3                   ## looks in a row that find nothing to push: he bumps along behind it
const LEANS_IN := 7.0               ## as if he were pushed back so hard
const OFF := 0.02                   ## his palm from the wall

var _figure: Figure
var _holds: Array[bool] = [false, false]
var _at: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]     ## on the wall, seen from what he rides on
var _looks := 0.0
var _missed := 0
var _pushes: Ride = null            ## what he pushes: the places are seen from that


func _init(figure: Figure) -> void:
	_figure = figure


## may: he rides on something, and is neither limp nor steering.
func step(may: bool, delta: float) -> void:
	if _pushes != null:
		_stop_pushing()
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
	_keep()


## Instead of step(), on the ground. goes: his velocity in the world.
func push(goes: Vector3, delta: float) -> void:
	_looks -= delta
	if _looks <= 0.0:
		_looks = LOOKS_EVERY
		var ahead := -_figure.global_basis.z.normalized()
		var before := _before(ahead) if goes.dot(ahead) > 0.15 else null
		_missed = 0 if before != null and before == _pushes else _missed + 1
		if _missed > MISSES:
			_stop_pushing()
		if before != null and _pushes == null:
			_pushes = before
			_missed = 0
			for side in 2:
				_put_on(side, ahead)
	if _pushes == null:
		return
	_keep()
	if _holds[0] or _holds[1]:
		_figure.pushed = _figure.global_basis.z.normalized() * LEANS_IN


## The Ride just before him, if it goes the same way.
func _before(ahead: Vector3) -> Ride:
	for height: float in PUSHES_AT:
		var from := _figure.global_position + Vector3.UP * height * _figure.size
		var hit := _ray(from, from + ahead * PUSHES_NEAR * _figure.size, Layers.TRUCK)
		var ride := hit.get("collider") as Ride
		if ride != null:
			return ride if ride.velocity.dot(ahead) > 0.1 else null
	return null


func _put_on(side: int, ahead: Vector3) -> void:
	if _figure.arms.is_told(side):
		return
	var beside := _figure.global_basis.x.normalized() * APART * (-1.0 if side == 0 else 1.0)
	for height: float in PUSHES_AT:
		var from := _figure.global_position + (beside + Vector3.UP * height) * _figure.size
		var hit := _ray(from, from + ahead * (PUSHES_NEAR + 0.15) * _figure.size, Layers.TRUCK)
		if hit.get("collider") == _pushes:
			_hold(side, hit["position"], hit["normal"], _pushes.global_transform.affine_inverse())
			return


func _stop_pushing() -> void:
	for side in 2:
		_leave(side)
	_pushes = null


func _keep() -> void:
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
				_hold(side, hit["position"], hit["normal"], _figure.solid().affine_inverse())
				break


func _hold(side: int, at: Vector3, normal: Vector3, into: Transform3D) -> void:
	normal = (into.basis * normal).normalized()
	if absf(normal.y) > 0.6:
		return
	_at[side] = Transform3D(Basis.looking_at((Vector3.UP - normal * normal.y).normalized(), normal), into * at + normal * OFF)
	_holds[side] = true
	_figure.reach(side as Figure.Hand, _shown(side))


func _wall(from: Vector3, to: Vector3) -> Dictionary:
	return _ray(_figure.solid() * from, _figure.solid() * to, Layers.DECK)


func _ray(from: Vector3, to: Vector3, layer: int) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, layer)
	return _figure.get_world_3d().direct_space_state.intersect_ray(ray)


func _shown(side: int) -> Transform3D:
	return (_pushes.shown_transform() if _pushes != null else _figure.shown()) * _at[side]


func _leave(side: int) -> void:
	if _holds[side]:
		_holds[side] = false
		if _figure.arms.is_told(side, _shown(side)):
			_figure.let_go(side)
