class_name KeepersFilm
extends Node3D
## The keepers through a player's eyes: tools/film.sh /abs/out.mp4 res://keepers/film/keepers_film.tscn
##   --do=buy     he buys at the gas station, and the keeper nods                       (--seconds=11)
##   --do=gas     he fills up at the pump, and the keeper nods behind his window         (--seconds=11)
##   --do=block   he has stolen at the stall; two friends get in the keeper's way       (--seconds=14)
##   --do=steal   he takes a beer at the diner before the keeper's eyes, and runs       (--seconds=17)
##   --do=sneak   he takes one at the stall behind the keeper's back, and is seen with it (--seconds=13)
##   --do=seen    he takes one before the keeper's eyes: a shout, a finger, the broom    (--seconds=9)
##   --do=punch   he floors the stall's keeper with his fist, who gets up with the broom (--seconds=9)
##   --do=bottle  he throws a bottle at him                                             (--seconds=8)
##   --do=buyer   the rig is parked, and the buyer looks at the cargo                   (--seconds=16)
##   --beside     from outside, a few metres off the keeper

const STOPS: Dictionary[String, StringName] = {"buy": &"gas_station", "gas": &"gas_station", "block": &"stall", "steal": &"diner", "buyer": &"buyer",
	"sneak": &"stall", "seen": &"stall", "punch": &"stall", "bottle": &"stall"}

var place: TripPlace
var keepers: Keepers
var keeper: Keeper
var me: Player
var wants := PlayerIntent.new()

var _stop: Stop
var _friends: Array[Player] = []
var _blocks := false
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
	for kind: StringName in [&"gas_station", &"diner", &"stall", &"scrapyard", STOPS[what]] as Array[StringName]:      # (a run has three of the four: the last one found wins)
		for i in place.stops.size():
			if place.run.route.stops[i].kind == kind:
				_number = i
	_stop = place.stops[_number]
	keeper = keepers.of_stop[_number]
	place.desert.prepare(_stop.global_position)
	place.truck.put_at(_stop.parked(RigWay.nose_of(place.truck)).translated_local(Vector3.UP * 0.05))
	place.trailer.put_behind(place.truck)
	place.truck.handbrake_on = true
	add_child(_beside)
	if "--beside" in OS.get_cmdline_user_args():
		_beside.make_current()
	match what:
		"buy": await _buy()
		"gas": await _gas()
		"block": await _block()
		"steal": await _steal()
		"buyer": await _buyer()
		"sneak": await _sneak(false)
		"seen": await _sneak(true)
		"punch": await _punch()
		"bottle": await _bottle()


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
	await _use(&"beer", false)
	await _face(4.5)


func _gas() -> void:
	place.run.truck.gas = 40.0
	_put(Vector3(0.7, 0.1, -1.7))
	_look(_stop.global_transform * Vector3(1.6, 1.24, 0.0), 1.0)
	await _seconds(0.8)
	await _use(&"gas", false)
	await _face(3.5)
	await _walk(Vector3(-1.6, 0.0, -4.6))
	await _face(4.0)


## The friends stand between the two of them, and shove him by turns.
func _block() -> void:
	for i in 2:
		_friends.append(_friend(2 + i, Vector3(-0.6 + i * 1.3, 0.1, 1.0)))
	me.local.view.make_current()
	_put(Vector3(-0.6, 0.1, -1.2))
	await _look_for(func() -> Vector3: return keeper.mouth(), 0.8)
	for item: StringName in [&"beer", &"can", &"pills"] as Array[StringName]:
		if not place.run.is_angry(_number):
			await _use(item, true)
	_blocks = true
	wants.run = true
	await _walk(Vector3(-3.4, 0.0, 1.6))
	wants.run = false
	await _face(12.0)


func _friend(slot: int, at: Vector3) -> Player:
	place.run.join(str(slot))
	var made := Player.create(slot)
	made.name = "Friend%d" % slot
	place.players.add_child(made)
	ThingsLab.dress(made)
	(made.look as PlayerFigure).figure.set_own(false)          # (seen by me, not by himself)
	made.local.input.script_intent = PlayerIntent.new()
	made.put_at(Transform3D(Basis.IDENTITY, _stop.global_transform * at))
	return made


func _physics_process(_delta: float) -> void:
	if not _blocks:
		return
	for i in _friends.size():
		var each := _friends[i]
		var does := each.local.input.script_intent
		var to := keeper.global_position - each.global_position
		each.yaw = lerp_angle(each.yaw, atan2(-to.x, -to.z), 0.15)
		each.pitch = -0.1
		var between := keeper.global_position.lerp(me.global_position, 0.25) + Basis(Vector3.UP, keeper.yaw) * Vector3(-0.55 + i * 1.1, 0.0, 0.0)
		var gap := between - each.global_position
		gap.y = 0.0
		var way := Basis(Vector3.UP, each.yaw).inverse() * gap
		does.move = Vector2(way.x, way.z).limit_length(1.0) if gap.length() > 0.2 else Vector2.ZERO
		does.punch_held = to.length() < 1.5 and Engine.get_physics_frames() % 150 < 45 + i * 20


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


## He waits until the keeper has turned to his work (watched: until he looks), takes a beer, and stands there with it
## until the keeper has seen it.
func _sneak(watched: bool) -> void:
	_before(2.3, 0.5)
	await _face(0.6)
	for i in 120 * 7:
		if keeper.mind.sees(me) == watched and keeper.mind._glance_in > 2.0:
			break
		await _face(0.01)
	await _use(&"beer", true)
	for i in 120 * 7:
		if keeper.doing == Keeper.Doing.SHOUTS:
			break
		await _face(0.01)
	await _face(0.8)
	await _run_off()


func _punch() -> void:
	_before(1.5)
	await _face(1.0)
	wants.punch_held = true
	await _face(1.1)
	wants.punch_held = false
	await _face(2.0)
	await _run_off()


func _bottle() -> void:
	_before(3.4)
	Hands.of(me).perform(&"pick_up", place.things.put_out(&"beer", Transform3D(Basis.IDENTITY, me.eyes() + me.facing() * 0.4)))
	await _face(1.0)
	wants.throw_held = true
	await _face(0.9)
	wants.throw_held = false
	await _face(1.6)
	await _run_off()


## Backwards a little, then away along the road side of the lot, looking back at him.
func _run_off() -> void:
	wants.run = true
	await _walk(_stop.global_transform.affine_inverse() * me.global_position + Vector3(-5.0, 0.0, 5.0))
	wants.run = false
	await _face(6.0)


## So many metres before his post, a little to his left.
func _before(metres: float, aside := 0.0) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, keeper.post * Vector3(aside, 0.1, -metres)))
	_look(keeper.mouth(), 1.0)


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
