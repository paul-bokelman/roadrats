extends TrackSuite
## The six guys, each through everything a Figure can be told; and one in a player's place, on the truck.

const STEP := 1.0 / 120.0
const FLOOR := Vector3(4, 0, 40)
const KNOCKED_DOWN_AT_MOST := 12    ## bodies


func _guys() -> Array[GuyDef]:
	var out: Array[GuyDef] = []
	for each: Def in Content.all(&"guy"):
		out.append(each as GuyDef)
	return out


func _made(guy: GuyDef) -> Figure:
	var figure := Figure.create(guy)
	add_child(figure)
	return figure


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
			check(false, "%s, %s: bone %d is broken" % [figure.guy.id, doing, bone])
			return


func test_there_are_six_and_each_is_whole() -> void:
	eq(_guys().size(), 6, "guys")
	var odd: Array[int] = []
	for guy: GuyDef in _guys():
		check(not odd.has(guy.oddity), "%s has an odd thing of his own" % guy.id)
		odd.append(guy.oddity)
		var figure := _made(guy)
		for named: StringName in FigureBones.NAMES:
			check(figure.bones.skeleton.find_bone(named) >= 0, "%s has a %s" % [guy.id, named])
		check(figure.bones.skeleton.get_bone_count() > FigureBones.NAMES.size(), "%s: and what is odd about him" % guy.id)
		var triangles := 0
		for part: Node in figure.find_children("*", "MeshInstance3D", true, false):
			if not String(part.name).begins_with("Lap"):
				for surface in (part as MeshInstance3D).mesh.get_surface_count():
					triangles += (part as MeshInstance3D).mesh.surface_get_array_index_len(surface) / 3
		check(triangles > 8000 and triangles < 12000, "%s: %d triangles" % [guy.id, triangles])


func test_every_one_of_them_does_everything() -> void:
	for guy: GuyDef in _guys():
		var figure := _made(guy)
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
				check(figure.palm(Figure.Hand.LEFT).origin.distance_to(figure.palm(Figure.Hand.RIGHT).origin) < 0.6, "%s: hands under it" % guy.id)
				figure.let_go(),
			"holding out": func() -> void:
				figure.hold_out(Figure.Hand.RIGHT)
				_go(figure, 0.5)
				check((figure.global_transform.affine_inverse() * figure.palm(Figure.Hand.RIGHT).origin).z < -guy.belly, "%s: his hand is in front of him" % guy.id)
				figure.let_go(Figure.Hand.RIGHT),
		}
		for doing: String in does:
			does[doing].call()
			_sound_body(figure, doing)


func test_a_foot_on_the_ground_stays_where_it_stands() -> void:
	for guy: GuyDef in _guys():
		var figure := _made(guy)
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
		check(stood > 20, "%s stands on it for a while" % guy.id)
		check(slid < 0.006, "%s: his foot slides %.4f m in a step" % [guy.id, slid])


func test_a_hand_goes_where_it_is_put() -> void:
	for guy: GuyDef in _guys():
		var figure := _made(guy)
		_go(figure, 0.2)
		var shoulder := guy.eye_height * 0.7
		for side: Figure.Hand in [Figure.Hand.LEFT, Figure.Hand.RIGHT]:
			var out := -1.0 if side == Figure.Hand.LEFT else 1.0
			var wanted := Transform3D(Basis.looking_at(Vector3(-out * 0.2, 0.2, -1)), FLOOR + Vector3(out * 0.2, shoulder, -guy.belly - 0.15))
			for i in 60:
				figure.reach(side, wanted)
				figure.close_hand(side, 1.0)
				_go(figure, STEP)
			var got := figure.palm(side)
			near(got.origin.distance_to(wanted.origin), 0.0, "%s, hand %d" % [guy.id, side], 0.02)
			check(got.basis.z.angle_to(wanted.basis.z) < 0.1, "%s: turned as it was asked" % guy.id)


func test_his_own_eyes_do_not_see_his_head() -> void:
	for guy: GuyDef in _guys():
		var figure := _made(guy)
		figure.set_own(true)
		var hidden := 0
		for part: Node in figure.find_children("Head*", "MeshInstance3D", true, false):
			hidden += 1 if (part as MeshInstance3D).layers == PlayerLook.OWN_LAYER else 0
		eq(hidden, 1, "%s: heads hidden" % guy.id)


func test_knocked_down_he_comes_to_rest_and_gets_up() -> void:
	var figures: Array[Figure] = []
	for guy: GuyDef in _guys():
		figures.append(_made(guy))
		_go(figures[-1], 0.1, Vector3.ZERO, FLOOR + Vector3(0, 0, figures.size() * 3.0))
		figures[-1].fall(Vector3(2, 3, 1))
		check(figures[-1].is_limp(), "%s is limp" % guy.id)
		check(figures[-1].flop.awake() <= KNOCKED_DOWN_AT_MOST, "%s: %d bodies" % [guy.id, figures[-1].flop.awake()])
	for i in 120 * 8:
		await steps(1)
		for f in figures.size():
			figures[f].pose(FLOOR + Vector3(0, 0, (f + 1) * 3.0), 0.0, Vector3.ZERO, STEP)
	for f in figures.size():
		var figure := figures[f]
		_sound_body(figure, "lying")
		eq(figure.flop.awake(), 0, "%s: bodies still awake after 8 seconds" % figure.guy.id)
		var chest := figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.CHEST).origin
		check(chest.y > 0.0 and chest.y < 0.7, "%s lies on the ground: %.2f" % [figure.guy.id, chest.y])
		figure.get_up()
		_go(figure, 1.0, Vector3.ZERO, FLOOR + Vector3(0, 0, (f + 1) * 3.0))
		check(figure.flop == null, "%s is on his feet" % figure.guy.id)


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
