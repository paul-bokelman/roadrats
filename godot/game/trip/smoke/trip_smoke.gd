extends SmokeTest
## Two copies of the game play a short run over a bad line: tools/net_smoke.sh game. The host hosts as a person does; the client
## joins late, takes the wheel and drives 300 metres, buys a can and pours it, is knocked down and dies; the rig is
## put near the next stop and near the buyer, so that nobody waits for eleven kilometres. At every step both write down
## what the rules say and where the rig is, and the host compares.

const SEED := 1
const DRIVES := 300.0

var place: TripPlace
var me: Player
var wants := PlayerIntent.new()

var _role := option("role")
var _part := ""
var _parts: Array[String] = []       ## all that came
var _done := {}                      ## host: part: what the client saw then
var _joined := false


func _ready() -> void:
	Engine.max_fps = 75
	Net.my_name = _role
	Net.session_failed.connect(func(why: String) -> void: _parts.append("failed: " + why))
	Net.player_refused.connect(func(_who: String, why: String) -> void: _parts.append("refused: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _joined = true)
	App.begin()
	App.game.next_seed = SEED
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready()


func _begin() -> void:
	me = place.players.me()
	me.local.input.script_intent = wants


func _friend() -> Player:
	for id: int in place.players.of_id:
		if id != Net.my_id():
			return place.players.of_id[id]
	return null


# --- The host ----------------------------------------------------------------------------------------------------------

func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	_begin()
	check(await until(func() -> bool: return _joined, FIRST_WAIT), "the client is here")
	var run := place.run
	check(run.crew.size() == 2 and run.person("1").here, "and in the crew")
	await pause(1.5)
	var friend := _friend()
	check(friend.global_position.distance_to(place.truck.global_position) < 6.0, "he turned up beside the truck")
	await _both("start")
	_tell("drive")
	check(await until(func() -> bool: return place.truck.seats.driver() == friend), "the client takes the wheel")
	me.put_on(place.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, place.truck.deck_height + 0.02, -1.5)))
	check(await until(func() -> bool: return place.truck.load > 0.3, 10.0), "the host hears how hard the engine works")
	check(await until(func() -> bool: return run.truck.metres > DRIVES, 60.0), "300 metres")
	check(run.truck.gas < 97.0 and run.stage == Run.Stage.ROAD, "gas was burnt: %.1f" % run.truck.gas)
	check(place.cargo.ride == place.trailer and place.tiger.inside, "the cage is still on, the tiger in it")
	_tell("out")
	check(await until(func() -> bool: return friend.seat == null, 25.0), "he stops and gets out")
	place.truck.handbrake_on = true
	await pause(2.0)
	await _both("stopped")
	_put_rig(1)
	await pause(1.5)
	check(run.last_stop == 1, "the next stop")
	var gas := run.truck.gas
	_tell("shop")
	check(await until(func() -> bool: return _held(friend) == [&"gas_can"]), "the client buys a can")
	check(run.cash == 215, "from the shared cash: %d" % run.cash)
	check(await until(func() -> bool: return run.truck.gas > gas + 5.0), "and pours it in")
	await _both("poured")
	place.people.knock_down(friend, 2.0, Vector3.RIGHT * 3.0)
	check(await until(func() -> bool: return friend.down, 3.0), "knocked down, seen here")
	await _both("down")
	place.people.kill(friend)
	await _both("dead")
	_put_rig(2)
	await pause(1.5)
	check(run.person("1").is_alive(), "back at the next stop")
	await _both("back")
	check(friend.global_position.distance_to(place.stops[2].global_position) < 20.0, "in it")
	_put_rig(5)
	check(await until(func() -> bool: return run.is_over()), "delivered")
	await _both("ending")
	App.drive_again()
	check(await until(func() -> bool: return _here() and Net._started, 40.0), "and off again, together")
	check(place.run.stage == Run.Stage.START and place.run.crew.size() == 2, "from the start")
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
	check(await until(func() -> bool: return _done.has(part)), "both at '%s'" % part)
	await pause(0.2)
	var theirs := _done[part] as Dictionary
	var mine := _state()
	for what: String in mine:
		if what in ["truck", "trailer", "cargo", "tiger"]:
			var off := (mine[what] as Vector3).distance_to(theirs[what] as Vector3)
			print("[measured] %s: the %s is %.1f cm apart" % [part, what, off * 100.0])
			check(off < (1.0 if what == "tiger" else 0.1), "%s: the same %s" % [part, what])
		elif what == "gas":
			check(absf((mine[what] as float) - (theirs[what] as float)) < 2.0, "%s: the same gas" % part)
		else:
			check(mine[what] == theirs[what], "%s: the same %s (%s, %s)" % [part, what, mine[what], theirs[what]])


