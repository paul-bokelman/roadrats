extends SmokeTest
## Two copies use their hands on the same things over a bad line: tools/net_smoke.sh things. In this order: the client picks
## up a rock and hands it to the host; the host throws it at him and he is out; the host drags him, and throws him by letting go of both buttons at once; both lift the spare
## tyre; a crate rides on the truck; he takes a pill out of the jar and swallows it; he picks up
## the cash and eats a sandwich; he floats, and the host has him by the
## legs; at the end everything lies in the same place in both copies, and the plank is ground in both.

const CLOSE := 0.05                 ## metres: what lies still lies in the same place

var lab: ThingsLab
var me: Player
var friend: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _events: Array[String] = []
var _part := ""
var _floored := 0                   ## times I went down
var _was_down := false
var _off := PackedFloat32Array()    ## how far the held rock was from the hands that held it


func _ready() -> void:
	Engine.max_fps = 75
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(_place: StringName) -> void: _events.append("started"))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = _role
	process_priority = 10               # (after everybody has been drawn)
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	return "%s, part '%s', things %s" % [_events, _part, Thing.all.map(func(thing: Thing) -> String: return String(thing.name))]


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


func _tell(called: String) -> void:
	Net.tell_all(self, &"part", [called])


func _comes(called: String) -> bool:
	return await until(func() -> bool: return _part == called, 40.0)


func _other() -> Player:
	for player: Player in Player.everyone:
		if player != me:
			return player
	return null


func _stand(at: Vector3, yaw: float, pitch: float) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, at))
	me.yaw = yaw
	me.pitch = pitch


func _one(kind: StringName) -> Thing:
	for thing: Thing in Thing.all:
		if thing.kind == kind and not thing.is_queued_for_deletion():
			return thing
	return null


func _look_at(at: Vector3) -> void:
	var way := (at - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z)
	me.pitch = asin(way.y)


func _has(who: Player, thing: Thing) -> bool:
	return thing != null and thing.held_by == Hands.of(who)


