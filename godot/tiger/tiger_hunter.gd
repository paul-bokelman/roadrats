class_name TigerHunter
extends RefCounted
## What the tiger does out of its cage, on the host. It goes for the nearest, sooner for whoever hit it or stands at the door of
## its cage; swipes whoever is in reach; crouches, wiggles and pounces on whoever lies there or has nowhere to go: that kills. Meat
## comes before people, best of all in its cage. It never leaves the truck and trailer; if they throw it off, it comes back.

enum Job { ARRIVE, HUNT, POUNCE, FEAST, MEAT, ENTER, ROAD }

const OUT_FRONT := 1.75             ## before the open door, along the cage

var meats: Array[Node3D] = []

var _tiger: Tiger
var _tuning: TigerTuning
var _job := Job.HUNT
var _since := 0.0                   ## seconds in it
var _think := 0.0
var _prey: Player = null
var _meat: Node3D = null
var _hitter: Player = null
var _angry_for := 0.0               ## seconds more at him
var _way: PackedVector3Array = []   ## to walk, seen from what it is on
var _leap := Vector2i(-1, -1)       ## then
var _gathers := 0.0                 ## how long it has crouched before that leap
var _swipes := 0.0                  ## seconds until it may again
var _pounces := 0.0
var _struck := true
var _rests := 0.0                   ## it stands and looks
var _falls := 0.0                   ## how fast, on the road
var _land := Vector3.ZERO


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	_tuning = Tiger.TUNING


func was_hit(who: Player) -> void:
	_hitter = who
	_angry_for = _tuning.remembers_hit
	if not _tiger.is_busy() or _tiger.act == Tiger.Act.EAT or _tiger.act == Tiger.Act.CROUCH:
		var from := _tiger.in_frame().affine_inverse() * _place_of(who) if who != null else Vector3.RIGHT
		_tiger.does(Tiger.Act.FLINCH, signf(from.x) if from.x != 0.0 else 1.0)
		if _job == Job.POUNCE or _job == Job.MEAT:
			_turn_to(Job.HUNT)


func step(delta: float) -> void:
	_since += delta
	_swipes -= delta
	_pounces -= delta
	_angry_for -= delta
	_rests -= delta
	_tiger.temper = move_toward(_tiger.temper, 0.5 if _job == Job.MEAT and _tiger.act == Tiger.Act.EAT else 1.0, delta)
	_tiger.lies = false
	if _tiger.moves.flies():
		if _tiger.moves.fly(delta):
			_has_landed()
		return
	if _tiger.ride == null or _tiger.ride.is_tipped():
		_on_the_road(delta)
		return
	_tiger.ground.step()
	_think -= delta
	if _think <= 0.0:
		_think = _tuning.thinks_every
		_choose()
	_watch(delta)
	match _job:
		Job.ARRIVE: _arrive(delta)
		Job.HUNT, Job.ROAD: _hunt(delta)
		Job.POUNCE: _pounce(delta)
		Job.FEAST: _feast(delta)
		Job.MEAT: _go_for_meat(delta)
		Job.ENTER: _enter(delta)


func _turn_to(job: Job) -> void:
	_job = job
	_since = 0.0
	_way = PackedVector3Array()
	_leap = Vector2i(-1, -1)
	_gathers = 0.0


## It has just come out.
func comes_out() -> void:
	_turn_to(Job.ARRIVE)
	_swipes = 0.4
	_pounces = 1.0


# --- Choosing --------------------------------------------------------------------------------------------------------------------------------------------

func _choose() -> void:
	meats = meats.filter(func(each: Variant) -> bool: return is_instance_valid(each) and (each as Node3D).is_inside_tree())
	if _job in [Job.ARRIVE, Job.POUNCE, Job.ENTER] or _tiger.act in [Tiger.Act.SWIPE, Tiger.Act.MAUL]:
		return
	var meat := _best_meat()
	if meat != null:
		if _job != Job.MEAT or meat != _meat:
			_meat = meat
			_turn_to(Job.MEAT)
		return
	if _job == Job.MEAT or _job == Job.ROAD:
		if _tiger.act == Tiger.Act.EAT:
			_tiger.does(Tiger.Act.NONE)
		_turn_to(Job.HUNT)
	if _job == Job.HUNT:
		_prey = _best_prey()


