extends SmokeTest
## Two copies and the statue over a bad line: tools/net_smoke.sh cargo. Before the client is there a jolt has worked the ropes
## looser and a blow has taken a piece off: he must find it so. Then, in this order: jolts until a rope lets go; he pulls the
## other tight and undoes it by using it; a blow throws the statue off the trailer and takes another piece; he heaves it back
## up; he picks up a rope and ties it down; the truck pulls away and stops; put somewhere at once, roped and untied; roped
## again, he takes the wheel and drives while both ropes work off and it falls off the moving trailer; he leaves, the host
## stands it up, ties and loosens a rope meanwhile, and he comes back. After each the host says what it has (ropes and
## how loose, where the statue is and which way up, the pieces that are off, where every rope and piece lies) and the client
## must come to see the same.

const CLOSE := 0.05                 ## metres: the statue, at rest
const LIES := 0.3                   ## metres: what has fallen and lies still
const ROPE := &"rope"

var lab: ThingsLab
var statue: Statue
var cargo: Cargo
var lashing: Lashing
var trailer: Trailer
var me: Player
var friend: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _events: Array[String] = []
var _part := ""
var _agreed: Dictionary[String, String] = {}    ## host: what the client answered, "" when he sees the same
var _seen_loose: Array = []         ## client: every looseness each rope had, in order
var _let_go: Array = []             ## client: [rope, by]
var _worst := 0.0                   ## client: how far his statue was from the host's when they agreed, at most
var _worst_lying := 0.0             ## and what lay about


func _ready() -> void:
	Engine.max_fps = 75
	Net.place_requested.connect(_on_place_requested)
	Net.place_started.connect(func(_place: StringName) -> void: _events.append("started"))
	Net.session_started.connect(func() -> void: _events.append("in"))
	Net.session_failed.connect(func(why: String) -> void: _events.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _events.append("ready"))
	Net.my_name = _role
	process_priority = 10
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func so_far() -> String:
	return "%s, part '%s', sees %s" % [_events, _part, _view() if statue != null else []]


func _on_place_requested(_place: StringName, _data: Dictionary) -> void:
	lab = (load("res://things/lab.tscn") as PackedScene).instantiate() as ThingsLab
	lab.lays_out = false
	lab.name = "Lab"
	add_child(lab)
	trailer = lab.track.trailer
	statue = (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	statue.name = "Statue"
	lab.add_child(statue)
	cargo = Cargo.new()
	cargo.name = "Cargo"
	lab.add_child(cargo)
	cargo.setup(null, statue, trailer)
	cargo.place_roped(2)
	lashing = Lashing.of(statue)
	lashing.let_go.connect(func(rope: int, by: Node) -> void: _let_go.append([rope, by]))
	for i in lashing.room():
		_seen_loose.append([])
	me = lab.track.players.me()
	me.local.input.script_intent = wants
	Net.place_ready()


func part(called: String) -> void:
	_part = called


func _tell(called: String) -> void:
	Net.tell_all(self, &"part", [called])


func _comes(called: String, at_most := 60.0) -> bool:
	return await until(func() -> bool: return _part == called, at_most)


func _other() -> Player:
	for player: Player in Player.everyone:
		if player != me:
			return player
	return null


## from: seen from the trailer, on the ground.
func _stand(from: Vector3) -> void:
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * from))


func _look_at(at: Vector3) -> void:
	var way := (at - me.eyes()).normalized()
	me.yaw = atan2(-way.x, -way.z) - (me.frame().basis.get_euler().y if me.ride != null else 0.0)
	me.pitch = asin(way.y)


func _ropes_lying() -> Array[Thing]:
	var out: Array[Thing] = []
	for thing: Thing in Thing.all:
		if thing.kind == ROPE and not thing.is_queued_for_deletion() and thing.visible:
			out.append(thing)
	return out


## The rope that is on, or -1.
func _rope_on() -> int:
	for i in lashing.room():
		if lashing.looseness(i) != Lashing.NONE:
			return i
	return -1


# --- What a copy sees, and whether the other sees the same ---------------------------------------------------------------------

