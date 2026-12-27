extends Node
## Music as a player hears it, to listen to: the radio while driving into a canyon, and walking up to the diner.
##   tools/film.sh /abs/out.mp4 res://radio/film/radio_film.tscn --seconds=28 --only=radio
##   tools/film.sh /abs/out.mp4 res://radio/film/radio_film.tscn --seconds=26 --only=diner [--seed=1]

const DINER := 3
const BEFORE_CANYON := 330.0             ## metres

var place: TripPlace
var me: Player
var wants := PlayerIntent.new()

var _look_at := Callable()               ## where he looks, in the world


func _ready() -> void:
	App.begin()
	var only := SmokeTest.option("only")
	App.game.next_seed = maxi(SmokeTest.option("seed").to_int(), 1)
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = wants
	process_physics_priority = Traveller.PRIORITY + 1
	if only == "diner":
		await _diner()
	else:
		await _radio()


func _radio() -> void:
	var from := 0.0
	for stretch: RoadStretch in place.way.road.stretches:
		if stretch.kind == RoadStretch.Kind.CANYON:
			from = stretch.from - BEFORE_CANYON
			break
	place.desert.prepare(place.way.road.at(from).origin)
	(place.truck.seats._seats[1] as Seat).door.use(me)
	var driver := RoadDriver.new()
	add_child(driver)
	driver.setup(place.truck, place.trailer, place.way.road, from)
	place.truck.set_off(place.truck.global_basis.z * 14.0)
	place.trailer.set_off(place.truck.global_basis.z * 14.0)
	place.music.clock.seconds = 70.0
	await _seconds(2.0)
	await _turn(0)
	await _ahead(5.5)
	await _turn(1)
	await _ahead(5.0)
	await _turn(1)
	await _ahead(9.0)
	await _turn(0)
	await _turn(0)


## Looks at a knob, and turns it.
func _turn(knob: int) -> void:
	_look_at = func() -> Vector3: return place.truck.now * place.music.radio._marks[knob].position
	await _seconds(0.7)
	wants.use = true
	await _seconds(0.9)


func _ahead(seconds: float) -> void:
	_look_at = func() -> Vector3: return place.truck.now * Vector3(0.0, 1.5, 20.0)
	await _seconds(seconds)


func _diner() -> void:
	var stop := place.stops[DINER]
	var music := place.music.places[0]
	music.silent = false
	music._programme.starts_at = -place.music.clock.seconds
	place.desert.prepare(stop.global_position)
	var room := stop.get_node("DinerBox") as Node3D
	var door := room.global_transform * Vector3(2.25, 0.1, 3.0)
	var ahead := room.global_basis.z
	for to: Vector3 in [door + ahead * 28.0, door + ahead * 1.5, door - ahead * 1.6, music.global_position + ahead * 0.4 - stop.global_basis.x * 1.7]:
		if to == door + ahead * 28.0:
			me.put_at(Transform3D(Basis.IDENTITY, to + Vector3.UP * 0.6))
			_look_at = func() -> Vector3: return door + Vector3.UP * 1.6
			await _seconds(1.0)
			continue
		await _walk(to)
	_look_at = func() -> Vector3: return music.global_position
	await _seconds(30.0)


func _walk(to: Vector3) -> void:
	_look_at = func() -> Vector3:
		var way := to - me.global_position
		way.y = 0.0
		return me.eyes() + way.normalized() * 4.0
	for i in 2400:
		var way := to - me.global_position
		way.y = 0.0
		if way.length() < 0.3:
			break
		wants.move = Vector2(0.0, -0.6)
		await get_tree().physics_frame
	wants.move = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if me == null or not _look_at.is_valid():
		return
	var way := me.frame().basis.inverse() * ((_look_at.call() as Vector3) - me.eyes())
	var soon := 1.0 - exp(-7.0 * delta)
	me.yaw = lerp_angle(me.yaw, atan2(-way.x, -way.z), soon)
	me.pitch = lerp_angle(me.pitch, atan2(way.y, Vector2(way.x, way.z).length()), soon)


func _seconds(many: float) -> void:
	for i in roundi(many * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
