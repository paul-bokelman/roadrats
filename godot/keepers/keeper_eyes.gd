class_name KeeperEyes
extends RefCounted
## What a keeper sees, on the host: who is before his eyes, before his broom and in his way, which things are his, and who has one that he must
## not have. He looks when something has happened, or five times a second while somebody is near: never every step.

var loot: Dictionary[int, int] = {}              ## taken behind his back (the thing's instance id, and the thief's): he minds once he sees it in those hands
var his: Dictionary[int, Vector3] = {}           ## what lay about his place when the run began (by instance id), and where

var _keeper: Keeper
var _tuning := KeeperTuning.standard()


func _init(keeper: Keeper, stop: Stop) -> void:
	_keeper = keeper
	for thing: Thing in Thing.all:
		if stop.is_ancestor_of(thing):
			his[thing.get_instance_id()] = thing.global_position


## Is this one before his eyes right now: he faces that way, near enough, and no wall between? One ray.
func sees(who: Player) -> bool:
	if _keeper.doing == Keeper.Doing.LIES or not is_instance_valid(who):
		return false
	var eye := _keeper.global_position + Vector3.UP * _tuning.eyes
	var to := who.eyes() - eye
	var flat := Vector3(to.x, 0.0, to.z)
	var ahead := Basis(Vector3.UP, _keeper.yaw) * Vector3.FORWARD
	if flat.length() > _tuning.sees_far or flat.normalized().dot(ahead) < cos(deg_to_rad(_tuning.sees_wide)):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, who.eyes(), Layers.WORLD | Layers.TRUCK)
	var through: Array[RID] = []
	for i in 4:                                            # (glass and wire are no wall to his eyes)
		query.exclude = through
		var hit := _keeper.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return true
		if not (hit[&"collider"] as Node).is_in_group(Kit.SEE_THROUGH):
			return false
		through.append(hit[&"rid"] as RID)
	return false


## Is it one of his: it lay about his place, or was taken from his shelf without paying.
func owns(thing: Thing) -> bool:
	return his.has(thing.get_instance_id()) or loot.has(thing.get_instance_id())


## Something was taken here behind his back: what the thief has in his hands now is what he must not be seen with.
func suspect(thief: Player) -> void:
	var hands := Hands.of(thief)
	if hands == null:
		return
	for hold: HandsHold in hands.holds:
		if hold.thing != null:
			loot[hold.thing.get_instance_id()] = thief.get_instance_id()


## Whoever he sees right now with what was taken behind his back, or walking off with what lay about his place. Null: nobody.
func catches(map: KeeperMap) -> Player:
	for id: int in loot.keys():
		var thing := instance_from_id(id) as Thing
		var who := instance_from_id(loot[id]) as Player
		if thing == null or who == null:
			loot.erase(id)
		elif thing.held_by != null and thing.held_by == Hands.of(who) and map.holds(who.global_position) and sees(who):
			loot.clear()
			return who
	for player: Player in Player.everyone:   # (to pick his things up and throw them about is one thing, to walk off with them another)
		var hands := Hands.of(player)
		if hands == null or not map.holds(player.global_position):
			continue
		for hold: HandsHold in hands.holds:
			var id := hold.thing.get_instance_id() if hold.thing != null else 0
			if his.has(id) and player.global_position.distance_to(his[id]) > _tuning.carries_off and sees(player):
				his.erase(id)
				return player
	return null


## Whoever stands nearest before the broom as it lands, thief or not. Null: it meets air.
func before_broom(ahead: Vector3) -> Player:
	var hit: Player = null
	var least := _tuning.swing_reach
	for player: Player in Player.everyone:
		var to := player.place().origin - _keeper.global_position
		var flat := Vector3(to.x, 0.0, to.z)
		if player.down or player.seat != null or absf(to.y) > _tuning.swing_height or flat.length() > least \
				or flat.normalized().dot(ahead) < _tuning.swing_wide:
			continue
		least = flat.length()
		hit = player
	return hit


## Nobody stands inside anybody: he gives way, so a friend can hold him up.
func gives_way(speed: Vector3) -> Vector3:
	for player: Player in Player.everyone:
		if player.ride != null or player.seat != null or player.down:
			continue
		var from := _keeper.global_position - player.place().origin
		var apart := Vector3(from.x, 0.0, from.z)
		var inside := _tuning.radius + player.tuning.radius - apart.length()
		if inside <= 0.0 or absf(from.y) > player.body_height():
			continue
		var out := apart.normalized() if apart.length() > 0.01 else Vector3.RIGHT
		speed += out * maxf(0.0, minf(inside * 15.0, 3.5) - speed.dot(out))
	return speed
