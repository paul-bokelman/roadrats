extends SmokeTest
## Two copies watch the same tiger over a bad line: tools/net_smoke.sh tiger. The truck drives; the host's rules make the tiger
## hungry and let it out; the client rides on the trailer, is swiped, goes back, throws himself down and is pounced on; meat
## brings it back, and the client shuts the door behind it. The cage has one strap undone and shifts. Each writes down what it
## saw and when, and the host compares. Then the host puts the client, who is out, in the empty cage and shuts it; he draws the bolt
## from inside and walks out. FRIENDS=3 tools/net_smoke.sh tiger: with more of them, who stand on the truck and watch.

const WAITS_FOR_A_SLOT := 900.0     ## seconds: only four copies of Godot run at once on this Mac, for everybody
const ALONG := 1300.0               ## on the track: the long straight
enum { TIME, ON, PLACE, ACT, COUNT, DOOR, STRAPS, YAW, TIP, CAGE }

var yard: TigerYard
var me: Player
var friend: Player

var _role := option("role")
var _number := maxi(option("number").to_int(), 1)
var _friends := maxi(option("clients").to_int(), 1)
var _events: Array[String] = []
var _part := ""
var _clock_off := 0.0
var _seen: Array = []
var _falls := 0
var _was_down := false


func _ready() -> void:
	Net.place_requested.connect(_on_place_requested)
	Net.session_started.connect(func() -> void: _events.append("started" if _role != "host" else "in"))
	Net.session_ended.connect(func(_why: String) -> void: _events.append("ended"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = _role + (str(_number) if _role != "host" else "")
	process_physics_priority = 10
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	if yard == null:
		return str(_events)
	var tiger := yard.tiger
	var out := "%s; the tiger %s, seen from %s at %s, does %s" % [_events, "inside" if tiger.inside else "out", tiger.ride, tiger.in_frame().origin.snappedf(0.01), Tiger.Act.keys()[tiger.act]]
	var hunter := tiger._hunter
	if hunter != null:
		out += ", %s after %s for %.1f s, ground felt: %s" % [TigerHunter.Job.keys()[hunter._job], hunter._prey, hunter._since, tiger.ground.is_ready]
		var way := hunter._way
		var at := tiger.moves.at()
		out += ", %.2f m off the spots, heading %.2f at %.2f m/s, way of %d, leap %s, gathers %.2f, lands %s, rests %.1f" % [tiger.ground.off(tiger.ride, at), tiger.moves.yaw, tiger.moves.speed,
				way._spots.size(), way._leap, way._gathers, way.plan(yard.cage.global_transform * Vector3(0.0, 0.0, TigerHunter.OUT_FRONT), 1.2), hunter._rests]
		out += ", leaps %s, parts %d, here %d" % [tiger.ground._leaps, tiger.ground._edges.size(), tiger.ground.nearest(tiger.ride, at, 0.9)]
	for who: Player in Player.everyone:
		out += "; %s on %s at %s%s" % [who.name, who.ride, who.in_frame().origin.snappedf(0.01), " down" if who.down else ""]
	for meat: Thing in Thing.all:
		out += "; meat %s from the trailer%s" % [(yard.track.trailer.global_transform.affine_inverse() * meat.global_position).snappedf(0.01), ", in the cage" if yard.cage.holds(meat.global_position) else ""]
	return out


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	yard = TigerYard.make("flat", ALONG)
	add_child(yard)
	me = yard.me
	me.local.input.script_intent = PlayerIntent.new()
	Net.place_ready()


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"yard", {}, true)
	check(await until(func() -> bool: return _events.count("ready") >= _friends, WAITS_FOR_A_SLOT), "%d here" % _friends)
	friend = _called("client1")
	yard.tiger.hunts = func(who: Player) -> bool: return who in [me, friend] and who not in yard.killed
	yard.track.ride(me, 0.0, -0.3, 0.0, yard.track.truck)
	yard.make_hungry(0.1)
	await pause(1.5)
	yard.track.drive(ALONG)
	yard.cage.handled.emit(&"strap", me, 0)
	_tell("calm")
	await pause(3.0)
	yard.make_hungry(0.72)
	_tell("angry")
	check(await until(func() -> bool: return friend.ride == yard.track.trailer, 5.0), "he stands beside the cage")
	await pause(8.0)
	_tell("out")
	yard.let_out()
	check(await until(func() -> bool: return yard.swiped.size() > 0, 30.0), "somebody is swiped")
	await pause(2.5)
	_tell("down")
	check(await until(func() -> bool: return yard.killed.size() > 0, 20.0), "somebody is pounced on")
	await pause(1.0)
	_tell("lure")
	yard.throw_meat(yard.track.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, yard.track.trailer.deck_height + 0.35, -1.1)), yard.track.trailer.velocity)
	check(await until(func() -> bool: return yard.tiger.inside, 20.0), "meat brings it back in")
	check(await until(func() -> bool: return not yard.cage.door_open and yard.cage.latched, 10.0), "the client shuts and bolts the door")
	await pause(1.5)
	_tell("")
	check(await until(func() -> bool: return range(1, _friends + 1).all(func(i: int) -> bool: return FileAccess.file_exists(_file(i)))), "all wrote down what they saw")
	await pause(0.3)
	for i in range(1, _friends + 1):
		_compare(str_to_var(FileAccess.get_file_as_string(_file(i))) as Dictionary, i)
	if _friends == 1:
		await _put_him_in()