## In the open cage first, else the nearest.
func _best_meat() -> Node3D:
	var best: Node3D = null
	var least := _tuning.meat_smells
	for each: Node3D in meats:
		var caged := _tiger.cage.holds(each.global_position)
		if caged and (not _tiger.cage.door_open or _tiger.cage.ride == null):
			continue
		var far := each.global_position.distance_to(_tiger.global_position) - (_tuning.meat_smells if caged else 0.0)
		if far < least and (caged or _spot_near(each.global_position, 1.1) >= 0):
			least = far
			best = each
	return best


func _best_prey() -> Player:
	var best: Player = null
	var least := INF
	var door := _tiger.cage.global_transform * Vector3(0.0, 0.6, TigerCage.DOOR_AT + 0.4)
	for who: Player in Player.everyone:
		if not TigerPeople.can_be_hunted(_tiger, who):
			continue
		var at := who.place().origin
		var far := at.distance_to(_tiger.global_position)
		far -= _tuning.likes_hitter if who == _hitter and _angry_for > 0.0 else 0.0
		far -= _tuning.likes_door if at.distance_to(door) < 1.4 else 0.0
		far -= _tuning.likes_same if who == _prey else 0.0
		if far < least:
			least = far
			best = who
	return best


## The spot to stand on for something in the world, on whichever Ride that is; -1: none.
func _spot_near(at: Vector3, within: float) -> int:
	var best := -1
	var least := within
	for ride: Ride in Ride.all:
		var there := ride.global_transform.affine_inverse() * at
		var spot := _tiger.ground.nearest(ride, there, within)
		if spot >= 0 and _tiger.ground.places[spot].distance_to(there) < least:
			least = _tiger.ground.places[spot].distance_to(there)
			best = spot
	return best


func _place_of(who: Node3D) -> Vector3:
	var at := (who as Traveller).place().origin if who is Traveller else who.global_position
	return _tiger.frame().affine_inverse() * at


func _watch(delta: float) -> void:
	var to := _tiger.in_frame() * Vector3(0.0, 0.7, 4.0)
	if _job in [Job.MEAT, Job.ENTER] and is_instance_valid(_meat):
		to = _place_of(_meat)
	elif is_instance_valid(_prey):
		to = _tiger.frame().affine_inverse() * TigerPeople.face(_prey)
	_tiger.watches = _tiger.watches.lerp(to, 1.0 - exp(-12.0 * delta))


# --- Getting there ----------------------------------------------------------------------------------------------------------------------------------------------

## Plans the way to a place in the world, over leaps if need be. Returns false if there is none.
func _plan(to: Vector3, within: float) -> bool:
	var ground := _tiger.ground
	var here := ground.nearest(_tiger.ride, _tiger.moves.at(), 0.9)
	var there := _spot_near(to, within)
	_leap = Vector2i(-1, -1)
	_way = PackedVector3Array()
	if here < 0 or there < 0:
		return false
	if ground.parts[here] != ground.parts[there]:
		_leap = ground.leap(ground.parts[here], ground.parts[there])
		if _leap.x < 0:
			return false
		there = _leap.x
	_way = ground.way(here, there)
	return true


## Along the way. Returns true at its end (after the leap, if there was one, a new plan is needed).
func _follow(fast: float, delta: float, ends_at := 0.12) -> bool:
	while _way.size() > 1 and _flat_to(_way[0]) < 0.45:
		_way.remove_at(0)
	if _way.is_empty():
		_tiger.moves.stand(delta)
		return true
	if _leap.x >= 0 and _way.size() == 1 and _flat_to(_way[0]) < 0.3:
		_gather(delta)
		return false
	if _way.size() == 1 and _flat_to(_way[0]) < ends_at:
		_tiger.moves.stand(delta)
		return true
	_tiger.moves.go(_way[0], fast, delta)
	return false


## Before a leap: it looks where it goes, and sinks. The other side may have moved, or be out of reach by now.
func _gather(delta: float) -> void:
	var ground := _tiger.ground
	var onto := ground.rides[_leap.y]
	var to := _tiger.frame().affine_inverse() * ground.in_world(_leap.y)
	_tiger.moves.stand(delta, to, 2.0)
	_tiger.low = move_toward(_tiger.low, 1.0, delta * 5.0)
	if absf(_tiger.moves.off_from(to)) > 0.35:
		return
	_gathers += delta
	if _gathers < _tuning.gathers_seconds:
		return
	_gathers = 0.0
	if Vector2(to.x, to.z).distance_to(Vector2(_tiger.moves.at().x, _tiger.moves.at().z)) < _tuning.leap_far + 0.5 and not onto.is_tipped():
		_tiger.moves.leap(onto, ground.places[_leap.y])
	_way = PackedVector3Array()
	_leap = Vector2i(-1, -1)


