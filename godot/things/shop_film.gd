class_name ShopFilm
extends Node3D
## A rock thrown into the bottles on a shop's shelf, in the real game with its keeper:
##   tools/film.sh /abs/out.mp4 res://things/shop_film.tscn --seconds=10 [--notes=/abs/notes.txt: what broke, and whether he minds]

## Where the bottles stand, in the stop's own measure: on top of the gas station's side shelf, two each side of the machine.
const BOTTLES: Array[Vector3] = [Vector3(3.85, 1.67, -6.94), Vector3(3.85, 1.67, -7.12), Vector3(3.85, 1.67, -8.28), Vector3(3.85, 1.67, -8.46)]
const FROM := Vector3(0.2, 0.1, -7.7)          ## where he throws from

var place: TripPlace
var me: Player
var wants := PlayerIntent.new()

var _stop: Stop
var _keeper: Keeper


func _ready() -> void:
	App.begin()
	App.game.next_seed = 1
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = wants
	var number := 0
	for i in place.stops.size():
		if place.run.route.stops[i].kind == &"gas_station":
			number = i
	_stop = place.stops[number]
	_keeper = (place.get_node(^"Keepers") as Keepers).of_stop[number]
	place.desert.prepare(_stop.global_position)
	place.truck.put_at(_stop.parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = true
	var shelf := _stop.global_transform * Vector3(3.85, 1.8, -7.7)
	var stand := Thing.all.filter(func(thing: Thing) -> bool: return thing.def.id == &"beer" and thing.global_position.distance_to(shelf) < 1.1)
	if stand.is_empty():                           # (until the stop has its own there: these are nobody's, and he lets them be)
		for at: Vector3 in BOTTLES:
			place.things.put_out(&"beer", Transform3D(_stop.global_basis, _stop.global_transform * at))
	place.things.broke.connect(func(thing: Thing, by: Player) -> void:
		_say("a %s broke, by %s; his: %s" % [thing.def.id, by.name if by != null else "nobody", _keeper.mind.eyes.owns(thing)]))
	me.put_at(Transform3D(Basis.IDENTITY, _stop.global_transform * FROM))
	_look(shelf, 1.0)
	await _seconds(1.2)
	for i in 2:
		Hands.of(me).perform(&"pick_up", place.things.put_out(&"rock", Transform3D(Basis.IDENTITY, me.eyes() + me.facing() * 0.4)))
		var aim := _stop.global_transform * Vector3(3.85, 2.05, -7.36 - 1.34 * i)             # (his arm throws from the right, and up)
		await _look_for(func() -> Vector3: return aim, 0.9)
		wants.punch_held = true
		await _seconds(1.3)
		wants.punch_held = false
		await _seconds(1.1)
	_say("the keeper is angry: %s" % place.run.is_angry(number))
	await _look_for(func() -> Vector3: return _keeper.mouth(), 5.0)


func _say(what: String) -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--notes="):
			var notes := FileAccess.open(arg.get_slice("=", 1), FileAccess.READ_WRITE if FileAccess.file_exists(arg.get_slice("=", 1)) else FileAccess.WRITE)
			notes.seek_end()
			notes.store_line(what)


func _seconds(time: float) -> void:
	for i in int(time * 120.0):
		await get_tree().physics_frame


func _look_for(at: Callable, time: float) -> void:
	for i in int(time * 120.0):
		_look(at.call() as Vector3, 0.07)
		await get_tree().physics_frame


func _look(at: Vector3, part: float) -> void:
	var to := at - me.eyes()
	me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.z), part)
	me.pitch = lerpf(me.pitch, atan2(to.y, Vector2(to.x, to.z).length()), part)
