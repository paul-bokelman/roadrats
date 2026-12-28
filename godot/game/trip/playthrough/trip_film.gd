extends Node
## The run's stations one after the other, to look at: getting in at the start, driving off, coming into a stop, buying gas and
## stealing a beer, the buyer and the results. A script plays him; what is on the screen is what a player sees, but for the
## views from outside.
##   tools/film.sh /abs/out.mp4 res://game/trip/playthrough/trip_film.tscn --seconds=62 [--seed=1] [--only=start|stop|shop|buyer]

const STOP := 1

var place: TripPlace
var me: Player
var wants := PlayerIntent.new()

var _args: Dictionary[String, String] = {}
var _outside := Camera3D.new()
var _driver: RigDriver = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = _args.get("seed", "1").to_int()
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = wants
	_outside.fov = 60.0
	_outside.far = Desert.SIGHT
	add_child(_outside)
	place.desert.prepare(place.truck.global_position)
	for part: String in _args.get("only", "start,stop,shop,buyer").split(","):
		match part:
			"start": await _start()
			"stop": await _stop()
			"shop": await _shop()
			"buyer": await _buyer()


func _start() -> void:
	_look(place.truck.global_position + Vector3.UP * 1.2)
	await _seconds(2.0)
	var seat := place.truck.seats._seats[0] as Seat
	var beside := place.truck.global_transform * (seat.way_out + Vector3(0.0, 0.2, 0.3))
	await _walk(beside)
	seat.door.use(me)
	await _seconds(1.0)
	_drive(place.stops[0], true)
	await _seconds(4.5)
	_from(place.stops[0], Vector3(-22.0, 3.0, 26.0))
	await _seconds(5.0)
	_through_his_eyes()


func _stop() -> void:
	_sit()
	_drive(place.stops[STOP], false)
	await _frames(3)
	_from(place.stops[STOP], Vector3(-8.0, 4.5, 21.0))
	await _seconds(7.0)
	_through_his_eyes()
	await _until(func() -> bool: return _driver.leg == RigDriver.Leg.PARKED, 12.0)
	await _seconds(0.5)


func _shop() -> void:
	if _driver != null:
		_driver.queue_free()
		_driver = null
	if place.truck.global_position.distance_to(place.stops[STOP].global_position) > 60.0:
		_sit()
		place.truck.put_at(place.stops[STOP].parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
		place.trailer.put_behind(place.truck)
		await _seconds(1.0)                              # (or he is taken for left behind)
	place.truck.script_controls = null
	place.truck.handbrake_on = true
	place.run.truck.gas = minf(place.run.truck.gas, 38.0)
	place.truck.seats.empty(me)
	await _seconds(0.5)
	for item: StringName in [&"gas", &"beer"]:
		var goods := _goods(item)
		var spot := place.shops.goods_of(goods)
		var to := _before(spot, item)
		var from := to + place.stops[STOP].global_basis * (Vector3(3.0, 0.0, 0.0) if item == &"gas" else Vector3(1.5, 0.0, -0.8))
		me.put_at(Transform3D(Basis.IDENTITY, from))     # (cut)
		await _walk(to)
		_look(spot.global_position + Vector3.UP * 0.1)
		await _seconds(1.0)
		wants.reach_held = item == &"beer"
		await _seconds(0.8)
		for i in (3 if item == &"gas" else 1):
			wants.use = true
			await _seconds(0.6)
		wants.reach_held = false
	var keeper := place.stops[STOP].spot(StopSpot.KEEPER)
	_look(keeper.global_position + Vector3.UP * 1.5)
	await _seconds(2.0)


func _buyer() -> void:
	_sit()
	_drive(place.stops[-1], false)
	await _seconds(0.2)
	place.run.truck.gas = 35.0            # (the rules think it drove here)
	_from(place.stops[-1], Vector3(-14.0, 5.0, 20.0))
	await _seconds(6.0)
	_through_his_eyes()
	await _until(func() -> bool: return place.ending.board != null, 15.0)
	await _seconds(4.0)


# --- What he does ---------------------------------------------------------------------------------------------------------------

func _sit() -> void:
	if me.seat == null:
		(place.truck.seats._seats[0] as Seat).door.use(me)


## out: from the parking mark off onto the road; otherwise from the road onto the mark.
func _drive(stop: Stop, out: bool) -> void:
	if _driver != null:
		_driver.queue_free()
	_driver = RigDriver.new()
	add_child(_driver)
	place.desert.prepare(stop.global_position)
	var here := place.truck.global_transform
	_driver.setup(place.truck, place.trailer, stop)
	if out:
		place.truck.put_at(here)
		place.trailer.put_behind(place.truck)
		_driver.leg = RigDriver.Leg.PARKED
		_driver.waits = 0.0
		_driver._at = _driver._mark
	me.pitch = -0.08


## Where a customer stands: on the side of it from which nothing is in the way.
func _before(spot: GoodsSpot, item: StringName) -> Vector3:
	var stop := place.stops[STOP]
	var way := -stop.global_basis.z if item == &"beer" else me.global_position - spot.global_position
	way.y = 0.0
	var at := spot.global_position + way.normalized() * 1.0
	return Vector3(at.x, stop.global_position.y + 0.1, at.z)


func _goods(item: StringName) -> Interactable:
	for each: Interactable in place.shops._goods:
		var spot := place.shops._goods[each]
		if spot.item == item and place.stops[STOP].is_ancestor_of(spot) and spot.visible:
			return each
	return null


## On his feet if it is near; round a corner he is put there.
func _walk(to: Vector3) -> void:
	for i in 480:
		var way := to - me.global_position
		way.y = 0.0
		if way.length() < 0.25:
			break
		_look(me.eyes() + way.normalized() * 3.0 + Vector3.DOWN * 0.4)
		wants.move = Vector2(0.0, -minf(1.0, way.length()))
		await get_tree().physics_frame
	wants.move = Vector2.ZERO
	if Vector2(to.x - me.global_position.x, to.z - me.global_position.z).length() > 0.6:
		print("[film] he can't walk there; put there")
		me.put_at(Transform3D(Basis.IDENTITY, to))
		await _seconds(0.2)


func _look(at: Vector3) -> void:
	var to := at - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())


# --- The picture ----------------------------------------------------------------------------------------------------------------

func _from(stop: Stop, at: Vector3) -> void:
	_outside.global_position = stop.global_transform * at
	_outside.global_position.y = maxf(_outside.global_position.y, place.desert.height(_outside.global_position.x, _outside.global_position.z) + 1.2)
	_outside.make_current()


func _through_his_eyes() -> void:
	me.local.view.make_current()


func _process(_delta: float) -> void:
	if _outside.is_current():
		_outside.look_at(place.truck.shown_transform() * Vector3(0.0, 1.2, -2.5))


func _seconds(many: float) -> void:
	await _frames(roundi(many * Engine.physics_ticks_per_second))


func _frames(many: int) -> void:
	for i in many:
		await get_tree().physics_frame


func _until(done: Callable, most: float) -> void:
	for i in roundi(most * Engine.physics_ticks_per_second):
		if done.call() as bool:
			return
		await get_tree().physics_frame
