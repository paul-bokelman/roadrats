extends TestSuite
## The guy, in each of his tops, through everything a Figure can be told; and what he can wear.

const STEP := 1.0 / 120.0
const FLOOR := Vector3(4, 0, 40)
const KNOCKED_DOWN_AT_MOST := 12    ## bodies


func _ready() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	ground.collision_layer = Layers.WORLD
	add_child(ground)


## One in each top, and with everything else on that there is.
func _all() -> Array[Figure]:
	var out: Array[Figure] = []
	for top: WearDef in Outfit.choices(WearDef.Place.TOP):
		out.append(_made(Outfit.for_slot(out.size()).with(top.id).with(&"bum_bag")))
	return out


func _name(figure: Figure) -> String:
	return " ".join(figure.outfit.packed())


func _made(outfit: Outfit) -> Figure:
	var figure := Figure.create(outfit)
	add_child(figure)
	return figure


func _shown(figure: Figure) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for part: Node in figure.find_children("*", "MeshInstance3D", true, false):
		if (part as MeshInstance3D).visible:
			out.append(part as MeshInstance3D)
	return out


func _go(figure: Figure, seconds_long: float, velocity := Vector3.ZERO, at := FLOOR, yaw := 0.0) -> Vector3:
	for i in roundi(seconds_long / STEP):
		at += velocity * STEP
		figure.pose(at, yaw, velocity, STEP)
	return at


func _foot(figure: Figure, side: int) -> Vector3:
	return figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.FOOT_L + side * FigureBones.LEG).origin


func _sound_body(figure: Figure, doing: String) -> void:
	for bone: int in figure.bones.turn.size():
		if not figure.bones.turn[bone].is_normalized() or not figure.bones.shift[bone].is_finite():
			check(false, "%s, %s: bone %d is broken" % [_name(figure), doing, bone])
			return


func test_all_he_can_wear_is_there_and_not_too_heavy() -> void:
	eq(Outfit.choices(WearDef.Place.COLOUR).size(), 8, "colours")
	for slot in 4:
		eq(Outfit.for_slot(slot).worn(WearDef.Place.COLOUR).colour, Palette.PLAYERS[slot], "player %d's colour" % (slot + 1))
	var figure := _made(Outfit.for_slot(0))
	for named: StringName in FigureBones.NAMES + ([&"eyes", &"jaw", &"tag"] as Array[StringName]):
		check(figure.bones.skeleton.find_bone(named) >= 0, "he has a %s" % named)
	for hat: WearDef in Outfit.choices(WearDef.Place.HAT):
		for top: WearDef in Outfit.choices(WearDef.Place.TOP):
			for extra: WearDef in Outfit.choices(WearDef.Place.EXTRA):
				figure.wear(Outfit.for_slot(0).with(hat.id).with(top.id).with(extra.id))
				var triangles := 0
				var names := ""
				for part: MeshInstance3D in _shown(figure):
					names += " " + part.name
					for surface in part.mesh.get_surface_count():
						triangles += (part.mesh as ArrayMesh).surface_get_array_index_len(surface) / 3
				check(triangles > 7000 and triangles < 12000, "%s: %d triangles" % [_name(figure), triangles])
				for def: WearDef in [hat, top, extra]:
					check(def.mesh == &"" or names.contains(def.mesh), "%s: %s is seen (%s)" % [_name(figure), def.id, names])


func test_an_outfit_goes_over_the_network() -> void:
	var chosen := Outfit.for_slot(2).with(&"polo").with(&"no_hat").with(&"sunglasses")
	eq(Outfit.unpacked(bytes_to_var(var_to_bytes(chosen.packed()))).packed(), chosen.packed(), "it comes out as it went in")
	var plain := Outfit.for_slot(1).packed()
	for rubbish: Variant in [null, 7, "polo", PackedStringArray(["", "nothing", "res://x"]), [&"polo"]]:
		eq(Outfit.unpacked(rubbish, 1).packed(), plain, "rubbish (%s) changes nothing" % str(rubbish))