func _put_him_in() -> void:
	var cage := yard.cage
	var trailer := yard.track.trailer
	yard.tiger.hunts = func(_who: Player) -> bool: return false
	yard.tiger.put_on(yard.track.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, yard.track.truck.deck_height, 0.0)))
	yard.run.set_latch(false)
	yard.run.open_door()
	_tell("lie")
	check(await until(func() -> bool: return friend.down and friend.ride == trailer, 8.0), "he lies before the cage")
	me.move_to(trailer, cage.in_frame().origin + Vector3(0.0, 0.05, 2.7), 0.0)
	me.pitch = -0.7
	await pause(0.5)
	var wants := me.local.input.script_intent
	wants.reach_held = true
	check(await until(func() -> bool: return Hands.of(me).haul.friend == friend, 4.0), "I have him")
	wants.move = Vector2.UP
	await pause(2.2)
	wants.move = Vector2.ZERO
	wants.reach_held = false
	await pause(0.6)
	check(cage.holds(friend.place().origin), "he is in the cage: %s" % (cage.global_transform.affine_inverse() * friend.place().origin))
	Net.ask_host(me, &"ask_use", [cage.get_node("Body/Door/Interactable")])
	await pause(0.8)
	Net.ask_host(me, &"ask_use", [cage.get_node("Body/Bolt/Interactable")])
	check(await until(func() -> bool: return not cage.door_open and cage.latched, 3.0), "shut in")
	_tell("caged")
	check(await until(func() -> bool: return not cage.latched, 25.0), "he draws the bolt")
	me.move_to(trailer, cage.in_frame().origin + Vector3(0.8, 0.05, 2.2), 0.0)
	check(await until(func() -> bool: return not friend.down and not cage.holds(friend.place().origin), 15.0), "and is out")
	await pause(1.0)


func _lie_there() -> void:
	var cage := yard.cage
	var wants := me.local.input.script_intent
	check(await until(func() -> bool: return _part == "lie", 60.0), "now the cage")
	var there := cage.in_frame().origin
	yard.track.ride(me, there.x, there.z + 1.9, 0.0, yard.track.trailer)
	me.fall(8.0)
	check(await until(func() -> bool: return _part == "caged", 30.0), "he has put me in")
	check(cage.holds(me.place().origin), "I am in it here too: %s" % (cage.global_transform.affine_inverse() * me.place().origin))
	check(await until(func() -> bool: return not me.down, 10.0), "I come round")
	wants.move = Vector2.DOWN
	await pause(1.5)
	check(cage.holds(me.place().origin), "the door holds me")
	wants.move = Vector2.ZERO
	for what: String in ["Bolt", "Door"]:
		var to := me.frame().basis.inverse() * ((cage.get_node(what + "Place") as Node3D).global_position - me.eyes())
		me.yaw = atan2(-to.x, -to.z)
		me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await pause(0.5)
		var sees := me.local.reach.usable()
		check(sees != null, "I reach the %s from inside" % what)
		if what == "Bolt" or not cage.door_open:
			wants.use = true
		await pause(0.8)
	check(cage.door_open, "it is open")
	me.yaw = PI
	wants.move = Vector2.UP
	check(await until(func() -> bool: return not cage.holds(me.place().origin), 5.0), "and out I go")
	wants.move = Vector2.ZERO


func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _called("host")
	if _number > 1:
		await _watch()
		return
	check(await until(func() -> bool: return _part == "angry", 30.0), "it is angry")
	yard.track.ride(me, 0.95, -0.6, 0.0, yard.track.trailer)
	check(await until(func() -> bool: return _part == "out", 30.0), "it is out")
	yard.track.ride(me, 0.2, 1.6, 0.0, yard.track.trailer)
	check(await until(func() -> bool: return me.down, 15.0), "it hits me")
	check(await until(func() -> bool: return _part == "down", 45.0), "again")
	yard.track.ride(me, 0.0, -1.6, 0.0, yard.track.truck)
	me.fall(30.0)
	check(await until(func() -> bool: return _part == "lure", 30.0), "it got me")
	check(await until(func() -> bool: return yard.tiger.inside, 20.0), "in it goes")
	yard.track.ride(me, -0.2, 0.75, 0.0, yard.track.trailer)
	await pause(0.6)
	for what: String in ["Door", "Bolt"]:
		Net.ask_host(me, &"ask_use", [yard.cage.get_node("Body/%s/Interactable" % what)])
		await pause(0.8)
	check(await until(func() -> bool: return yard.cage.latched and not yard.cage.door_open, 5.0), "shut and bolted, here too")
	await _write_down()


## One more friend, on the truck's bed.
func _watch() -> void:
	check(await until(func() -> bool: return _part != "", 60.0), "it begins")
	yard.track.ride(me, 0.7 if _number == 2 else -0.7, -0.3, 0.0, yard.track.truck)
	await _write_down()


