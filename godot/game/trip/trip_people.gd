class_name TripPeople
extends Node
## The crew's fates: knocked down, dead and a ghost, left behind, back on their feet. knock_down() and kill() are the doors for
## whatever hurts people (cattle, the ravine, a friend). The rules decide; the host moves the bodies.

var _place: TripPlace
var _tuning: TripTuning
var _awaited: Dictionary[String, float] = {}   ## host: who was put beside the truck, and until when his body may take to get there


func setup(place: TripPlace) -> void:
	_place = place
	_tuning = place.tuning
	if not Net.is_host():
		return
	# (a player who has only just come stands there at the end of the step)
	place.run.person_changed.connect(func(who: String) -> void: _on_person_changed.call_deferred(who))
	place.run.turned_up.connect(func(who: String) -> void: _on_turned_up.call_deferred(who))
	for drop: Node in get_tree().get_nodes_in_group(Drop.GROUP):
		(drop as Drop).body_entered.connect(_on_fallen)


# --- Orders, on the host --------------------------------------------------------------------------------------------------

## push: a speed he gets, in the world.
func knock_down(player: Player, seconds: float, push := Vector3.ZERO) -> void:
	var person := _place.person(player)
	if person != null and _place.run.knock_down(person.who, seconds):
		Hands.of(player).let_go_of_everything(push)
		player.knock_down(seconds / person.toughness(), push)


func kill(player: Player) -> void:
	var person := _place.person(player)
	if person != null:
		_place.run.die(person.who)


## Who isn't on the rig, and where along the route: for the rules. Whoever lies on his back is told to them too.
func on_foot() -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for id: int in _place.players.of_id:
		var player := _place.players.of_id[id]
		var person := _place.person(player)
		if person == null or player.ghost:
			continue
		if player.down and person.state == RunPerson.State.UP:
			_place.run.knock_down(person.who, _tuning.down_told * person.toughness())
		if _is_on_his_way(player, person.who):
			continue
		if player.ride == null or (player.ride == _place.trailer and _place.trailer.truck == null):
			out[person.who] = _place.way.metres(player.global_position)
	return out


## Whoever has just come in, or was brought along, still stands far behind until his own machine has heard where he belongs: he
## isn't left behind.
func _is_on_his_way(player: Player, who: String) -> bool:
	if not _awaited.has(who):
		return false
	var truck := _place.truck
	var is_near := player.global_position.distance_to(truck.global_position) < _tuning.arrived_within
	# (a truck that drives past where he still waits hasn't picked him up)
	if _place.run.now > _awaited[who] or player.ride != null or is_near and truck.velocity.length() <= _tuning.moving:
		_awaited.erase(who)
		return false
	return true


# --- What happens then --------------------------------------------------------------------------------------------------------

func _on_fallen(body: Node3D) -> void:
	var run := _place.run
	var player := Player.of(body)
	if player != null:
		kill(player)
	elif body == _place.truck:
		run.truck_in_ravine()
	elif body == _place.trailer and _place.cargo.ride == _place.trailer or LooseThing.of(body) == _place.cargo:
		_place.cargo.fall_for_good()                 # (Cargo hears it and tells the rules)


func _on_person_changed(who: String) -> void:
	var player := _place.player_of(who)
	if player != null and not player.ghost and not _place.run.person(who).is_alive():
		player.become_ghost()


## The rules put him on his feet: at the stop the truck has reached, beside the truck, or on it if it is moving.
func _on_turned_up(who: String) -> void:
	var came := _place.link.just_came.erase(who)
	var player := _place.player_of(who)
	if player == null or (player.seat != null and not player.ghost):
		return
	_awaited[who] = _place.run.now + _tuning.arrives_seconds
	var truck := _place.truck
	var stop := _place.run.stop_here()
	var moves := truck.velocity.length() > _tuning.moving
	if stop > 0 and not (came and moves):                # (somebody new would be left there by a truck that drives through)
		_put(player, _place.stops[stop].global_transform * (_tuning.at_stop + Vector3.RIGHT * _tuning.apart * player.slot))
	elif moves:
		_bring(player, truck, Vector3(0.0, truck.deck_height + 0.05, -0.4 - 0.5 * player.slot), PI)
	else:
		_put(player, _beside(truck, player.slot))


## In the world, looking at the truck.
func _put(player: Player, at: Vector3) -> void:
	_place.desert.prepare_solid(at)
	var to := _place.truck.global_position - at
	_bring(player, null, at, atan2(-to.x, -to.z))


func _bring(player: Player, on: Ride, at: Vector3, heading: float) -> void:
	if player.ghost:
		player.come_back(on, at, heading)
	else:
		player.move_to(on, at, heading)


## On the side where the road is: there may be a gorge on the other.
func _beside(truck: Truck, slot: int) -> Vector3:
	var at := _tuning.beside - Vector3(0.0, 0.0, _tuning.apart * slot)
	var left := truck.global_transform * at
	var right := truck.global_transform * (at * Vector3(-1.0, 1.0, 1.0))
	var road := _place.way.road
	var out := left if road.distance(left) < road.distance(right) else right
	out.y = maxf(out.y, _place.desert.height(out.x, out.z) + 0.1)
	return out