func test_his_mouth_flaps_with_his_voice_and_hangs_open_when_he_is_down() -> void:
	var figure := _made(Outfit.for_slot(0))
	var jaw := figure.bones.find(&"jaw")
	_go(figure, 0.5)
	var silent := figure.bones.shift[jaw].y
	figure.loudness = 1.0
	_go(figure, 0.3)
	var loud := figure.bones.shift[jaw].y
	figure.loudness = 0.07
	_go(figure, 0.3)
	var soft := figure.bones.shift[jaw].y
	check(soft - loud > 0.08, "it opens %.3f m for a loud word" % (soft - loud))
	figure.fall(Vector3(0, 1, 0))
	_go(figure, 0.05)
	check(figure.bones.shift[jaw].y <= silent, "knocked down it hangs open")


func test_he_does_everything_in_every_top() -> void:
	for figure: Figure in _all():
		var does: Dictionary[String, Callable] = {
			"standing": func() -> void: _go(figure, 0.3),
			"walking": func() -> void: _go(figure, 0.8, Vector3(0, 0, -2.9)),
			"running": func() -> void: _go(figure, 0.8, Vector3(0, 0, -5.4)),
			"backwards": func() -> void: _go(figure, 0.5, Vector3(0, 0, 2.9)),
			"crouching": func() -> void:
				figure.crouching = true
				_go(figure, 0.5, Vector3(1.4, 0, 0))
				figure.crouching = false,
			"in the air": func() -> void:
				figure.on_floor = false
				_go(figure, 0.3, Vector3(0, -3, -3))
				figure.on_floor = true,
			"looking and talking": func() -> void:
				figure.look_pitch = -1.0
				figure.loudness = 1.0
				figure.wind = 25.0
				_go(figure, 0.5, Vector3.ZERO, FLOOR, 1.0),
			"sitting": func() -> void:
				figure.sit(0.45)
				_go(figure, 0.5)
				figure.stand(),
			"carrying": func() -> void:
				figure.carry(0.5, 0.6)
				_go(figure, 0.5)
				check(figure.palm(Figure.Hand.LEFT).origin.distance_to(figure.palm(Figure.Hand.RIGHT).origin) < 0.6, "%s: hands under it" % _name(figure))
				figure.let_go(),
			"holding out": func() -> void:
				figure.hold_out(Figure.Hand.RIGHT)
				_go(figure, 0.5)
				check((figure.global_transform.affine_inverse() * figure.palm(Figure.Hand.RIGHT).origin).z < -Figure.TUNING.belly, "%s: his hand is in front of him" % _name(figure))
				figure.let_go(Figure.Hand.RIGHT),
		}
		for doing: String in does:
			does[doing].call()
			_sound_body(figure, doing)


func test_a_foot_on_the_ground_stays_where_it_stands() -> void:
	for figure: Figure in _all():
		var at := _go(figure, 1.0, Vector3(0, 0, -2.9))
		var slid := 0.0
		var stood := 0
		for i in 120:
			var before := [_foot(figure, 0), _foot(figure, 1)]
			var swung := figure.gait.is_swinging(0)
			at = _go(figure, STEP, Vector3(0, 0, -2.9), at)
			if not swung and not figure.gait.is_swinging(0):
				stood += 1
				slid = maxf(slid, Vector2(_foot(figure, 0).x - before[0].x, _foot(figure, 0).z - before[0].z).length())
		check(stood > 20, "%s stands on it for a while" % _name(figure))
		check(slid < 0.006, "%s: his foot slides %.4f m in a step" % [_name(figure), slid])


func test_a_hand_goes_where_it_is_put() -> void:
	for figure: Figure in _all():
		_go(figure, 0.2)
		var shoulder := Figure.TUNING.eye_height * 0.7
		for side: Figure.Hand in [Figure.Hand.LEFT, Figure.Hand.RIGHT]:
			var out := -1.0 if side == Figure.Hand.LEFT else 1.0
			var wanted := Transform3D(Basis.looking_at(Vector3(-out * 0.2, 0.2, -1)), FLOOR + Vector3(out * 0.2, shoulder, -Figure.TUNING.belly - 0.15))
			for i in 60:
				figure.reach(side, wanted)
				figure.close_hand(side, 1.0)
				_go(figure, STEP)
			var got := figure.palm(side)
			near(got.origin.distance_to(wanted.origin), 0.0, "%s, hand %d" % [_name(figure), side], 0.02)
			check(got.basis.z.angle_to(wanted.basis.z) < 0.1, "%s: turned as it was asked" % _name(figure))


