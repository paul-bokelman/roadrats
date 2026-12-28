class_name WorldSounds
extends SoundPart
## The air, by the hour and by the country: wind by the kind of road, the day's own bed (midday's cicadas and the wire humming,
## golden hour, the crickets of dusk, the wide quiet of the night), the wind of the ride, a gust, something far away. All of
## it comes and goes slowly, and never sits still. And where the ears are: in the cab, between rock walls.

const FLAT := &"Ambience"
const HOURS: Dictionary[StringName, Vector4] = {    ## a bed -> the day (0 midday to 1 night) it comes in from, is full from, to, and is gone by
	&"air_midday": Vector4(-1.0, -0.5, 0.45, 0.62), &"air_golden": Vector4(0.45, 0.6, 0.76, 0.86),
	&"air_dusk": Vector4(0.74, 0.84, 0.93, 1.0), &"air_night": Vector4(0.88, 0.97, 2.0, 3.0),
}

var day := 0.0                             ## as heard: DesertAir.day, 0 midday to 1 night

var _road: Road
var _truck: Truck
var _air: DesertAir
var _quiet := Callable()                   ## () -> bool: no birds now
var _clock := Callable()                   ## () -> float: the day by the rules, for an air that has none of its own
var _winds: Dictionary[StringName, SoundLoop] = {}
var _hours: Dictionary[StringName, SoundLoop] = {}
var _ride: SoundLoop
var _wire: SoundLoop
var _wire_for := 0.0                       ## seconds the wire still hums after a gust
var _gust_in := 0.0
var _far_in := 0.0
var _was := Vector3.INF
var _fast := 0.0
var _breeze := FastNoiseLite.new()
var _time := randf() * 100.0
var _day_was := -1.0


func setup(road: Road, truck: Truck, air: DesertAir, quiet: Callable, clock := Callable()) -> void:
	_road = road
	_clock = clock
	_truck = truck
	_air = air
	_quiet = quiet
	for id: StringName in T.winds.values():
		if not _winds.has(id):
			_winds[id] = Audio.loop(id, self, 0.0, FLAT)
	for id: StringName in HOURS:
		_hours[id] = Audio.loop(id, self, 0.0, FLAT)
	_wire = Audio.loop(&"wire_hum", self, 0.0, FLAT)
	_ride = Audio.loop(&"wind_ride", self, 0.0, &"Bed")
	_gust_in = any(T.gusts_every)
	_far_in = any(T.far_every)


func _exit_tree() -> void:
	Audio.room.in_cab(0.0)
	Audio.room.echo(&"")


## How much of a bed is heard at this time of day.
static func share(id: StringName, at_day: float) -> float:
	var hours := HOURS[id]
	return minf(smoothstep(hours.x, hours.y, at_day), 1.0 - smoothstep(hours.z, hours.w, at_day))


func look(delta: float) -> void:
	if _road == null:
		return
	var here := ears()
	var cab := TruckRadio.CAB.has_point(_truck.shown_transform().affine_inverse() * here)
	Audio.room.in_cab(1.0 if cab else 0.0)
	var kind := _road.kind_at(_road.nearest(here))
	Audio.room.echo(T.echoes.get(kind, &""))
	_time += delta
	_hear_the_hour()
	# (on the road the truck has the word; whoever stands still hears the desert)
	var still := lerpf(T.wind_still, 1.0, clampf(_fast / T.made_at, 0.0, 1.0))
	var breath := (1.0 + T.wind_breathes * _breeze.get_noise_1d(_time * T.breathes_fast)) * still
	for id: StringName in _winds:
		_winds[id].to(T.wind * breath * lerpf(1.0, T.wind_night, smoothstep(0.85, 1.0, day)) if id == T.winds[kind] else 0.0, T.wind_fades)
	var swell := (1.0 + T.wind_breathes * _breeze.get_noise_1d(_time * T.breathes_fast + 300.0)) * still
	for id: StringName in _hours:
		_hours[id].to(T.hours * share(id, day) * swell, T.wind_fades)
	_wire_for -= delta
	_wire.to(T.wire * share(&"air_midday", day) * still if _wire_for > 0.0 and not cab else 0.0, 2.5)
	_hear_the_ride(here, delta, cab)
	_gust_in -= delta
	if _gust_in < 0.0:
		_gust_in = any(T.gusts_every)
		_wire_for = T.wire_seconds
		Audio.play(&"wind_gust", null, 0.3 if cab else 1.0)
	_far_in -= delta
	if _far_in < 0.0:
		_far_in = any(T.far_every)
		if not _quiet.call():
			var far: Array[StringName] = T.far_night if day > T.night_from else T.far_dusk if day > T.dusk_from else T.far
			Audio.play(far.pick_random() as StringName, null, 0.4 if cab else 1.0)


## The clock speaks twice: at golden hour and at dusk, once each, as the day passes them (never for whoever arrives later).
func _hear_the_hour() -> void:
	var now: Variant = _air.get(&"day") if _air != null else null
	day = now as float if now != null else _clock.call() as float if _clock.is_valid() else 0.0
	if _day_was >= 0.0 and day - _day_was < 0.05:
		if _day_was < T.golden_at and day >= T.golden_at:
			Audio.hero(&"hero_golden")
		elif _day_was < T.dusk_at and day >= T.dusk_at:
			Audio.hero(&"hero_dusk")
	_day_was = day


## Air round the ears, by how fast they go. (A camera that jumps doesn't fly.)
func _hear_the_ride(here: Vector3, delta: float, cab: bool) -> void:
	var fast := here.distance_to(_was) / delta if _was.is_finite() else 0.0
	_was = here
	if fast < 45.0:
		_fast = lerpf(_fast, fast, 0.5)
	var level := pow(_fast / T.made_at, 1.5) * (T.ride_wind_cab if cab else T.ride_wind)
	_ride.pitch = 0.7 + 0.3 * minf(_fast / T.made_at, 1.6)
	_ride.to(minf(level, 1.5) if _fast > 1.0 else 0.0, 0.4)