func _flat_to(to: Vector3) -> float:
	return Vector2(to.x - _tiger.moves.at().x, to.z - _tiger.moves.at().z).length()


func _has_landed() -> void:
	if _job == Job.POUNCE:
		_lands_on_him()


# --- Hunting -----------------------------------------------------------------------------------------------------------------------------------------------------

## Out it is: a look round and a roar, so that everybody knows.
func _arrive(delta: float) -> void:
	_tiger.low = move_toward(_tiger.low, 0.0, delta * 2.0)
	if _since < 0.45 or not _tiger.ground.is_ready:
		_tiger.moves.go(_tiger.in_frame() * Vector3(0.0, 0.0, 1.0), _tuning.creep_speed if _since < 0.45 else 0.0, delta)
		return
	_prey = _best_prey()
	_tiger.moves.stand(delta, _tiger.watches)
	if not _tiger.is_busy():
		if _since > 1.0 and _tiger.act == Tiger.Act.NONE and not _struck:
			_struck = true
			_turn_to(Job.HUNT)
			return
		_struck = false
		_tiger.does(Tiger.Act.ROAR)


func _hunt(delta: float) -> void:
	_strike()
	if _tiger.act == Tiger.Act.SWIPE:
		_tiger.moves.stand(delta, _tiger.watches if _tiger.acted < _tuning.swipe_hits else Vector3.INF, 1.5)
		return
	if _tiger.is_busy() or _rests > 0.0:
		_tiger.moves.stand(delta, _tiger.watches)
		return
	if not is_instance_valid(_prey):
		_tiger.low = move_toward(_tiger.low, 0.0, delta)
		_prowl(delta)
		return
	var him := _place_of(_prey)
	var off := him - _tiger.moves.at()
	var far := Vector2(off.x, off.z).length()
	if _can_pounce(him, off, far):
		_turn_to(Job.POUNCE)
		_tiger.does(Tiger.Act.CROUCH)
		return
	if far < _tuning.swipe_reach and absf(off.y) < 0.9:
		_tiger.low = move_toward(_tiger.low, 0.0, delta * 3.0)
		_tiger.moves.stand(delta, him, 1.6)
		var round_to := _tiger.moves.off_from(him)
		if _swipes <= 0.0 and absf(round_to) < _tuning.swipe_wide * 0.7 and not _prey.down:
			_swipes = _tuning.swipe_every
			_struck = false
			_tiger.does(Tiger.Act.SWIPE, 1.0 if round_to > 0.0 else -1.0)
		return
	if _gathers <= 0.0 and (_way.is_empty() or fmod(_since, 0.4) < delta):
		_plan(_prey.place().origin, 1.3)
	if _way.is_empty():
		_prowl(delta)
		return
	var close := far < _tuning.chases_from
	if _gathers <= 0.0:
		_tiger.low = move_toward(_tiger.low, 0.75 if close else 0.2, delta * 2.5)
	_follow(_tuning.prowl_speed if close else _tuning.bound_speed if far > 3.4 else _tuning.trot_speed, delta)


## Nobody it can get to: up and down, looking at them.
func _prowl(delta: float) -> void:
	if _way.is_empty() and _tiger.ground.places.size() > 0:
		var here := _tiger.ground.nearest(_tiger.ride, _tiger.moves.at(), 0.9)
		var to := randi() % _tiger.ground.places.size()
		if here >= 0 and _tiger.ground.parts[to] == _tiger.ground.parts[here]:
			_way = _tiger.ground.way(here, to)
	if _way.is_empty() or _follow(_tuning.prowl_speed, delta):
		_way = PackedVector3Array()
		_tiger.moves.stand(delta, _tiger.watches)


## The moment of the blow: whoever is before it and near enough flies off, away from it and to the side the paw goes.
func _strike() -> void:
	if _struck or _tiger.act != Tiger.Act.SWIPE or _tiger.acted < _tuning.swipe_hits:
		return
	_struck = true
	for who: Player in Player.everyone:
		if who.seat != null or not _tiger.hunts.call(who):
			continue
		var him := _tiger.in_frame().affine_inverse() * _place_of(who)
		var far := Vector2(him.x, him.z).length()
		if far > _tuning.swipe_reach + 0.25 or absf(him.y) > 1.1 or absf(atan2(him.x, him.z)) > _tuning.swipe_wide:
			continue
		var away := (Vector3(him.x, 0.0, him.z).normalized() + Vector3(-_tiger.act_side * 0.7, 0.0, 0.0)).normalized()
		var push := _tiger.global_basis.orthonormalized() * (away * _tuning.swipe_push.x + Vector3.UP * _tuning.swipe_push.y)
		_tiger.knock.call(who, _tuning.swipe_downs, push)
		_rests = _tuning.pleased_seconds
		_tiger.swiped.emit(who)


