extends "res://game/trip/smoke/trip_smoke.gd"
## Three copies at the edges of a shared run, over a bad line: tools/net_smoke.sh edges. The host drives alone, opens his game from
## the pause menu, and his friends come onto the moving truck. Then they leave and come back: from behind the wheel, with the
## beer in hand, knocked out, as a ghost; while the cargo is loose on the road, and while it lies on the ground. All die at once.
## The statue is lost, they drive again, the truck is lost, they drive again.

const MOVING := "moving: "            ## before a part's name: what is seen from the world isn't compared

var _orders: Array[String] = []       ## client: still to do
var _cargo_was: Array[Array] = []      ## host: on which ride, and where on it, since shortly before the last question
var _cargo_on := 0                     ## client: where the host has the cargo: on the ride of this number
var _came := {}                       ## host: number: how often he has come in
var _driver: RoadDriver = null


func _ready() -> void:
	add_child(LatePackets.new())
	super()


func _process(_delta: float) -> void:
	if _role == "host" and is_instance_valid(place) and place.is_node_ready() and place.cargo != null:
		_cargo_was.append([place.cargo.ride.number if place.cargo.ride != null else 0, place.cargo.in_frame().origin])


# --- The host ----------------------------------------------------------------------------------------------------------

func _host() -> void:
	var numbers := Net.TUNING
	numbers.port = option("port").to_int()
	App.play_solo()
	check(await until(_here), "alone")
	_begin()
	await _sit(0)
	_go()
	check(await until(func() -> bool: return place.truck.forward_speed() > 12.0, 40.0), "he drives")
	await _invites()
	check(await until(func() -> bool: return _ids.size() == 2, FIRST_WAIT * 2.0), "both friends came in")
	check(not get_tree().paused, "and the game goes on")
	get_tree().call_group(UiScreen.SCREENS, &"queue_free")
	await _until_all_here()
	for number: int in [1, 2]:
		check(await until(func() -> bool: return _friend(number).ride == place.truck, place.tuning.arrives_seconds), "client %d is on the truck" % number)
	await _both(MOVING + "joined")
	await _stop()
	await _both("standing")
	await _leaves_the_wheel()
	await _leaves_with_a_beer()
	await _leaves_while_the_cargo_is_loose()
	await _leaves_down_and_dead()
	await _all_die()
	await _loses_the_statue()
	await _loses_the_truck()


## As a player does it, with the game stopped behind the menu.
func _invites() -> void:
	wants.pause = true
	check(await until(func() -> bool: return UiScreen.any_open(), 3.0), "the pause menu")
	check(get_tree().paused, "alone, it stops the game")
	var button := (get_tree().get_first_node_in_group(UiScreen.SCREENS).get_node(^"%Menu") as UiMenu).button(&"invite")
	check(button != null, "it has an Invite")
	button.pressed.emit()
	check(await until(func() -> bool: return Net.is_online()), "hosting")


func _leaves_the_wheel() -> void:
	(place.truck.seats._seats[0] as Seat).door.enabled = true
	place.truck.seats.empty(me)
	await pause(0.5)
	me.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, place.truck.deck_height + 0.02, -1.5)))
	_order(1, "drive")
	check(await until(func() -> bool: return place.truck.seats.driver() == _friend(1) and place.truck.velocity.length() > 9.0, 40.0), "a friend drives")
	_order(1, "leave")
	check(await until(func() -> bool: return Net.players.size() == 2, 30.0), "and is gone, at the wheel")
	await pause(0.3)
	check(place.truck.seats.driver() == null and place.truck.synced.is_mine(), "nobody drives: the truck is the host's again")
	check(not _absent(1).here, "the rules know")
	check(is_zero_approx(place.truck._controls.go), "and nobody is on the pedal")
	await _back(1)
	place.truck.handbrake_on = true
	check(await until(func() -> bool: return place.truck.velocity.length() < 0.05, 25.0), "it stands again")
	await pause(3.0)                                  # (on a slope the trailer still settles against it)
	var stood := place.trailer.global_position
	await pause(2.0)
	print("[measured] parked on the slope, the trailer moves %.1f cm in 2 s" % (place.trailer.global_position.distance_to(stood) * 100.0))
	await _both("he came back")


