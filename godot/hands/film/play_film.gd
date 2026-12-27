extends Node
## The little things a player does every minute, through his own eyes and with what the game says, in a real run:
##   tools/film.sh /abs/out.mp4 res://hands/film/play_film.tscn --seconds=12 --do=out|cab|bed|cage|edge
## out: he looks at a friend who is out, picks him up, carries him and throws him on the truck. cab: at the wheel with a beer in his
## hand he puts it down, and drives. bed: what lies on the truck as it sets off, bends and brakes (from behind). cage: he puts a
## friend who is out in the tiger's open cage. edge: he throws him from right behind the trailer. --outside: seen from beside.

const ALONG := 250.0

var place: TripPlace
var me: Player
var him: Player
var wants := PlayerIntent.new()

var _look := Callable()
var _driver: RoadDriver = null
var _camera := Camera3D.new()
var _beside := "--outside" in OS.get_cmdline_user_args()
var _off := Vector3.ZERO
var _from := Vector3(3.2, 1.9, -1.2)


func _ready() -> void:
	process_physics_priority = Traveller.PRIORITY + 1
	App.begin()
	App.game.next_seed = maxi(SmokeTest.option("seed").to_int(), 1)
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = wants
	me.local.view.make_current()
	match SmokeTest.option("do"):
		"cab": await _cab()
		"bed": await _bed()
		"cage": await _cage()
		"edge":
			_off = Vector3(0.0, 0.0, -3.2)
			_from = Vector3(4.6, 2.0, 0.0)
			await _out(true)
		_: await _out()


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _friend(at: Vector3) -> Player:
	place.run.join("1")
	him = Player.create(1)
	him.name = "Him"
	place.players.add_child(him)
	place.players.of_id[2] = him
	him.local.input.script_intent = PlayerIntent.new()
	(him.look as PlayerFigure).figure.set_own(false)
	him.put_at(Transform3D(Basis.IDENTITY, at))
	me.local.view.make_current()
	return him


func _by_the_truck(left: float, ahead: float) -> Vector3:
	return place.truck.global_transform * Vector3(left, 0.05, ahead)


func _watch(what: Node3D) -> void:
	if _beside:
		(me.look as PlayerFigure).figure.set_own(false)
		Hands.of(me).motion.from_outside = true
		add_child(_camera)
		_camera.fov = 55.0
		_camera.make_current()
		_camera.look_at_from_position(what.global_transform * (_from + _off), what.global_transform * (Vector3(0, 0.8, 0) + _off))


func _towards(at: Callable) -> void:
	_look = at


func _out(near := false) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, _by_the_truck(0.0, -12.0)))
	_friend(_by_the_truck(0.0, -9.9))
	_towards(func() -> Vector3: return him.global_position + Vector3.UP * 0.3)
	await _wait(0.6)
	him.knock_down(8.0)
	_watch(me)
	await _wait(1.5)
	wants.reach_held = true
	await _wait(1.2)
	_towards(func() -> Vector3: return place.truck.global_transform * Vector3(0.0, 3.6, 0.0))
	await _wait(0.4)
	if near:
		wants.move = Vector2(0, -1)
		await _wait(2.2)
	wants.punch_held = true
	await _wait(1.3)
	wants.move = Vector2.ZERO
	wants.punch_held = false
	wants.reach_held = false
	var highest := -INF
	for i in 120:
		await get_tree().physics_frame
		highest = maxf(highest, him.global_position.y - me.global_position.y)
	print("thrown: %.2f m up, %.2f m far, on %s" % [highest, him.global_position.distance_to(me.global_position), him.ride])


func _cab() -> void:
	place.put_rig(ALONG)
	place.truck.seats.sit(0, me)
	var beer := place.things.put_out(&"beer", place.truck.global_transform)
	Net.tell_all(Hands.of(me), &"took", [beer, Hands.RIGHT])
	await _wait(2.0)
	wants.throw_held = true
	await _wait(0.1)
	wants.throw_held = false
	await _wait(1.0)
	_towards(func() -> Vector3: return beer.middle())
	await _wait(1.5)
	print("the beer lies at %s of the truck, on %s" % [(place.truck.global_transform.affine_inverse() * beer.middle()).snappedf(0.01), beer.ride])
	_towards(Callable())
	me.yaw = PI
	me.pitch = -0.15
	wants.move = Vector2(0, -1)
	await _wait(3.0)
	wants.move = Vector2(0.5, 1)
	await _wait(3.0)
	print("after driving: %s of the truck, on %s" % [(place.truck.global_transform.affine_inverse() * beer.middle()).snappedf(0.01), beer.ride])


func _bed() -> void:
	place.put_rig(ALONG)
	me.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, place.truck.deck_height + 0.02, -0.6)))
	me.yaw = 0.0
	me.pitch = -0.3
	_driver = RoadDriver.new()
	add_child(_driver)
	_driver.setup(place.truck, place.trailer, place.way.road, place.way.road.slot(&"start").metres + ALONG)
	_driver.top = 25.0
	var aboard := _aboard()
	print("%d things aboard" % aboard)
	for i in 12:
		await _wait(10.0)
		print("%3d s, at %.0f m, %.1f m/s: %d things aboard" % [(i + 1) * 10, place.way.road.nearest(place.truck.global_position), place.truck.velocity.length(), _aboard()])


func _aboard() -> int:
	return Thing.all.filter(func(thing: Thing) -> bool: return thing.ride == place.truck).size()


func _cage() -> void:
	var cage := place.cargo
	place.tiger.hunts = func(_who: Player) -> bool: return false
	place.run.set_latch(false)
	place.run.open_door()
	place.tiger.put_at(Transform3D(Basis.IDENTITY, _by_the_truck(30.0, 0.0)))
	var trailer := place.trailer
	var door := cage.global_transform * Vector3(0.0, 0.0, TigerCage.DOOR_AT + 1.4)
	_friend(door)
	him.put_on(trailer, trailer.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, cage.global_transform * Vector3(0.0, 0.1, TigerCage.DOOR_AT + 0.9)))
	me.put_on(trailer, trailer.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY, cage.global_transform * Vector3(0.0, 0.1, TigerCage.DOOR_AT + 1.9)))
	_towards(func() -> Vector3: return him.global_position + Vector3.UP * 0.4)
	await _wait(0.4)
	him.knock_down(8.0)
	_watch(me)
	await _wait(1.0)
	wants.reach_held = true
	await _wait(0.8)
	_towards(func() -> Vector3: return cage.global_transform * Vector3(0.0, 0.6, 0.0))
	await _wait(0.4)
	wants.move = Vector2(0, -1)
	await _wait(1.8)
	wants.move = Vector2.ZERO
	wants.reach_held = false
	await _wait(0.8)
	print("he is %s of the cage; in it: %s" % [(cage.global_transform.affine_inverse() * him.global_position).snappedf(0.01), cage.holds(him.global_position + Vector3.UP * 0.3)])


func _physics_process(_delta: float) -> void:
	if me == null or not _look.is_valid():
		return
	var way := ((_look.call() as Vector3) - me.eyes())
	way = (me.ride.global_basis.inverse() * way if me.ride != null else way).normalized()
	me.yaw = lerp_angle(me.yaw, atan2(-way.x, -way.z), 0.08)
	me.pitch = lerpf(me.pitch, asin(way.y), 0.08)
