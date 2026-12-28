extends TrackSuite
## On his feet where nothing hits him: over rough ground, small steps and stones he stays up; and onto the truck and the
## trailer from the ground, run at it and jump, also while it rolls.

const HIGH := 300.0                 ## the rough patch lies up here, out of the road's way


func _tows() -> bool:
	return true


func _rough() -> void:
	var ground := RoughPatch.new()
	ground.position = Vector3(0, HIGH, 0)
	add_child(ground)


func test_he_runs_over_rough_ground_and_stays_up() -> void:
	_rough()
	me.put_at(Transform3D(Basis.IDENTITY, Vector3(0, HIGH + 1.0, 0)))
	await seconds(0.5)
	var falls := 0
	var why: Dictionary[StringName, int] = {}
	var was_down := false
	wants.run = true
	wants.move = Vector2(0, -1)
	var far := 0.0
	for i in 120 * 60:
		var at := me.global_position
		if Vector2(at.x, at.z).length() > 15.0:      # (back towards the middle, a little aside)
			me.yaw = atan2(at.x, at.z) + 0.4
		wants.jump = i % 150 == 0
		await steps(1)
		far += Vector2(me.velocity.x, me.velocity.z).length() / 120.0
		if me.down and not was_down:
			falls += 1
			why[me.local.movement.fell_by] = why.get(me.local.movement.fell_by, 0) + 1
			print("      down at ", me.global_position - Vector3(0, HIGH, 0), " by ", me.local.movement.fell_by)
		was_down = me.down
	print("    a minute over the rough: %.0f m, %d falls " % [far, falls], why)
	eq(falls, 0, "nothing hit him, and he fell")
	check(far > 200.0, "and he gets on: %.0f m" % far)


## Runs at the truck from there (seen from it) and jumps so far before its side. Gives back where he is then, on it or not.
func _run_at(ride: Ride, from: Vector3, heading: float, jump_at: float) -> bool:
	if heading != PI:                # (it rolls on while he comes: he starts that much ahead)
		from.z += ride.forward_speed() * 0.75
	me.put_at(Transform3D(Basis.IDENTITY, ride.global_transform * from))
	me.yaw = ride.global_basis.get_euler().y + heading
	me.pitch = 0.0
	await seconds(0.2)
	wants.run = true
	wants.move = Vector2(0, -1)
	var gone := 0.0
	var jumped := false
	for i in 120 * 3:
		wants.jump = not jumped and gone >= jump_at
		jumped = jumped or wants.jump
		await steps(1)
		gone = (ride.global_transform.affine_inverse() * me.global_position).distance_to(from)
		if me.ride == ride and me.on_floor and absf(me.in_frame().origin.y - ride.deck_height) < 0.15:
			break
	wants.move = Vector2.ZERO
	wants.run = false
	await seconds(0.3)
	return me.ride == ride and not me.down and absf(me.in_frame().origin.y - ride.deck_height) < 0.15


func _try_all(rolls: float) -> Array[int]:
	var tries := 0
	var made := 0
	var missed := PackedStringArray()
	for jump_at: float in [0.6, 1.0, 1.4, 1.8]:
		for side: float in [1.0, -1.0]:
			for along: float in [0.2, -0.5, -1.5, -2.5, -3.3]:
				tries += 1
				if await _run_at(truck, Vector3(side * 3.6, 0.05, along), PI * 0.5 * side, jump_at):
					made += 1
				else:
					missed.append("truck side %d z %.1f jump %.1f: %s" % [side, along, jump_at, me.in_frame().origin if me.ride != null else Vector3.INF])
			for along: float in [1.2, 0.0, -0.9]:
				tries += 1
				if await _run_at(trailer, Vector3(side * 3.5, 0.05, along), PI * 0.5 * side, jump_at):
					made += 1
				else:
					missed.append("trailer side %d z %.1f jump %.1f" % [side, along, jump_at])
		for across: float in [0.7, 0.0, -0.7]:
			tries += 1
			if await _run_at(trailer, Vector3(across, 0.05, -4.2), PI, jump_at):
				made += 1
			else:
				missed.append("trailer back x %.1f jump %.1f" % [across, jump_at])
	print("    rolling at %.1f m/s: %d of %d" % [rolls, made, tries])
	for line: String in missed:
		print("      missed: ", line)
	return [made, tries]


func test_run_at_it_jump_and_he_is_up() -> void:
	box_away()
	truck.handbrake_on = true
	await seconds(0.5)
	var got: Array[int] = await _try_all(0.0)
	eq(got[0], got[1], "onto the standing rig, from every side")


func test_and_while_it_rolls() -> void:
	box_away()
	track.place(300.0, 2.5)
	var driver := track.drive(300.0)
	driver.top = 2.5
	await seconds(1.0)
	var got: Array[int] = await _try_all(truck.forward_speed())
	eq(got[0], got[1], "onto the rolling rig, from every side")
