class_name PlayerSize
extends RefCounted
## The local player on his way to another size, and whether there is room for him. He grows only where he fits: otherwise he is
## pushed to the nearest free spot, and where there is none he stays small until there is.

const AGAIN := 0.25                 ## seconds between two looks for room
const SLIM := 0.9                   ## of his girth: touching a wall is not being in it
const ELBOWS := 1.35                ## of his radius: so much room around who is put somewhere to crouch
const LIFTED := 0.05                ## metres: the floor he stands on is not in his way
const HEIGHTS: Array[float] = [0.0, 0.35, 0.8, 1.4]
const AROUND := 12
const SETTLES := 3                  ## steps until the ride he has just been put on is solid for him

var goal := 1.0
var settling := 0                   ## steps left in which he stays low

var _player: Player
var _per_second := 1.0
var _wait := 0.0
var _capsule := CapsuleShape3D.new()
var _shape := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()


func _init(player: Player) -> void:
	_player = player
	_shape.shape = _capsule
	_shape.collision_mask = Layers.WORLD | Layers.TRUCK | Layers.DECK
	_shape.exclude = [player.mover.get_rid()]
	_ray.collision_mask = _shape.collision_mask
	_ray.exclude = _shape.exclude


func go_to(factor: float, seconds: float) -> void:
	goal = clampf(factor, _player.tuning.smallest, _player.tuning.biggest)
	_per_second = absf(goal - _player.size) / maxf(seconds, 0.01)
	_wait = 0.0


func step(delta: float) -> void:
	if settling > 0:
		settling -= 1
		if settling == 0:
			make_room(_player.size, true)
	if _player.size == goal:
		return
	var next := move_toward(_player.size, goal, _per_second * delta)
	if next > _player.size and _player.seat == null and not _player.ghost and not fits(_player.mover.global_position, next):
		_wait -= delta
		if _wait > 0.0:
			return
		_wait = AGAIN
		if not make_room(goal):
			return
	if next > _player.size and not _player.crouching and _player.seat == null and not fits(_player.mover.global_position, next, true):
		_player.set_crouching(true)      # (PlayerMovement lets him up again where he can)
	_player.resize(next)


## He has just been put where he is. onto_ride: one he wasn't on. He is low until it is solid, and then gets his room.
func put(onto_ride: bool) -> void:
	make_room(_player.size, true)
	if onto_ride:
		_player.set_crouching(true)
		settling = SETTLES


## Whether somebody this big can be there (his feet, where physics has him): crouching at least, or standing. also: layers that
## are in his way besides what stands still and the truck.
func fits(feet: Vector3, size: float, stands := false, wide := SLIM, also := 0) -> bool:
	var base := Player.TUNING
	_shape.collision_mask = _ray.collision_mask | also
	_capsule.radius = base.radius * size * wide
	_capsule.height = maxf((base.height if stands else base.crouch_height) * size - LIFTED, _capsule.radius * 2.0)
	_shape.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (LIFTED + _capsule.height * 0.5))
	return _player.get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()


## Puts him on the nearest free spot, if he doesn't fit where he is. False: there is none. He grows where he can crouch, and is
## never pushed through a wall. Whoever has just been put there needs room to stand, and walls don't matter; under a low roof
## with room around him (the cage; not the cab, between bench and dashboard) he crouches.
func make_room(size: float, was_put := false) -> bool:
	var feet := _player.mover.global_position
	if fits(feet, size, was_put):
		return true
	if was_put and fits(feet, size, false, ELBOWS):
		_player.set_crouching(true)      # (PlayerMovement lets him up again where he can)
		return true
	var middle := Vector3.UP * Player.TUNING.crouch_height * size * 0.5
	for ring in range(0, 13):
		for higher: float in HEIGHTS:
			for i in (AROUND if ring > 0 else 1):
				var spot := feet + Vector3.UP * higher + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / AROUND) * ring * 0.2
				if fits(spot, size, was_put) and (was_put or _is_open(feet + middle, spot + middle)):
					_player.shift_to(spot)
					return true
	return false


func _is_open(from: Vector3, to: Vector3) -> bool:
	if from.is_equal_approx(to):
		return true
	_ray.from = from
	_ray.to = to
	return _player.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()