## Ropes, how loose each, what the statue rides on, where and which way up, the pieces off, and every rope and piece that lies about:
## names, what they ride on, where.
func _view() -> Array:
	var loose: Array = []
	for i in lashing.room():
		loose.append(lashing.looseness(i))
	var off: Array = statue.pieces_off.map(func(piece: StringName) -> String: return String(piece))
	off.sort()
	var names: Array = []
	var rides: Array = []
	var places: Array = []
	for thing: Thing in Thing.all:
		if thing == statue or thing.is_queued_for_deletion() or not (thing.kind == ROPE or thing.kind in Statue.PIECES):
			continue
		names.append(String(thing.name))
		rides.append(thing.ride.number if thing.ride != null else 0)
		places.append(thing.in_frame().origin if thing.held_by == null else Vector3.INF)
	return [lashing.count(), loose, statue.ride.number if statue.ride != null else 0, statue.in_frame().origin, statue.in_frame().basis.y.normalized(), off, names, rides, places, statue.global_position]


## "" if this copy sees what the other has; else what differs. close: metres for the statue.
func _differs(his: Array, close: float) -> String:
	var mine := _view()
	if mine[0] != his[0]:
		return "ropes: %d here, %d there" % [mine[0], his[0]]
	for i in (his[1] as Array).size():
		if not is_equal_approx(mine[1][i] as float, his[1][i] as float):
			return "rope %d is %.2f loose here, %.2f there" % [i, mine[1][i], his[1][i]]
	if mine[2] != his[2]:
		return "the statue rides on %d here, %d there" % [mine[2], his[2]]
	var apart := (mine[3] as Vector3).distance_to(his[3] as Vector3)
	if apart > close:
		return "the statue is %.3f m from where it is there" % apart
	if statue.ride == null and (mine[9] as Vector3).distance_to(his[9] as Vector3) > close:      # (the node itself: what everybody else asks)
		return "the statue's node is %.3f m from where it is there (its body %.3f m; awake: %s)" % [(mine[9] as Vector3).distance_to(his[9] as Vector3), apart, statue.is_physics_processing()]
	if (mine[4] as Vector3).dot(his[4] as Vector3) < 0.995:
		return "the statue leans another way: up is %s here, %s there" % [mine[4], his[4]]
	if mine[5] != his[5]:
		return "pieces off: %s here, %s there" % [mine[5], his[5]]
	for piece: StringName in statue.pieces_off:
		var shown := statue.look.find_child(Statue.PARTS[piece], true, false) as Node3D
		if shown == null or shown.visible or not statue._shape_of(piece).disabled:
			return "%s is off but still shown or solid" % piece
	for i in (his[6] as Array).size():
		var at := (mine[6] as Array).find(his[6][i])
		if at < 0:
			return "%s isn't here" % his[6][i]
		if mine[7][at] != his[7][i]:
			return "%s rides on %d here, %d there" % [his[6][i], mine[7][at], his[7][i]]
		if (his[8][i] as Vector3).is_finite() and (mine[8][at] as Vector3).is_finite() and (mine[8][at] as Vector3).distance_to(his[8][i] as Vector3) > LIES:
			return "%s lies %.2f m from where it lies there" % [his[6][i], (mine[8][at] as Vector3).distance_to(his[8][i] as Vector3)]
	if (mine[6] as Array).size() != (his[6] as Array).size():
		return "%d ropes and pieces lie about here, %d there" % [(mine[6] as Array).size(), (his[6] as Array).size()]
	return ""


## Host: says what it has, and waits until the client sees the same.
func _agree(what: String, close: float) -> void:
	await pause(0.5)
	Net.tell(friend.authority, self, &"compare", [what, _view(), close])
	var answered := await until(func() -> bool: return _agreed.has(what), 40.0)
	check(answered and _agreed[what] == "", "%s: he sees what I have%s" % [what, "" if not answered or _agreed[what] == "" else " (NO: %s)" % _agreed[what]])


