class_name KeeperMind
extends RefCounted
## What a keeper does, on the host: at his post he watches whoever is near, then turns to his work, by turns. What he sees
## taken, a fist, something thrown at him, or his things broken makes him angry: he shouts, takes the broom and goes after
## whoever it was, on his own lot only. He can be knocked over. The buyer goes and looks at the cargo.

const LOOKS_EVERY := 0.2
const THERE := 0.25                 ## metres

var target: Player = null           ## whom he is after
var anger := 0.0                    ## seconds left of it
var fury := 0                       ## how often he has been floored
var furious := false                ## it doesn't pass while they are here: his pump is gone
var loot: Dictionary[int, int] = {}              ## taken behind his back (the thing's instance id, and the thief's): he minds once he sees it in those hands
var his: Dictionary[int, Vector3] = {}           ## what lay about his place when the run began (by instance id), and where
var map: KeeperMap

var _keeper: Keeper
var _place: TripPlace
var _stop: int
var _tuning := KeeperTuning.standard()
var _errands: Array[Callable] = []  ## what he does next, once he is there or done
var _to := Vector3.ZERO             ## where he walks
var _next := Vector3.ZERO           ## the next bit of the way there
var _look_in := 0.0
var _left := 0.0                    ## seconds until what he does now is over
var _swing := -1.0                  ## seconds until the broom lands; under 0: he isn't swinging
var _rests := 0.0                   ## and before he may again
var _staggers := 0.0
var _near: Player = null            ## the player nearest to him
var _talk_in := 2.0
var _glance_in := 4.0               ## seconds until he turns to his work, or back to whoever is there
var _glance := 0.0
var _works := false                 ## he has turned away to his work, and sees nothing behind him
var _side := 1.0
var _faces := Vector3.INF           ## what he looks at; INF: his glance


func _init(keeper: Keeper, place: TripPlace, stop: int) -> void:
	_keeper = keeper
	_place = place
	_stop = stop
	map = KeeperMap.new(place.stops[stop].global_transform)
	for thing: Thing in Thing.all:
		if place.stops[stop].is_ancestor_of(thing):
			his[thing.get_instance_id()] = thing.global_position


# --- What happens to him ----------------------------------------------------------------------------------------------------

func paid(by: Player, what: Vector3) -> void:
	if _keeper.doing != Keeper.Doing.STANDS:
		return
	_faces = by.eyes()
	_works = false
	_glance_in = 2.5
	var far := by.global_position.distance_to(_keeper.global_position) > _tuning.waves_from
	_tell(Keeper.Sign.WAVES if far else Keeper.Sign.POINTS, what)
	_speak()
	_errands.append(func() -> void: _tell(Keeper.Sign.NODS))
	_left = 1.7 if far else 1.1


func refuses(by: Player) -> void:
	_faces = by.eyes()
	_tell(Keeper.Sign.REFUSES)
	_speak(true)


## He knows who did it: he shouts and points first, and then he comes. by null: he has nobody to go after.
func notice(by: Player) -> void:
	_errands.clear()
	if by != null:
		target = by
	var at_it := _keeper.is_cross and anger > 0.0
	anger = _tuning.angry_for
	if at_it or _keeper.doing == Keeper.Doing.LIES:       # (he is after somebody already, or comes once he is up)
		_speak(true)
		return
	_keeper.doing = Keeper.Doing.SHOUTS
	_left = _tuning.shouts_for
	_works = false
	if target != null:
		_faces = target.eyes()
		_tell(Keeper.Sign.POINTS, target.eyes())
	_speak(true)


## Is this one before his eyes right now? One ray, when something has happened: never every step.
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


## By hand. A shove makes him stagger, that is all; a fist floors him, and he minds.
func shoved(by: Player, way: Vector3) -> void:
	if _keeper.doing == Keeper.Doing.LIES:
		return
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	if way.length() >= _tuning.punch_minds:
		floor_him(flat * _tuning.punched_flies, by)
		_mind(by)
		return
	_push(flat * _tuning.shove_speed * clampf(way.length(), 0.6, 1.6))
	if by != null:
		_faces = by.eyes()
	_speak()


func hit_by(what: Node3D) -> void:
	var thing := Thing.of_node(what)
	if thing == null or thing.held_by != null or _keeper.doing == Keeper.Doing.LIES:
		return
	var comes := thing.true_velocity() - _keeper.velocity
	var towards := comes.dot((_keeper.global_position + Vector3.UP * 0.8 - thing.middle()).normalized())
	if towards < Thing.TUNING.hits_from:
		return
	var weight := maxf(thing.def.mass, thing.def.hits_like)
	var blow := comes.normalized() * towards * weight
	var by := thing.thrown_by
	thing.knock(-comes * thing.def.mass * 1.2)
	if Hits.floors(blow.length()):
		floor_him(blow / _tuning.mass * 4.0, by)
	else:
		_push(Vector3(blow.x, 0.0, blow.z).limit_length(_tuning.shove_speed))
	if by != null:                 # (thrown at him, whatever it was)
		_mind(by)
	else:
		_speak()