func _leaves_with_a_beer() -> void:
	_put_rig(1)
	await pause(1.5)
	var friend := _friend(2)
	var beer := place.things.put_out(&"beer", Transform3D(Basis.IDENTITY, friend.eyes() + friend.facing() * 0.5), Vector3.ZERO)
	Hands.of(friend).perform(&"pick_up", beer)
	check(await until(func() -> bool: return _held(friend) == [&"beer"]), "he has the beer")
	await pause(1.0)
	_order(2, "leave")
	check(await until(func() -> bool: return Net.players.size() == 2, 30.0), "and is gone with it")
	await pause(1.0)
	check(is_instance_valid(beer) and beer.held_by == null and beer.visible and beer.is_free(), "it lies where he stood")
	check(beer.global_position.distance_to(place.truck.global_position) < 25.0, "within reach: %s" % beer.global_position)
	place.untie_cargo()
	place.cargo.put_at(place.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -4.5)))
	check(await until(func() -> bool: return not place.run.statue.aboard, 5.0), "the cargo lies on the ground")
	await _back(2)
	await _both("he finds the cargo on the ground")


func _leaves_while_the_cargo_is_loose() -> void:
	place.load_cargo()
	check(await until(func() -> bool: return place.run.statue.aboard and place.run.statue.is_loose(), 5.0), "it is back on, and loose")
	await _sit(0)
	_friend(2).move_to(place.truck, Vector3(0.0, place.truck.deck_height + 0.05, -0.5))
	_order(1, "leave")
	check(await until(func() -> bool: return Net.players.size() == 2, 30.0), "one goes")
	_go()
	await until(func() -> bool: return place.truck.forward_speed() > 5.0)
	await _back(1)
	check(await until(func() -> bool: return _friend(1).ride == place.truck or place.truck.velocity.length() < 1.0, place.tuning.arrives_seconds), "he turns up on the moving truck")
	await _both(MOVING + "loose")
	await _stop()
	place.truck.seats.empty(me)
	place.load_cargo()
	await pause(0.5)
	var ropes := Lashing.of(place.cargo)
	while ropes.count() < RunTuning.standard().ropes and ropes.tie(me):
		pass
	check(await until(func() -> bool: return place.run.statue.roped == RunTuning.standard().ropes, 3.0), "tied down: %d" % place.run.statue.roped)
	await _both("tied down again")


func _leaves_down_and_dead() -> void:
	place.people.knock_down(_friend(2), 40.0)
	check(await until(func() -> bool: return _friend(2).down, 3.0), "knocked out")
	_order(2, "leave")
	check(await until(func() -> bool: return Net.players.size() == 2, 30.0), "he goes as he lies there")
	await _back(2)
	await _both("he came back on his feet")
	check(_person(2).can_act() and not _friend(2).down, "he can move")
	place.people.kill(_friend(2))
	check(await until(func() -> bool: return _friend(2).ghost, 3.0), "dead")
	await _both("a ghost")
	_order(2, "leave")
	check(await until(func() -> bool: return Net.players.size() == 2, 30.0), "the ghost goes")
	await _back(2)
	check(not _person(2).is_alive(), "the dead come back dead")
	await _both("a ghost again")
	_put_rig(2)
	await pause(1.5)
	check(_person(2).is_alive() and not _friend(2).ghost, "and alive at the next stop")
	await _both("alive")


func _all_die() -> void:
	for player: Player in [me, _friend(1), _friend(2)]:
		place.people.kill(player)
	await _both("all dead")
	check(place.run.crew.all(func(each: RunPerson) -> bool: return not each.is_alive()), "to the last man")
	check(await until(func() -> bool: return place.run.crew.all(func(each: RunPerson) -> bool: return each.is_alive()), 15.0), "another go")
	await pause(1.0)
	await _both("all back")


