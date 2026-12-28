class_name ThingsFilm
extends Node3D
## What hands and things look like, for tools/film.sh (res://things/things_film.tscn):
##   --view=carry    picks up a bale and walks with it          --view=throw   winds up and throws a rock at a friend
##   --view=two      two carry the spare tyre                   --view=punch   a shove, a punch, and he is out
##   --view=drag     knocks a friend out, drags him and throws him   --view=brake   things on the deck as the truck brakes
##   --view=pills   the jar: one out, down it goes; then the jar breaks    --view=float   a friend floats off, and is caught by the legs
##   --view=cab     the jar on the dashboard: he takes a pill at the wheel (--eyes=me)
##   --view=all      one of everything in his hands, a moment each (--kind=beer: only that)
##   --view=plank    he lays two planks over the ditch and the truck crawls across    --view=snap   it rushes them: one snaps
##   --view=sand     the rig sticks in deep sand; he lays a plank under each front wheel (--planks=4: the rear ones have theirs)
##   --view=eat      he eats a sandwich (--kind=beans) bite by bite, then drinks from the jug
##   --view=shelf    he throws a rock into a shelf of bottles and jars
## --eyes=me: through his own eyes (else from beside; brake is always from beside).

var _view := _option("view", "carry")
var _mine := _option("eyes", "") == "me"
var _wants := PlayerIntent.new()
var _his := PlayerIntent.new()
var _camera := Camera3D.new()
var _look := Vector2(0.0, -0.45)        ## yaw, pitch he turns to
var _from := Vector3(3.2, 1.7, -1.2)
var _at := Vector3(0.0, 0.8, -0.6)
var _follows := true
var _middle := Vector3(6.0, 0.0, 20.0)  ## what the camera stands by when it doesn't follow him

var me: Player
var friend: Player
var hands: Hands

@onready var lab: ThingsLab = $Lab


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _enter_tree() -> void:
	($Lab as ThingsLab).lays_out = false


func _ready() -> void:
	me = lab.track.players.me()
	hands = Hands.of(me)
	me.local.input.script_intent = _wants
	_stand(me, Vector3(6.0, 0.03, 20.0), 0.0)
	add_child(_camera)
	_camera.fov = 50.0
	if not _mine or _view == "brake":
		hands.motion.from_outside = true
		(me.look as PlayerFigure).figure.set_own(false)
		_camera.make_current()
	match _view:
		"carry": await _carry()
		"throw": await _throw()
		"two": await _two()
		"punch": await _punch()
		"drag": await _drag()
		"brake": await _brake()
		"all": await _all()
		"pills": await _pills()
		"float": await _float()
		"cab": await _cab()
		"plank": await _plank()
		"snap": await _snap()
		"sand": await _sand()
		"eat": await _eat()
		"shelf": await _shelf()


func _stand(player: Player, at: Vector3, yaw: float) -> void:
	player.put_at(Transform3D(Basis.IDENTITY, at))
	player.yaw = yaw


func _friend(at: Vector3) -> Player:
	friend = Player.create(1)
	friend.name = "Friend"
	add_child(friend)
	ThingsLab.dress(friend)
	(friend.look as PlayerFigure).figure.set_own(false)
	Hands.give(friend).motion.from_outside = true
	friend.local.input.script_intent = _his
	friend.local.view.current = false
	_stand(friend, at, PI)
	if _mine:
		me.local.view.make_current()
	else:
		_camera.make_current()
	return friend


func _wait(time: float) -> void:
	for i in roundi(time * 120.0):
		await get_tree().physics_frame


func _put(kind: StringName, ahead: float, high := 0.05) -> Thing:
	return lab.things.put_out(kind, Transform3D(Basis.IDENTITY, me.global_position + Vector3(0, high, -ahead)))


func _press(button: String, time: float, whose := hands) -> void:
	whose.player.local.input.script_intent.punch_held = button == "punch"
	whose.player.local.input.script_intent.throw_held = button == "throw"
	await _wait(time)
	whose.player.local.input.script_intent.punch_held = false
	whose.player.local.input.script_intent.throw_held = false


# --- The films ----------------------------------------------------------------------------------------------------------------