## push: a speed.
func floor_him(push: Vector3, by: Player = null) -> void:
	_swing = -1.0
	_left = _tuning.down_for
	_keeper.doing = Keeper.Doing.LIES
	_keeper.velocity = push.limit_length(7.0) + Vector3.UP * 1.5
	fury = mini(fury + 1, _tuning.fury_most)
	if by != null:
		target = by
	anger = _tuning.angry_for
	_speak()


## The buyer: the goods are here, at this place in the world. He walks up, looks them over, nods and steps aside.
func receive(cargo: Vector3, aside: Transform3D) -> void:
	_errands = [
		func() -> void: _walk(_beside(cargo)),
		func() -> void:
			_faces = cargo + Vector3.UP * _tuning.peers_at
			_keeper.doing = Keeper.Doing.PEERS
			_left = _tuning.peers_for
			_speak(),
		func() -> void:
			_tell(Keeper.Sign.NODS)
			_speak()
			Net.tell_all(_keeper, &"has_seen_it")
			_left = 1.2,
		func() -> void:
			_faces = Vector3.INF
			_keeper.post = aside
			_walk(aside.origin),
	]
	_left = 0.8


func _beside(cargo: Vector3) -> Vector3:
	var from := _keeper.global_position - cargo
	return Vector3(cargo.x, _keeper.global_position.y, cargo.z) + Vector3(from.x, 0.0, from.z).normalized() * _tuning.peers_from


## Whoever did that to him is told to the keepers, who tell the rules: he sells nothing any more.
func _mind(by: Player) -> void:
	var all := _keeper.get_parent() as Keepers
	if all != null:
		all.anger(_stop, by)
	else:
		notice(by)


# --- Every step ---------------------------------------------------------------------------------------------------------------