func _loses_the_statue() -> void:
	check(place.run.statue_lost() and place.run.is_over(), "the statue is gone for good")
	eq_loss(RunEnding.Loss.STATUE_LOST)
	await _ended("lost the statue")


func _loses_the_truck() -> void:
	var drop := get_tree().get_nodes_in_group(Drop.GROUP)[0] as Drop
	var down := (drop.get_child(drop.get_child_count() / 2) as Node3D).global_position
	place.truck.put_at(Transform3D(place.truck.global_basis, down))
	check(await until(func() -> bool: return place.run.is_over(), 10.0), "the truck fell into the ravine")
	eq_loss(RunEnding.Loss.TRUCK_IN_RAVINE)
	await _ended("lost the truck")


func eq_loss(loss: RunEnding.Loss) -> void:
	check(place.run.ending.loss == loss, "for that: %s" % RunEnding.Loss.find_key(place.run.ending.loss))


## Everybody sees the same board, and then drives again.
func _ended(part: String) -> void:
	check(await until(func() -> bool: return place.ending.board != null, 20.0), "the board")
	await pause(2.0)
	_tell(MOVING + part)
	for number: int in _ids:
		check(await until(func() -> bool: return _done.has([MOVING + part, number])), "client %d has it" % number)
		_compare(MOVING + part, _done[[MOVING + part, number]] as Dictionary)
	var old := place.get_instance_id()
	App.drive_again()
	check(await until(func() -> bool: return _here() and place.get_instance_id() != old and Net._started, 60.0), "again")
	_begin()
	check(place.run.stage == Run.Stage.START and place.run.crew.size() == 3, "from the start, all three")
	await pause(2.0)
	await _both("again after: " + part)


## On the bad line word of the cargo may take seconds: they wait for it, and say how long.
func _tell(part: String) -> void:
	_cargo_was = _cargo_was.slice(-40)                   # (half a second: what they are shown is that old)
	Net.tell_all(self, &"expect_cargo", [place.cargo.ride.number if place.cargo.ride != null else 0])
	super(part)


func _go() -> void:
	_driver = RoadDriver.new()
	add_child(_driver)
	_driver.setup(place.truck, place.trailer, place.way.road, place.way.road.nearest(place.truck.global_position))


func _stop() -> void:
	if _driver != null:
		_driver.queue_free()
		_driver = null
	var brake := TruckControls.new()
	brake.handbrake = true
	place.truck.script_controls = brake
	check(await until(func() -> bool: return place.truck.velocity.length() < 0.05, 25.0), "it stands")
	place.truck.script_controls = null
	place.truck.handbrake_on = true
	await pause(1.0)


func _order(number: int, what: String) -> void:
	Net.tell(_ids[number], self, &"order", [what])


func _back(number: int) -> void:
	var before := _came.get(number, 0) as int
	check(await until(func() -> bool: return (_came.get(number, 0) as int) > before, FIRST_WAIT), "client %d is back" % number)
	await _until_all_here()


func _until_all_here() -> void:
	check(await until(func() -> bool: return place.run.crew.all(func(each: RunPerson) -> bool: return each.here) and place.run.crew.size() == 3), "all three")
	var left := [false]
	var watch := func() -> void: left[0] = left[0] or place.run.crew.any(func(each: RunPerson) -> bool: return each.is_left)
	place.run.changed.connect(watch)
	await pause(3.0)
	place.run.changed.disconnect(watch)
	check(not left[0], "nobody is taken for left behind")


## Of the rules, while he isn't here. (Slots go by who came first.)
func _absent(_number: int) -> RunPerson:
	return place.run.crew[place.run.crew.find_custom(func(each: RunPerson) -> bool: return not each.here)]


func ask_count_me(number: int) -> void:
	super(number)
	_came[number] = (_came.get(number, 0) as int) + 1