# --- The host ----------------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"lab", {}, true)
	await pause(1.0)
	var rock := lab.things.put_out(&"rock", Transform3D(Basis.IDENTITY, Vector3(6, 0.05, 18.9)))     # (before he is here)
	lab.things.put_out(&"plank", Transform3D(Basis.IDENTITY, Vector3(15, 0.3, 24)))
	check(await until(func() -> bool: return "ready" in _events, FIRST_WAIT), "the client is here")
	friend = _other()
	_stand(Vector3(6, 0.03, 17.6), PI, -0.1)
	await pause(1.0)
	_tell("take")
	check(await until(func() -> bool: return _has(friend, rock)), "he picked up the rock")
	_tell("give")
	check(await until(func() -> bool: return _has(me, rock)), "and handed it to me")
	await pause(0.5)
	_tell("throw")
	_stand(Vector3(6, 0.03, 15.6), PI, 0.0)
	await pause(1.0)
	_look_at(friend.place().origin + Vector3.UP * 1.2)
	wants.punch_held = true
	await pause(1.4)
	wants.punch_held = false
	check(await until(func() -> bool: return friend.down, 3.0), "I threw it at him, and he is out")
	await pause(1.2)
	friend.knock_down(8.0)                                  # (so that he stays there for a while)
	await pause(0.4)
	_stand(friend.place().origin + Vector3(0, 0.03, -1.1), PI, -0.7)
	await pause(0.3)
	_look_at(friend.place().origin + Vector3.UP * 0.3)
	wants.reach_held = true
	check(await until(func() -> bool: return Hands.of(me).haul.friend == friend, 3.0), "I have hold of him")
	var from := friend.place().origin
	me.yaw = PI
	wants.move = Vector2(0, 1)
	await pause(1.0)
	wants.move = Vector2.ZERO
	check(friend.place().origin.distance_to(from) > 0.6, "and drag him: %.2f m" % friend.place().origin.distance_to(from))
	friend.knock_down(8.0)
	from = friend.place().origin
	me.pitch = 0.1
	wants.punch_held = true
	await pause(1.4)
	wants.punch_held = false                                # (both at once: thrown, not dropped)
	wants.reach_held = false
	check(await until(func() -> bool: return friend.place().origin.distance_to(from) > 3.0, 2.0), "both buttons let go at once, he flies: %.2f m" % friend.place().origin.distance_to(from))
	check(Hands.of(me).haul.friend == null, "out of my hands")
	check(await until(func() -> bool: return not friend.down), "he gets up")
	var tyre := lab.things.put_out(&"spare_tyre", Transform3D(Basis.IDENTITY, Vector3(9, 0.05, 20)))
	var crate := lab.things.put_out(&"crate", Transform3D(Basis.IDENTITY, Vector3(0, lab.track.truck.deck_height + 0.05, -1.0)), Vector3.ZERO, lab.track.truck)
	_stand(Vector3(9, 0.03, 19.05), PI, -0.8)
	await pause(1.0)
	_tell("lift")
	wants.reach_held = true
	check(await until(func() -> bool: return tyre.holders.size() == 2), "both have hold of the tyre")
	await pause(1.0)
	check(tyre.global_position.y > 0.2, "it hangs between us: %.2f" % tyre.global_position.y)
	wants.reach_held = false
	_tell("ride")
	print("[measured] host: let go, the tyre goes at %.2f m/s" % tyre.solid.linear_velocity.length())
	lab.track.truck.handbrake_on = false
	lab.track.truck.set_off(lab.track.truck.global_basis.z * 12.0)
	await pause(3.0)
	print("[measured] host: the truck has gone by, the tyre goes at %.2f m/s, %.1f m from where it lay" % [tyre.solid.linear_velocity.length(), tyre.global_position.distance_to(Vector3(9, 0, 20))])
	check(crate.ride == lab.track.truck, "the crate rides on the truck")
	lab.track.truck.handbrake_on = true
	var jar := lab.things.put_out(&"fun_pills", Transform3D(Basis.IDENTITY, Vector3(12, 0.03, 20)))
	var swallowed: Array[Player] = []
	lab.things.used_up.connect(func(_thing: Thing, by: Player) -> void: swallowed.append(by))
	await pause(1.0)
	_tell("pill")
	check(await until(func() -> bool: return swallowed == [friend], 8.0), "he swallowed one")
	check(jar.contents.left == 11.0, "eleven are left: %s" % jar.contents.left)
	lab.things.put_out(&"cash", Transform3D(Basis.IDENTITY, Vector3(13.5, 0.03, 20)))
	lab.things.put_out(&"sandwich", Transform3D(Basis.IDENTITY, Vector3(14.5, 0.03, 20)))
	var found: Array = []
	lab.things.cash_found.connect(func(amount: int, by: Player) -> void: found.append([amount, by]))
	await pause(1.0)
	_tell("food")
	check(await until(func() -> bool: return found == [[50, friend]], 8.0), "he picked up the cash, and it is money: %s" % [found])
	check(await until(func() -> bool: return swallowed.size() == 3 and _one(&"sandwich") == null, 10.0), "he ate the sandwich in two bites: %d" % (swallowed.size() - 1))
	await pause(1.0)
	_stand(Vector3(12, 0.03, 19.6), PI, 0.0)
	friend.lift(1.4, 6.0)
	await pause(1.0)
	_look_at(friend.place().origin + Vector3.UP * 0.2)
	wants.reach_held = true
	check(await until(func() -> bool: return Hands.of(me).haul.friend == friend, 3.0), "he floats, and I have him by the legs")
	await pause(1.8)
	var high := friend.place().origin.y
	check(absf(high - Hands.TUNING.haul_legs) < 0.35, "he goes no higher: %.2f" % high)
	wants.reach_held = false
	await pause(6.0)
	for thing: Thing in Thing.all:
		if not thing.is_resting():
			print("[measured] host: %s still goes at %.2f m/s after 6 s" % [thing.name, thing.solid.linear_velocity.length()])
	check(await until(func() -> bool: return Thing.all.all(func(thing: Thing) -> bool: return thing.is_resting()), 25.0), "all is still")
	await pause(1.0)                    # (and the last of it has got there)
	var all: Array = []
	for thing: Thing in Thing.all:
		all.append([thing, thing.in_frame().origin, thing.ride.number if thing.ride != null else 0, thing.is_laid()])
	Net.tell(friend.authority, self, &"compare", [all])
	check(await until(func() -> bool: return "compared" in _events), "he has compared")


func ask_done() -> void:
	_events.append("compared")


# --- The client --------------------------------------------------------------------------------------------------------------------

