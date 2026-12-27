class_name WorldSounds
extends SoundPart
## The air: wind by the kind of country, the wind of the ride, a gust, something far away, insects in the evening. And where
## the ears are: in the cab, between rock walls.

const FLAT := &"Ambience"

var _road: Road
var _truck: Truck
var _air: DesertAir
var _quiet := Callable()                   ## () -> bool: no birds now
var _winds: Dictionary[StringName, SoundLoop] = {}
var _ride: SoundLoop
var _dusk: SoundLoop
var _gust_in := 0.0
var _far_in := 0.0
var _was := Vector3.INF
var _fast := 0.0
var _breeze := FastNoiseLite.new()
var _time := randf() * 100.0


func setup(road: Road, truck: Truck, air: DesertAir, quiet: Callable) -> void:
	_road = road
	_truck = truck
	_air = air
	_quiet = quiet
	for id: StringName in T.winds.values():
		if not _winds.has(id):
			_winds[id] = Audio.loop(id, self, 0.0, FLAT)
	_ride = Audio.loop(&"wind_ride", self, 0.0, &"Bed")
	_dusk = Audio.loop(&"insects_dusk", self, 0.0, FLAT)
	_gust_in = any(T.gusts_every)
	_far_in = any(T.far_every)


func _exit_tree() -> void:
	Audio.room.in_cab(0.0)
	Audio.room.echo(&"")


func look(delta: float) -> void:
	if _road == null:
		return
	var here := ears()
	var cab := TruckRadio.CAB.has_point(_truck.shown_transform().affine_inverse() * here)
	Audio.room.in_cab(1.0 if cab else 0.0)
	var kind := _road.kind_at(_road.nearest(here))
	Audio.room.echo(T.echoes.get(kind, &""))
	_time += delta
	# (on the road the truck has the word; whoever stands still hears the desert)
	var breath := (1.0 + T.wind_breathes * _breeze.get_noise_1d(_time * 12.0)) * lerpf(T.wind_still, 1.0, clampf(_fast / T.made_at, 0.0, 1.0))
	for id: StringName in _winds:
		_winds[id].to(T.wind * breath if id == T.winds[kind] else 0.0, T.wind_fades)
	_hear_the_ride(here, delta, cab)
	_dusk.to(T.dusk * clampf(inverse_lerp(T.dusk_from, 1.0, _air.evening), 0.0, 1.0) if _air != null else 0.0, 3.0)
	_gust_in -= delta
	if _gust_in < 0.0:
		_gust_in = any(T.gusts_every)
		Audio.play(&"wind_gust", null, 0.3 if cab else 1.0)
	_far_in -= delta
	if _far_in < 0.0:
		_far_in = any(T.far_every)
		if not _quiet.call():
			Audio.play(T.far.pick_random() as StringName, null, 0.4 if cab else 1.0)


## Air round the ears, by how fast they go. (A camera that jumps doesn't fly.)
func _hear_the_ride(here: Vector3, delta: float, cab: bool) -> void:
	var fast := here.distance_to(_was) / delta if _was.is_finite() else 0.0
	_was = here
	if fast < 45.0:
		_fast = lerpf(_fast, fast, 0.5)
	var level := pow(_fast / T.made_at, 1.5) * (T.ride_wind_cab if cab else T.ride_wind)
	_ride.pitch = 0.7 + 0.3 * minf(_fast / T.made_at, 1.6)
	_ride.to(minf(level, 1.5) if _fast > 1.0 else 0.0, 0.4)
