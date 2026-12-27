extends TrackSuite
## One of the guys in a player's place, on the truck.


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
