class_name PlayerLedge
extends RefCounted
## The local player's feet on small steps, and his hands on an edge: he walks up the first and pulls himself over the second
## (a rock, the deck, its rails). In the frame he is in: whoever grabs a Ride is on it from that moment.

const CLEAR := 0.06                 ## metres his feet pass over an edge
const OVER := 0.12                  ## and his eyes over a wall
const PARTS: Array[float] = [1.0, 0.75, 0.5]     ## of his reach: arm's length first, then nearer (a rail is thin)

var _player: Player
var _mover: CharacterBody3D
var _tuning: PlayerTuning
var _part := -1.0                   ## 0 to 1 while he pulls himself up
var _seconds := 1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _ray := PhysicsRayQueryParameters3D.new()
var _ahead := KinematicCollision3D.new()
var _below := KinematicCollision3D.new()


func _init(player: Player) -> void:
	_player = player
	_mover = player.mover
	_tuning = player.tuning
	_ray.exclude = [_mover.get_rid()]
	_ray.collision_mask = _mover.collision_mask & ~(Layers.THINGS | Layers.PEOPLE_ONLY)


func climbs() -> bool:
	return _part >= 0.0


func stop() -> void:
	_part = -1.0


## First up, then over.
func step(delta: float) -> void:
	_part = minf(1.0, _part + delta / _seconds)
	var up := ease(clampf(_part / 0.65, 0.0, 1.0), 0.6)
	var over := smoothstep(0.45, 1.0, _part)
	_mover.global_position = Vector3(lerpf(_from.x, _to.x, over), lerpf(_from.y, _to.y, up), lerpf(_from.z, _to.z, over))
	if _part >= 1.0:
		_part = -1.0
		_player.on_floor = false
		_mover.velocity = (_to - _from).slide(Vector3.UP).normalized() * _tuning.walk_speed * 0.4


func grab() -> bool:
	for part: float in PARTS:
		if _try(part):
			return true
	return false


func _try(part: float) -> bool:
	var feet := _mover.global_position
	var ahead := Basis(Vector3.UP, _player.yaw) * Vector3.FORWARD * _tuning.mantle_reach
	var at := _mover.global_transform
	if not _mover.test_move(at, ahead):
		return false                    # nothing in the way: just jump
	var spot := feet + ahead * part
	_ray.from = spot + Vector3.UP * (_tuning.mantle_height + 0.1)
	_ray.to = spot + Vector3.UP * _tuning.step_height
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return false
	var top := hit["position"] as Vector3
	var over := Vector3(top.x - feet.x, 0.0, top.z - feet.z)
	for higher: float in [top.y - feet.y + CLEAR, _tuning.mantle_height]:      # (there may be a rail before the planks)
		var rise := Vector3.UP * higher
		if _mover.test_move(at, rise) or _mover.test_move(at.translated(rise), over):
			continue
		var onto := Ride.of(hit["collider"] as Object)
		_from = feet
		_to = feet + rise + over
		if onto != null and onto != _player.ride and not onto.is_tipped():
			var into := onto.global_transform.affine_inverse() * _player.frame()
			_player.change_to(onto)
			_from = _mover.global_position
			_to = _from + into.basis * (rise + over)
		_part = 0.0
		_player.on_floor = false
		_seconds = maxf(0.2, higher * _tuning.mantle_seconds)
		_mover.velocity = Vector3.ZERO
		Audio.play(&"land", _player.global_position, 0.5)
		return true
	return false


## How far he has to stretch to look over the wall in front of him; 0: there is none, or it is too high.
func over_the_wall() -> float:
	var ahead := Basis(Vector3.UP, _player.yaw) * Vector3.FORWARD * _tuning.radius
	var eyes := _mover.global_position + Vector3.UP * _tuning.eye_height
	for part: float in [1.3, 1.9]:           # (a wall is thin)
		_ray.from = eyes + ahead * part + Vector3.UP * _tuning.tiptoe
		_ray.to = eyes + ahead * part + Vector3.DOWN * 0.1
		var hit := _player.get_world_3d().direct_space_state.intersect_ray(_ray)
		if not hit.is_empty():
			return minf((hit["position"] as Vector3).y - eyes.y + OVER, _tuning.tiptoe)
	return 0.0


## Walks up a small step instead of stubbing his toes on it.
func step_up(way: Vector3, delta: float) -> void:
	if way.length() < 0.1:
		return
	var motion := way.normalized() * maxf(_mover.velocity.length() * delta, 0.06 * _player.size)
	var at := _mover.global_transform
	if not _mover.test_move(at, motion, _ahead) or _ahead.get_normal().y > 0.7 or LooseThing.of(_ahead.get_collider() as Node) != null:
		return
	if _mover.test_move(at, Vector3.UP * _tuning.step_height):
		return
	at.origin.y += _tuning.step_height
	var onto := motion.normalized() * (motion.length() + 0.1)
	if _mover.test_move(at, onto):
		return
	at.origin += onto
	if not _mover.test_move(at, Vector3.DOWN * (_tuning.step_height + 0.05), _below) or _below.get_normal().y < 0.7:
		return
	var rise := _tuning.step_height + _below.get_travel().y
	if rise >= 0.03:
		var lands := at.origin + _below.get_travel()
		_player.lag.add(_mover.global_position - lands, _tuning.step_height * 2.0)
		_mover.global_position = lands