func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _other()
	_stand(Vector3(6, 0.03, 20), 0.0, -0.8)
	check(await _comes("take"), "off we go")
	var rock := _one(&"rock")
	check(rock != null, "the rock from before I came is here")
	_look_at(rock.middle())
	await pause(0.2)
	wants.use = true
	check(await until(func() -> bool: return _has(me, rock), 2.0), "I picked it up")
	check(await _comes("give"), "the host saw it")
	_look_at(friend.place().origin + Vector3.UP)
	await pause(0.3)
	wants.use = true
	check(await until(func() -> bool: return _has(friend, rock), 2.0), "I handed it to him")
	check(await _comes("throw"), "now he throws")
	_look_at(friend.place().origin + Vector3.UP)
	check(await until(func() -> bool: return me.down, 8.0), "it hit me")
	check(rock.held_by == null, "and it has left his hand here too")
	check(await until(func() -> bool: return Hands.of(friend).haul.friend == me, 5.0), "he has hold of me")
	check(await until(func() -> bool: return Hands.of(friend).haul.friend == null and me.velocity.length() > 4.0, 8.0), "he throws me")
	check(await until(func() -> bool: return not me.down), "I get up")
	check(await _comes("lift"), "now the tyre")
	_stand(Vector3(9, 0.03, 20.95), 0.0, -0.8)
	wants.reach_held = true
	var tyre := _one(&"spare_tyre")
	check(await until(func() -> bool: return tyre.holders.size() == 2, 5.0), "both have hold of it")
	check(await _comes("ride"), "down with it")
	wants.reach_held = false
	check(await _comes("pill"), "now the jar")
	var jar := _one(&"fun_pills")
	_stand(Vector3(12, 0.03, 20.8), 0.0, -0.8)
	await pause(0.3)
	_look_at(jar.middle())
	await pause(0.2)
	wants.use = true
	check(await until(func() -> bool: return Hands.of(me).main() != null and Hands.of(me).main().thing.kind == &"pills", 2.0), "a pill in my hand")
	await pause(0.5)
	wants.punch_held = true
	check(await until(func() -> bool: return Hands.of(me).is_empty(), 6.0), "and down")
	wants.punch_held = false
	check(await until(func() -> bool: return jar.contents.left == 11.0, 2.0), "eleven are left here too: %s" % jar.contents.left)
	check(await _comes("food"), "now the cash and the sandwich")
	_stand(Vector3(13.5, 0.03, 20.8), 0.0, -0.8)
	await pause(0.3)
	_look_at(_one(&"cash").middle())
	await pause(0.2)
	wants.use = true
	check(await until(func() -> bool: return _one(&"cash") == null, 3.0), "the cash is gone here too")
	check(Hands.of(me).is_empty(), "and isn't in my hand")
	var sandwich := _one(&"sandwich")
	_stand(Vector3(14.5, 0.03, 20.8), 0.0, -0.8)
	await pause(0.3)
	_look_at(sandwich.middle())
	await pause(0.2)
	wants.use = true
	check(await until(func() -> bool: return _has(me, sandwich), 2.0), "the sandwich in my hand")
	wants.punch_held = true
	var smaller := func() -> bool: return is_instance_valid(sandwich) and sandwich.contents.left == 1.0 and (sandwich.look.get_child(0) as Node3D).scale.x < 0.9
	check(await until(smaller, 4.0), "after one bite it is smaller in my hand, in this copy too")
	check(await until(func() -> bool: return Hands.of(me).is_empty(), 6.0), "two bites and it is gone")
	wants.punch_held = false
	_stand(Vector3(12, 0.03, 20.8), 0.0, -0.8)
	check(await until(func() -> bool: return Hands.of(friend).haul.friend == me, 6.0), "up I go, and he has me")
	check(await until(func() -> bool: return "compared" in _events, 30.0), "everything compared")
	print("[measured] client: went down %d times; the rock in a hand: %.3f m from it at most" % [_floored, Array(_off).max() if not _off.is_empty() else 0.0])
	await pause(1.5)                    # (the last word has to get there, however bad the line)


## Told by the host once all is still.
func compare(all: Array) -> void:
	var worst := 0.0
	for one: Array in all:
		var thing := one[0] as Thing
		check(thing != null, "what he has is here")
		var ride := thing.ride.number if thing.ride != null else 0
		eq_ride(thing, ride, one[2] as int)
		check(thing.is_laid() == (one[3] as bool), "%s is ground here as it is there: %s" % [thing.name, one[3]])
		var off := thing.in_frame().origin.distance_to(one[1] as Vector3)
		if off >= CLOSE:
			print("[measured] client: %s is %.2f m off, asleep: %s" % [thing.name, off, thing.solid.sleeping])
		worst = maxf(worst, off)
	print("[measured] client: %d things, %.3f m apart at most" % [all.size(), worst])
	check(worst < CLOSE, "everything lies in the same place: %.3f m" % worst)
	Net.ask_host(self, &"ask_done")
	_events.append("compared")


func eq_ride(thing: Thing, mine: int, his: int) -> void:
	check(mine == his, "%s rides on the same thing (%d, %d)" % [thing.name, mine, his])


func _process(_delta: float) -> void:
	if me == null:
		return
	if me.down and not _was_down:
		_floored += 1
	_was_down = me.down
	for player: Player in Player.everyone:
		var hands := Hands.of(player)
		var hold := hands.main() if hands != null else null
		var figure := HandsMotion.figure_of(player)
		if hold != null and hold._since > 0.6 and figure != null and hands.wind == 0.0:
			var side := Figure.Hand.LEFT if hold.side < 0.0 else Figure.Hand.RIGHT
			var off := figure.palm(side).origin.distance_to(hold.thing.look.global_transform * hold.grip.palm(hold.side).at)
			_off.append(off)
