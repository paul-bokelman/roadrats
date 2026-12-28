class_name Tumbleweeds
extends Node3D
## Now and then a gust rolls a few tumbleweeds across the road ahead of the rig. Only to be seen: they are no things, nothing
## is sent, every machine has its own gusts. Between two gusts nothing here runs; one that meets the rig is gone in a puff.

const WEED: PackedScene = preload("res://kit/models/desert/tumbleweed.glb")
const EVERY := Vector2(22.0, 50.0)          ## seconds between two gusts
const MANY := Vector2i(2, 5)
const AHEAD := Vector2(38.0, 85.0)          ## metres before the truck, along the road
const BESIDE := 24.0                        ## metres from the road's middle that they come from, and go to
const BLOWS := Vector2(6.5, 10.5)           ## metres a second
const SIZE := Vector2(1.2, 1.9)             ## of the kit's (0.6 across)
const RADIUS := 0.3
const MEETS := 2.4                          ## metres from a ride's middle line

class Weed:
	var node: Node3D
	var goes := Vector3.ZERO
	var radius := 0.4
	var hops := 0.0
	var left := 0.0                          ## metres to go

var _desert: Desert
var _truck: Truck
var _weeds: Array[Weed] = []
var _wait := Timer.new()
var _clock := 0.0


func setup(desert: Desert, truck: Truck) -> void:
	name = "Tumbleweeds"
	_desert = desert
	_truck = truck
	_wait.one_shot = true
	_wait.timeout.connect(gust)
	add_child(_wait)
	_wait.start(randf_range(EVERY.x, EVERY.y) * 0.4)
	set_process(false)


## A gust, now.
func gust() -> void:
	if not is_instance_valid(_truck) or not is_instance_valid(_desert):
		return
	var road := _desert.road
	var side := 1.0 if randf() < 0.5 else -1.0
	var from := road.nearest(_truck.global_position) + signf(_truck.forward_speed() + 0.01) * randf_range(AHEAD.x, AHEAD.y)
	for i in randi_range(MANY.x, MANY.y):
		var there := road.at(clampf(from + randf_range(-9.0, 9.0), 0.0, road.length))
		var weed := Weed.new()
		weed.node = WEED.instantiate() as Node3D
		weed.radius = RADIUS * randf_range(SIZE.x, SIZE.y)
		weed.node.scale = Vector3.ONE * weed.radius / RADIUS
		weed.goes = (-there.basis.x * side).rotated(Vector3.UP, randf_range(-0.35, 0.35)) * randf_range(BLOWS.x, BLOWS.y)
		weed.hops = randf_range(0.0, TAU)
		weed.left = BESIDE * 2.0 + randf_range(0.0, 14.0)
		add_child(weed.node)
		weed.node.global_position = there.origin + there.basis.x * side * (BESIDE + i * 3.5 + randf_range(0.0, 5.0))
		_weeds.append(weed)
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	for i in range(_weeds.size() - 1, -1, -1):
		var weed := _weeds[i]
		var at := weed.node.global_position + weed.goes * delta
		var hop := absf(sin(_clock * 3.1 + weed.hops)) * weed.radius * 1.4
		at.y = _desert.height(at.x, at.z) + weed.radius + hop
		weed.node.global_position = at
		weed.node.global_basis = Basis(Vector3.UP.cross(weed.goes).normalized(), weed.goes.length() * delta / weed.radius) * weed.node.global_basis
		weed.left -= weed.goes.length() * delta
		var met := _meets(at)
		if met:
			DustPuff.burst(self, at, 0.4)
		if met or weed.left <= 0.0:
			weed.node.queue_free()
			_weeds.remove_at(i)
	if _weeds.is_empty():
		set_process(false)
		_wait.start(randf_range(EVERY.x, EVERY.y))


## It has run into the truck or the trailer.
func _meets(at: Vector3) -> bool:
	for ride: Ride in Ride.all:
		var seen := ride.global_transform.affine_inverse() * at
		if absf(seen.x) < MEETS * 0.6 and seen.z > ride.deck.outline.position.z - 0.6 and seen.z < ride.deck.outline.end.z + 0.6 and absf(seen.y) < 3.0:
			return true
	return false