func test_his_hands_take_every_shape_and_go_back() -> void:
	var figure := _made(Outfit.for_slot(0))
	eq(FigureFingers.POSES.turns.size(), HandPoses.Pose.size(), "a shape for every name")
	var fingers := [FigureBones.INDEX_L, FigureBones.INDEX_TIP_L, FigureBones.LAST_TIP_L, FigureBones.THUMB_L]
	_go(figure, 0.5)
	var loose := figure.bones.turn.duplicate()
	for pose: HandPoses.Pose in HandPoses.Pose.values():
		for side: Figure.Hand in Figure.Hand.values():
			figure.shape_hand(side, pose)
		_go(figure, 0.6)
		var left := figure.bones.turn[FigureBones.INDEX_TIP_L]
		var right := figure.bones.turn[FigureBones.INDEX_TIP_L + FigureBones.ARM]
		near(left.get_angle(), right.get_angle(), "%s: both hands alike" % HandPoses.Pose.find_key(pose), 0.02)
	check(figure.bones.turn[FigureBones.INDEX_L].angle_to(loose[FigureBones.INDEX_L]) > 0.9, "a fist is shut")
	figure.let_go()
	_go(figure, 0.8)
	for bone: int in fingers:
		check(figure.bones.turn[bone].angle_to(loose[bone]) < 0.05, "let go, it is loose again")


func test_a_thicker_thing_opens_his_hand_further() -> void:
	var figure := _made(Outfit.for_slot(0))
	var before := INF
	for thick: float in [0.0, 0.04, 0.07, 0.13]:
		figure.grip(Figure.Hand.RIGHT, thick)
		_go(figure, 0.6)
		var shut := figure.bones.turn[FigureBones.MIDDLE_R].get_angle() + figure.bones.turn[FigureBones.MIDDLE_TIP_R].get_angle()
		check(shut < before - 0.1, "%.2f m across: %.2f" % [thick, shut])
		before = shut


func test_his_own_eyes_do_not_see_his_head() -> void:
	for figure: Figure in _all():
		figure.set_own(true)
		for part: MeshInstance3D in _shown(figure):
			var on_head := String(part.name).get_slice("_", 0) in ["Head", "Face", "Hat"]
			eq(part.layers == PlayerLook.OWN_LAYER, on_head, "%s hidden from himself" % part.name)


func test_his_body_fits_under_the_camera_standing_and_sitting() -> void:
	var figure := _made(Outfit.for_slot(0))
	figure.set_own(true)
	_go(figure, 0.5)
	near(figure.eyes().origin.y, 1.135, "standing", 0.08)
	figure.sit(0.42, 1.12)
	_go(figure, 0.5)
	near(figure.eyes().origin.y, 1.12, "sitting", 0.08)
	figure.stand()
	_go(figure, 0.5)
	near(figure.eyes().origin.y, 1.135, "and up again", 0.08)


func test_his_hands_hold_a_steering_wheel() -> void:
	var figure := _made(Outfit.for_slot(0))
	figure.sit(0.45)
	for turned: float in [0.0, 0.8, -2.5]:
		var wheel := Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, turned), FLOOR + Vector3(0, 0.82, -0.66))
		for i in 60:
			figure.drive(wheel, 0.2)
			_go(figure, STEP)
		for side: Figure.Hand in Figure.Hand.values():
			near(figure.palm(side).origin.distance_to(wheel.origin), 0.2, "turned %.1f, hand %d" % [turned, side], 0.04)


func test_beside_the_driver_one_hand_takes_the_wheel_and_goes_back() -> void:
	var figure := _made(Outfit.for_slot(0))
	figure.sit(0.4)
	_go(figure, 0.5)
	var wheel := Transform3D(Basis(Vector3.RIGHT, -0.9), FLOOR + Vector3(-0.85, 0.69, -0.48))
	for i in 80:
		figure.grab_wheel(wheel, 0.25)
		_go(figure, STEP)
	near(figure.palm(Figure.Hand.LEFT).origin.distance_to(wheel.origin), 0.25, "his left hand is on the rim", 0.05)
	check(figure.palm(Figure.Hand.RIGHT).origin.distance_to(wheel.origin) > 0.6, "his right one isn't")
	figure.leave_wheel()
	_go(figure, 0.6)
	check(figure.palm(Figure.Hand.LEFT).origin.distance_to(wheel.origin) > 0.35, "and he lets it go")


