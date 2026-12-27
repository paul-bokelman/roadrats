class_name KeepersFilm
extends Node3D
## The keepers through a player's eyes: tools/film.sh /abs/out.mp4 res://keepers/film/keepers_film.tscn
##   --do=buy     he buys at the gas station, and the keeper nods                       (--seconds=11)
##   --do=steal   he takes a beer at the diner and runs                                 (--seconds=17)
##   --do=buyer   the rig is parked, and the buyer looks at the tiger                   (--seconds=16)
##   --beside     from outside, a few metres off the keeper

const STOPS: Dictionary[String, StringName] = {"buy": &"gas_station", "steal": &"diner", "buyer": &"buyer"}

var place: TripPlace
var keepers: Keepers
var keeper: Keeper
var me: Player
var wants := PlayerIntent.new()

var _stop: Stop
var _number := 0
var _beside := Camera3D.new()


func _ready() -> void:
	var what := "steal"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--do="):
			what = arg.get_slice("=", 1)
	App.begin()
	App.game.next_seed = 1
	App.play_solo()
	if App.game.here == null:
		await Net.place_started
	place = App.game.here as TripPlace
	me = place.players.me()
	me.local.input.script_intent = wants
	keepers = place.get_node_or_null(^"Keepers") as Keepers
	for i in place.stops.size():
		if place.run.route.stops[i].kind == STOPS[what]:
			_number = i
	_stop = place.stops[_number]
	keeper = keepers.of_stop[_number]
	place.desert.prepare(_stop.global_position)
	place.truck.put_at(_stop.parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = true
	for stop: Stop in place.stops:                 # (the shops' stand-ins, while they are still there)
		var stands_in := stop.get_node_or_null(^"Keeper") as Node3D
		if stands_in != null:
			stands_in.hide()
	add_child(_beside)
	if "--beside" in OS.get_cmdline_user_args():
		_beside.make_current()
	match what:
		"buy": await _buy()
		"steal": await _steal()
		"buyer": await _buyer()


func _process(delta: float) -> void:
	if keeper != null and _beside.current:
		var at := keeper.global_position + Basis(Vector3.UP, keeper.yaw) * Vector3(1.9, 1.5, -2.6)
		_beside.global_position = at if _beside.global_position == Vector3.ZERO else _beside.global_position.lerp(at, 1.0 - exp(-4.0 * delta))
		_beside.look_at(keeper.global_position + Vector3.UP * 0.85)


func _buy() -> void:
	_put(Vector3(0.2, 0.1, -6.3))
	_look(keeper.mouth(), 1.0)
	await _seconds(0.6)
	await _walk(Vector3(-0.4, 0.0, -7.4))
	await _until_he_looks()
	await _use(&"meat", false)
	await _face(4.5)


func _steal() -> void:
	_put(Vector3(1.4, 0.1, -5.9))
	await _seconds(0.3)
	await _walk(Vector3(-1.2, 0.0, -6.35))
	await _look_for(keeper.mouth, 1.2)
	await _use(&"beer", true)
	await _face(0.9)
	wants.run = true
	for to: Vector3 in [Vector3(1.3, 0.0, -6.0), Vector3(1.3, 0.0, -2.2), Vector3(-4.6, 0.0, 0.0)]:
		await _walk(to)
	wants.run = false
	await _face(9.0)


func _buyer() -> void:
	place.ending.queue_free()                      # (no results over the picture)
	place.run.last_stop = _number - 1
	_put(Vector3(4.6, 0.1, -5.0))
	await _look_for(func() -> Vector3: return keeper.mouth(), 20.0)


# --- What he does ---------------------------------------------------------------------------------------------------------------

func _put(at: Vector3) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, _stop.global_transform * at))


func _until_he_looks() -> void:
	await _face(1.6)


func _face(time: float) -> void:
	await _look_for(func() -> Vector3: return keeper.mouth(), time)


func _look_for(at: Callable, time: float) -> void:
	for i in int(time * 120.0):
		_look(at.call() as Vector3, 0.07)
		await get_tree().physics_frame


func _look(at: Vector3, part: float) -> void:
	var to := at - me.eyes()
	me.yaw = lerp_angle(me.yaw, atan2(-to.x, -to.z), part)
	me.pitch = lerpf(me.pitch, atan2(to.y, Vector2(to.x, to.z).length()), part)


func _walk(to: Vector3) -> void:
	var there := _stop.global_transform * to
	for i in 480:
		var gap := there - me.global_position
		gap.y = 0.0
		if gap.length() < 0.25:
			break
		_look(me.eyes() + gap.normalized() * 3.0, 0.12)
		wants.move = Vector2(0.0, -1.0) if absf(angle_difference(me.yaw, atan2(-gap.x, -gap.z))) < 0.5 else Vector2.ZERO
		await get_tree().physics_frame
	wants.move = Vector2.ZERO


func _use(item: StringName, steals: bool) -> void:
	for offer: Interactable in place.shops._goods:
		var goods := place.shops._goods[offer]
		if goods.item == item and _stop.is_ancestor_of(goods) and goods.visible:
			await _look_for(func() -> Vector3: return goods.global_position, 0.9)
			Net.ask_host(me, &"ask_use", [offer, steals])
			await _seconds(0.05)
			return


func _seconds(time: float) -> void:
	for i in int(time * 120.0):
		await get_tree().physics_frame