func step(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOKS_EVERY
		_look_about()
	if _near == null:
		return
	if not map.is_ready:
		map.make(_keeper.get_world_3d().direct_space_state)
	_left -= delta
	_rests -= delta
	_staggers -= delta
	if anger > 0.0 and not furious:
		anger -= delta
	var way := Vector3.ZERO
	match _keeper.doing:
		Keeper.Doing.STANDS, Keeper.Doing.PEERS:
			_stand(delta)
		Keeper.Doing.WALKS:
			way = _along(_tuning.walk_speed)
		Keeper.Doing.CHASES:
			way = _hunt(delta)
		Keeper.Doing.SHAKES:
			if _left <= 0.0:
				_chase()
		Keeper.Doing.SHOUTS:
			if is_instance_valid(target):
				_faces = target.eyes()
			if _left <= 0.0:
				_chase()
		Keeper.Doing.LIES:
			if _left <= 0.0 and _keeper.is_on_floor():
				_chase()
	_turn(delta, way)
	_move(delta, way)


func _look_about() -> void:
	_near = nearest(_tuning.wakes)
	if _near == null:
		if _keeper.doing != Keeper.Doing.STANDS or _errands.size() > 0:
			_go_home_at_once()
		return
	map.mind_rides()
	for ride: Ride in Ride.all:
		if ride.velocity.length() > _tuning.truck_hits_from and _keeper.doing != Keeper.Doing.LIES \
				and KeeperMap.is_over(ride, ride.global_transform.affine_inverse() * _keeper.global_position, _tuning.radius):
			var driver := _place.truck.seats.driver() if _place.truck != null else null
			floor_him(ride.velocity * 0.6, driver)
			_mind(driver)
	_look_for_his_things()
	if _keeper.doing in [Keeper.Doing.WALKS, Keeper.Doing.CHASES]:
		_next = map.towards(_keeper.global_position, _to)


## What was taken behind his back, or what lay about his place, in somebody's hands before his eyes; and whoever blew up
## his pump, for as long as they stay.
func _look_for_his_things() -> void:
	if _keeper.is_cross or _keeper.doing in [Keeper.Doing.LIES, Keeper.Doing.SHOUTS]:
		return
	for id: int in loot.keys():
		var thing := instance_from_id(id) as Thing
		var who := instance_from_id(loot[id]) as Player
		if thing == null or who == null:
			loot.erase(id)
		elif thing.held_by != null and thing.held_by == Hands.of(who) and map.holds(who.global_position) and sees(who):
			loot.clear()
			_mind(who)
			return
	for player: Player in Player.everyone:   # (to pick his things up and throw them about is one thing, to walk off with them another)
		var hands := Hands.of(player)
		if hands == null or not map.holds(player.global_position):
			continue
		for hold: HandsHold in hands.holds:
			var id := hold.thing.get_instance_id() if hold.thing != null else 0
			if his.has(id) and player.global_position.distance_to(his[id]) > _tuning.carries_off and sees(player):
				his.erase(id)
				_mind(player)
				return
	if furious and _place.run.stop_here() == _stop and map.holds(_near.global_position) and not _near.ghost and sees(_near):
		notice(_near)


func nearest(within: float) -> Player:
	var best: Player = null
	var least := within
	for player: Player in Player.everyone:
		var far := player.global_position.distance_to(_keeper.global_position)
		if far < least:
			least = far
			best = player
	return best


## Everybody has gone: nobody sees how he gets there, and the ground may be gone, too.
func _go_home_at_once() -> void:
	_errands.clear()
	_calm_down()
	_keeper.doing = Keeper.Doing.STANDS
	_keeper.velocity = Vector3.ZERO
	_keeper.global_position = _keeper.post.origin
	_keeper.yaw = _keeper.post.basis.get_euler().y


func _stand(delta: float) -> void:
	if _left <= 0.0:
		_keeper.doing = Keeper.Doing.STANDS
		if not _errands.is_empty():
			(_errands.pop_front() as Callable).call()
			return
	if _keeper.doing == Keeper.Doing.PEERS:
		return
	_glance_in -= delta
	if _glance_in <= 0.0:                    # (a slow rhythm anybody can read: he watches, then he has his back to you)
		_works = not _works
		var time := _tuning.works_for if _works else _tuning.watches_for
		_glance_in = randf_range(time.x, time.y)
		_side = -_side
		_glance = _side * _tuning.looks_away if _works else 0.0
		_faces = Vector3.INF
	var far := _near.global_position.distance_to(_keeper.global_position)
	if far < _tuning.looks_from and not _works:
		_faces = _near.eyes()
	_talk_in -= delta
	if _talk_in <= 0.0 and far < _tuning.talks_from:
		_speak()


func _hunt(delta: float) -> Vector3:
	if anger <= 0.0 or _place.run.stop_here() != _stop:
		_calm_down()
		_walk(_keeper.post.origin)
		return Vector3.ZERO
	if _swing >= 0.0:
		_swing -= delta
		if _swing < 0.0:
			_land_it()
		return Vector3.ZERO
	if not is_instance_valid(target) or target.ghost or target not in Player.everyone:
		target = _near if furious and _near != null and not _near.ghost and _near != target else null
		if target == null:
			anger = 0.0
		return Vector3.ZERO
	var him := target.place().origin
	_faces = target.eyes()
	_to = map.inside(him)
	var flat := Vector2(him.x - _keeper.global_position.x, him.z - _keeper.global_position.z).length()
	if target.down:
		_rests = _tuning.spares
	if _rests > 0.0 and flat < _tuning.swing_reach:       # (he lets him get up and run)
		return Vector3.ZERO
	if target.can_act() and target.seat == null and flat < _tuning.swing_from \
			and absf(him.y - _keeper.global_position.y) < _tuning.swing_height:
		if _rests <= 0.0:
			_swing = _tuning.swing_winds
			_tell(Keeper.Sign.SWINGS)
		return Vector3.ZERO
	var way := _along(_tuning.chase_speed * (1.0 + _tuning.fury * fury))
	if way == Vector3.ZERO:                  # (he is out of reach: over the edge, or up on the truck)
		_shake(_tuning.shakes)
	return way


## Whoever is before the broom gets it, thief or not.
func _land_it() -> void:
	_rests = _tuning.swing_rests
	var at := _keeper.global_position
	var ahead := Basis(Vector3.UP, _keeper.yaw) * Vector3.FORWARD
	var hit: Player = null
	var least := _tuning.swing_reach
	for player: Player in Player.everyone:
		var to := player.place().origin - at
		var flat := Vector3(to.x, 0.0, to.z)
		if player.down or player.seat != null or absf(to.y) > _tuning.swing_height or flat.length() > least \
				or flat.normalized().dot(ahead) < _tuning.swing_wide:
			continue
		least = flat.length()
		hit = player
	if hit != null:
		Hits.strike(hit, (ahead + Vector3.UP * 0.25).normalized() * _tuning.swing_blow)
		Net.tell_all(_keeper, &"lands", [hit.global_position + Vector3.UP])
		anger -= _tuning.vents if hit == target and not furious else 0.0
		_shake(_tuning.gloats)


func _chase() -> void:
	_keeper.is_cross = true
	_keeper.doing = Keeper.Doing.CHASES
	_next = _keeper.global_position
	_look_in = 0.0


func _shake(time: float) -> void:
	_keeper.doing = Keeper.Doing.SHAKES
	_left = time
	if _talk_in < _tuning.talks_every.x:
		_speak()


func _calm_down() -> void:
	target = null
	anger = 0.0
	_keeper.is_cross = false
	_faces = Vector3.INF


func _walk(to: Vector3) -> void:
	_to = map.free_near(to, _keeper.global_position) if to != _keeper.post.origin else to
	_next = map.towards(_keeper.global_position, _to)
	_keeper.doing = Keeper.Doing.WALKS


## Which way and how fast; zero: he can't get nearer.
func _along(speed: float) -> Vector3:
	var gap := _next - _keeper.global_position
	gap.y = 0.0
	if gap.length() < THERE:
		var rest := _to - _keeper.global_position
		_next = map.towards(_keeper.global_position, _to)
		gap = _next - _keeper.global_position
		gap.y = 0.0
		if Vector2(rest.x, rest.z).length() < THERE or gap.length() < THERE:
			if _keeper.doing == Keeper.Doing.WALKS:
				_keeper.doing = Keeper.Doing.STANDS
				_left = 0.0
			return Vector3.ZERO
	return gap.normalized() * speed


# --- His body ---------------------------------------------------------------------------------------------------------------------

func _turn(delta: float, way: Vector3) -> void:
	if _keeper.doing == Keeper.Doing.LIES:
		return
	var yaw := _keeper.post.basis.get_euler().y + _glance
	var pitch := 0.0
	if _faces != Vector3.INF and (_keeper.doing != Keeper.Doing.WALKS):
		var to := _faces - (_keeper.global_position + Vector3.UP * 1.1)
		yaw = atan2(-to.x, -to.z)
		pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.8, 0.8)
	elif way != Vector3.ZERO:
		yaw = atan2(-way.x, -way.z)
	elif _works and _keeper.doing == Keeper.Doing.STANDS:
		pitch = _tuning.looks_down
	var part := 1.0 - exp(-_tuning.turns * (2.0 if anger > 0.0 else 1.0) * delta)
	_keeper.yaw = lerp_angle(_keeper.yaw, yaw, part)
	_keeper.pitch = lerpf(_keeper.pitch, pitch, part)


