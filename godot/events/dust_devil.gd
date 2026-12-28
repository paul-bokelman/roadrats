class_name DustDevil
extends RoadEvent
## A whirl of dust that comes for the rig: down the road at a run, then swooping over cab and load, round and over them again,
## as long as it lasts. It shoves and twists the trailer and knocks at it (Ride.knock: ropes, parts and riders are the ride's
## own business), takes what lies loose and flings it about, lifts whoever holds on to nothing and drops him, and inside it
## nobody sees farther than a few metres. It goes along with a rig that drives on, up to a speed that no rough road allows;
## a blow is as hard as the wind and the rig's own speed together. So: stop, and hold on.
## Every machine steers it at the rig as it sees it, and the host says where it is every two seconds. Whoever has the rig
## pushes it, the host moves the things, and whoever is lifted moves himself.

signal caught(body: Node3D)                 ## on every machine: it lifts a player; on the host also a thing

const GROWS := 3.0                          ## seconds
const DIES := 5.0                           ## and it is after nothing any more
const FROM := 12.0                          ## metres beside the road that it begins: before the windscreen
const STARTS_AT := 40.0                     ## metres past its middle on the road
const NEARS := 0.2                          ## a second: how much of the way to the rig it covers, from far off
const WEAVES := 0.4                         ## radians beside the straight way
const TOLD_EVERY := 2.0                     ## seconds: the host says where it is
const DRIFTS := 0.15                        ## seconds that this machine's count may be off the host's before it takes his
const JUMPS := 25.0                         ## metres: farther off than told, it is put there
const TURNS := 0.38                         ## a second: what it carries
const WIND_HIGH := 1.1                      ## metres over the ground that it pushes a ride at
const THINGS_EVERY := 0.2                   ## seconds
const SHAKES_EVERY := 0.9
const SHAKES_FROM := 0.35                   ## of its wind
const THICK := 0.7                          ## of its wind: the truck is knocked too
const HIT_HIGH := 1.0                       ## metres over the ground
const AGAIN := 6.0                          ## seconds until it takes the same one again
const HOLDS_PULL := 9.0                     ## metres per second per second
const TUGS := 5.0                           ## the same, on somebody who isn't lifted

class Flight:
	var thing: Thing
	var left := 0.0
	var high := 2.0
	var angle := 0.0
	var out := 2.6

var centre := Vector3.ZERO                  ## its foot
var strength := 0.0                         ## 0 to 1

var _side := 1.0
var _beat := 0.0
var _ground := 0.0
var _at := Vector2.ZERO                     ## its foot on the map
var _heading := Vector2.UP                  ## which way it swoops
var _along := Vector2.ZERO                  ## the rig's speed that it has taken up
var _goes := Vector2.ZERO                   ## metres a second, all in all
var _told_wait := 0.0
var _flights: Array[Flight] = []
var _spared: Dictionary[int, float] = {}    ## seconds, by what it is
var _look_wait := 0.0
var _shake_wait := 0.0
var _carried: Player = null                 ## this machine's own
var _carried_for := 0.0
var _look: DustDevilLook


func _start(with_seed: int) -> void:
	_side = 1.0 if with_seed % 2 == 0 else -1.0
	_beat = fposmod(with_seed * 0.37, TAU)
	var road := desert.road.at(metres + STARTS_AT)
	var from := road.origin + road.basis.x * _side * FROM
	_at = Vector2(from.x, from.z)
	_along = Vector2.ZERO
	_heading = (_prey_at() - _at).normalized()
	_goes = _heading * T.devil_races
	_at += _goes * minf(seconds, 8.0)            # (somebody who joins late: about there, until the host says where)
	_ground = desert.height(_at.x, _at.y)
	centre = Vector3(_at.x, _ground, _at.y)
	if DisplayServer.get_name() != "headless":
		_look = DustDevilLook.create()
		add_child(_look)
		_look.setup(self)


func _stop() -> void:
	strength = 0.0
	while not _flights.is_empty():
		_fling(_flights[0])
	_carried = null
	_spared.clear()
	if _look != null:
		_look.queue_free()
		_look = null


func _lasts() -> float:
	return T.devil_seconds


## Where its foot will be then, going on as it goes now (its height is the ground's now).
func where(after: float) -> Vector3:
	var then := _at + _goes * (after - seconds)
	return Vector3(then.x, centre.y, then.y)


## What it is after: the rig, between the cab and the load, so that the driver is in it too.
func _prey() -> Ride:
	return truck if truck != null else trailer