func _carry() -> void:
	_put(&"hay_bale", 1.1)
	_look.y = -0.85
	await _wait(0.8)
	_wants.use = true
	await _wait(0.4)
	_look.y = -0.12
	await _wait(0.6)
	_wants.move = Vector2(0, -1)
	await _wait(1.6)
	_look.x = 0.8
	await _wait(1.0)
	_wants.move = Vector2.ZERO
	await _wait(0.4)
	await _press("punch", 1.0)


func _throw() -> void:
	_friend(me.global_position + Vector3(0.2, 0, -4.6))
	_put(&"rock", 0.9)
	_from = Vector3(4.2, 1.7, -0.6)
	_at = Vector3(0, 0.8, -2.2)
	_follows = false
	_look.y = -1.0
	await _wait(0.7)
	_wants.use = true
	await _wait(0.4)
	_look.y = -0.02
	await _wait(0.6)
	await _press("punch", 1.3)


## Goods on a shelf are things: what a rock does to them.
func _shelf() -> void:
	var shelf := (load("res://kit/stops/shelf.tscn") as PackedScene).instantiate() as Node3D
	shelf.position = me.global_position + Vector3(0.0, -0.03, -3.6)
	lab.add_child(shelf)
	for board: float in [0.67, 1.17, 1.61]:
		for i in 9:
			var kind := &"fun_pills" if i in [2, 6] and board < 1.5 else &"beer"
			lab.things.put_out(kind, Transform3D(Basis(Vector3.UP, i * 1.3), shelf.position + Vector3((i - 4) * 0.17, board + 0.01, 0.02 * (i % 3 - 1))))
	_put(&"rock", 0.9)
	_from = Vector3(4.0, 1.7, -0.7)
	_at = Vector3(0.0, 0.9, -2.2)
	_follows = false
	_look.y = -1.0
	await _wait(1.2)
	_wants.use = true
	await _wait(0.4)
	_wants.use = false
	_look.y = 0.10
	await _wait(0.6)
	await _press("punch", 1.3)
	await _wait(1.6)
	_put(&"rock", 0.9)
	_look.y = -1.0
	await _wait(0.7)
	_wants.use = true
	await _wait(0.4)
	_wants.use = false
	_look.y = 0.22
	_look.x = 0.06
	await _wait(0.6)
	await _press("punch", 1.3)


func _two() -> void:
	var tyre := _put(&"spare_tyre", 0.95)
	_friend(me.global_position + Vector3(0, 0, -1.9))
	friend.pitch = -0.6
	_look.y = -0.75
	await _wait(0.6)
	_wants.reach_held = true
	_his.reach_held = true
	await _wait(0.1)
	if hands.heavy.thing == null:
		push_error("he didn't get hold of the %s" % tyre.kind)
	await _wait(1.0)
	_look.y = -0.45
	_wants.move = Vector2(0, 1)
	_his.move = Vector2(0, -1)
	await _wait(2.4)
	_wants.move = Vector2.ZERO
	_his.move = Vector2.ZERO
	await _wait(0.4)
	_wants.reach_held = false


func _punch() -> void:
	_friend(me.global_position + Vector3(0, 0, -1.0))
	_from = Vector3(3.0, 1.5, -0.4)
	_look.y = -0.12
	await _wait(0.7)
	await _press("punch", 0.05)
	await _wait(0.9)
	_wants.move = Vector2(0, -1)
	await _wait(0.3)
	_wants.move = Vector2.ZERO
	await _wait(0.2)
	await _press("punch", 1.0)


func _drag() -> void:
	_friend(me.global_position + Vector3(0, 0, -1.1))
	_look.y = -0.12
	await _wait(0.5)
	await _press("punch", 0.7)
	while not friend.down:
		await _wait(0.02)
	friend.local.movement._down_left = 12.0
	await _wait(1.4)
	_look.y = -0.5
	_wants.move = Vector2(0, -1)
	while me.global_position.distance_to(friend.global_position) > 1.0:
		await _wait(0.02)
	_wants.move = Vector2.ZERO
	_look.y = -1.0
	await _wait(0.4)
	_wants.reach_held = true
	await _wait(0.8)
	_look.y = -0.35
	_wants.move = Vector2(0, 1)
	await _wait(1.6)
	_wants.move = Vector2.ZERO
	_look.y = 0.15
	await _wait(0.3)
	await _press("punch", 1.1)