func _move(delta: float, way: Vector3) -> void:
	var speed := Vector3(_keeper.velocity.x, 0.0, _keeper.velocity.z)
	if _keeper.doing == Keeper.Doing.LIES:
		if _keeper.is_on_floor():
			speed = speed.move_toward(Vector3.ZERO, _tuning.tumble_drag * delta)
	elif _staggers > 0.0:
		speed = speed.move_toward(Vector3.ZERO, _tuning.tumble_drag * delta)
	else:
		speed = _mind_people(speed.move_toward(way, _tuning.acceleration * delta))
	if speed.is_zero_approx() and _keeper.is_on_floor() and _keeper.velocity.y <= 0.0:
		_keeper.velocity = Vector3.ZERO
		return
	_keeper.velocity = Vector3(speed.x, maxf(_keeper.velocity.y - _tuning.gravity * delta, -20.0), speed.z)
	_keeper.move_and_slide()
	_stay_on_the_lot()


## Nobody stands inside anybody: he gives way, so a friend can hold him up.
func _mind_people(speed: Vector3) -> Vector3:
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


func _stay_on_the_lot() -> void:
	if _keeper.global_position.y < _keeper.post.origin.y - _tuning.falls_most:       # (no ground under him: never out of the world)
		_keeper.velocity = Vector3.ZERO
		_keeper.global_position = _keeper.post.origin
	if not map.holds(_keeper.global_position):
		var back := map.inside(_keeper.global_position)
		_keeper.global_position = Vector3(back.x, _keeper.global_position.y, back.z)


func _push(speed: Vector3) -> void:
	_keeper.velocity += speed
	_staggers = _tuning.stagger_for


# --- What he says ---------------------------------------------------------------------------------------------------------------------

func _speak(shouts := anger > 0.0) -> void:
	_talk_in = randf_range(_tuning.talks_every.x, _tuning.talks_every.y)
	Net.tell_all(_keeper, &"speaks", [shouts])


func _tell(what: Keeper.Sign, at := Vector3.ZERO) -> void:
	Net.tell_all(_keeper, &"signs", [what, at])