# --- Pouncing ----------------------------------------------------------------------------------------------------------------------------------------------------------

func _can_pounce(him: Vector3, off: Vector3, far: float) -> bool:
	if _pounces > 0.0 or _prey.ride == null or far < _tuning.pounce_near * 0.6 or far > _tuning.pounce_far or absf(off.y) > 1.6:
		return false
	if absf(_tiger.moves.off_from(him)) > 0.6:
		return false
	var there := _prey.in_frame().origin
	return _prey.down or (_prey.on_floor and _tiger.ground.ways_out(_prey.ride, there, _prey.ride.global_transform.affine_inverse() * _tiger.global_position) == 0)


func _pounce(delta: float) -> void:
	if not is_instance_valid(_prey) or not TigerPeople.can_be_hunted(_tiger, _prey):
		if _tiger.act == Tiger.Act.CROUCH:
			_tiger.does(Tiger.Act.NONE)
		_turn_to(Job.HUNT)
		return
	if _tiger.act == Tiger.Act.CROUCH:
		if _tiger.acted < _tuning.crouch_seconds * 0.85:
			_tiger.moves.stand(delta, _place_of(_prey))        # (then it has made up its mind where)
			_land = _prey.in_frame().origin
			return
		_tiger.moves.stand(delta)
		if _tiger.acted < _tuning.crouch_seconds - delta * 1.5:
			return
		_pounces = _tuning.pounce_every
		var onto := _prey.ride
		var from := onto.global_transform.affine_inverse() * _tiger.global_position
		var back := Vector3(from.x - _land.x, 0.0, from.z - _land.z).limit_length(0.5)      # (its paws come down on him, not its chest)
		var spot := _tiger.ground.nearest(onto, _land + back, 1.0)
		if spot < 0:
			_turn_to(Job.HUNT)
			return
		var to := _land + back
		to.y = _tiger.ground.places[spot].y
		_tiger.moves.leap(onto, to if _tiger.ground.places[spot].distance_to(to) < TigerMoves.EDGE else _tiger.ground.places[spot])
		return
	if not _tiger.is_busy():
		_turn_to(Job.HUNT)


func _lands_on_him() -> void:
	var paws := _tiger.in_frame() * Vector3(0.0, 0.0, 0.5)
	if is_instance_valid(_prey) and _prey.ride == _tiger.ride and _prey.in_frame().origin.distance_to(paws) < _tuning.kills_within:
		_tiger.knock.call(_prey, _tuning.maul_downs, Vector3.ZERO)
		_tiger.does(Tiger.Act.MAUL)
		_tiger.killed.emit(_prey)
		_turn_to(Job.FEAST)
		return
	_rests = _tuning.misses_seconds
	_turn_to(Job.HUNT)


## It has what it wanted, for a moment.
func _feast(delta: float) -> void:
	_tiger.low = move_toward(_tiger.low, 0.0, delta * 2.0)
	_tiger.moves.stand(delta)
	if _tiger.act == Tiger.Act.MAUL:
		return
	_prey = null
	if _since > _tuning.feasts_seconds and not _tiger.is_busy():
		_turn_to(Job.HUNT)
	elif not _tiger.is_busy() and _since > _tuning.feasts_seconds - 1.8:
		_tiger.does(Tiger.Act.ROAR)


# --- Meat -----------------------------------------------------------------------------------------------------------------------------------------------------------------

func _go_for_meat(delta: float) -> void:
	if not is_instance_valid(_meat):
		_turn_to(Job.HUNT)
		return
	if _tiger.is_busy() and _tiger.act != Tiger.Act.EAT:
		_tiger.moves.stand(delta)
		return
	var cage := _tiger.cage
	var caged := cage.holds(_meat.global_position)
	var goal := cage.global_transform * Vector3(0.0, 0.0, OUT_FRONT) if caged else (_meat as Traveller).place().origin if _meat is Traveller else _meat.global_position
	var there := _tiger.frame().affine_inverse() * goal
	_tiger.low = move_toward(_tiger.low, 0.35, delta * 3.0)
	if caged and _tiger.ride == cage.ride and _flat_to(there) < 0.45:
		_turn_to(Job.ENTER)
		return
	if not caged and _flat_to(there) < 0.95 and absf(there.y - _tiger.moves.at().y) < 0.5:
		_snack(there, delta)
		return
	if _tiger.act == Tiger.Act.EAT:
		_tiger.does(Tiger.Act.NONE)
	if _gathers <= 0.0 and (_way.is_empty() or fmod(_since, 0.4) < delta):
		_plan(goal, 1.2)
	_follow(_tuning.trot_speed, delta, 0.05)
	if _way.is_empty() and _leap.x < 0:
		_tiger.moves.go(there, _tuning.creep_speed, delta)


