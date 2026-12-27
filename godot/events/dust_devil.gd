class_name DustDevil
extends RoadEvent
## A whirl of dust that wanders over the road for half a minute, always a little towards whoever comes. It shoves and twists
## the trailer, takes what lies loose on the rig and flings it about, lifts whoever holds on to nothing and drops him, and
## inside it nobody sees farther than a few metres. Stop and hold on, or drive through fast.
## Where it is follows from the seed and the clock. Whoever has the rig pushes it, the host moves the things, and whoever is
## lifted moves himself.

signal caught(body: Node3D)                 ## on every machine: it lifts a player; on the host also a thing
signal trailer_hit(speed: float)            ## host: metres a second that it shakes the trailer

const COMES_IN := 7.0                       ## seconds until it is on the road
const LEAVES := 8.0                         ## seconds that it takes to go
const GROWS := 3.0
const DIES := 4.0
const FROM := 48.0                          ## metres beside the road
const STARTS_AT := 25.0                     ## metres past its middle on the road
const DRIFTS := -100.0                      ## metres along the road while it lasts
const TURNS := 0.38                         ## a second: what it carries
const WIND_HIGH := 1.7                      ## metres over the ground that it pushes a ride at
const THINGS_EVERY := 0.2                   ## seconds
const SHAKES_EVERY := 1.1
const SHAKES := 2.2                         ## metres a second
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
	centre = where(seconds)
	_ground = desert.height(centre.x, centre.z)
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


## Where its foot is then, on the map (its height is the road's).
func where(after: float) -> Vector3:
	var beside := 6.0 * sin((after - COMES_IN) * 0.62) * smoothstep(COMES_IN, COMES_IN + 3.0, after)
	beside += _side * FROM * (1.0 - smoothstep(0.0, COMES_IN + 1.0, after))
	beside -= _side * FROM * smoothstep(T.devil_seconds - LEAVES, T.devil_seconds, after)
	var along := STARTS_AT + DRIFTS * after / T.devil_seconds + 7.0 * sin(after * 0.5 + _beat)
	var road := desert.road.at(metres + along)
	return road.origin + road.basis.x * beside


## How hard it blows there: 0 to 1.
func wind(at: Vector3) -> float:
	var out := Vector2(at.x - centre.x, at.z - centre.z).length()
	if at.y > centre.y + 13.0:
		return 0.0
	return strength * (1.0 - smoothstep(3.5, T.devil_reach, out)) * lerpf(0.5, 1.0, smoothstep(0.0, 1.5, out))


func _step(delta: float) -> void:
	strength = smoothstep(0.0, GROWS, seconds) * (1.0 - smoothstep(T.devil_seconds - DIES, T.devil_seconds, seconds))
	centre = where(seconds)
	_ground = lerpf(_ground, desert.height(centre.x, centre.z), 1.0 - exp(-delta * 6.0))
	centre.y = _ground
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
	_shake_wait -= delta
	if trailer != null and _shake_wait <= 0.0:
		var blows := wind(trailer.global_position)
		if blows > 0.4:
			_shake_wait = SHAKES_EVERY
			trailer_hit.emit(SHAKES * blows)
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
	var wants := _around(at) * 6.5 + (at - centre).slide(Vector3.UP).normalized() * (2.1 - out) * 3.0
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
		flight.high = randf_range(2.8, 6.5)
		flight.out = randf_range(2.4, 3.8)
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