func _write_down() -> void:
	check(await until(func() -> bool: return _part == "", 120.0), "done")
	var file := FileAccess.open(_file(_number) + ".part", FileAccess.WRITE)
	file.store_string(var_to_str({"seen": _seen, "falls": _falls}))
	file.close()
	DirAccess.rename_absolute(_file(_number) + ".part", _file(_number))
	if _friends == 1:
		await _lie_there()
	check(await until(func() -> bool: return "ended" in _events, 30.0), "the host has compared")


func _called(what: String) -> Player:
	for id: int in yard.track.players.of_id:
		if (Net.players[id] as NetPlayer).name == what:
			return yard.track.players.of_id[id]
	return null


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


func begin(part: String) -> void:
	_part = part
	_clock_off = Time.get_unix_time_from_system() - Time.get_ticks_usec() / 1000000.0


func _file(number: int) -> String:
	return option("seen").path_join("client%d.txt" % number)


func _physics_process(_delta: float) -> void:
	if _part == "":
		return
	if me.down and not _was_down:
		_falls += 1
	_was_down = me.down
	var tiger := yard.tiger
	_seen.append([Net.sync.clock() + _clock_off, tiger._on_number(), tiger.in_frame().origin, tiger.act, tiger._acts, yard.cage.door_open, yard.cage.straps,
			tiger.in_frame().basis.get_euler().y, yard.cage._tip.length(), yard.cage.in_frame().origin])


# --- Comparing ----------------------------------------------------------------------------------------------------------------

func _compare(theirs: Dictionary, number: int) -> void:
	var other := theirs["seen"] as Array
	var late := _late(other)
	var off := PackedFloat32Array()
	var cage_off := PackedFloat32Array()
	var shifts := 0.0
	var i := 0
	for row: Array in other:
		while i < _seen.size() - 1 and _seen[i][TIME] < (row[TIME] as float) - late:
			i += 1
		if _seen[i][ON] == row[ON]:
			off.append((_seen[i][PLACE] as Vector3).distance_to(row[PLACE]) * 100.0)
		cage_off.append((_seen[i][CAGE] as Vector3).distance_to(row[CAGE]) * 100.0)
		shifts = maxf(shifts, (row[CAGE] as Vector3).distance_to(yard.cage.stands().origin) * 100.0)
	off.sort()
	cage_off.sort()
	say("client %d. The cage on one strap shifts %.1f cm there, %.1f off in 95 of 100" % [number, shifts, cage_off[int(cage_off.size() * 0.95)]])
	check(shifts > 3.0 and cage_off[int(cage_off.size() * 0.95)] < 6.0, "the cage shifts there as it does here")
	say("the tiger, %.0f ms behind the host's: %.1f cm off in half the steps, %.1f in 95 of 100, %.1f at worst" % [late * 1000.0, off[off.size() / 2], off[int(off.size() * 0.95)], off[-1]])
	check(off[int(off.size() * 0.95)] < 10.0, "the same tiger in the same place")
	var here := _acts(_seen)
	var there := _acts(other)
	var missed := 0
	var delays := PackedFloat32Array()
	for count: int in here:
		if not there.has(count):
			missed += 1
			continue
		check(here[count][0] == there[count][0], "act %d is %s there too" % [count, Tiger.Act.keys()[here[count][0]]])
		delays.append((there[count][1] as float) - (here[count][1] as float))
	delays.sort()
	say("%d acts, %d not seen there; they begin %.0f ms later there (%.0f at worst)" % [here.size(), missed, delays[delays.size() / 2] * 1000.0, delays[-1] * 1000.0])
	check(missed <= 1, "everything it does is seen")
	if number > 1:
		return
	var mine := yard.swiped.count(friend)
	say("he was swiped %d times and fell %d times; killed %d" % [mine, theirs["falls"], yard.killed.count(friend)])
	check(theirs["falls"] >= mine, "every swipe that the host decided knocked him down")
	check(yard.killed.count(friend) <= 1, "killed once")


func say(what: String) -> void:
	print("[measured] %s: %s" % [_role, what])


## By their number: which, and when it was first seen.
func _acts(rows: Array) -> Dictionary[int, Array]:
	var out: Dictionary[int, Array] = {}
	for row: Array in rows:
		if row[ACT] != Tiger.Act.NONE and not out.has(row[COUNT] as int):
			out[row[COUNT] as int] = [row[ACT], row[TIME]]
	return out


## How far behind the other copy shows it: where the two agree best.
func _late(other: Array) -> float:
	var best := INF
	var out := 0.0
	for late in range(20, 500, 8):
		var sum := 0.0
		var count := 0
		var i := 0
		for n in range(0, other.size(), 6):
			var row := other[n] as Array
			while i < _seen.size() - 1 and _seen[i][TIME] < (row[TIME] as float) - late / 1000.0:
				i += 1
			if _seen[i][ON] == row[ON]:
				sum += minf((_seen[i][PLACE] as Vector3).distance_to(row[PLACE]), 0.5)
				count += 1
		if count > 0 and sum / count < best:
			best = sum / count
			out = late / 1000.0
	return out
