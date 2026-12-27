extends TigerSuite
## Hay bales against the tiger: what people pile up on the truck holds it up, and never for good.

const LONG := 1.0
const HIGH := 0.42
const DEEP := 0.52

var bales: Array[Thing] = []


func _bale(left: float, ahead: float, layer: int, turned := false) -> void:
	var on := Transform3D(Basis(Vector3.UP, PI * 0.5 if turned else 0.0), Vector3(left, truck.deck_height + 0.01 + (HIGH + 0.005) * layer, ahead))
	bales.append(yard.things.put_out(&"hay_bale", on, Vector3.ZERO, truck))


## Seconds until it has struck or killed him, or INF.
func _gets_him(within: float) -> float:
	var time := 0.0
	while time < within:
		if me in yard.swiped or me in yard.killed:
			return time
		await seconds(0.25)
		time += 0.25
	return INF


func _trial(named: String, at: Vector3, build: Callable, late := false) -> void:
	yard.track.ride(me, at.x, at.z, 0.0, truck)
	if not late:
		build.call()
		me.put_on(truck, Transform3D(Basis.IDENTITY, at + Vector3.UP * (truck.deck_height + 0.03)))
		await seconds(0.5)
	await let_out()
	if late:
		await seconds(1.5)
		build.call()
		me.put_on(truck, Transform3D(Basis.IDENTITY, at + Vector3.UP * (truck.deck_height + 0.03)))
	var took := await _gets_him(25.0)
	print("    tiger: %s: %.1f s, tiger at %s on %s, me at %s" % [named, took, tiger.in_frame().origin.snappedf(0.01), tiger.ride.name, me.in_frame().origin.snappedf(0.01)])
	check(took < 25.0, "%s: it gets him" % named)


func _wall(layers: int) -> void:
	for layer in layers:
		_bale(-0.55, -0.9, layer)
		_bale(0.55, -0.9, layer)


func test_behind_a_wall_of_bales() -> void:
	await _trial("behind a wall three high", Vector3(0.0, 0.0, 0.1), _wall.bind(3))


func test_behind_a_wall_built_while_it_is_out() -> void:
	await _trial("a wall built while it is out", Vector3(0.0, 0.0, 0.1), _wall.bind(3), true)


## It knows about the wall a moment later, and doesn't walk through it.
func test_it_feels_what_is_piled_up_while_it_is_out() -> void:
	await let_out()
	tiger.ground.finish()
	var there := Vector3(0.55, truck.deck_height, -0.9)
	check(tiger.ground.nearest(truck, there, 0.2) >= 0, "it can stand there")
	_wall(3)
	await seconds(4.0)
	check(tiger.ground.nearest(truck, there, 0.2) < 0, "not in a wall of hay")


func test_on_top_of_a_pile() -> void:
	await _trial("on a pile four high", Vector3(0.0, HIGH * 4.0 + 0.05, 0.2), func() -> void:
		for layer in 4:
			_bale(0.0, 0.0, layer)
			_bale(0.0, 0.54, layer))


func test_boxed_in() -> void:
	await _trial("boxed in", Vector3(0.0, 0.0, 0.2), func() -> void:
		for layer in 3:
			_bale(0.0, -0.45, layer)
			_bale(-0.8, 0.2, layer, true)
			_bale(0.8, 0.2, layer, true))
