extends TrackSuite
## What others do to a player: dead and a ghost, another size, floating, put somewhere, his controls bent.

const FULL := 1.6                    ## metres


class Bent extends PlayerModifier:
	func steer(intent: PlayerIntent, _delta: float) -> void:
		intent.move = Vector2(0, -1)
		intent.pace = 0.5

	func aim(turned: Vector2, _delta: float) -> Vector2:
		return turned * 2.0

	func see(sight: Sight, _delta: float) -> void:
		sight.offset.x += 0.5
		sight.scale *= 1.1


func _floor(at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at)


# --- A ghost -----------------------------------------------------------------------------------------------------------------

func test_a_ghost_goes_with_the_truck_and_comes_back() -> void:
	box_away()
	track.drive()
	track.ride(me, 0.5, -2.0)
	await seconds(3.0)
	me.become_ghost()
	await seconds(4.0)
	check(me.ghost and not me.can_act() and me not in Player.everyone and not me.look.visible, "no body")
	check(truck.forward_speed() > 10.0, "it drives on: %.1f" % truck.forward_speed())
	var off := me.global_position - truck.global_position
	check(off.length() < 9.0 and off.y > 2.0, "he hangs about it: %s" % off)
	check((me.get_node("Body/Shape") as CollisionShape3D).disabled, "nothing touches him")
	var was := me.in_frame().origin
	wants.move = Vector2(1, 0)
	await seconds(0.8)
	wants.move = Vector2.ZERO
	check(me.in_frame().origin.distance_to(was) > 1.0, "he drifts about")
	me.knock_down(1.0)
	check(not me.down, "nobody knocks him over")
	me.come_back(truck, Vector3(0, truck.deck_height + 0.05, -2.0), PI)
	await seconds(0.5)
	check(not me.ghost and me.look.visible and me in Player.everyone and me.can_act(), "a body again")
	check(me.ride == truck and me.on_floor, "on the planks")
	near(on_deck().z, -2.0, "where he was put", 0.1)


func test_a_dead_driver_leaves_his_seat() -> void:
	truck.seats.sit(0, me)
	await seconds(0.2)
	me.become_ghost()
	await seconds(0.2)
	check(me.seat == null and truck.seats.driver() == null and me.ghost, "the wheel is free")


# --- Size ----------------------------------------------------------------------------------------------------------------------

func test_he_shrinks_and_grows() -> void:
	me.put_at(_floor(Vector3(4, 0.05, 40)))
	await seconds(0.2)
	me.set_size(0.5)
	await seconds(1.3)
	near(me.size, 0.5, "half", 0.001)
	near(me.eye_height(), 0.5675, "his eyes", 0.001)
	near(me.body_height(), FULL * 0.5, "his body", 0.001)
	wants.move = Vector2(0, -1)
	await seconds(0.7)
	near(_flat(), Player.TUNING.walk_speed * sqrt(0.5), "his pace", 0.1)
	wants.move = Vector2.ZERO
	me.set_size(1.0)
	await seconds(1.3)
	near(me.body_height(), FULL, "and back", 0.001)
	check(me.on_floor and absf(me.global_position.y) < 0.1, "on the ground")


func _flat() -> float:
	return Vector2(me.velocity.x, me.velocity.z).length()


func test_he_is_small_on_the_moving_truck_and_in_the_cab() -> void:
	box_away()
	track.drive()
	track.ride(me, 0.4, -2.0)
	me.set_size(0.5)
	await seconds(3.0)
	check(me.ride == truck and me.on_floor and is_equal_approx(me.size, 0.5), "he rides, half as big")
	near(on_deck().z, -2.0, "and stays where he is", 0.1)
	truck.seats.sit(1, me)
	near(me.eye_height(), 0.42 + 0.7 * 0.5, "he sits on the same cushion", 0.01)
	me.set_size(1.0)
	await seconds(1.2)
	near(me.eye_height(), 1.12, "and grows there", 0.01)


func _wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.collision_layer = Layers.WORLD
	body.add_child(shape)
	body.position = at
	track.add_child(body)


func test_he_grows_only_where_there_is_room() -> void:
	me.set_size(0.5, 0.1)
	await seconds(0.3)
	_wall(Vector3(30, 0.95, 40), Vector3(1.6, 0.2, 1.6))              # (a table, 0.85 high)
	await steps(2)
	me.put_at(_floor(Vector3(30, 0.02, 40)))
	await seconds(0.2)
	me.set_size(1.0)
	await seconds(1.8)
	near(me.size, 1.0, "he is as big as ever", 0.001)
	var off := me.global_position - Vector3(30, 0, 40)
	check(maxf(absf(off.x), absf(off.z)) > 0.9, "beside it: %s" % off)


func test_he_stays_small_where_he_is_shut_in() -> void:
	me.set_size(0.5, 0.1)
	await seconds(0.3)
	var at := Vector3(30, 0, 40)
	_wall(at + Vector3(0, 0.95, 0), Vector3(1.2, 0.2, 1.2))
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		_wall(at + side * 0.55 + Vector3.UP * 0.5, Vector3(0.1, 1.0, 1.2) if side.x != 0.0 else Vector3(1.2, 1.0, 0.1))
	await steps(2)
	me.put_at(_floor(at + Vector3.UP * 0.02))
	me.set_size(1.0)
	await seconds(2.0)
	check(me.size < 0.95 and me.global_position.distance_to(at) < 0.4, "shut in, %.2f of his size" % me.size)
	for child: Node in track.get_children():
		if child is StaticBody3D and child.get_child_count() == 1 and (child as Node3D).position.distance_to(at) < 1.5:
			child.queue_free()
	await seconds(1.5)
	near(me.size, 1.0, "free, he grows", 0.001)