func _snack(at: Vector3, delta: float) -> void:
	if _flat_to(at) < 0.6 and absf(_tiger.moves.off_from(at)) < 0.3:
		_tiger.moves.put(_tiger.moves.at() - Vector3(sin(_tiger.moves.yaw), 0.0, cos(_tiger.moves.yaw)) * 0.3 * delta, _tiger.moves.yaw, delta)
	else:
		_tiger.moves.stand(delta, at)
	if absf(_tiger.moves.off_from(at)) > 0.35 and _tiger.act != Tiger.Act.EAT:
		_since = 0.0
		return
	_tiger.lies = true
	if _tiger.act != Tiger.Act.EAT:
		_since = 0.0
		_tiger.does(Tiger.Act.EAT)
	if _since > _tuning.snack_seconds:
		var eaten := _meat
		meats.erase(eaten)
		_meat = null
		_tiger.does(Tiger.Act.NONE)
		_turn_to(Job.HUNT)
		_tiger.ate.emit(eaten)


## Straight in through the door. It counts as in when all of it is.
func _enter(delta: float) -> void:
	var cage := _tiger.cage
	if not cage.door_open or cage.ride != _tiger.ride or not is_instance_valid(_meat):
		_turn_to(Job.HUNT)
		return
	var back := _tiger.frame().affine_inverse() * cage.global_transform
	var at := cage.global_transform.affine_inverse() * _tiger.frame() * _tiger.moves.at()
	var to := back * Vector3(0.0, 0.0, minf(at.z - 0.6, 0.7) if at.z > 0.75 else 0.0)
	_tiger.low = move_toward(_tiger.low, 0.7, delta * 3.0)
	_tiger.moves.go(to, _tuning.prowl_speed * 1.2, delta)
	var now := _tiger.moves.at()
	now.y = (back * Vector3(0.0, TigerCage.FLOOR * (1.0 - smoothstep(0.75, 1.2, at.z)), 0.0)).y
	_tiger.moves.put(now, _tiger.moves.yaw, delta)
	if at.z < 0.2:
		_tiger.low = 0.0
		_tiger.change_cage(true)
		_tiger.is_in_again(_meat)
		_turn_to(Job.HUNT)


# --- Thrown off ------------------------------------------------------------------------------------------------------------------------------------------------------------

## The truck tipped over, or a wall took it off. It falls, runs after them, and leaps back on when it is near enough.
func _on_the_road(delta: float) -> void:
	_job = Job.ROAD
	if _tiger.ride != null:
		_tiger.change_to(null)
		_falls = _tiger.velocity.y
	var home := _tiger.cage.mount
	if home == null:
		return
	var solid := _tiger.body as CharacterBody3D
	var to := home.global_position
	var far := _flat_to(to)
	_tiger.watches = to + Vector3.UP * 1.5
	if not home.is_tipped() and far < _tuning.leap_far + 0.6 and home.velocity.length() < _tuning.runs * 0.8 and solid.is_on_floor():
		var there := home.global_transform.affine_inverse() * _tiger.global_position
		var spot := _tiger.ground.nearest(home, Vector3(there.x, home.deck_height, there.z), 3.0)
		_tiger.ground.step()
		if spot >= 0:
			_tiger.moves.leap(home, _tiger.ground.places[spot])
		return
	var from := _tiger.moves.at()
	_tiger.moves.go(to, _tuning.runs if far > 8.0 else _tuning.bound_speed if far > 3.5 else 0.0, delta)
	solid.global_position = from
	solid.velocity = Vector3(_tiger.velocity.x, _falls - 9.8 * delta, _tiger.velocity.z)
	solid.move_and_slide()
	_falls = solid.velocity.y
	_tiger.moved(Transform3D(Basis(Vector3.UP, _tiger.moves.yaw), solid.global_position), solid.velocity, _tiger.turning, _tiger.bend)
