extends ThingsSuite
## The gas pump that goes up: the truck driven into it sets it off, once; who stands near is floored, loose things fly, the
## truck is knocked, and there is no more gas. A touch at a crawl does nothing.

const AT := Vector3(60.0, 0.0, 20.0)   ## of the station, on the lab's flat ground: its height is looked up

var _stop: Stop
var _pump: Pump
var _bangs: Array[Vector3] = []


func _station() -> void:
	_stop = (Content.find(&"stop", &"gas_station") as StopDef).scene.instantiate() as Stop
	var down := PhysicsRayQueryParameters3D.create(AT + Vector3.UP * 10.0, AT + Vector3.DOWN * 10.0, Layers.WORLD)
	_stop.position = get_viewport().find_world_3d().direct_space_state.intersect_ray(down)[&"position"]
	add_child(_stop)
	_pump = _stop.get_node(^"Pump") as Pump
	_stop.pump_blew.connect(func(at: Vector3) -> void: _bangs.append(at))
	truck.handbrake_on = false
	await steps(3)


## The truck `gap` metres before the pump, nose to it, rolling at it this fast.
func _roll_at_it(gap: float, speed: float) -> void:
	var at := _pump.global_position + Vector3(0.0, 0.0, 0.3 + gap + RigWay.nose_of(truck))
	at.y = _stop.position.y + 0.05
	truck.put_at(Transform3D(Basis.looking_at(Vector3.BACK), at))
	truck.handbrake_on = false
	truck.set_off(Vector3.FORWARD * speed)
	if lab.track.trailer != null:
		lab.track.trailer.put_behind(truck)
		lab.track.trailer.set_off(truck.velocity)
	await steps(2)


func test_a_touch_at_a_crawl_does_nothing() -> void:
	await _station()
	await _roll_at_it(0.6, 1.2)
	await seconds(1.5)
	check(_pump.global_position.z + 0.3 + RigWay.nose_of(truck) - truck.global_position.z > -0.25, "the truck came up to it: %.2f m short" % (truck.global_position.z - _pump.global_position.z - 0.3 - RigWay.nose_of(truck)))
	check(not _pump.blown and not _stop.gas_gone, "it stands")
	check(_stop.get_node_or_null(^"PumpHose") != null and _stop.get_node(^"Goods/Gas").get_child_count() == 1, "hose and nozzle hang there")
	eq(_bangs.size(), 0, "nobody heard a bang")


func test_driven_into_it_goes_up_once() -> void:
	await _station()
	var beside := friend(_pump.global_position + Vector3(-3.0, 0.2, 1.0))
	var far := friend(_pump.global_position + Vector3(-16.0, 0.2, 6.0))
	var cone := put(&"traffic_cone", _pump.global_position + Vector3(-1.6, 0.3, -1.0))
	var knocks: Array[float] = []
	truck.crashed.connect(func(speed: float) -> void: knocks.append(speed))
	await seconds(0.5)
	var lay := cone.middle()
	await _roll_at_it(3.0, 8.0)
	check(await until(func() -> bool: return _pump.blown, 2.0), "it goes up")
	await seconds(0.4)
	check(_stop.gas_gone, "no more gas here")
	check(_stop.get_node_or_null(^"PumpHose") == null and _stop.get_node(^"Goods/Gas").get_child_count() == 0, "hose and nozzle are gone")
	check(_stop.get_node_or_null(^"GasPumpBurnt") != null or not (_stop.get_node(^"GasPump") as Node3D).visible, "the pump is burnt out")
	eq(_bangs.size(), 1, "one bang")
	check(beside.down, "who stood beside it is floored")
	check(not far.down and not me.down, "who was far off is not")
	check(cone.middle().distance_to(lay) > 1.0, "a cone beside it flew: %.1f m" % cone.middle().distance_to(lay))
	check(not knocks.is_empty() and knocks.max() >= 10.0, "the truck felt it as a crash: %s" % [knocks])
	check(not truck.parts.off().is_empty(), "and lost what faced it")
	print("    the pump went up: the truck lost %s; the blows on it %s m/s; it stands %.1f m from the pump" % [truck.parts.off(), knocks, truck.global_position.distance_to(_pump.global_position)])
	_pump.set_off()
	await steps(3)
	eq(_bangs.size(), 1, "and never again")
