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