func _prey_at() -> Vector2:
	var prey := _prey()
	if prey == null:
		return _at
	var at := prey.global_position
	if prey == truck and trailer != null and trailer.truck == truck:
		at = at.lerp(trailer.global_position, 0.35)
	return Vector2(at.x, at.z)


## It swoops at the rig, turning only so fast, so it overshoots and comes round again; what the rig itself drives it goes
## along with, up to a speed.
func _wander(delta: float) -> void:
	var prey := _prey()
	var to := _prey_at() - _at
	var far := to.length()
	var hunts := seconds < T.devil_seconds - DIES and prey != null
	var its := Vector2(prey.velocity.x, prey.velocity.z).limit_length(T.devil_keeps_up) if hunts else Vector2.ZERO
	_along = _along.lerp(its, 1.0 - exp(-delta * 0.9))
	if hunts and far > 0.5:
		var wanted := to.rotated(WEAVES * sin(seconds * 0.7 + _beat) * smoothstep(4.0, 16.0, far))
		_heading = _heading.rotated(clampf(_heading.angle_to(wanted), -T.devil_turns * delta, T.devil_turns * delta))
	_goes = _along + _heading * clampf(far * NEARS, T.devil_swoops, T.devil_races)
	_at += _goes * delta


## Host tells all: it is there, and goes that way.
func is_at(place: Vector2, heading: Vector2, along: Vector2, goes: Vector2, then: float) -> void:
	if Net.is_host() or not is_running():
		return
	if absf(seconds - then) > DRIFTS:           # (this machine was busy and its count of the seconds fell behind: the host's count is the one, and his place with it)
		seconds = then
		_at = place
	else:
		place += goes * (seconds - then)         # (the word was on its way a while: where it is by now, by this machine's own count)
		_at = place if _at.distance_to(place) > JUMPS else _at.lerp(place, 0.8)
	_heading = heading
	_along = along


## How hard it blows there: 0 to 1.
func wind(at: Vector3) -> float:
	var out := Vector2(at.x - centre.x, at.z - centre.z).length()
	if at.y > centre.y + 13.0:
		return 0.0
	return strength * (1.0 - smoothstep(T.devil_reach * 0.35, T.devil_reach, out)) * lerpf(0.5, 1.0, smoothstep(0.0, 1.5, out))


func _step(delta: float) -> void:
	strength = smoothstep(0.0, GROWS, seconds) * (1.0 - smoothstep(T.devil_seconds - DIES, T.devil_seconds, seconds))
	_wander(delta)
	_ground = lerpf(_ground, desert.height(_at.x, _at.y), 1.0 - exp(-delta * 6.0))
	centre = Vector3(_at.x, _ground, _at.y)
	for ride: Ride in _my_rides():
		_push(ride)
	if Net.is_host():
		_host_step(delta)
	_carry(delta)


func _process(_delta: float) -> void:
	if _look != null:
		_look.show_it()


func _around(at: Vector3) -> Vector3:
	return Vector3.UP.cross(Vector3(at.x - centre.x, 0.0, at.z - centre.z).normalized())


func _push(ride: Ride) -> void:
	var middle := ride.global_transform * ride.center_of_mass
	var blows := wind(middle)
	if blows <= 0.0:
		return
	var gust := blows * (0.72 + 0.28 * sin(seconds * 5.0))
	var over := Vector3.UP * WIND_HIGH - Vector3.UP * (middle.y - ride.global_position.y)
	ride.apply_force(_around(middle) * T.devil_shoves * gust, middle + over - ride.global_position)
	ride.apply_torque(Vector3.UP * T.devil_twists * gust * (ride.mass / 1000.0 if ride == trailer else 0.5))


func _host_step(delta: float) -> void:
	for id: int in _spared.keys():
		_spared[id] -= delta
		if _spared[id] <= 0.0:
			_spared.erase(id)
	_told_wait -= delta
	if _told_wait <= 0.0:
		_told_wait = TOLD_EVERY
		Net.tell_all(self, &"is_at", [_at, _heading, _along, _goes, seconds])
	_shake_wait -= delta
	if _shake_wait <= 0.0:
		for ride: Ride in [trailer, truck]:
			if ride != null and wind(ride.global_position) > (SHAKES_FROM if ride == trailer else THICK):
				_shake_wait = SHAKES_EVERY * clampf(10.0 / maxf(ride.velocity.length(), 0.1), 0.4, 1.0)       # (the faster it goes through, the more gusts it meets)
				_shake(ride)
	for player: Player in Player.everyone:
		if _is_loose(player):
			_spared[player.get_instance_id()] = AGAIN
			Net.tell_all(self, &"catches", [player])
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = THINGS_EVERY
		_take_things()
	for i in range(_flights.size() - 1, -1, -1):
		_fly(_flights[i], delta)