func _state() -> Dictionary:
	var run := place.run
	return {
		"stage": run.stage, "cash": run.cash, "stop": run.last_stop, "gas": run.truck.gas, "straps": run.tiger.straps, "damage": snappedf(run.truck.damage, 0.001),
		"people": run.crew.map(func(each: RunPerson) -> Array: return [each.who, each.here, each.state, each.is_left, each.turned_up]),
		"hands": _held(place.players.me()) + _held(_friend()) if Net.is_host() else _held(_friend()) + _held(place.players.me()),
		"ending": run.ending.to_data() if run.ending != null else {}, "route": hash(run.route.to_data()),
		"truck": place.truck.global_position, "trailer": place.trailer.global_position, "cargo": place.cargo.global_position, "tiger": place.tiger.global_position,
	}


func ask_note(part: String, state: Dictionary) -> void:
	_done[part] = state


# --- The client ------------------------------------------------------------------------------------------------------------

func begin(part: String) -> void:
	_part = part
	_parts.append(part)
	if _role == "client" and place != null and part not in ["drive", "shop"]:
		Net.ask_host(self, &"ask_note", [part, _state()])


func _client() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here() and place.run.crew.size() == 2, FIRST_WAIT), "joined over the bad line")
	_begin()
	check(await until(func() -> bool: return "drive" in _parts, 40.0), "off we go")
	check(me.global_position.distance_to(place.truck.global_position) < 6.0, "beside the truck")
	var door := (place.truck.seats._seats[0] as Seat).door
	var way_in := (place.truck.seats._seats[0] as Seat).way_out
	me.put_at(place.truck.now * Transform3D(Basis.IDENTITY, way_in + Vector3(0.3, 0.4, 0.0)))
	await pause(0.5)
	Net.ask_host(me, &"ask_use", [door])
	check(await until(func() -> bool: return me.seat != null and place.truck.synced.is_mine()), "at the wheel")
	var driver := RoadDriver.new()
	add_child(driver)
	driver.setup(place.truck, place.trailer, place.way.road, place.way.road.slot(&"start").metres)
	check(await until(func() -> bool: return "out" in _parts, 90.0), "driven")
	driver.queue_free()
	place.truck.script_controls = null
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
	check(await until(func() -> bool: return "ending" in _parts, 40.0), "the end")
	check(await until(func() -> bool: return place.ending.board != null), "the board is there")
	var old := place
	check(await until(func() -> bool: return _here() and place != old, 40.0), "the host drives again, and I am with him")
	check(await until(func() -> bool: return place.run.crew.size() == 2 and place.run.stage == Run.Stage.START), "from the start")
	check(await until(func() -> bool: return not Net.is_online(), 30.0), "the host leaves")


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
	var buttons := Hands.of(me).acts.buttons
	buttons.scripted = true
	buttons.punch_held = true
	await pause(4.0)
	buttons.punch_held = false


func so_far() -> String:
	return "%s; %s" % [_parts, _state() if place != null and is_instance_valid(place) else {}]
