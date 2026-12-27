extends SmokeTest
## Four copies on one line: tools/net_smoke.sh crowd. Each picks up something of his own; every copy sees all four hold theirs;
## all throw at once; two of the clients lift a tyre while the third takes a pill; then all lies in the same place everywhere.

const CLOSE := 0.05
const KINDS: Array[StringName] = [&"beer", &"rock", &"gas_can", &"lantern"]
const YARD := Vector3(6, 0.03, 20)

var lab: ThingsLab
var me: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _number := 0                    ## 0 the host, 1 to 3 the clients
var _events: Array[String] = []
var _part := ""
var _said: Dictionary[String, int] = {}     ## host: how many clients have got so far


func _ready() -> void:
	Engine.max_fps = 60
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(_place: StringName) -> void: _events.append("started"))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	_number = option("number").to_int()
	Net.my_name = _role + str(_number)
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	return "%s, part '%s', said %s, held %s" % [_events, _part, _said, Player.everyone.map(func(who: Player) -> String: return str(Hands.of(who).main().thing.name) if Hands.of(who) != null and Hands.of(who).main() != null else "-")]


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	lab = (load("res://things/lab.tscn") as PackedScene).instantiate() as ThingsLab
	lab.lays_out = false
	lab.name = "Lab"
	add_child(lab)
	me = lab.track.players.me()
	me.local.input.script_intent = wants
	Net.place_ready()


func part(called: String) -> void:
	_part = called


func ask_said(what: String) -> void:
	_said[what] = _said.get(what, 0) + 1


func _go(called: String) -> void:
	Net.tell_all(self, &"part", [called])


func _comes(called: String) -> bool:
	return await until(func() -> bool: return _part == called, 60.0)


func _all_said(what: String) -> bool:
	return await until(func() -> bool: return _said.get(what, 0) == 3, 40.0)


func _spot(number: int) -> Vector3:
	return YARD + Vector3(number * 2.2, 0, 0)


func _stand(at: Vector3, yaw: float, pitch: float) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, at))
	me.yaw = yaw
	me.pitch = pitch


func _look_at(at: Vector3) -> void:
	var way := (at - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z)
	me.pitch = asin(way.y)


func _one(kind: StringName) -> Thing:
	for thing: Thing in Thing.all:
		if thing.kind == kind and not thing.is_queued_for_deletion():
			return thing
	return null


## Everybody has his own thing, seen from here.
func _all_hold() -> bool:
	return Player.everyone.size() == 4 and KINDS.all(func(kind: StringName) -> bool: return _one(kind) != null and _one(kind).held_by != null) \
			and Player.everyone.all(func(who: Player) -> bool: return Hands.of(who).main() != null)


## What all four do: take his own, hold it, and throw it when he is told.
func _take_and_throw() -> void:
	var mine := _one(KINDS[_number])
	check(mine != null, "mine is here")
	_stand(_spot(_number) + Vector3(0, 0, 0.9), 0.0, -0.8)
	await pause(0.4)
	_look_at(mine.middle())
	await pause(0.2)
	wants.use = true
	check(await until(func() -> bool: return mine.held_by == Hands.of(me), 4.0), "I have mine: %s" % mine.kind)
	check(await until(_all_hold, 15.0), "all four hold theirs, seen from here")


func _throw() -> void:
	me.yaw = 0.0
	me.pitch = 0.1
	wants.throw_held = true
	await pause(0.9)
	wants.throw_held = false
	check(await until(func() -> bool: return Player.everyone.all(func(who: Player) -> bool: return Hands.of(who).is_empty()), 6.0), "all have thrown, seen from here")


# --- The host -------------------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"lab", {}, true)
	await pause(1.0)
	for i in 4:
		lab.things.put_out(KINDS[i], Transform3D(Basis.IDENTITY, _spot(i)))
	lab.things.put_out(&"spare_tyre", Transform3D(Basis.IDENTITY, Vector3(9, 0.05, 26)))
	lab.things.put_out(&"fun_pills", Transform3D(Basis.IDENTITY, Vector3(14, 0.03, 26)))
	check(await until(func() -> bool: return _events.count("ready") >= 3, 150.0), "three clients are here")
	await pause(1.0)
	_go("take")
	await _take_and_throw()
	check(await _all_said("hold"), "and all three say so")
	_go("throw")
	await _throw()
	check(await _all_said("thrown"), "and all three say so")
	_go("lift")
	var tyre := _one(&"spare_tyre")
	check(await until(func() -> bool: return tyre.holders.size() == 2, 15.0), "two of them have the tyre")
	check(await _all_said("lifted"), "while the third takes a pill")
	_go("down")
	check(await until(func() -> bool: return Thing.all.all(func(thing: Thing) -> bool: return thing.solid.sleeping or thing.held_by != null), 40.0), "all is still")
	await pause(1.0)
	var all: Array = []
	for thing: Thing in Thing.all:
		if thing.held_by == null:
			all.append([thing, thing.in_frame().origin])
	Net.tell_all(self, &"compare", [all])
	check(await _all_said("compared"), "all three have compared")
	await pause(1.0)


# --- The clients ---------------------------------------------------------------------------------------------------------------------

func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events, FIRST_WAIT), "joined")
	check(await until(func() -> bool: return _part == "take", 150.0), "off we go")
	await _take_and_throw()
	Net.ask_host(self, &"ask_said", ["hold"])
	check(await _comes("throw"), "now all at once")
	await _throw()
	Net.ask_host(self, &"ask_said", ["thrown"])
	check(await _comes("lift"), "the tyre and the jar")
	if _number == 3:
		var jar := _one(&"fun_pills")
		_stand(Vector3(14, 0.03, 26.8), 0.0, -0.8)
		await pause(0.3)
		_look_at(jar.middle())
		await pause(0.2)
		wants.use = true
		check(await until(func() -> bool: return Hands.of(me).main() != null and Hands.of(me).main().thing.kind == &"pills", 4.0), "a pill in my hand")
	else:
		var side := -1.0 if _number == 1 else 1.0
		_stand(Vector3(9, 0.03, 26 + side * 0.95), PI if side < 0.0 else 0.0, -0.8)
		await pause(0.3)
		wants.reach_held = true
		check(await until(func() -> bool: return _one(&"spare_tyre").holders.size() == 2, 8.0), "both of us have it")
		await pause(0.8)
	Net.ask_host(self, &"ask_said", ["lifted"])
	check(await _comes("down"), "down with it")
	wants.reach_held = false
	check(await until(func() -> bool: return "compared" in _events, 60.0), "everything compared")
	await pause(1.5)


func compare(all: Array) -> void:
	if _role == "host":
		return
	var worst := 0.0
	for one: Array in all:
		check(one[0] != null, "what he has is here")
		worst = maxf(worst, (one[0] as Thing).in_frame().origin.distance_to(one[1] as Vector3))
	print("[measured] client %d: %d things, %.3f m apart at most" % [_number, all.size(), worst])
	check(worst < CLOSE, "everything lies in the same place: %.3f m" % worst)
	Net.ask_host(self, &"ask_said", ["compared"])
	_events.append("compared")