func test_floating_his_legs_hang_and_braced_he_leans_against_it() -> void:
	var figure := _made(Outfit.for_slot(0))
	_go(figure, 0.3)
	var head := figure.eyes().origin
	figure.pushed = Vector3(6, 0, 0)
	_go(figure, 0.6)
	check(figure.eyes().origin.x < head.x - 0.05, "pushed to his right he leans to his left")
	check(figure.eyes().origin.y < head.y - 0.005, "and gives in his knees")
	figure.pushed = Vector3.ZERO
	figure.on_floor = false
	figure.floating = true
	var least := INF
	var most := -INF
	for i in 300:
		_go(figure, STEP, Vector3(0, 0.3, 0), FLOOR + Vector3(0, 1, 0))
		var hand := figure.palm(Figure.Hand.LEFT).origin.y
		least = minf(least, hand)
		most = maxf(most, hand)
	check(most - least > 0.15, "his arms flail: %.2f m" % (most - least))
	_sound_body(figure, "floating")


func test_his_feet_find_the_ground_on_a_step() -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 0.2, 1)
	shape.shape = box
	block.add_child(shape)
	block.collision_layer = Layers.WORLD
	add_child(block)
	block.global_position = FLOOR + Vector3(0.5, 0.1, 0)      # (under his right foot only)
	await steps(2)
	var figure := _made(Outfit.for_slot(0))
	_go(figure, 0.5, Vector3.ZERO, FLOOR + Vector3(0, 0.2, 0))
	near(_foot(figure, 1).y - _foot(figure, 0).y, 0.2, "one foot on it, one beside it", 0.03)
	block.queue_free()


func test_small_he_is_small_all_over_and_his_legs_can_run_on_the_spot() -> void:
	var figure := _made(Outfit.for_slot(0))
	figure.size = 0.5
	_go(figure, 0.5)
	near(figure.eyes().origin.y, Figure.TUNING.eye_height * 0.5, "his eyes", 0.05)
	near(minf(_foot(figure, 0).y, _foot(figure, 1).y), figure.bones.rest[FigureBones.FOOT_L].y * 0.5, "his feet are on the ground", 0.01)
	figure.fall(Vector3(1, 2, 0))
	_go(figure, 0.1)
	near(figure.bones.skeleton.global_basis.get_scale().x, 0.5, "limp too", 0.02)
	figure.get_up()
	_go(figure, 1.0)
	figure.treads = 5.0
	var swung := 0
	for i in 60:
		_go(figure, STEP)
		swung += 1 if figure.gait.is_swinging(0) else 0
	check(swung > 5 and swung < 60, "his legs run while he stands: %d" % swung)


func test_on_something_high_his_feet_stay_on_it_when_his_size_changes() -> void:
	var block := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2, 1.1, 2)
	shape.shape = box
	block.add_child(shape)
	block.collision_layer = Layers.WORLD
	add_child(block)
	block.global_position = FLOOR + Vector3(0, 0.55, 0)
	await steps(2)
	var figure := _made(Outfit.for_slot(0))
	var top := FLOOR + Vector3(0, 1.1, 0)
	_go(figure, 0.5, Vector3.ZERO, top)
	var ankle := figure.bones.rest[FigureBones.FOOT_L].y
	for size: float in [0.8, 0.5, 0.75, 1.0]:
		figure.size = size
		_go(figure, 0.3, Vector3.ZERO, top)
		for side in 2:
			near(_foot(figure, side).y - top.y, ankle * size, "%.2f as big, foot %d" % [size, side], 0.02)
	block.queue_free()