func _compare(part: String, theirs: Dictionary) -> void:
	var mine := _state()
	var seen := theirs.duplicate()
	if part.begins_with(MOVING):
		for what: String in ["truck", "trailer", "cargo", "gas", "people", "hands"]:
			seen[what] = mine[what]
	var off := (mine["cargo_in"] as Vector3).distance_to(theirs["cargo_in"] as Vector3)
	if part.begins_with(MOVING):
		# (it may slide, or fall off, while their word is on its way: they saw it where it was a moment ago)
		off = INF
		for was: Array in _cargo_was:
			if was[0] == theirs["cargo_on"]:
				off = minf(off, (was[1] as Vector3).distance_to(theirs["cargo_in"] as Vector3))
		seen["cargo_on"] = mine["cargo_on"]
	print("[measured] %s: the cargo is %.1f cm apart, seen from what it is on" % [part, off * 100.0])
	check(off < (0.3 if part.begins_with(MOVING) else 0.01), "%s: the cargo is in the same place" % part)
	seen["cargo_in"] = mine["cargo_in"]
	super(part, seen)


func _state() -> Dictionary:
	var out := super()
	out["cargo_on"] = place.cargo.ride.number if place.cargo.ride != null else 0
	out["cargo_in"] = place.cargo.in_frame().origin
	out["ghosts"] = place.run.crew.map(func(each: RunPerson) -> bool: return place.player_of(each.who) != null and place.player_of(each.who).ghost)
	out["down"] = place.run.crew.map(func(each: RunPerson) -> bool: return place.player_of(each.who) != null and place.player_of(each.who).down)
	out["beer"] = Thing.all.filter(func(each: Thing) -> bool: return each.kind == &"beer" and place.is_ancestor_of(each)).size()
	out["driver"] = place.truck.seats.driver().slot if place.truck.seats.driver() != null else -1
	out["board"] = (place.ending.board.get_node(^"%Title") as Label).text if place.ending.board != null else ""
	return out


# --- The clients ---------------------------------------------------------------------------------------------------------

func begin(part: String) -> void:
	_parts.append(part)
	if _role != "client" or place == null:
		return
	var from := Time.get_ticks_msec()
	await until(func() -> bool: return (place.cargo.ride.number if place.cargo.ride != null else 0) == _cargo_on, 20.0)
	if Time.get_ticks_msec() - from > 100:
		print("[measured] client %d, %s: %.1f s more until it heard of the cargo" % [_number, part, (Time.get_ticks_msec() - from) / 1000.0])
	if part.contains("lost the") and part.begins_with(MOVING):
		await until(func() -> bool: return place.ending.board != null)
	Net.ask_host(self, &"ask_note", [part, _number, _state()])


func expect_cargo(on: int) -> void:
	_cargo_on = on


func order(what: String) -> void:
	_orders.append(what)


func _join() -> void:
	App.join("127.0.0.1:%d" % option("port").to_int())
	var from := Time.get_ticks_msec()
	check(await until(func() -> bool: return Net.is_online() and _here() and place.players.me() != null, FIRST_WAIT), "joined over the bad line")
	_begin()
	Net.ask_host(self, &"ask_count_me", [_number])
	check(await until(func() -> bool: return place.cargo._known), "it hears where the cargo is")
	print("[measured] client %d: from asking to come in to hearing of the cargo %.1f s" % [_number, (Time.get_ticks_msec() - from) / 1000.0])


func _friend_on_board() -> void:
	await _client()


func _client() -> void:
	await pause(0.5)
	await _join()
	while Net.is_online():
		if App.game.here != place and _here():
			_begin()
		if _orders.is_empty():
			await pause(0.1)
			continue
		match _orders.pop_front():
			"drive":
				await _sit(0)
				check(await until(func() -> bool: return place.truck.synced.is_mine()), "at the wheel")
				_go()
			"leave":
				if _driver != null:
					_driver.queue_free()
					_driver = null
				App.to_menu()
				await pause(1.0)
				await _join()


func so_far() -> String:
	return "%s %s" % [_came, super()]
