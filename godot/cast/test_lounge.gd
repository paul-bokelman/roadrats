extends TestSuite
## Hanging about: every pose of FigureLounge, what he does meanwhile, and the flash.

const STEP := 1.0 / 60.0


func _go(figure: Figure, seconds: float) -> void:
	for i in int(seconds / STEP):
		figure.pose(Vector3.ZERO, 0.0, Vector3.ZERO, STEP)


func _made() -> Figure:
	var figure := Figure.create(Outfit.for_slot(0))
	add_child(figure)
	figure.on_floor = true
	return figure


func test_every_pose_leaves_him_whole_and_goes_away_again() -> void:
	var figure := _made()
	_go(figure, 1.0)
	var stood := figure.eyes().origin
	for pose: FigureLounge.Pose in FigureLounge.Pose.values():
		var sits := pose >= FigureLounge.Pose.SITS and pose <= FigureLounge.Pose.LIES
		figure.lounge(pose, 0.5 if sits else -1.0)
		for does: FigureLounge.Does in FigureLounge.Does.values():
			figure.lounging.does(does)
			_go(figure, 1.2)
			for bone: int in figure.bones.turn.size():
				check(figure.bones.turn[bone].is_finite() and figure.bones.turn[bone].is_normalized(), "%s, bone %d" % [FigureLounge.Pose.find_key(pose), bone])
				check(figure.bones.shift[bone].length() < 1.6, "%s: bone %d is not torn off" % [FigureLounge.Pose.find_key(pose), bone])
		if pose == FigureLounge.Pose.LIES:
			check(figure.eyes().origin.z > 0.4 and figure.eyes().origin.y < 1.1, "he lies on his back: %s" % figure.eyes().origin)
	figure.lounge(FigureLounge.Pose.NONE)
	_go(figure, 2.0)
	near(figure.eyes().origin.y, stood.y, "he stands again", 0.04)
	figure.free()


func test_at_a_flash_his_hands_are_before_his_face_and_drop_again() -> void:
	var figure := _made()
	_go(figure, 0.5)
	var hung := figure.palm(Figure.Hand.RIGHT).origin.y
	figure.flinch()
	_go(figure, 0.25)
	check(figure.palm(Figure.Hand.RIGHT).origin.y > hung + 0.3, "up")
	eq(figure.lounging.winces, 1.0, "his eyes are shut")
	_go(figure, 1.5)
	near(figure.palm(Figure.Hand.RIGHT).origin.y, hung, "and down", 0.08)
	figure.free()


func test_limp_beyond_the_edge_he_stays_with_the_player() -> void:
	var figure := _made()             # (nothing at all to lie on here)
	figure.fall(Vector3(0.0, 2.0, 3.0))
	var lowest := INF
	for i in 150:
		await get_tree().physics_frame
		figure.pose(Vector3.ZERO, 0.0, Vector3.ZERO, STEP)
		lowest = minf(lowest, figure.bones.pose_of(FigureBones.CHEST).origin.y)
	check(lowest > 0.0, "his chest went down to %.2f" % lowest)
	figure.free()


func test_in_a_hard_bend_his_hand_goes_to_the_wall_and_back() -> void:
	var figure := _made()
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.DECK
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.1, 2.0, 4.0)
	wall.add_child(shape)
	add_child(wall)
	wall.position = Vector3(0.75, 1.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var brace := FigureBrace.new(figure)
	figure.pushed = Vector3(6.0, 0.0, 0.0)
	for i in 40:
		figure.arms.let_go(-1)            # (as Hands does in every picture)
		brace.step(true, STEP)
		_go(figure, STEP * 1.5)
	near(figure.palm(Figure.Hand.RIGHT).origin.x, 0.70, "his right hand is on the wall", 0.06)
	check(not figure.arms.is_told(Figure.Hand.LEFT), "the other one hangs")
	figure.hold_out(Figure.Hand.RIGHT)
	brace.step(true, STEP)
	check(figure.arms.is_told(Figure.Hand.RIGHT) and not figure.arms.is_told(Figure.Hand.RIGHT, Transform3D(Basis.IDENTITY, Vector3(0.7, 0.86, 0.0))), "it does what somebody else asks of it")
	figure.arms.let_go(-1)
	brace.step(false, STEP)
	check(not figure.arms.is_told(Figure.Hand.RIGHT), "and lets go")
	wall.free()
	figure.free()


func test_leaning_his_foot_is_against_the_wall_he_was_told_of() -> void:
	var figure := _made()
	for wall: float in [0.42, 0.55]:
		figure.lounge(FigureLounge.Pose.LEANS, -1.0, Figure.Hand.RIGHT, wall)
		_go(figure, 1.5)
		near(figure.ankle(Figure.Hand.RIGHT).z, wall - 0.15, "his right ankle", 0.05)
		check(figure.ankle(Figure.Hand.LEFT).y < 0.25, "he stands on the other one")
	figure.free()