func test_knocked_down_his_own_eyes_see_nothing_of_him() -> void:
	var figure := _made(Outfit.for_slot(0))
	figure.set_own(true)
	_go(figure, 0.3)
	figure.fall(Vector3(1, 2, 0))
	_go(figure, 0.2)
	for part: MeshInstance3D in _shown(figure):
		eq(part.layers, PlayerLook.OWN_LAYER, "%s while he tumbles" % part.name)
	figure.get_up()
	_go(figure, 1.0)
	var seen := _shown(figure).filter(func(part: MeshInstance3D) -> bool: return part.layers == 1)
	check(seen.size() >= 3, "his arms and clothes are back: %d" % seen.size())


func test_held_by_a_friend_he_hangs_where_the_player_is() -> void:
	var figure := _made(Outfit.for_slot(0))
	_go(figure, 0.2)
	figure.fall(Vector3.ZERO)
	figure.held = true
	for i in 240:
		await steps(1)
		figure.pose(FLOOR + Vector3(0, 0.9, 0), 0.0, Vector3.ZERO, STEP)
	var chest := figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.CHEST).origin
	check(chest.distance_to(FLOOR + Vector3(0, 0.9, 0)) < 0.2, "his chest is %.2f m from there" % chest.distance_to(FLOOR + Vector3(0, 0.9, 0)))


func test_leaning_his_feet_stay() -> void:
	var figure := _made(Outfit.for_slot(0))
	_go(figure, 0.5)
	var foot := _foot(figure, 0)
	var head := figure.eyes().origin
	figure.lean = Vector2(0.4, 0.2)
	_go(figure, 0.5)
	check(foot.distance_to(_foot(figure, 0)) < 0.02, "his foot stays")
	check(figure.eyes().origin.x - head.x > 0.2, "his head goes to his right")
	check(figure.eyes().origin.z - head.z < -0.05, "and forward")


func test_knocked_down_he_comes_to_rest_and_gets_up() -> void:
	var figures := _all()
	for f in figures.size():
		_go(figures[f], 0.1, Vector3.ZERO, FLOOR + Vector3(0, 0, (f + 1) * 3.0))
		figures[f].fall(Vector3(2, 3, 1))
		check(figures[f].is_limp(), "%s is limp" % _name(figures[f]))
		check(figures[f].flop.awake() <= KNOCKED_DOWN_AT_MOST, "%s: %d bodies" % [_name(figures[f]), figures[f].flop.awake()])
	for i in 120 * 8:
		await steps(1)
		for f in figures.size():
			figures[f].pose(FLOOR + Vector3(0, 0, (f + 1) * 3.0), 0.0, Vector3.ZERO, STEP)
	for f in figures.size():
		var figure := figures[f]
		_sound_body(figure, "lying")
		eq(figure.flop.awake(), 0, "%s: bodies still awake after 8 seconds" % _name(figure))
		var chest := figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.CHEST).origin
		check(chest.y > 0.0 and chest.y < 0.7, "%s lies on the ground: %.2f" % [_name(figure), chest.y])
		figure.get_up()
		_go(figure, 1.0, Vector3.ZERO, FLOOR + Vector3(0, 0, (f + 1) * 3.0))
		check(figure.flop == null, "%s is on his feet" % _name(figure))



func test_he_looks_as_tired_as_he_is() -> void:
	for top: WearDef in Outfit.choices(WearDef.Place.TOP):
		var guy := _made(Outfit.for_slot(0).with(top.id))
		for tired: float in [0.0, 0.35, 0.7, 0.95, 0.5, 0.0]:
			guy.tired = tired
			var stage := int(tired >= 0.3) + int(tired >= 0.6) + int(tired >= 0.9)
			for other in 4:
				var end := "_%d" % other if other > 0 else ""
				var said := "%s, tired %.2f: stage %d" % [top.id, tired, other]
				check(guy.shows(StringName("Head" + end)) == (other == stage), said + " of his head")
				check(guy.shows(StringName(String(top.mesh) + end)) == (other == stage), said + " of his top")
				if other > 0:
					check(guy.shows(StringName("Sweat" + end)) == (other <= stage), said + " of his sweat, which adds up")
				if other != 1:
					check(guy.shows(StringName("Face" + end)) == (other == stage or other == 0 and stage == 1), said + " of his face")
		guy.queue_free()
