extends TrackSuite
## The guy in a player's place, on the truck.


func _as_a_guy(player: Player) -> PlayerFigure:
	player.look.free()
	var look := (load("res://cast/player_figure.tscn") as PackedScene).instantiate() as PlayerFigure
	look.top_level = true
	player.look = look
	player.add_child(look)
	look.setup(player)
	return look


func test_he_stands_in_for_a_player_on_the_moving_truck() -> void:
	var look := _as_a_guy(me)
	me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, truck.deck_height + 0.02, -1)))
	truck.script_controls = TruckControls.new()
	truck.script_controls.go = 1.0
	await seconds(3.0)
	check(truck.forward_speed() > 6.0, "it drives: %.1f" % truck.forward_speed())
	await get_tree().process_frame
	var hips := truck.shown_transform().affine_inverse() * look.figure.global_position
	check(hips.distance_to(me.in_frame().origin) < 0.3, "he is drawn where he rides")
	me.knock_down(1.5, Vector3(0, 2, 0))
	await seconds(1.0)
	check(look.figure.is_limp(), "knocked down on it")
	var lies := truck.shown_transform().affine_inverse() * (look.figure.bones.skeleton.global_transform * look.figure.bones.pose_of(FigureBones.CHEST).origin)
	check(lies.y > truck.deck_height - 0.1 and lies.y < truck.deck_height + 1.2, "he lies on the planks: %.2f, they are at %.2f" % [lies.y, truck.deck_height])
	check(await until(func() -> bool: return look.figure.flop == null, 4.0), "and he gets up")


func test_in_the_cab_his_fingers_are_on_a_knob_for_him_and_for_a_friend() -> void:
	var look := _as_a_guy(me)
	truck.seats.sit(1, me)
	for own: bool in [false, true]:
		look.figure.set_own(own)
		for which: String in ["radio_knob_L", "radio_knob_R"]:
			var knob := truck.look.find_child(which, true, false) as MeshInstance3D
			await seconds(0.5)
			look.touch(knob)
			await seconds(0.4)
			var fingers := look.figure.palm(Figure.Hand.LEFT) * (Figure.PINCHES * Vector3(-1, 1, 1))
			var off := fingers.distance_to(knob.global_transform * knob.get_aabb().get_center())
			check(off < 0.02, "%s, own eyes %s: %.3f m beside it" % [which, own, off])
			await seconds(1.0)
			check(look.figure.palm(Figure.Hand.LEFT).origin.distance_to(knob.global_position) > 0.25, "and his hand is back")


func test_a_ghost_leaves_no_loose_body() -> void:
	var look := _as_a_guy(me)
	me.knock_down(3.0, Vector3(0, 2, 0))
	await seconds(0.3)
	check(look.figure.is_limp(), "limp")
	me.become_ghost()
	await seconds(0.2)
	check(not look.figure.is_limp() and look.find_children("*", "RigidBody3D", true, false).is_empty(), "nothing of him is left")


func test_thrown_as_he_lies_there_his_body_flies_at_once() -> void:
	var look := _as_a_guy(me)
	me.knock_down(6.0, Vector3(0, 1, 0))
	await seconds(1.5)
	var from := look.figure.palm(Figure.Hand.LEFT).origin
	me.knock_down(6.0, Vector3(7, 3, 0))
	await seconds(0.15)
	var gone := look.figure.palm(Figure.Hand.LEFT).origin.distance_to(from)
	check(gone > 0.5, "%.2f m in 0.15 s" % gone)


func test_sitting_his_feet_drum_in_turn_when_his_legs_run_away() -> void:
	var figure := Figure.create(Outfit.for_slot(0))
	add_child(figure)
	figure.on_floor = true
	figure.sit(0.42)
	var apart := Vector2.ZERO            # how far the left foot is over the right one, at most and at least
	for i in 180:
		figure.treads = 5.4 if i > 60 else 0.0
		figure.pose(Vector3.ZERO, 0.0, Vector3.ZERO, 1.0 / 60.0)
		var left := figure.bones.pose_of(FigureBones.FOOT_L).origin.y
		var off := left - figure.bones.pose_of(FigureBones.FOOT_R).origin.y
		if i <= 60:
			near(off, 0.0, "they rest beside each other", 0.05)
		apart = Vector2(maxf(apart.x, off), minf(apart.y, off))
	check(apart.x > 0.1 and apart.y < -0.1, "one goes up, then the other: %s" % apart)
	figure.free()


