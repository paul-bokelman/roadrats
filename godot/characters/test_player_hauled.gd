extends ThingsSuite
## Player.pull() with real hands: a friend who floats, who is out, and who is small.


func _give(other: Player, whom: Player) -> void:
	Net.tell_all(Hands.of(other), &"has_friend", [whom])


## How far my right hand is from what it holds of him, and he from where he is drawn.
func _gaps(other: Player) -> Vector2:
	var grip := hands.haul.grip(me.shown_transform().origin + Vector3.UP * me.eye_height())
	var palm := HandsMotion.figure_of(me).palm(Figure.Hand.RIGHT).origin
	var body := HandsMotion.figure_of(other).bones
	var hips := body.skeleton.global_transform * body.pose_of(FigureBones.PELVIS).origin
	var off := hips - other.shown_transform().origin
	return Vector2(maxf(0.0, palm.distance_to(grip) - hands.haul.apart()), Vector2(off.x, off.z).length())


func _wide(at: Vector3, from: Vector3) -> float:
	return Vector2(at.x - from.x, at.z - from.z).length()


func test_one_or_two_hold_him_on_the_moving_truck() -> void:
	for holders in [1, 2]:
		lab.track.place(300.0, 20.0)
		lab.track.truck.handbrake_on = false
		var driver := lab.track.drive(300.0)
		var deck := truck.deck_height
		me.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, deck + 0.01, -1.6)))
		me.yaw = PI
		var other := friend(YARD, 0.0)
		other.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0, deck + 0.01, -0.7)))
		await seconds(0.3)
		_give(me, other)
		wants.reach_held = true
		var third: Player = null
		if holders == 2:
			third = friend(YARD + Vector3(2, 0, 0))
			third.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.6, deck + 0.01, 0.1)))
			third.local.input.script_intent.reach_held = true
			await steps(3)
			_give(third, other)
		other.lift(1.6, 6.0)
		var most := 0.0
		for i in 45:
			await steps(12)
			most = maxf(most, _wide(other.global_position, me.global_position))
		print("    held by %d at %.0f m/s: at most %.2f m away, %.2f m over the planks" % [holders, truck.forward_speed(), most, (truck.global_transform.affine_inverse() * other.global_position).y - deck])
		check(hands.haul.friend == other and most < 1.8, "%d hold him" % holders)
		wants.reach_held = false
		await seconds(0.3)
		driver.queue_free()
		other.queue_free()
		if third != null:
			third.queue_free()
		await steps(3)


func test_a_limp_friend_is_dragged_and_thrown_aboard() -> void:
	lab.track.place(35.0)
	truck.handbrake_on = true
	if lab.track.trailer != null:                # (out of the way of the tailgate)
		lab.track.trailer.coupling.use(me)
		lab.track.trailer.put_at(Transform3D(Basis.IDENTITY, Vector3(-40, 1, 0)))
	await seconds(0.3)
	var front := truck.global_transform
	stand(me, front * Vector3(0, 0.05, -8.5))
	var other := friend(front * Vector3(0, 0.05, -9.5))
	await seconds(0.3)
	other.knock_down(8.0, front.basis * Vector3(0.5, 1.0, -1.5))
	await seconds(1.5)
	look_at_it(me, other.global_position + Vector3.UP * 0.2)
	wants.reach_held = true
	await seconds(0.25)
	check(hands.haul.friend == other, "I have him")
	var held := await _worst(other, 1.5)
	var turn := front.basis.get_euler().y + PI
	for i in 60:
		me.yaw = lerp_angle(me.yaw, turn, 0.05)
		await steps(1)
	me.yaw = turn
	me.pitch = 0.7
	wants.move = Vector2(0, -1)
	var dragged := await _worst(other, 1.4)
	wants.move = Vector2.ZERO
	print("    limp, held still: hand %.2f m from him, hips %.2f from his place; dragged: %.2f, %.2f" % [held.x, held.y, dragged.x, dragged.y])
	check(held.x < 0.1 and dragged.x < 0.15, "my hand is on him")
	check(hands.haul.friend == other, "I still have him")
	await press("throw", 0.5)
	await seconds(2.0)
	var at := front.affine_inverse() * other.global_position
	print("    thrown from %.1f m behind it he lies at " % (-4.0 - (front.affine_inverse() * me.global_position).z), at)
	check(other.ride == truck and at.y > truck.deck_height - 0.1, "he lies on the deck")


func _worst(other: Player, time: float) -> Vector2:
	var worst := Vector2.ZERO
	await seconds(0.4)
	var before := _gaps(other)
	while time > 0.4 and hands.haul.friend != null:
		await steps(12)
		time -= 0.1
		var now := _gaps(other)                      # (off him at two looks in a row, 0.1 s apart: for one, his hands may be
		worst = worst.max(Vector2(minf(now.x, before.x), now.y))     # changing their hold to another part of him, HandsHaul.grip)
		before = now
	return worst


func test_a_small_friend_is_carried() -> void:
	var other := friend(YARD + Vector3(0, 0, -0.9), PI)
	await seconds(0.2)
	other.set_size(0.5, 0.2)
	await seconds(0.6)
	check(other.can_be_carried(), "small enough")
	look_at_it(me, other.eyes() + Vector3.DOWN * 0.2)
	wants.reach_held = true
	await seconds(1.0)
	check(hands.haul.friend == other, "I have him")
	print("    small: his feet %.2f m up" % (other.global_position.y - me.global_position.y))
	check(other.global_position.y > me.global_position.y + 0.4, "off the ground")
	var from := me.global_position
	me.yaw = PI * 0.5
	wants.move = Vector2(0, -1)
	await seconds(1.5)
	wants.move = Vector2.ZERO
	print("    carried %.2f m, he is %.2f m from me" % [_wide(me.global_position, from), _wide(other.global_position, me.global_position)])
	check(_wide(other.global_position, me.global_position) < 1.2, "and comes along")


## (Below its wall he cannot see him: there a friend jumps and gets up by himself.)
func test_from_the_deck_he_pulls_up_a_friend_who_stands_below() -> void:
	lab.track.place(35.0)
	truck.handbrake_on = true
	if lab.track.trailer != null:                # (out of the way of the tailgate)
		lab.track.trailer.coupling.use(me)
		lab.track.trailer.put_at(Transform3D(Basis.IDENTITY, Vector3(-40, 1, 0)))
	await seconds(0.3)
	var deck := truck.deck_height
	for spot: Array in [["the opening in its wall", Vector3(0.9, deck, -0.9), Vector3(2.1, 0.05, -0.9)], ["its tailgate", Vector3(0.0, deck, -3.8), Vector3(0.0, 0.05, -5.0)]]:
		me.put_on(truck, Transform3D(Basis.IDENTITY, spot[1] as Vector3 + Vector3.UP * 0.01))
		var other := friend(truck.global_transform * (spot[2] as Vector3))
		await seconds(0.4)
		look_at_it(me, other.eyes())
		wants.reach_held = true
		await seconds(0.3)
		check(hands.haul.friend == other, "at %s I have his hand" % spot[0])
		wants.move = Vector2(0, 1)                   # (and step back)
		var up := await until(func() -> bool: return other.ride == truck and other.on_floor and other.in_frame().origin.y > deck - 0.1, 3.0)
		wants.move = Vector2.ZERO
		wants.reach_held = false
		print("    pulled up at %s: he is at %s" % [spot[0], (truck.global_transform.affine_inverse() * other.global_position).snappedf(0.01)])
		check(up, "and he stands on the deck")
		await seconds(0.3)
		other.become_ghost()
		await seconds(0.2)