## Client: the host has this. It may take a moment to get here.
func compare(what: String, his: Array, close: float) -> void:
	var same := await until(func() -> bool: return _differs(his, close) == "", 15.0)
	var differs := _differs(his, close)
	if same:
		_worst = maxf(_worst, (_view()[3] as Vector3).distance_to(his[3] as Vector3))
		for i in (his[6] as Array).size():
			var at := (_view()[6] as Array).find(his[6][i])
			if (his[8][i] as Vector3).is_finite() and (_view()[8][at] as Vector3).is_finite():
				_worst_lying = maxf(_worst_lying, (_view()[8][at] as Vector3).distance_to(his[8][i] as Vector3))
	Net.ask_host(self, &"ask_compared", [what, differs])
	await pause(0.3)
	check(same, "%s: I see what the host has%s" % [what, "" if same else " (NO: %s)" % differs])


func ask_compared(what: String, differs: String) -> void:
	_agreed[what] = differs


# --- The host ----------------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(func() -> bool: return "in" in _events), "hosting")
	Net.go_to(&"lab", {}, true)
	await pause(1.0)
	_stand(Vector3(-3.6, 0.05, -3.2))
	check(lashing.count() == 2 and statue.ride == trailer and statue.solid.freeze, "roped to the trailer with two ropes")
	lashing.jolt(0.3)                                      # (before he is here)
	Hits.strike(statue, trailer.global_basis * Vector3(-260.0, 30.0, 0.0), me)
	check(statue.pieces_off.size() == 1, "a blow took a piece off, roped as it is: %s" % [statue.pieces_off])
	check(lashing.count() == 2 and lashing.looseness(0) > 0.0 and lashing.looseness(1) > 0.0, "a jolt worked both ropes looser: %.1f, %.1f" % [lashing.looseness(0), lashing.looseness(1)])
	check(await until(func() -> bool: return "ready" in _events, FIRST_WAIT), "the client is here")
	friend = _other()
	await pause(1.0)
	await _agree("as he comes late", CLOSE)
	# A rope works loose.
	var jolts := 0
	while lashing.count() == 2 and jolts < 80:
		lashing.jolt(0.05)
		jolts += 1
		await pause(0.3)
	check(lashing.count() == 1, "jolts worked a rope off (%d of them)" % jolts)
	check(_ropes_lying().size() == 1 and _ropes_lying()[0].ride == trailer, "and it lies on the deck as a rope")
	await pause(1.0)
	await _agree("one rope let go", CLOSE)
	# He pulls the other tight, then undoes it.
	var last := _rope_on()
	check(lashing.looseness(last) >= Lashing.TUNING.tightens_from, "the other is loose: %.1f" % lashing.looseness(last))
	_tell("tighten")
	check(await until(func() -> bool: return lashing.looseness(last) == 0.0, 10.0), "he pulled it tight by using it")
	await _agree("pulled tight", CLOSE)
	_tell("undo")
	check(await until(func() -> bool: return lashing.count() == 0, 10.0), "he undid it by using it")
	check(not statue.solid.freeze, "the statue is free")
	await pause(1.5)
	await _agree("no rope on it", CLOSE)
	# Off the trailer, and a piece with it.
	var before := statue.pieces_off.size()
	var blows := 0
	while statue.ride != null and blows < 4:
		blows += 1
		Hits.strike(statue, trailer.global_basis * Vector3(-640.0, 0.0, 60.0), me)
		await until(func() -> bool: return statue.ride == null, 4.0)
	check(statue.ride == null, "a blow threw it off the trailer (%d)" % blows)
	check(statue.pieces_off.size() > before, "and took another piece: %s" % [statue.pieces_off])
	check(await until(func() -> bool: return statue.is_resting() and Thing.all.all(func(thing: Thing) -> bool: return thing.is_resting()), 30.0), "all lies still")
	await pause(1.0)
	await _agree("it lies beside the trailer", LIES)
	# He heaves it back up.
	_tell("heave")
	check(await until(func() -> bool: return statue.is_heaved(), 10.0), "he heaves it up by using it")
	check(await until(func() -> bool: return statue.ride == trailer and statue.stands() and not statue.is_heaved(), 20.0), "it stands on the trailer again")
	await pause(2.0)
	check(statue.stands() and statue.ride == trailer, "and stays there")
	await _agree("heaved back up", CLOSE)
	# He ties it down.
	_tell("tie")
	check(await until(func() -> bool: return lashing.count() == 1, 20.0), "he tied a rope over it")
	check(statue.solid.freeze, "it is held")
	await _agree("tied down", CLOSE)
	# The truck pulls away and stops.
	var truck := lab.track.truck
	var from := truck.global_position
	truck.handbrake_on = false
	truck.set_off(truck.global_basis.z * 9.0)
	await pause(2.5)
	truck.handbrake_on = true
	check(await until(func() -> bool: return truck.velocity.length() < 0.1 and trailer.velocity.length() < 0.1, 20.0), "the truck went %.1f m and stands" % truck.global_position.distance_to(from))
	check(statue.ride == trailer and lashing.count() == 1 and statue.stands(), "the statue came along on its one rope")
	await pause(1.5)
	await _agree("after the truck moved", CLOSE)
	# Put behind the trailer at once while its rope holds it (frozen: one state of it goes out and no more): he must still see it get
	# there, and not fall asleep on the way (0.60 m short, once). Then untied and put down, as a place does it: it lies there for both.
	statue.put_at(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -4.5)))
	await pause(3.0)
	check(statue.ride == null and statue.solid.freeze and not statue.can_heave(), "put somewhere while roped it hangs there, and can't be heaved: untie it first")
	await _agree("put behind the trailer while roped", 0.1)
	lashing.undo(_rope_on(), null)
	statue.put_at(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -4.5)))
	check(await until(func() -> bool: return statue.is_resting(), 12.0), "untied and put there it comes to rest")
	await pause(2.5)
	await _agree("untied and put behind the trailer", 0.1)
	await _he_drives()
	await _he_leaves_and_comes_back()
	_tell("done")
	await pause(1.0)


