class_name TripPeople
extends Node
## The crew's fates: knocked down, dead and a ghost, left behind, back on their feet. knock_down() and kill() are the doors for
## whatever hurts people (the tiger, cattle, the ravine).
## (A bridge: a ghost is this machine's player held over the truck, his body hidden. A state of the Player's own replaces it.)

var _place: TripPlace
var _tuning: TripTuning
var _ghosts: Dictionary[String, bool] = {}


func setup(place: TripPlace) -> void:
	_place = place
	_tuning = place.tuning
	process_physics_priority = Traveller.PRIORITY - 1        # (after the truck has moved, before he is looked at)
	place.run.person_changed.connect(_on_person_changed)
	place.run.turned_up.connect(_on_turned_up)
	for drop: Node in get_tree().get_nodes_in_group(Drop.GROUP):
		(drop as Drop).body_entered.connect(_on_fallen)


# --- The host -------------------------------------------------------------------------------------------------------------

## push: a speed he gets, in the world.
func knock_down(player: Player, seconds: float, push := Vector3.ZERO) -> void:
	var person := _place.person(player)
	if person != null and _place.run.knock_down(person.who, seconds):
		player.knock_down(seconds / person.toughness(), push)


func kill(player: Player) -> void:
	var person := _place.person(player)
	if person != null and _place.run.die(person.who):
		_place.hands.take(player)
		_place.truck.seats.empty(player)


## Who isn't on the rig, and where along the route: for the rules. Whoever lies on his back is told to them too.
func on_foot() -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for id: int in _place.players.of_id:
		var player := _place.players.of_id[id]
		var person := _place.person(player)
		if person == null:
			continue
		if player.down and person.state == RunPerson.State.UP:
			_place.run.knock_down(person.who, _tuning.down_told * person.toughness())
		if player.ride == null or (player.ride == _place.trailer and _place.trailer.truck == null):
			out[person.who] = _place.way.metres(player.global_position)
	return out


func _on_fallen(body: Node3D) -> void:
	if not Net.is_host():
		return
	var run := _place.run
	var player := Player.of(body)
	if player != null:
		kill(player)
	elif body == _place.truck:
		run.truck_in_ravine()
	elif body == _place.trailer and _place.cargo.ride == _place.trailer or LooseThing.of(body) == _place.cargo:
		run.cage_in_ravine()
	elif body == _place.tiger.body:
		run.tiger_in_ravine()


# --- Every machine ------------------------------------------------------------------------------------------------------------

func _on_person_changed(who: String) -> void:
	var player := _place.player_of(who)
	if player == null:
		return
	var dead := not _place.run.person(who).is_alive()
	if dead == _ghosts.get(who, false):
		return
	_ghosts[who] = dead
	player.look.visible = not dead
	if player.is_mine:
		player.local.movement.forget()
		player.set_physics_process(not dead)


## Ghosts go where the truck goes.
func _physics_process(_delta: float) -> void:
	if _place == null:
		return
	var me := _place.players.me()
	if me != null and _ghosts.get(str(me.slot), false):
		var at := _tuning.ghost_at + Vector3.RIGHT * _tuning.ghost_apart * (me.slot - 1.5)
		me.put_on(_place.truck, Transform3D(Basis.IDENTITY, at))


## The rules put him on his feet: at the stop the truck has reached, beside the truck, or on it if it is moving.
func _on_turned_up(who: String) -> void:
	var player := _place.player_of(who)
	if player == null or not player.is_mine:
		return
	_on_person_changed(who)
	if player.seat != null:
		return
	player.local.movement.forget()
	var truck := _place.truck
	var stop := _place.run.stop_here()
	if stop > 0:
		var at := _place.stops[stop].global_transform * (_tuning.at_stop + Vector3.RIGHT * _tuning.apart * player.slot)
		_put(player, at)
	elif truck.velocity.length() > _tuning.moving:
		player.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.6 if player.slot % 2 == 0 else -0.6, truck.deck_height + 0.05, -0.4 - 0.5 * player.slot)))
		player.yaw = PI
	else:
		_put(player, _beside(truck, player.slot))


func _put(player: Player, at: Vector3) -> void:
	_place.desert.prepare_solid(at)
	player.put_at(Transform3D(Basis.IDENTITY, at))
	var to := _place.truck.global_position - at
	player.yaw = atan2(-to.x, -to.z)


## On the side where the road is: there may be a gorge on the other.
func _beside(truck: Truck, slot: int) -> Vector3:
	var at := _tuning.beside - Vector3(0.0, 0.0, _tuning.apart * slot)
	var left := truck.global_transform * at
	var right := truck.global_transform * (at * Vector3(-1.0, 1.0, 1.0))
	var road := _place.way.road
	var out := left if road.distance(left) < road.distance(right) else right
	out.y = maxf(out.y, _place.desert.height(out.x, out.z) + 0.1)
	return out
