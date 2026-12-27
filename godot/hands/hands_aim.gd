class_name HandsAim
extends RefCounted
## What his hands would take or hit: what PlayerReach looks straight at, or else the small thing or the friend nearest to
## where he looks. Only his own machine asks.

const WALLS := Layers.WORLD | Layers.TRUCK

var thing: Thing = null
var friend: Player = null

var _player: Player
var _ray := PhysicsRayQueryParameters3D.new()


func _init(player: Player) -> void:
	_player = player
	_ray.collision_mask = WALLS


func look() -> void:
	thing = null
	friend = null
	var reach := _player.local.reach
	var most := Hands.TUNING.takes_from
	var eyes := _player.eyes()
	if is_instance_valid(reach.hit) and eyes.distance_to(reach.point) <= most:
		thing = Thing.of_node(reach.hit)
		friend = Player.of(reach.hit.get_parent() if reach.hit is CollisionShape3D else reach.hit)
	if thing != null and not thing.visible:
		thing = null
	if thing != null or friend != null:                    # (straight at it: nothing beside it counts)
		return
	friend = _somebody(most, Hands.TUNING.aim_width)
	if friend == null:
		thing = _beside(most)


## What a fist or a shove meets: a thing, a friend, or whatever part of anything has a Punchable. Null: air.
func struck() -> Node:
	look()
	var reach := _player.local.reach
	var most := Hands.TUNING.punch_reach
	var eyes := _player.eyes()
	if friend != null and eyes.distance_to(_chest(friend)) <= most + 0.2:
		return friend
	if thing != null and thing.distance_to(eyes) <= most:
		return thing
	if is_instance_valid(reach.hit) and eyes.distance_to(reach.point) <= most and Component.of(reach.hit, Punchable) != null:
		return reach.hit
	return null


## Whoever he could hand something to from his seat.
func beside_him() -> Player:
	return _somebody(Hands.TUNING.takes_from, Hands.TUNING.aim_width, true)


func _somebody(most: float, width: float, seated := false) -> Player:
	var eyes := _player.eyes()
	var way := _player.facing()
	var best: Player = null
	var nearest := most
	for other: Player in Player.everyone:
		if other == _player or other.seat != null and not seated:
			continue
		var feet := other.place().origin
		var up := other.frame().basis * Vector3.UP * other.body_height()
		var spots := Geometry3D.get_closest_points_between_segments(eyes, eyes + way * most, feet + up * 0.1, feet + up * 0.9)
		if spots[0].distance_to(spots[1]) > other.tuning.radius + width * 0.5:
			continue
		var far := eyes.distance_to(spots[0])
		if far < nearest and not _is_behind_wall(spots[1]):
			nearest = far
			best = other
	return best


func _beside(most: float) -> Thing:
	var eyes := _player.eyes()
	var way := _player.facing()
	var best: Thing = null
	var least := INF
	for one: Thing in Thing.all:
		if not one.is_free() or not one.def.is_small():
			continue
		var to := one.middle() - eyes
		var along := to.dot(way)
		if along < 0.0 or to.length() > most:
			continue
		var size := HoldPose.box(one.solid).size.length()
		var off := (to - way * along).length() - maxf(size * 0.25, Hands.TUNING.tiny - size)     # (a pill in the sand is hard to hit)
		if off < Hands.TUNING.beside and off + along * 0.05 < least and not _is_behind_wall(one.middle()):
			least = off + along * 0.05
			best = one
	return best


func _chest(other: Player) -> Vector3:
	return other.place().origin + other.frame().basis * Vector3.UP * other.body_height() * 0.6


func _is_behind_wall(at: Vector3) -> bool:
	_ray.from = _player.eyes()
	_ray.to = at.move_toward(_ray.from, 0.12)
	return not _player.get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()