# --- Floating --------------------------------------------------------------------------------------------------------------------

func test_he_floats_up_and_the_truck_leaves_him() -> void:
	box_away()
	track.drive()
	track.ride(me, 0.0, -1.6)
	await seconds(6.0)
	var fast := truck.forward_speed()
	me.lift(0.9, 7.0)
	await seconds(0.7)
	check(me.floating and me.ride == truck and not me.on_floor, "off the planks, with the truck")
	var before := me.true_velocity().length()
	check(before > fast * 0.7, "still as fast: %.1f of %.1f" % [before, fast])
	await seconds(5.0)
	var behind := me.global_position.distance_to(truck.global_position)
	print("    floating off at %.1f m/s: after 5.7 s he is %.1f m up and %.0f m from it, at %.1f m/s" % [fast, me.global_position.y, behind, me.true_velocity().length()])
	check(me.ride == null and behind > 20.0, "it drove out from under him")
	check(me.global_position.y > 4.0, "he is up there")
	check(await until(func() -> bool: return not me.floating, 3.0), "it is over")
	check(await until(func() -> bool: return me.down, 4.0), "he comes down hard")
	var lies := 0.0
	while me.down and lies < 9.0:
		await steps(12)
		lies += 0.1
	print("    and lies there for %.1f s" % lies)
	check(lies > 1.5, "for a while")


func test_he_can_be_pulled_down_while_he_floats() -> void:
	me.put_at(_floor(Vector3(4, 0.05, 40)))
	await seconds(0.2)
	me.lift(0.8, 20.0)
	await seconds(2.0)
	var high := me.global_position.y
	check(high > 1.0, "up: %.2f" % high)
	for i in 180:
		me.pull(Vector3.DOWN * 6.0 / 120.0)
		await steps(1)
	check(me.global_position.y < 0.2, "a friend holds him down: %.2f" % me.global_position.y)
	await seconds(2.0)
	check(me.global_position.y > 0.6, "let go, he rises again: %.2f" % me.global_position.y)
	me.lift(0.0, 0.0)
	await seconds(1.0)
	check(not me.floating and me.on_floor, "and it can be ended")


# --- Put somewhere, bent, looking over -------------------------------------------------------------------------------------------------

func test_he_is_put_anywhere_at_once() -> void:
	box_away()
	track.drive()
	truck.seats.sit(1, me)
	await seconds(3.0)
	me.move_to(truck, Vector3(0.3, truck.deck_height + 0.05, -2.0), 1.0)
	await seconds(0.3)
	check(me.seat == null and truck.seats.passenger() == null, "out of his seat")
	check(me.ride == truck and me.on_floor and absf(on_deck().z + 2.0) < 0.1, "on the planks")
	near(me.yaw, 1.0, "turned", 0.01)
	me.move_to(null, Vector3(8, 0.05, 30))
	await seconds(0.2)
	check(me.ride == null and me.on_floor and me.global_position.distance_to(Vector3(8, 0, 30)) < 0.2, "and in the world")
	for spot: Vector3 in [Vector3(0, 1.3, 1.2), (truck.find_child("Driver") as Node3D).position]:
		me.move_to(truck, spot)
		await steps(2)
		check(me.local.sizing.fits(me.mover.global_position, 1.0, true), "never stuck in the cab: %s" % on_deck())
		var from := me.in_frame().origin
		wants.move = Vector2(0, 1)
		me.yaw = PI
		await seconds(0.8)
		wants.move = Vector2.ZERO
		check(me.ride == null or me.in_frame().origin.distance_to(from) > 0.5, "he can walk away")


func test_modifiers_bend_his_controls_and_his_sight() -> void:
	me.put_at(_floor(Vector3(4, 0.05, 40)))
	me.yaw = 0.0
	await seconds(0.2)
	await get_tree().process_frame
	var bent := Bent.new()
	me.local.add_modifier(bent)
	wants.look = Vector2(0.1, 0.0)
	await seconds(1.0)
	near(_flat(), me.tuning.walk_speed * 0.5, "he walks without wanting to, slowly", 0.05)
	near(me.yaw, -0.2, "and turns too far", 0.01)
	var camera := me.local.view
	near((camera.global_position - me.shown_transform().origin).dot(camera.global_basis.x), 0.5, "sees from beside himself", 0.02)
	me.local.remove_modifier(bent)
	await seconds(0.5)
	near(_flat(), 0.0, "over", 0.01)


func test_he_looks_over_a_wall_of_the_truck() -> void:
	_wall(Vector3(30, 0.64, 39.3), Vector3(3, 1.28, 0.11))
	await steps(2)
	me.put_at(_floor(Vector3(30, 0.05, 40)))
	me.yaw = 0.0
	wants.move = Vector2(0, -1)
	await seconds(0.8)
	wants.move = Vector2.ZERO
	check(me.eye_height() > 1.34, "over 1.28 m: %.2f" % me.eye_height())
	me.yaw = PI
	await seconds(0.3)
	near(me.eye_height(), 1.135, "and only there", 0.001)


func test_put_under_a_low_roof_he_crouches_there() -> void:
	var roof := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.1, 2.0)
	shape.shape = box
	roof.collision_layer = Layers.WORLD
	roof.add_child(shape)
	track.add_child(roof)
	roof.global_position = Vector3(8, 1.2, 30)
	await steps(2)
	me.move_to(null, Vector3(8, 0.05, 30))
	await steps(30)
	check(me.crouching, "he crouches")
	check(me.global_position.distance_to(Vector3(8, 0.0, 30)) < 0.15, "where he was put: %s" % me.global_position)