## Roped again, the client takes the wheel; while he drives both ropes work off and the statue falls off the moving trailer.
func _he_drives() -> void:
	var truck := lab.track.truck
	_stand_it_up()
	await pause(1.5)
	var tied := lashing.tie() and lashing.tie()
	check(tied and lashing.count() == 2 and statue.solid.freeze, "back in its place, with two ropes over it")
	await _agree("roped again", CLOSE)
	truck.set_engine(true)
	_tell("wheel")
	check(await until(func() -> bool: return truck.seats.driver() == friend and not truck.synced.is_mine() and not trailer.synced.is_mine(), 20.0), "the client is at the wheel: truck and trailer are his")
	check(await until(func() -> bool: return truck.forward_speed() > 5.0, 15.0), "he drives off")
	var jolts := 0
	while lashing.count() > 0 and jolts < 120:
		lashing.jolt(0.1)
		jolts += 1
		await pause(0.25)
	check(lashing.count() == 0 and not statue.solid.freeze, "both ropes worked off while he drove (%d jolts)" % jolts)
	check(truck.forward_speed() > 3.0, "he is still driving: %.1f m/s" % truck.forward_speed())
	var by_itself := await until(func() -> bool: return statue.ride == null, 8.0)
	var blows := 0
	while statue.ride != null and blows < 4:
		blows += 1
		Hits.strike(statue, trailer.global_basis * Vector3(-640.0, 0.0, 60.0), me)
		await until(func() -> bool: return statue.ride == null, 3.0)
	check(statue.ride == null, "it fell off the moving trailer (%s)" % ("by itself" if by_itself else "after %d blows" % blows))
	_tell("out")
	check(await until(func() -> bool: return truck.seats.driver() == null and truck.synced.is_mine(), 40.0), "he stops and gets out: the truck is the host's again")
	check(await until(func() -> bool: return statue.is_resting() and Thing.all.all(func(thing: Thing) -> bool: return thing.is_resting()), 30.0), "all lies still")
	await pause(1.5)
	print("[measured] host: it lies %.1f m behind the trailer, pieces off: %s" % [statue.global_position.distance_to(trailer.global_position), statue.pieces_off])
	await _agree("it fell off while he drove", 0.1)