func test_the_driver_reaches_the_pill_jar_before_his_own_eyes_too() -> void:
	var look := _as_a_guy(me)
	truck.seats.sit(0, me)
	look.figure.set_own(true)
	var jar := truck.look.find_child("spot_pills", true, false) as Node3D
	await seconds(0.5)
	look.touch(jar, 0.1)
	await seconds(0.4)
	near(look.figure.palm(Figure.Hand.RIGHT).origin.distance_to(jar.global_position), 0.05, "his palm is on its side", 0.015)


func test_the_drivers_hands_stay_on_the_rim_in_a_bend_too() -> void:
	var look := _as_a_guy(me)
	truck.seats.sit(0, me)
	var wheel := (truck.look as TruckLook).steering_wheel
	truck.script_controls = TruckControls.new()
	for own: bool in [false, true]:
		look.figure.set_own(own)
		for looks: float in [0.0, -0.27, -0.7]:
			me.pitch = looks
			for steer: float in [-1.0, 0.0, 1.0]:
				truck.script_controls.steer = steer
				await seconds(1.2)
				for side: Figure.Hand in Figure.Hand.values():
					var at := wheel.global_transform.affine_inverse() * look.figure.palm(side).origin
					var off := Vector2(Vector2(at.x, at.y).length() - look._wheel, at.z).length()
					check(off < 0.04, "own eyes %s, looking %.2f, steering %.0f (%.2f), hand %d: %.3f m off the rim" % [own, looks, steer, wheel.rotation.z, side, off])


func test_his_palms_are_on_the_end_of_what_he_pushes() -> void:
	var look := _as_a_guy(me)
	box_away()
	truck.script_controls = TruckControls.new()
	truck.set_engine(false)
	me.put_at(Transform3D(Basis.IDENTITY, truck.global_transform * Vector3(0.3, 0.05, -truck.deck.outline.size.z)))
	me.yaw = truck.global_rotation.y + PI
	wants.move = Vector2(0.0, -1.0)
	check(await until(func() -> bool: return look.figure.arms.is_told(0) and look.figure.arms.is_told(1), 8.0), "both hands went up")
	await seconds(0.4)
	for side: Figure.Hand in Figure.Hand.values():
		var palm := look.figure.palm(side).origin
		check(palm.y - me.global_position.y > 0.5, "a hand is up on it: %.2f" % (palm.y - me.global_position.y))
	wants.move = Vector2(0.0, 1.0)
	check(await until(func() -> bool: return not look.figure.arms.is_told(0) and not look.figure.arms.is_told(1), 2.0), "and he lets go when he leaves")


func test_nobody_looks_out_of_the_middle_of_him() -> void:
	var figure := Figure.create(Outfit.for_slot(1))
	add_child(figure)
	var camera := Camera3D.new()
	add_child(camera)
	var was := get_viewport().get_camera_3d()
	camera.make_current()
	for side: Vector3 in [Vector3(0, 1.0, 2.0), Vector3(0, 1.0, 0.05), Vector3(0, 0.5, 0.1), Vector3(0, 1.0, 2.0)]:
		camera.global_position = side
		for i in 30:
			figure.pose(Vector3.ZERO, 0.0, Vector3.ZERO, 1.0 / 60.0)
		eq(figure.veil.there, 1.0 if side.z > 1.0 else 0.0, "seen from %s, %.2f m from him" % [side, figure.veil.away(side)])
		var skin := figure.find_child("Body", true, false) as MeshInstance3D
		eq(skin.get_surface_override_material(0) == null, side.z > 1.0, "his own material")
	was.make_current()
	figure.queue_free()
	camera.queue_free()
