class_name PlayerLedge
extends RefCounted
## The local player's feet on small steps, and his hands on an edge: he walks up the first and pulls himself over the second
## (a rock, the deck, its walls and rails), down onto the floor behind it if there is one. In the frame he is in: whoever
## grabs a Ride is on it from that moment, so it may roll.

const CLEAR := 0.06                 ## metres his feet pass over an edge
const OVER := 0.12                  ## and his eyes over a wall
const BEYOND: Array[float] = [0.04, 0.16, 0.28, 0.4, 0.52, 0.64, 0.78, 0.92]     ## metres behind its face that a top is looked for: a rail is thin, a deck may lie behind steps
const STANDS := 0.2                 ## metres of it there have to be, to stand on

var _player: Player
var _mover: CharacterBody3D
var _tuning: PlayerTuning
var _part := -1.0                   ## 0 to 1 while he pulls himself up
var _seconds := 1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _top_at := 0.0                  ## how high his feet go on the way
var _found: Object = null           ## what _top() hit
var _edge := Vector3.ZERO           ## where he has hold of it
var _ray := PhysicsRayQueryParameters3D.new()
var _ignored: Array[PhysicsBody3D] = []      ## the rails he passes through
var _ahead := KinematicCollision3D.new()
var _below := KinematicCollision3D.new()


func _init(player: Player) -> void:
	_player = player
	_mover = player.mover
	_tuning = player.tuning
	_ray.exclude = [_mover.get_rid()]
	_ray.collision_mask = _mover.collision_mask & ~Layers.THINGS      # (a rail that stops people is an edge like any other)


## It stops him no more, and its top is no edge to pull himself over. Forgotten when it leaves the tree: nothing here ever
## asks the mover for its exceptions (one that was freed prints an error there).
func ignore(body: PhysicsBody3D) -> void:
	if body in _ignored:
		return
	_ignored.append(body)
	_mover.add_collision_exception_with(body)
	_ray.exclude = _ray.exclude + [body.get_rid()]
	body.tree_exiting.connect(_forget.bind(body, body.get_rid()), CONNECT_ONE_SHOT)


func _forget(body: PhysicsBody3D, gone: RID) -> void:
	_ignored.erase(body)
	_mover.remove_collision_exception_with(body)
	_ray.exclude = _ray.exclude.filter(func(one: RID) -> bool: return one != gone)


func climbs() -> bool:
	return _part >= 0.0


func stop() -> void:
	_part = -1.0


## Where his hands are on the edge while he pulls himself up, in his frame; INF: he doesn't.
func edge() -> Vector3:
	return _edge if _part >= 0.0 and _part < 0.75 else Vector3.INF


## Up, over, and down onto what lies behind it.
func step(delta: float) -> void:
	_part = minf(1.0, _part + delta / _seconds)
	var up := smoothstep(0.0, 0.64, _part)       # (gently at first: his hands are on the edge before he goes up)
	var over := smoothstep(0.4, 0.92, _part)
	var down := smoothstep(0.78, 1.0, _part)
	_mover.global_position = Vector3(lerpf(_from.x, _to.x, over), lerpf(_from.y, _top_at, up) + (_to.y - _top_at) * down, lerpf(_from.z, _to.z, over))
	if _part >= 1.0:
		_part = -1.0
		_player.on_floor = false
		_mover.velocity = (_to - _from).slide(Vector3.UP).normalized() * _tuning.walk_speed * 0.4


