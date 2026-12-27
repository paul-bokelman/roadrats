class_name SecondTigerEffect
extends Effect
## He sees a tiger that isn't there: only on his own machine. On foot it comes for him, and he throws himself down before it:
## that, his friends do see. Whoever sits in the cab sees it on the road ahead. Then it is gone, and comes again.

enum Step { AWAY, STARES, COMES, STRIKES, ON_ROAD }

const HITS := 0.45                  ## seconds into its swipe
const GONE := 24.0                  ## metres: he got away
const SHOWS := 2.1                  ## metres: the least there must be between them

var body: TigerBody = null

var _step := Step.AWAY
var _wait := 0.0
var _for := 0.0
var _ride: Ride = null              ## what it stands on; null: the ground
var _at := Vector3.ZERO             ## seen from that
var _yaw := 0.0
var _speed := 0.0
var _struck := false


func begin(since: float) -> void:
	super(since)
	_wait = TUNING.tiger_first


func end() -> void:
	_vanish()


func see(_view: Bends.View, delta: float) -> void:
	_for += delta
	if _step == Step.AWAY:
		_wait -= delta
		if _wait <= 0.0 and wanted > 0.0 and not player.down:
			_wait = 0.5                 # (nowhere to stand: he is asked again)
			_appear()
		return
	if _step != Step.STRIKES and (wanted <= 0.0 or (_ride != player.ride and _step != Step.ON_ROAD)):
		_vanish()
		return
	_move(delta)


func _appear() -> void:
	_ride = null
	if player.seat != null:
		var ahead := player.ride.global_transform.basis.z * Vector3(1.0, 0.0, 1.0)
		var from := player.ride.global_position
		var there := from + ahead.normalized() * TUNING.tiger_road
		if effects.road_ahead.is_valid():
			there = effects.road_ahead.call(from, TUNING.tiger_road)
			ahead = there - from
		if _stand(there):
			_yaw = atan2(ahead.x, ahead.z) + PI * 0.5
			_begin(Step.ON_ROAD)
		return
	_ride = player.ride
	if _ride != null:
		var feet := player.in_frame().origin
		for far: float in [3.2, 2.6, SHOWS]:
			for side: float in [-1.0, 1.0]:
				var spot := Vector3(clampf(feet.x, -0.3, 0.3), feet.y, feet.z + side * far)
				if _is_planks(spot):
					_at = spot
					_begin(Step.STARES)
					return
		return
	var way := player.facing() * Vector3(1.0, 0.0, 1.0)
	for off: float in [0.35, -0.35, 0.8, -0.8, 1.6, -1.6, PI]:
		if _stand(player.global_position + way.normalized().rotated(Vector3.UP, off) * TUNING.tiger_far):
			_begin(Step.STARES)
			return


## Whether all four paws would be on the floor he stands on.
func _is_planks(spot: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	for off: float in [-0.75, 0.0, 0.75]:
		var from := Deck.origin_of(_ride) + spot + Vector3(0.0, 1.4, off)
		var floor_ := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.0, Layers.DECK))
		if floor_.is_empty() or absf((floor_["position"] as Vector3).y - from.y + 1.4) > 0.12:
			return false
	return true


## Whether there is ground under that place, and nothing between it and him.
func _stand(place: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 3.0, place + Vector3.DOWN * 6.0, Layers.WORLD)
	var ground := space.intersect_ray(ray)
	if ground.is_empty():
		return false
	_at = ground["position"] as Vector3
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(player.eyes(), _at + Vector3.UP * 0.9, Layers.WORLD)).is_empty()


func _begin(as_: Step) -> void:
	body = TigerBody.new()
	body.temper = 1.0
	effects.add_child(body)
	_step = as_
	_for = 0.0
	_speed = 0.0
	_struck = false
	if as_ == Step.STARES:
		_face(1.0)


func _vanish() -> void:
	if body != null:
		body.queue_free()
		body = null
	_step = Step.AWAY
	_wait = TUNING.tiger_again


## Him, seen from what it stands on.
func _him() -> Vector3:
	return player.in_frame().origin if _ride != null else player.global_position


## Turns to him; much: 1 at once.
func _face(much: float) -> void:
	var to := _him() - _at
	_yaw = lerp_angle(_yaw, atan2(to.x, to.z), much)


func _move(delta: float) -> void:
	var apart := (_him() - _at) * Vector3(1.0, 0.0, 1.0)
	var act := Tiger.Act.NONE
	match _step:
		Step.ON_ROAD:
			var off := (_at - player.global_position).dot(player.ride.global_transform.basis.z) if player.ride != null else 0.0
			if off < 4.0 or player.seat == null:
				_vanish()
				return
		Step.STARES:
			_face(1.0 - exp(-4.0 * delta))
			if _for > TUNING.tiger_stares:
				_step = Step.COMES
		Step.COMES:
			_face(1.0 - exp(-5.0 * delta))
			_speed = move_toward(_speed, TUNING.tiger_walks, 4.0 * delta)
			_at += Vector3(sin(_yaw), 0.0, cos(_yaw)) * _speed * delta
			if _ride == null:
				_keep_to_the_ground()
			if apart.length() > GONE:
				_vanish()
				return
			if apart.length() < TUNING.tiger_strikes:
				_step = Step.STRIKES
				_for = 0.0
		Step.STRIKES:
			_speed = 0.0
			act = Tiger.Act.SWIPE
			if _for > HITS and not _struck:
				_struck = true
				_throw_down(apart)
			if _for > Tiger.length_of(Tiger.Act.SWIPE):
				_vanish()
				return
	_pose(act, delta)


func _keep_to_the_ground() -> void:
	var ray := PhysicsRayQueryParameters3D.create(_at + Vector3.UP, _at + Vector3.DOWN * 2.0, Layers.WORLD)
	var ground := player.get_world_3d().direct_space_state.intersect_ray(ray)
	if not ground.is_empty():
		_at.y = (ground["position"] as Vector3).y


## Nothing touched him.
func _throw_down(from_it: Vector3) -> void:
	if player.down or player.seat != null:
		return
	var away := from_it.normalized() * TUNING.tiger_push.x + Vector3.UP * TUNING.tiger_push.y
	player.fall(TUNING.tiger_floors, player.frame().basis * away)


func _pose(act: Tiger.Act, delta: float) -> void:
	body.stand_on(_ride.shown_transform() if _ride != null else Transform3D.IDENTITY)
	body.watches = _him() + Vector3.UP * 1.1 if _step != Step.ON_ROAD else player.eyes()
	body.low = 1.0 if _step == Step.COMES else 0.0
	body.pose(Transform3D(Basis(Vector3.UP, _yaw), _at), Vector3(sin(_yaw), 0.0, cos(_yaw)) * _speed, 0.0, 0.0, act, _for, 1.0, delta)