## He goes; meanwhile the host stands it on the trailer, ties a rope and works it looser; he comes back and must find it so.
func _he_leaves_and_comes_back() -> void:
	var readies := _events.count("ready")
	_tell("leave")
	check(await until(func() -> bool: return Player.everyone.size() == 1, 20.0), "he has left")
	_stand_it_up()
	await pause(1.5)
	check(lashing.tie() and lashing.count() == 1, "meanwhile it stands on the trailer with one rope over it")
	lashing.jolt(0.45)
	check(lashing.looseness(_rope_on()) > 0.0, "worked looser: %.1f" % lashing.looseness(_rope_on()))
	check(await until(func() -> bool: return _events.count("ready") > readies, FIRST_WAIT), "he is back")
	friend = _other()
	await pause(1.0)
	await _agree("as he comes back", CLOSE)


## Host: on the trailer in its place, as a place does it.
func _stand_it_up() -> void:
	statue.put_on(trailer, statue.place_on(trailer))


# --- The client --------------------------------------------------------------------------------------------------------------------

func _client() -> void:
	await pause(0.5)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events), "joined over the bad line")
	friend = _other()
	_stand(Vector3(2.1, 0.05, -1.4))
	check(await _comes("tighten", 120.0), "a rope has gone, the other is loose")
	var gone := 1 - _rope_on() if lashing.room() == 2 else -1
	check(gone >= 0 and (_seen_loose[gone] as Array).size() >= 3, "I saw it work loose step by step: %s" % [_seen_loose])
	check(_let_go.size() == 1 and _let_go[0][0] == gone and _let_go[0][1] == null, "and let go by itself: %s" % [_let_go])
	check(_ropes_lying().size() == 1 and _ropes_lying()[0].ride == trailer, "a rope lies on the deck here too")
	var last := _rope_on()
	await _use_rope(last)
	check(await until(func() -> bool: return lashing.looseness(last) == 0.0, 5.0), "I pulled it tight")
	check(await _comes("undo"), "the host saw it")
	await _use_rope(last)
	check(await until(func() -> bool: return lashing.count() == 0, 5.0), "I undid it")
	check(_let_go.size() == 2 and _let_go[1][1] == me, "and everybody knows it was me: %s" % [_let_go])
	check(await _comes("heave", 120.0), "it lies beside the trailer")
	var lies := statue.middle()
	var away := (lies - trailer.global_position).slide(Vector3.UP).normalized()
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(lies.x, trailer.global_position.y + 0.05, lies.z) + away * 1.5))
	await pause(0.5)
	_look_at(statue.middle())
	await pause(0.3)
	check(me.local.reach.usable() != null and me.local.reach.usable().prompt == "Heave it up", "I can heave it up from here")
	wants.use = true
	check(await _comes("tie", 60.0), "it stands on the trailer again")
	check(await _take_a_rope(), "a rope in my hand")
	lab.track.ride(me, 0.55, 1.3, PI, trailer)
	await pause(0.6)
	check(lashing.socket.enabled, "a rope can go over it")
	_look_at(lashing.socket.global_position)
	await pause(0.3)
	wants.use = true
	check(await until(func() -> bool: return lashing.count() == 1 and Hands.of(me).is_empty(), 5.0), "I tied it down, and the rope has left my hand")
	_stand(Vector3(3.0, 0.05, -1.4))
	await _i_drive()
	await _i_leave_and_come_back()
	check(await _comes("done", 120.0), "the host is done")
	print("[measured] client: the statue was %.3f m from the host's at most when they agreed; what lay about %.3f m" % [_worst, _worst_lying])
	await pause(1.5)