## way: where he wants to go (flat, in his frame). From the ground, an edge as high as a jump and his arms reach; in the air,
## as high as his arms do. Of all he could get onto there, steps included, he takes the highest: so one jump at the truck's
## side gets him over its wall or up its treads onto the planks.
func grab(way: Vector3, in_the_air := false) -> bool:
	var highest := _tuning.mantle_air if in_the_air else _tuning.mantle_height
	var feet := _mover.global_position
	var at := _mover.global_transform
	way = way.normalized()
	if not _mover.test_move(at, way * _tuning.mantle_reach, _ahead):
		return false                    # nothing in the way: just jump
	if LooseThing.of(_ahead.get_collider() as Node) != null:
		return false
	var wall := feet + way * (_ahead.get_travel().slide(Vector3.UP).length() + _tuning.radius)
	var best := -INF
	var rise := Vector3.ZERO
	var lands := Vector3.ZERO
	var onto: Ride = null
	for beyond: float in BEYOND:
		var top := _top(wall + way * beyond, feet.y, highest)
		if top.y <= best + 0.05 or _is_a_roof(top, feet):
			continue
		var up := Vector3.UP * (top.y - feet.y + CLEAR)
		var over := Vector3(top.x - feet.x, 0.0, top.z - feet.z)
		if _mover.test_move(at, up) or _mover.test_move(at.translated(up), over):
			continue
		var further := _behind(at.translated(up + over), way)
		if further == Vector3.ZERO and absf(_top(wall + way * (beyond + STANDS), feet.y, highest).y - top.y) > 0.12:
			continue                    # (too thin to stand on, and nothing behind it)
		best = top.y
		rise = up
		lands = up + over + further
		onto = Ride.of(_found)
		_edge = top
	if best == -INF:
		return false
	_from = feet
	_to = feet + lands
	_top_at = feet.y + rise.y
	if onto != null and onto != _player.ride and not onto.is_tipped():
		var into := onto.global_transform.affine_inverse() * _player.frame()
		_player.change_to(onto)
		_from = _mover.global_position
		_to = _from + into.basis * lands
		_top_at = (_from + into.basis * rise).y
		_edge = _from + into.basis * (_edge - feet)
	_part = 0.0
	_player.on_floor = false
	_seconds = maxf(0.25, (rise.y + (rise.y - lands.y) * 0.5) * _tuning.mantle_seconds)
	_mover.velocity = Vector3.ZERO
	Audio.play(&"climb", _player.global_position)
	return true


## From the ground beside a truck its walls are the way up; its roof is reached from its bed.
func _is_a_roof(top: Vector3, feet: Vector3) -> bool:
	var ride := Ride.of(_found)
	if ride == null or top.y == -INF:
		return false
	var seen := ride.global_transform.affine_inverse()
	return (seen * feet).y < ride.deck_height - 0.2 and (seen * top).y > ride.deck_height + _tuning.mantle_over_deck


## The top of what is there, between a step over his feet and as high as he reaches; -INF: none. _found is what it is.
func _top(spot: Vector3, floor_at: float, highest: float) -> Vector3:
	_ray.from = Vector3(spot.x, floor_at + highest + 0.02, spot.z)
	_ray.to = Vector3(spot.x, floor_at + _tuning.step_height, spot.z)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return Vector3(spot.x, -INF, spot.z)
	_found = hit["collider"] as Object
	return hit["position"]


## On top of a rail or a wall with a floor behind it, he goes on over and down to that. How far, from on top of it.
func _behind(on_top: Transform3D, way: Vector3) -> Vector3:
	var further := way * (_tuning.radius * 2.0 + 0.1)
	if _mover.test_move(on_top, further):
		return Vector3.ZERO
	if not _mover.test_move(on_top.translated(further), Vector3.DOWN * _tuning.vault_drop, _below) or _below.get_normal().y < 0.7:
		return Vector3.ZERO             # (nothing to stand on there: he stays on top)
	return further + _below.get_travel() + Vector3.UP * 0.01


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
	if not _mover.test_move(at, motion, _ahead) or LooseThing.of(_ahead.get_collider() as Node) != null:
		return
	if _ahead.get_normal().y > 0.7:      # (ground, or the edge of a narrow step he stands on: is there a step behind it?)
		var over := at.translated(Vector3.UP * 0.12)
		if _mover.test_move(at, Vector3.UP * 0.12) or not _mover.test_move(over, motion + motion.normalized() * 0.06, _ahead) or _ahead.get_normal().y > 0.7:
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
