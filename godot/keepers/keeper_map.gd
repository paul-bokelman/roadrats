class_name KeeperMap
extends RefCounted
## One lot as squares he can or can't stand on, for finding a way out of a shop and round what is parked. The host makes it
## once, a strip on every step, from what stands there; the truck and the trailer are drawn in while they stand still.

const LOW := 0.1                    ## metres over the ground: a door sill is lower, a kerb is not
const HIGH := 1.5
const MOVED := 0.4
const STRIPS := 2                   ## of squares, each step

var is_ready := false

var _tuning := KeeperTuning.standard()
var _place: Transform3D             ## of the stop
var _grid := AStarGrid2D.new()
var _next := 0                      ## the strip to look at
var _parked: Dictionary[Ride, Vector3] = {}
var _under: Array[Vector2i] = []    ## squares a ride stands on, and nothing else
var _shape := CylinderShape3D.new()
var _look := PhysicsShapeQueryParameters3D.new()


func _init(place: Transform3D) -> void:
	_place = place
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((_tuning.lot.size / _tuning.cell).ceil()))
	_grid.cell_size = Vector2.ONE * _tuning.cell
	_grid.offset = _tuning.lot.position + _grid.cell_size * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_shape.radius = _tuning.radius + 0.05
	_shape.height = HIGH - LOW
	_look.shape = _shape
	_look.collision_mask = Layers.WORLD


## Looks at the next strips.
func make(space: PhysicsDirectSpaceState3D) -> void:
	for i in STRIPS:
		if _next >= _grid.region.size.x:
			is_ready = true
			return
		for y in _grid.region.size.y:
			var id := Vector2i(_next, y)
			var at := _grid.get_point_position(id)
			_look.transform = _place * Transform3D(Basis.IDENTITY, Vector3(at.x, (LOW + HIGH) * 0.5, at.y))
			_grid.set_point_solid(id, not space.intersect_shape(_look, 1).is_empty())
		_next += 1


func mind_rides() -> void:
	if not is_ready:
		return
	var changed := _parked.size() != Ride.all.size()
	for ride: Ride in Ride.all:
		if not changed and ride.global_position.distance_to(_parked.get(ride, Vector3.INF)) > MOVED:
			changed = true
	if not changed:
		return
	for id: Vector2i in _under:
		_grid.set_point_solid(id, false)
	_under.clear()
	_parked.clear()
	for ride: Ride in Ride.all:
		_parked[ride] = ride.global_position
		_cover(ride)


func _cover(ride: Ride) -> void:
	var seen := ride.global_transform.affine_inverse() * _place
	var box := ride.deck.outline
	var middle := _id(_flat(ride.global_transform * box.get_center()))
	var far := ceili(Vector2(box.size.x, box.size.z).length() * 0.5 / _tuning.cell) + 1
	for x in range(maxi(middle.x - far, 0), mini(middle.x + far + 1, _grid.region.size.x)):
		for y in range(maxi(middle.y - far, 0), mini(middle.y + far + 1, _grid.region.size.y)):
			var id := Vector2i(x, y)
			var at := _grid.get_point_position(id)
			if is_over(ride, seen * Vector3(at.x, 0.0, at.y), _shape.radius) and not _grid.is_point_solid(id):
				_grid.set_point_solid(id)
				_under.append(id)


## Whether that place, seen from it, is over or under it, or this far beside it.
static func is_over(ride: Ride, at: Vector3, margin: float) -> bool:
	var box := ride.deck.outline
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(margin).has_point(Vector2(at.x, at.z))


## The next place to walk to on the way there, in the world: as far along it as he can go straight. to itself once nothing is
## in between.
func towards(from: Vector3, to: Vector3) -> Vector3:
	var here := _flat(from)
	var there := _flat(to)
	if not is_ready or _is_clear(here, there):
		return to
	var path := _grid.get_point_path(_free(here, here), _free(there, here), true)
	for i in range(path.size() - 1, 0, -1):
		if i == 1 or _is_clear(here, path[i]):
			return _world(path[i], from.y)
	return from if path.size() <= 1 else _world(path[0], from.y)


## The free place nearest to there; of two as near, the one nearer to him.
func free_near(there: Vector3, from: Vector3) -> Vector3:
	return _world(_grid.get_point_position(_free(_flat(there), _flat(from))), there.y) if is_ready else there


func holds(at: Vector3, margin := 0.0) -> bool:
	return _tuning.lot.grow(margin).has_point(_flat(at))


## The same place, or the nearest on the lot.
func inside(at: Vector3) -> Vector3:
	var lot := _tuning.lot.grow(-0.3)
	return _world(_flat(at).clamp(lot.position, lot.end), at.y)


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var count := ceili(from.distance_to(to) / (_tuning.cell * 0.5))
	for i in range(1, count + 1):
		if _grid.is_point_solid(_id(from.lerp(to, i / float(count)))):
			return false
	return true


func _free(there: Vector2, from: Vector2) -> Vector2i:
	var middle := _id(there)
	if not _grid.is_point_solid(middle):
		return middle
	for ring in range(1, 14):
		var best := middle
		var least := INF
		for x in range(-ring, ring + 1):
			for y in ([-ring, ring] if absi(x) < ring else range(-ring, ring + 1)):
				var id := middle + Vector2i(x, y)
				if _grid.is_in_boundsv(id) and not _grid.is_point_solid(id):
					var at := _grid.get_point_position(id)
					var far := at.distance_to(there) + at.distance_to(from) * 0.2
					if far < least:
						least = far
						best = id
		if least < INF:
			return best
	return middle


func _id(at: Vector2) -> Vector2i:
	return Vector2i(((at - _tuning.lot.position) / _tuning.cell).floor()).clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


func _flat(at: Vector3) -> Vector2:
	var here := _place.affine_inverse() * at
	return Vector2(here.x, here.z)


func _world(at: Vector2, height: float) -> Vector3:
	var there := _place * Vector3(at.x, 0.0, at.y)
	return Vector3(there.x, height, there.z)