## At the wheel while the ropes work off and it falls.
func _i_drive() -> void:
	check(await _comes("wheel", 120.0), "roped again: my turn at the wheel")
	var truck := lab.track.truck
	var seen: Array[int] = [(_seen_loose[0] as Array).size(), (_seen_loose[1] as Array).size()]
	var went := _let_go.size()
	wants.use = false
	me.put_at(truck.now * Transform3D(Basis.IDENTITY, Vector3(1.9, 0.3, 1.7)))
	me.yaw = truck.global_rotation.y + PI * 0.5
	await pause(0.8)
	wants.use = true
	check(await until(func() -> bool: return me.seat != null, 10.0), "at the wheel")
	check(await until(func() -> bool: return truck.synced.is_mine() and trailer.synced.is_mine(), 10.0), "truck and trailer are mine")
	var along := 0
	for i in lab.track.road.points.size():
		if lab.track.road.points[i].distance_squared_to(truck.global_position) < lab.track.road.points[along].distance_squared_to(truck.global_position):
			along = i
	var driver := lab.track.drive(along)
	check(await _comes("out", 120.0), "the host says it is off")
	check((_seen_loose[0] as Array).size() - seen[0] >= 3 and (_seen_loose[1] as Array).size() - seen[1] >= 3, "driving, I saw both ropes work loose step by step: %s" % [_seen_loose])
	check(_let_go.size() == went + 2 and _let_go[-1][1] == null and _let_go[-2][1] == null, "and let go by themselves: %s" % [_let_go])
	check(await until(func() -> bool: return statue.ride == null, 5.0), "and the statue leave the trailer")
	driver.stop_at = 0.0
	check(await until(func() -> bool: return truck.velocity.length() < 0.3, 25.0), "I stop")
	driver.let_go()
	wants.use = true
	check(await until(func() -> bool: return me.seat == null, 10.0), "and get out")


## Away, and in again: everything is built anew here, and the host says how it is.
func _i_leave_and_come_back() -> void:
	check(await _comes("leave", 120.0), "time to leave")
	var old := lab
	lab = null
	statue = null
	cargo = null
	lashing = null
	trailer = null
	me = null
	wants.use = false
	Net.leave()
	old.queue_free()
	_events.clear()
	await pause(2.0)
	Net.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return "started" in _events, FIRST_WAIT), "joined again")
	check(lab != null and statue != null and old != lab, "the place is built anew")
	friend = _other()
	_stand(Vector3(3.0, 0.05, -1.4))


## Beside the trailer, he looks at the middle of that rope's run to its left anchor and uses it.
func _use_rope(rope: int) -> void:
	var anchor := lashing._anchors[rope][0]
	var top := statue.in_frame() * lashing.over(rope)[0]
	_stand(Vector3(2.0, 0.05, anchor.z * 0.5))
	await pause(0.5)
	_look_at(trailer.global_transform * anchor.lerp(top, 0.5))
	await pause(0.3)
	check(me.local.reach.usable() != null, "I look at the rope: %s" % [me.local.reach.usable().prompt if me.local.reach.usable() != null else "nothing"])
	wants.use = true
	await pause(0.3)


## A rope that lies about with nothing else near it: he stands right by it, on the deck if it lies there, looks down and takes it.
func _take_a_rope() -> bool:
	var rope: Thing = null
	var clear := -1.0
	for one: Thing in _ropes_lying():
		var room := INF
		for other: Thing in Thing.all:
			if other != one and other != statue and other.kind in Statue.PIECES:
				room = minf(room, other.middle().distance_to(one.middle()))
		if room > clear:
			clear = room
			rope = one
	if rope == null:
		return false
	if rope.ride == trailer:
		var at := rope.in_frame().origin
		var best := Vector3.ZERO
		var far := -1.0
		for i in 8:
			var spot := at + Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0)) * 0.55
			var off := Vector2(spot.x, spot.z + 0.1).length()       # (from the statue)
			if absf(spot.x) < 0.95 and absf(spot.z) < 1.7 and off > far:
				far = off
				best = spot
		lab.track.ride(me, best.x, best.z, PI, trailer)
	else:
		var away := (rope.middle() - trailer.global_position).slide(Vector3.UP).normalized()
		me.put_at(Transform3D(Basis.IDENTITY, rope.middle() + away * 0.6 + Vector3.UP * 0.1))
	await pause(0.6)
	_look_at(rope.middle())
	await pause(0.3)
	wants.use = true
	return await until(func() -> bool: return rope.held_by == Hands.of(me), 4.0)


func _process(_delta: float) -> void:
	if lashing == null:
		return
	for i in lashing.room():
		var seen := _seen_loose[i] as Array
		if seen.is_empty() or seen[-1] != lashing.looseness(i):
			seen.append(lashing.looseness(i))
