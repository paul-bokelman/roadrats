extends TrackSuite
## The truck with a room on it: walls, a roof, back doors, and the way out to the trailer.

var left: RideDoor
var right: RideDoor


func _kind() -> String:
	return "box"


func _tows() -> bool:
	return true


func before() -> void:
	left = truck.get_node("BackLeft") as RideDoor
	right = truck.get_node("BackRight") as RideDoor
	box_away()
	await steps(2)


func test_the_walls_hold_him_and_the_doors_open() -> void:
	await before()
	track.drive()
	await seconds(6.0)
	for yaw: float in [PI * 0.5, -PI * 0.5, 0.0, PI]:
		track.ride(me, 0.0, -1.3, yaw)
		wants.move = Vector2(0, -1)
		wants.run = true
		await seconds(2.0)
		var at := on_deck()
		check(me.ride == truck and me.on_floor and absf(at.x) < 1.1 and at.z < 0.5 and at.z > -3.25, "inside, facing %.1f: %s" % [yaw, at])
	wants.run = false
	wants.move = Vector2.ZERO
	track.ride(me, 0.5, -2.5, 0.0)
	await seconds(0.2)
	check(me.local.reach.usable() == left.use and left.use.prompt == "Open", "he sees a door: %s" % me.local.reach.usable())
	wants.use = true
	await seconds(0.3)
	check(left.is_open and right.is_open, "both leaves open")
	wants.move = Vector2(0, -1)
	await seconds(0.25)
	check(on_deck().z < -3.0, "and he can walk out: %s" % on_deck())


func test_through_the_doors_to_the_trailer_and_back() -> void:
	await before()
	left.use.use(me)
	track.drive()
	check(await until(func() -> bool: return truck.forward_speed() > 20.0, 30.0), "at speed")
	for to: Ride in [trailer, truck] as Array[Ride]:
		var changes := 0
		var jump := 0.0
		if to == trailer:
			track.ride(me, 0.0, -2.0, 0.0)
		else:
			me.yaw = PI
		await seconds(0.3)
		var on := me.ride
		var was := me.true_velocity()
		wants.move = Vector2(0, -1)
		for i in 300:                         # (walking: every step of the way across is one he walks up)
			await steps(1)
			if me.ride != on:
				on = me.ride
				changes += 1
				var did := me.true_velocity() - was
				jump = maxf(jump, Vector2(did.x, did.z).length())
			was = me.true_velocity()
			if me.ride == to and me.on_floor and on_deck().y > 1.0:
				break
		wants.move = Vector2.ZERO
		await seconds(0.4)
		print("    room to %s at %.1f m/s: speed changes by %.3f m/s, %d changes" % [to.name, truck.forward_speed(), jump, changes])
		check(me.ride == to and not me.down and jump < 0.5 and changes == 1, "to the %s" % to.name)


func test_he_climbs_onto_the_roof() -> void:
	await before()
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.0, 0.05, 4.0)))
	wants.move = Vector2(0, -1)
	me.yaw = 0.0
	for i in 600:
		wants.jump = i % 40 == 20
		if me.ride == truck and on_deck().y > 3.0 and me.on_floor:
			break
		await steps(1)
	check(me.ride == truck and on_deck().y > 3.1, "over the hood and the cab: %s" % on_deck())
	wants.move = Vector2.ZERO
	me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, 3.2, -1.3)))
	track.drive()
	var was := Vector3.ZERO
	await seconds(1.0)
	was = on_deck()
	await seconds(12.0)
	check(me.ride == truck and was.distance_to(on_deck()) < 0.01, "and rides up there")


func test_a_shut_door_shuts_for_the_box_too() -> void:
	await before()
	track.box.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, truck.deck_height + 0.01, -2.2)))
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(5.0)
	check(track.box.ride == truck and track.box.in_frame().origin.z > -3.3, "it stays in: %s" % track.box.in_frame().origin)


func test_it_does_not_tip_in_a_slalom() -> void:
	await before()
	var does := TruckControls.new()
	truck.script_controls = does
	does.go = 1.0
	await seconds(9.0)
	var least := 1.0
	var least_behind := 1.0
	for way: float in [1.0, -1.0, 1.0]:
		does.steer = way
		for i in 120:
			await steps(1)
			least = minf(least, truck.global_basis.y.y)
			least_behind = minf(least_behind, trailer.global_basis.y.y)
	print("    slalom at %.0f m/s: the box truck leans %.1f degrees, the trailer %.1f" % [truck.forward_speed(), rad_to_deg(acos(least)), rad_to_deg(acos(least_behind))])
	check(least > 0.95, "on its wheels")
