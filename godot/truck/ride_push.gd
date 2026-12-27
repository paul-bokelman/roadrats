class_name RidePush
extends Node
## Walking against the end of a Ride that can be pushed now (Ride.pushed_as) moves it: from behind onwards, from the front
## back. Each machine says when its own player does; the host adds them up and tells everybody, and whichever machine moves
## the Ride uses it (gives). A rig whose engine is off is pushed as one; so is a trailer that stands alone.

const FURTHEST := 14.0               ## metres from its origin that the host believes

var strength := 0                    ## how many push it on, less how many push it back

var _ride: Ride
var _me: Player = null
var _mine := 0
var _all: Dictionary[int, int] = {}  ## host: by player id


func setup(ride: Ride) -> void:
	_ride = ride
	name = "Push"
	process_physics_priority = Traveller.PRIORITY + 1
	if Net.is_host():
		Net.player_left.connect(func(member: NetPlayer) -> void: _count(member.id, 0))
		Net.player_ready.connect(func(id: int) -> void: Net.tell(id, self, &"add_up", [strength]))


func _physics_process(_delta: float) -> void:
	var way := 0
	var parts := _ride.pushed_as()
	if not parts.is_empty():
		_find_me()
		way = _pushes(_me, parts) if _me != null else 0
	if way != _mine:
		_mine = way
		Net.ask_host(self, &"ask_push", [way])


func _find_me() -> void:
	if is_instance_valid(_me):
		return
	_me = null
	for player: Player in Player.everyone:
		if player.is_mine and player.authority == Net.my_id():
			_me = player


## Metres per second per second that they give it, all together, at this speed.
func gives(speed: float) -> float:
	var many := absi(strength)
	if many == 0 or _ride.pushed_as().is_empty():
		return 0.0
	var way := signf(strength)
	var to := _ride.numbers.push_speed + _ride.numbers.push_speed_more * (many - 1)
	return way * clampf((to - speed * way) * 2.0, 0.0, 1.0) * _ride.numbers.push_pull * many


## 1: he pushes it on; -1: back; 0: neither.
func _pushes(me: Player, parts: Array[Ride]) -> int:
	if me.ride != null or me.seat != null or me.down or me.local.intent.move.length() < 0.5:
		return 0
	var move := me.local.intent.move
	var goes := Basis(Vector3.UP, me.yaw) * Vector3(move.x, 0.0, move.y)
	for ride: Ride in parts:
		if ride.is_tipped():
			continue
		var at := ride.global_transform.affine_inverse() * me.place().origin
		var to := (ride.deck.nearest_to(at, me.body_height()) - at) * Vector3(1.0, 0.0, 1.0)
		if at.y < -1.0 or at.y > ride.deck_height or to.length() > me.tuning.radius + _ride.numbers.push_near:
			continue
		var along := (ride.global_basis.inverse() * goes).z
		if absf(along) > 0.6 and signf(to.z) == signf(along) and absf(to.z) > absf(to.x):
			return int(signf(along))
	return 0


func ask_push(way: int) -> void:
	var near := false
	for player: Player in Player.everyone:
		near = near or player.authority == Net.asking and player.global_position.distance_to(_ride.global_position) < FURTHEST
	_count(Net.asking, clampi(way, -1, 1) if near else 0)


func _count(id: int, way: int) -> void:
	_all[id] = way
	var sum := 0
	for each: int in _all.values():
		sum += each
	if sum != strength:
		Net.tell_all(self, &"add_up", [sum])


func add_up(sum: int) -> void:
	strength = sum
