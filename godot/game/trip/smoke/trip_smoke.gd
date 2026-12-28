extends SmokeTest
## Two copies of the game play a short run over a bad line: tools/net_smoke.sh game. The host hosts as a person does; the client
## joins late, takes the wheel and drives 300 metres, buys a can and pours it, is knocked down and dies; the rig is
## put near the next stop and near the buyer, so that nobody waits for eleven kilometres. At every step both write down
## what the rules say and where the rig is, and the host compares.
## FRIENDS=2 or 3 tools/net_smoke.sh game: a second client sits beside the driver and grabs the wheel and the handbrake; a third
## is left standing at the start and turns up at the next stop.

const SEED := 1
const DRIVES := 300.0
const LIES := 6.0                     ## seconds: he must still lie there when the last copy has said what it sees

var place: TripPlace
var me: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _number := maxi(option("number").to_int(), 1)      ## of the clients
var _clients := maxi(option("clients").to_int(), 1)
var _ids: Dictionary[int, int] = {}  ## host: number: id
var _part := ""
var _parts: Array[String] = []       ## all that came
var _done := {}                      ## host: part and number: what that client saw then


func _ready() -> void:
	Engine.max_fps = 75
	Net.my_name = _role + (str(_number) if _role == "client" else "")
	Net.session_failed.connect(func(why: String) -> void: _parts.append("failed: " + why))
	Net.player_refused.connect(func(_who: String, why: String) -> void: _parts.append("refused: " + why))
	App.begin()
	App.game.next_seed = SEED
	if _role == "host":
		await _host()
	elif _number == 1:
		await _client()
	else:
		await _friend_on_board()
	await finish(Net.leave)


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready()


func _begin() -> void:
	me = place.players.me()
	me.local.input.script_intent = wants


func _friend(number := 1) -> Player:
	return place.players.of_id.get(_ids.get(number, 0))


func _person(number: int) -> RunPerson:
	return place.person(_friend(number))


func _all_here() -> bool:
	return _here() and place.run.crew.size() == _clients + 1


# --- The host ----------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	_begin()
	var run := place.run
	check(await until(func() -> bool: return _ids.size() == _clients, FIRST_WAIT * _clients), "every client is here")
	check(run.crew.size() == _clients + 1 and run.crew.all(func(each: RunPerson) -> bool: return each.here), "and in the crew")
	await pause(1.5)
	var friend := _friend()
	for number: int in _ids:
		check(_friend(number).global_position.distance_to(place.truck.global_position) < 8.0, "client %d turned up beside the truck" % number)
	await _both("start")
	if _clients > 1:
		_tell("board")
		check(await until(func() -> bool: return place.truck.seats.passenger() == _friend(2)), "one sits beside the driver")
	_tell("drive")
	check(await until(func() -> bool: return place.truck.seats.driver() == friend), "the client takes the wheel")
	me.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, place.truck.deck_height + 0.02, -1.5)))
	check(await until(func() -> bool: return place.truck.load > 0.3, 10.0), "the host hears how hard the engine works")
	check(await until(func() -> bool: return run.truck.metres > DRIVES, 60.0), "300 metres")
	check(run.truck.gas < 97.0 and run.stage == Run.Stage.ROAD, "gas was burnt: %.1f" % run.truck.gas)
	print("[measured] after 300 m the cargo is %s" % ("still on the trailer" if run.statue.aboard else "off"))
	if _clients > 2:
		check(_person(3).is_left and _friend(3).ride == null, "they drove off without the third")
	if _clients > 1:
		_tell("grab")
		check(await until(func() -> bool: return _friend(2).controls.holds_wheel, 10.0), "a hand on the wheel, seen here")
		check(await until(func() -> bool: return place.truck.handbrake_is_pulled, 10.0), "and on the handbrake")
		check(await until(func() -> bool: return place.truck.velocity.length() < 1.0, 15.0), "which stops the truck, whatever the driver does")
	_tell("out")
	check(await until(func() -> bool: return friend.seat == null, 25.0), "he stops and gets out")
	place.truck.handbrake_on = true
	await pause(2.0)
	await _both("stopped")
	_put_rig(1)
	await pause(1.5)
	check(run.last_stop == 1, "the next stop")
	if _clients > 2:
		check(not _person(3).is_left and _friend(3).global_position.distance_to(place.stops[1].global_position) < 20.0, "the third turned up there")
	var gas := run.truck.gas
	_tell("shop")
	check(await until(func() -> bool: return _held(friend) == [&"gas_can"]), "the client buys a can")
	check(run.cash == RunTuning.standard().cash - run.price(&"can"), "from the shared cash: %d" % run.cash)
	check(await until(func() -> bool: return run.truck.gas > gas + 5.0), "and pours it in")
	await pause(4.5)                                  # (until he lets go: it is compared while nothing flows)
	await _both("poured")
	place.people.knock_down(friend, LIES, Vector3.RIGHT * 3.0)
	check(await until(func() -> bool: return friend.down, 3.0), "knocked down, seen here")
	await _both("down")
	check(friend.down and _person(1).state == RunPerson.State.DOWN, "he lay there all the while")
	place.people.kill(friend)
	await _both("dead")
	_put_rig(2)
	await pause(1.5)
	check(_person(1).is_alive(), "back at the next stop")
	await _both("back")
	check(friend.global_position.distance_to(place.stops[2].global_position) < 20.0, "in it")
	place.untie_cargo()
	place.cargo.put_at(place.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -4.5)))
	check(await until(func() -> bool: return not run.statue.aboard, 5.0), "the cargo is off")
	await until(func() -> bool: return place.cargo.is_resting(), 10.0)       # (it topples and rolls before it lies)
	await pause(2.5)
	await _both("off")
	_tell("heave")
	check(await until(func() -> bool: return run.statue.aboard, 15.0), "the client heaves it back up")
	if not run.statue.aboard:
		place.load_cargo()                               # (so that the rest can be seen)
	await pause(2.0)
	var ropes := Lashing.of(place.cargo)
	while ropes.count() < RunTuning.standard().ropes and ropes.tie(me):
		pass
	check(await until(func() -> bool: return run.statue.roped == 2, 3.0), "the host ties it down: %d" % run.statue.roped)
	await _both("tied")
	_put_rig(run.route.stops.size() - 1)
	check(await until(func() -> bool: return run.is_over()), "delivered")
	await _both("ending")
	check(await until(func() -> bool: return place.ending.board != null, 40.0), "the results are up")
	await pause(2.0)
	App.drive_again()
	check(await until(func() -> bool: return _here() and Net._started, 40.0), "and off again, together")
	check(place.run.stage == Run.Stage.START and place.run.crew.size() == _clients + 1, "from the start")
	await pause(2.0)


