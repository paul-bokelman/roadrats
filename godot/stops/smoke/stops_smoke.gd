extends SmokeTest
## Two copies of the game over a bad line: tools/net_smoke.sh stops. The host's gas pump goes up before the client comes, who
## has to find it burnt out and the gas gone; then the buyer's plane leaves, and both see it roll, fly and be gone.

var place: TripPlace
var pump: Pump
var gas: Stop
var buyer: Stop
var plane: Node3D

var _role := option("role")
var _parts: Array[String] = []
var _joined := false
var _heard: Array[String] = []


func _ready() -> void:
	Engine.max_fps = 75
	Net.my_name = _role
	Net.session_failed.connect(func(why: String) -> void: _parts.append("failed: " + why))
	Net.player_ready.connect(func(_id: int) -> void: _joined = true)
	App.begin()
	App.game.next_seed = 1
	if _role == "host":
		await _host()
	else:
		await _client()
	await finish(Net.leave)


func _here() -> bool:
	place = App.game.here as TripPlace
	return place != null and Net.is_place_ready() and place.is_node_ready()


func _begin() -> void:
	for stop: Stop in place.stops:
		if stop.get_node_or_null(^"Pump") != null:
			gas = stop
	pump = gas.get_node(^"Pump") as Pump
	buyer = place.stops[-1]
	plane = buyer.get_node(^"Plane") as Node3D
	gas.pump_blew.connect(func(_at: Vector3) -> void: _heard.append("bang"))
	buyer.plane_leaving.connect(func(_which: Node3D) -> void: _heard.append("leaving"))
	buyer.plane_left.connect(func() -> void: _heard.append("left"))


func _host() -> void:
	Net.host(false, option("port").to_int())
	check(await until(_here), "hosting")
	_begin()
	pump.set_off()
	check(pump.blown and gas.gas_gone and _heard == ["bang"], "the pump went up before anybody came")
	check(await until(func() -> bool: return _joined, FIRST_WAIT), "the client is here")
	await pause(3.0)
	buyer.plane_leaves()
	check(buyer.plane_is_gone() and plane.visible and "leaving" in _heard, "the plane starts to roll")
	check(await until(func() -> bool: return not plane.visible, 40.0) and "left" in _heard, "and is gone")
	Net.tell_all(self, &"begin", ["over"])
	await pause(1.0)


func _client() -> void:
	await pause(0.5)
	App.join("127.0.0.1:%d" % option("port").to_int())
	check(await until(func() -> bool: return Net.is_online() and _here() and place.run.crew.size() == 2, FIRST_WAIT), "joined over the bad line")
	_begin()
	check(await until(func() -> bool: return pump.blown), "I find the pump burnt out")
	check(gas.gas_gone and await until(func() -> bool: return gas.get_node(^"Goods/Gas").get_child_count() == 0 and gas.get_node_or_null(^"PumpHose") == null, 2.0),
			"no gas, no nozzle, no hose here either")
	check(_heard.is_empty(), "without a bang: I came late")
	check(plane.visible and not buyer.plane_is_gone(), "the plane still stands there")
	var stood := plane.position
	check(await until(func() -> bool: return "leaving" in _heard) and buyer.plane_is_gone(), "it starts to roll here too")
	check(await until(func() -> bool: return plane.position.distance_to(stood) > 3.0), "and rolls")
	check(await until(func() -> bool: return not plane.visible, 40.0) and "left" in _heard, "and is gone")
	check(await until(func() -> bool: return "over" in _parts), "the host saw the same")


func begin(part: String) -> void:
	_parts.append(part)


func so_far() -> String:
	return "%s, heard %s; the pump blown %s; the plane at %s, seen %s" % [_parts, _heard, pump != null and pump.blown, plane.position if plane != null else Vector3.INF, plane != null and plane.visible]