func _brake() -> void:
	var truck := lab.track.truck
	lab.track.place(60.0, 14.0)
	truck.handbrake_on = false
	var high := truck.deck_height + 0.03
	var kinds: Array[StringName] = [&"hay_bale", &"crate", &"cooler", &"spare_tyre", &"gas_can", &"beer", &"rock", &"water_jug"]
	for i in kinds.size():
		lab.things.put_out(kinds[i], Transform3D(Basis.IDENTITY, Vector3(-0.6 + (i % 2) * 1.1, high, -2.7 + floorf(i / 2.0) * 0.62)), Vector3.ZERO, truck)
	me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.1, high, -0.1)))
	_look = Vector2(0.0, -0.4)
	me.yaw = 0.0
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 0.5
	await _wait(2.0)
	does.go = -1.0


func _pills() -> void:
	var jar := _put(&"fun_pills", 0.7)
	_from = Vector3(1.5, 1.4, -1.6)
	_at = Vector3(0, 0.8, -0.3)
	_look.y = -1.0
	await _wait(0.8)
	Net.tell_all(hands, &"took", [jar, Hands.RIGHT])
	_look.y = -0.25
	await _wait(1.2)
	await _press("punch", 0.1)
	await _wait(1.0)
	await _press("punch", 0.8)
	await _wait(0.6)
	_look.y = -0.7
	await _wait(0.4)
	await _press("throw", 1.2)
	await _wait(0.6)
	_wants.move = Vector2(0, -1)
	await _wait(0.8)
	_wants.move = Vector2.ZERO


func _cab() -> void:
	var truck := lab.track.truck
	await _wait(0.1)
	var model := truck.look as Node3D
	var mark := model.find_child("spot_pills", true, false) as Node3D
	var jar := lab.things.put_out(&"fun_pills", (model.global_transform.affine_inverse() * mark.global_transform).orthonormalized().rotated_local(Vector3.UP, PI), Vector3.ZERO, truck)     # (its writing to those in the cab)
	truck.seats.sit(0, me)
	_look = Vector2(PI, -0.15)
	await _wait(1.2)
	var way := truck.global_basis.inverse() * (jar.middle() - me.eyes())
	_look = Vector2(atan2(-way.x, -way.z), asin(way.normalized().y))
	await _wait(0.9)
	_wants.use = true
	await _wait(0.1)
	_wants.use = false
	await _wait(0.9)
	await _press("punch", 0.8)


func _plank() -> void:
	var gap := lab.dig_ditch(4.5)
	var truck := lab.track.truck
	_middle = gap
	_follows = false
	_from = Vector3(6.5, 2.4, -5.5) if not _mine else _from
	_at = Vector3(0.0, 0.2, 0.0)
	_look = Vector2(PI, -0.5)
	me.yaw = PI
	for side: float in [0.99, -0.99]:
		_stand(me, gap + Vector3(side, 0.03, -1.5), PI)
		var plank := _put(&"plank", 0.5, 1.0)
		Net.tell_all(hands, &"took", [plank, hands.hand_for(plank)])
		await _wait(1.2)
		await _press("throw", 0.05)
		await _wait(1.0)
	_wants.move = Vector2(1, 0)
	await _wait(0.9)
	_wants.move = Vector2.ZERO
	_look.x = PI * 0.5
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	while truck.global_position.z < gap.z + 9.0:
		does.go = clampf((3.0 - truck.forward_speed()) * 0.6, -1.0, 1.0)
		await get_tree().physics_frame
	does.go = -1.0