func _put_rig(stop: int) -> void:
	place.put_rig(place.run.route.stops[stop].metres)
	place.truck.handbrake_on = true


func _tell(part: String) -> void:
	Net.tell_all(self, &"begin", [part])


## Both say what they have, a moment later when all of it has come.
func _both(part: String) -> void:
	await pause(1.2)
	_tell(part)
	for number: int in _ids:
		check(await until(func() -> bool: return _done.has([part, number])), "client %d is at '%s'" % [number, part])
	await pause(0.2)
	for number: int in _ids:
		_compare(part, _done[[part, number]] as Dictionary)


func _compare(part: String, theirs: Dictionary) -> void:
	var mine := _state()
	for what: String in mine:
		if part == "ending" and mine[what] is Vector3:
			continue                                 # (the rig is being put up for the photo)
		if what in ["truck", "trailer", "cargo"]:
			var off := (mine[what] as Vector3).distance_to(theirs[what] as Vector3)
			print("[measured] %s: the %s is %.1f cm apart" % [part, what, off * 100.0])
			check(off < 0.1, "%s: the same %s" % [part, what])
		elif what == "gas":
			check(absf((mine[what] as float) - (theirs[what] as float)) < 2.0, "%s: the same gas" % part)
		else:
			check(mine[what] == theirs[what], "%s: the same %s (%s, %s)" % [part, what, mine[what], theirs[what]])


func _state() -> Dictionary:
	var run := place.run
	return {
		"stage": run.stage, "cash": run.cash, "stop": run.last_stop, "gas": run.truck.gas, "ropes": run.statue.roped, "aboard": run.statue.aboard, "parts": run.truck.parts_off.size(),
		"people": run.crew.map(func(each: RunPerson) -> Array: return [each.who, each.here, each.state, each.is_left, each.turned_up]),
		"hands": run.crew.map(func(each: RunPerson) -> Array: return _held(place.player_of(each.who))),
		"ending": run.ending.to_data() if run.ending != null else {}, "route": hash(run.route.to_data()),
		"truck": place.truck.global_position, "trailer": place.trailer.global_position, "cargo": place.cargo.global_position,
	}


func ask_note(part: String, number: int, state: Dictionary) -> void:
	_done[[part, number]] = state


func ask_count_me(number: int) -> void:
	_ids[number] = Net.asking


# --- The client ------------------------------------------------------------------------------------------------------------

func begin(part: String) -> void:
	_part = part
	_parts.append(part)
	if _role == "client" and place != null and part not in ["board", "drive", "grab", "shop", "heave"]:
		Net.ask_host(self, &"ask_note", [part, _number, _state()])


func _join() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here(), FIRST_WAIT), "joined over the bad line")
	_begin()
	Net.ask_host(self, &"ask_count_me", [_number])
	check(await until(_all_here, FIRST_WAIT * _clients), "with everybody")


func _sit(number: int) -> void:
	var seat := place.truck.seats._seats[number] as Seat
	me.put_at(place.truck.now * Transform3D(Basis.IDENTITY, seat.way_out + Vector3(0.3 * signf(seat.way_out.x), 0.4, 0.0)))
	await pause(0.5)
	Net.ask_host(me, &"ask_use", [seat.door])
	check(await until(func() -> bool: return me.seat == seat), "in the seat")


