class_name ThingHits
extends RefCounted
## What a thing does to whom it hits, and what a hit does to it: it finds the people in its way by itself, and a jolt is
## heard, sheds splinters and may break it. Thing asks every step it is awake; nothing here runs by itself.

var _thing: Thing
var _spared: Dictionary[int, float] = {}       ## seconds, by player


func _init(thing: Thing) -> void:
	_thing = thing


## Thrown anew: it may hit anybody again.
func forget() -> void:
	_spared.clear()


## On every machine: its speed changed by so much at once, so it hit something. loud: it may be heard now. Returns whether it was.
func jolted(jolt: float, loud: bool) -> bool:
	var def := _thing.def
	if _thing.is_mine and _thing.thrown_by == null:            # (what a thrown thing sends flying is its thrower's doing, too)
		_thing.thrown_by = Things.here(_thing).culprit(_thing)
	if _thing.is_mine and def.breaks_at > 0.0 and jolt > def.breaks_at:
		Things.here(_thing).break_up(_thing)
	if not loud:
		return false
	var much := clampf(jolt / Thing.TUNING.loud, 0.1, 1.0)
	Audio.knock(def.made_of(), _thing.global_position, much)
	_thing.rattle()
	_thing.impact.emit(much, def.stuff)
	if jolt > Thing.TUNING.sheds_from:
		ThingBurst.at(_thing, _thing.middle(), def.stuff, much)
	return true


## Host: somebody is in its way, on whatever he rides: two who ride on different things don't touch each other's bodies, and
## people go through what is small. So it looks for itself. speed: its own a step ago, seen from what it rides on.
func people(delta: float, speed: Vector3) -> void:
	var tuning := Thing.TUNING
	for id: int in _spared.keys():
		_spared[id] -= delta
		if _spared[id] <= 0.0:
			_spared.erase(id)
	if speed.length_squared() < tuning.hits_from * tuning.hits_from:
		return
	var def := _thing.def
	var ride := _thing.ride
	var goes := _thing.frame().basis * speed
	var world := goes + (ride.velocity_at(_thing.place().origin) if ride != null else Vector3.ZERO)
	for player: Player in Player.everyone:
		if player == _thing.thrown_by or player.seat != null or _spared.has(player.authority):
			continue
		var feet := player.place().origin
		var here := _thing.middle()
		if feet.distance_squared_to(here) > 9.0:
			continue
		var tall := player.body_height()
		var on_him := Vector3(feet.x, clampf(here.y, feet.y + 0.1, feet.y + tall - 0.1), feet.z)
		var ahead := (world - player.true_velocity()) * delta
		if minf(_thing.distance_to(on_him), _thing.distance_to(on_him - ahead)) > player.tuning.radius + tuning.skin:
			continue
		var way := (on_him - here).normalized()
		var closing := minf((goes if player.ride == ride else world).dot(way), (world - player.true_velocity()).dot(way))
		if closing < tuning.hits_from:
			continue
		_spared[player.authority] = tuning.spares
		Hits.strike(player, (way + goes.normalized()).normalized() * closing * maxf(def.mass, def.hits_like), _thing.thrown_by)
		var own := _thing.frame().basis.inverse() * way
		_thing.solid.linear_velocity = speed - own * speed.dot(own) * (1.0 + tuning.back)
		if def.breaks_at > 0.0 and closing > def.breaks_at:
			Things.here(_thing).break_up(_thing)