func _sand() -> void:
	var truck := lab.track.truck
	_middle = lab.into_sand(262.0, 3.0)
	_follows = false
	_from = Vector3(7.5, 2.6, 6.5) if not _mine else _from
	_at = Vector3(0.0, 0.5, 1.5)
	_stand(me, _middle + Vector3(-3.5, 0.3, 14.0), 0.0)
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await _wait(4.0)
	_middle = (truck.wheels.wheels[0].ground + truck.wheels.wheels[1].ground) * 0.5
	does.go = 0.0
	_look = Vector2(0.0, -0.5)
	for i in 2:
		_stand(me, truck.wheels.wheels[i].ground + Vector3(0.0, 0.2, 3.0), 0.0)
		var plank := _put(&"plank", 0.5, 1.0)
		Net.tell_all(hands, &"took", [plank, hands.hand_for(plank)])
		await _wait(1.2)
		await _press("throw", 0.05)
		await _wait(1.0)
	if _option("planks", "2") == "4":
		for i in [2, 3]:
			lab.things.put_out(&"plank", Transform3D(Basis(Vector3.UP, PI * 0.5), truck.wheels.wheels[i].ground + Vector3(0.0, 0.25, 1.2)))
	_wants.move = Vector2(-1, 0)
	await _wait(1.6)
	_wants.move = Vector2.ZERO
	_look.x = -PI * 0.5
	does.go = 1.0
	await _wait(5.0)
	does.go = 0.0


func _snap() -> void:
	var gap := lab.dig_ditch(9.0)
	var truck := lab.track.truck
	_middle = gap
	_follows = false
	_from = Vector3(6.0, 2.0, 4.5)
	_at = Vector3(0.0, 0.3, -0.5)
	_stand(me, gap + Vector3(-3.0, 0.03, 4.0), PI * 0.5)
	_look = Vector2(-PI * 0.5, -0.2)
	for side: float in [0.99, -0.99]:
		lab.things.put_out(&"plank", Transform3D(Basis(Vector3.UP, PI * 0.5), gap + Vector3(side, 0.05, 0.0)))
	await _wait(1.5)
	var does := TruckControls.new()
	truck.script_controls = does
	truck.handbrake_on = false
	truck.set_off(Vector3(0, 0, 9.0))
	lab.track.trailer.set_off(Vector3(0, 0, 9.0))
	does.go = 1.0
	await _wait(1.6)
	does.go = -1.0


func _float() -> void:
	_friend(me.global_position + Vector3(0, 0, -1.0))
	_from = Vector3(4.4, 1.5, -0.4)
	_at = Vector3(0, 1.1, -0.5)
	_look.y = -0.1
	await _wait(0.4)
	friend.lift(1.4, 30.0)
	await _wait(1.0)
	_look.y = 0.15
	await _wait(0.2)
	_wants.reach_held = true
	await _wait(1.2)
	_wants.move = Vector2(0, 1)
	await _wait(1.6)
	_look.x = 1.2
	await _wait(1.0)
	_wants.move = Vector2.ZERO
	await _wait(0.4)
	_wants.reach_held = false


func _all() -> void:
	_look.y = -0.1
	var only := _option("kind", "")
	for kind: StringName in Content.ids(&"thing"):
		var def := Content.find(&"thing", kind) as ThingDef
		if def.is_heavy() or only != "" and only != String(kind):
			continue
		var thing := _put(kind, 0.5, 1.0)
		Net.tell_all(hands, &"took", [thing, Hands.RIGHT])
		await _wait(1.0 if only == "" else 60.0)
		lab.things.take_away(thing)


## He eats what he has (--kind=sandwich) bite by bite, then drinks from the jug.
func _eat() -> void:
	_from = Vector3(1.3, 1.5, -1.9)
	_at = Vector3(0, 1.0, -0.2)
	_look.y = -0.2
	for kind: StringName in [StringName(_option("kind", "sandwich")), &"water_jug"]:
		var food := _put(kind, 0.5, 1.0)
		Net.tell_all(hands, &"took", [food, hands.hand_for(food)])
		await _wait(0.6)
		await _press("punch", 3.4)
		await _wait(0.3)
		if is_instance_valid(food):
			lab.things.take_away(food)


# --- The camera -----------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	me.yaw = lerp_angle(me.yaw, _look.x, 1.0 - exp(-7.0 * delta))
	me.pitch = lerpf(me.pitch, _look.y, 1.0 - exp(-7.0 * delta))


func _process(_delta: float) -> void:
	if not _camera.current:
		return
	if _view == "brake":
		var frame := lab.track.truck.shown_transform()
		_camera.look_at_from_position(frame * Vector3(4.6, 3.0, -4.2), frame * Vector3(0, 1.3, -0.9))
		return
	var middle := me.shown_transform().origin if _follows else _middle
	_camera.look_at_from_position(middle + _from, middle + _at)