## Beside the driver, or left behind.
func _friend_on_board() -> void:
	await _join()
	if _number == 2:
		check(await until(func() -> bool: return "board" in _parts, 90.0), "all aboard")
		await _sit(1)
		check(await until(func() -> bool: return "grab" in _parts, 120.0), "now")
		wants.reach_held = true
		wants.move = Vector2(0.04, 0.0)                  # (gently: there are dunes beside the road)
		await pause(0.4)
		wants.jump_held = true
		check(await until(func() -> bool: return "out" in _parts, 40.0), "it stands")
		wants.reach_held = false
		wants.jump_held = false
		wants.move = Vector2.ZERO
	else:
		check(await until(func() -> bool: return "stopped" in _parts, 200.0), "they are gone")
		check(place.person(me).is_left and me.ride == null, "and I am left behind")
	check(await until(func() -> bool: return "ending" in _parts, 120.0), "the end")
	await _drive_again()


func _drive_again() -> void:
	var old := place
	check(await until(func() -> bool: return _here() and place != old, 60.0), "the host drives again, and I am with him")
	check(await until(func() -> bool: return _all_here() and place.run.stage == Run.Stage.START), "from the start")
	check(await until(func() -> bool: return not Net.is_online(), 30.0), "the host leaves")


func _client() -> void:
	await _join()
	check(await until(func() -> bool: return "drive" in _parts, 60.0), "off we go")
	check(me.global_position.distance_to(place.truck.global_position) < 8.0, "beside the truck")
	await _sit(0)
	check(await until(func() -> bool: return place.truck.synced.is_mine()), "at the wheel")
	var driver := RoadDriver.new()
	add_child(driver)
	driver.setup(place.truck, place.trailer, place.way.road, place.way.road.slot(&"start").metres)
	check(await until(func() -> bool: return "out" in _parts or "grab" in _parts, 90.0), "driven")
	driver.queue_free()
	place.truck.script_controls = null
	if "grab" in _parts:
		wants.move = Vector2(0.0, -1.0)               # (the pedal stays down)
		check(await until(func() -> bool: return absf(place.truck._controls.steer - 0.04) < 0.02, 10.0), "somebody else steers")
		check(await until(func() -> bool: return "out" in _parts, 40.0), "and stops us")
	wants.move = Vector2(0.0, 1.0)                    # (the brake)
	check(await until(func() -> bool: return place.truck.velocity.length() < 1.0, 15.0), "it stops")
	wants.move = Vector2.ZERO
	wants.use = true
	check(await until(func() -> bool: return me.seat == null), "out")
	check(await until(func() -> bool: return "shop" in _parts, 40.0), "at the stop")
	await _use(_can())
	check(await until(func() -> bool: return _held(me) == [&"gas_can"]), "I have the can")
	await _pour()
	check(await until(func() -> bool: return "dead" in _parts, 40.0), "dead")
	check(me.ghost and me.ride == place.truck, "a ghost over the truck")
	check(await until(func() -> bool: return "back" in _parts, 40.0), "back")
	check(not me.ghost and me.ride == null, "with a body")
	check(await until(func() -> bool: return "heave" in _parts, 60.0), "the cargo lies on the ground")
	check(not place.run.statue.aboard, "and I know")
	var hold: Interactable = place.cargo._heave
	me.put_at(Transform3D(Basis.IDENTITY, place.cargo.global_position + place.cargo.global_basis.x * 1.4 + Vector3.UP * 0.1))
	await pause(0.7)
	Net.ask_host(me, &"ask_use", [hold])
	check(await until(func() -> bool: return "tied" in _parts, 60.0), "tied down")
	check(await until(func() -> bool: return "ending" in _parts, 40.0), "the end")
	check(await until(func() -> bool: return place.ending.board != null, 40.0), "the board is there")
	await _drive_again()


func _can() -> Interactable:
	for each: Interactable in place.shops._goods:
		var spot := place.shops._goods[each]
		if spot.item == &"can" and place.stops[1].is_ancestor_of(spot):
			return each
	return null


func _use(what: Interactable) -> void:
	var at := place.uses._offers[what].global_position
	place.desert.prepare_solid(at)
	me.put_at(Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.6, 0.0) + place.stops[1].global_basis.z * 1.0))
	await pause(0.7)
	Net.ask_host(me, &"ask_use", [what, false])


func _held(player: Player) -> Array:
	if player == null or Hands.of(player) == null:
		return []
	return Hands.of(player).holds.filter(func(hold: HandsHold) -> bool: return hold.thing != null).map(func(hold: HandsHold) -> StringName: return hold.thing.kind)


## Beside the filler, the button held.
func _pour() -> void:
	var filler := place.hood.filler
	var side := place.truck.global_basis.x * signf(filler.position.x)
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(filler.global_position.x, place.truck.global_position.y + 0.1, filler.global_position.z) + side * 1.1))
	await pause(0.4)
	var to := filler.global_position - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	wants.punch_held = true
	await pause(4.0)
	wants.punch_held = false


func so_far() -> String:
	return "%s; %s" % [_parts, _state() if place != null and is_instance_valid(place) else {}]