## A gust knocks at it, on the side the wind comes from: as hard as the wind and the ride's own speed through it together.
func _shake(ride: Ride) -> void:
	var middle := ride.global_transform * ride.center_of_mass
	var blows := wind(middle)
	var side := ride.global_basis.x * signf(ride.global_basis.x.dot(_around(middle)) + 0.001)
	var at := Vector3(middle.x, ride.global_position.y + HIT_HIGH, middle.z) - side * 1.2
	var speed := blows * minf(T.devil_shakes + T.devil_meets * Vector2(ride.velocity.x, ride.velocity.z).length_squared(), T.devil_hardest)
	_knock(ride, speed, at)


func _is_loose(player: Player) -> bool:
	if player.seat != null or player.holds_on or strength < 0.6 or _spared.has(player.get_instance_id()):
		return false
	var at := player.global_position - centre
	return Vector2(at.x, at.z).length() < T.devil_catches and at.y > -1.0 and at.y < 5.0


# --- People --------------------------------------------------------------------------------------------------------------------

func catches(player: Player) -> void:
	if player == null:
		return
	caught.emit(player)
	if player.local != null:
		_carried = player
		_carried_for = 0.0


## Up and round he goes, and at the end it has simply let go of him.
func _carry(delta: float) -> void:
	for player: Player in Player.everyone:
		if player.local != null and player != _carried and player.seat == null:
			var tugs := wind(player.global_position)
			if tugs > 0.05:
				player.pull((_around(player.global_position) - (player.global_position - centre).normalized() * 0.5) * TUGS * tugs * delta)
	if not is_instance_valid(_carried) or _carried.seat != null or _carried.ghost:
		_carried = null
		return
	_carried_for += delta
	if _carried_for > T.devil_carries:
		_carried = null
		return
	var share := _carried_for / T.devil_carries
	var at := _carried.global_position
	var out := Vector2(at.x - centre.x, at.z - centre.z).length()
	var wants := _around(at) * 6.5 + (at - centre).slide(Vector3.UP).normalized() * (3.2 - out) * 3.0
	wants.y = (centre.y + T.devil_height * smoothstep(0.0, 0.8, share) + 0.3 - at.y) * 3.0
	_carried.pull((wants - _carried.true_velocity()).limit_length(HOLDS_PULL * 6.0 * delta))


# --- Things ---------------------------------------------------------------------------------------------------------------------

func _take_things() -> void:
	if strength < 0.6:
		return
	for thing: Thing in Thing.all:
		if _flights.size() >= T.devil_takes:
			return
		if thing.def.mass > T.devil_lifts or thing.kept_by != null or not thing.is_free() or _spared.has(thing.get_instance_id()):
			continue
		var at := thing.global_position - centre
		if Vector2(at.x, at.z).length() > T.devil_reach * 0.65 or at.y < -1.0 or at.y > 6.0:
			continue
		var flight := Flight.new()
		flight.thing = thing
		flight.left = randf_range(1.6, 4.0)
		flight.high = randf_range(3.0, 8.0)
		flight.out = randf_range(3.2, 5.6)
		flight.angle = atan2(at.x, at.z)
		thing.change_to(null)
		_flights.append(flight)
		_spared[thing.get_instance_id()] = AGAIN
		caught.emit(thing)


func _fly(flight: Flight, delta: float) -> void:
	if not is_instance_valid(flight.thing):
		_flights.erase(flight)
		return
	flight.left -= delta
	if flight.left <= 0.0 or not flight.thing.is_free():
		_fling(flight)
		return
	flight.angle += TAU * TURNS * delta
	var to := centre + Vector3(sin(flight.angle) * flight.out, flight.high, cos(flight.angle) * flight.out)
	flight.thing.change_to(null)
	flight.thing.stir()
	flight.thing.solid.linear_velocity = ((to - flight.thing.place().origin) * 5.0).limit_length(13.0)
	flight.thing.solid.angular_velocity = Vector3(3.0, 4.0, 1.0)


func _fling(flight: Flight) -> void:
	_flights.erase(flight)
	if is_instance_valid(flight.thing) and flight.thing.is_free():
		var at := flight.thing.place().origin
		flight.thing.stir()
		flight.thing.solid.linear_velocity = _around(at) * 7.0 + (at - centre).slide(Vector3.UP).normalized() * 4.0 + Vector3.UP * 3.0
