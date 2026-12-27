extends TigerSuite
## The cage on the trailer: held by its straps, loose without them, its door and its hatch.


func test_strapped_down_it_stays_whatever_the_trailer_does() -> void:
	yard.track.place(940.0, 18.0)
	yard.track.drive(940.0)
	await seconds(12.0)
	check(cage.is_held(), "both straps hold")
	near(cage.in_frame().origin.distance_to(cage.stands().origin), 0.0, "in its place", 0.001)


func test_a_strap_goes_by_hand_and_comes_back() -> void:
	cage.handled.emit(&"strap", me)
	eq(run.tiger.straps, 1, "one undone")
	check(cage.is_held(), "the other still holds")
	cage.handled.emit(&"strap", me)
	eq(run.tiger.straps, 2, "done up again")


func test_unstrapped_it_stays_while_all_is_still() -> void:
	run.undo_strap()
	run.undo_strap()
	check(not cage.is_held(), "loose")
	await seconds(1.5)
	near(cage.in_frame().origin.distance_to(cage.stands().origin), 0.0, "standing still it stays", 0.05)


func test_unstrapped_it_creeps_off_the_back_on_the_climb() -> void:
	var trial := await _on_the_climb(0)
	await seconds(3.0)
	check(trial.cage.ride == trial.trailer, "after three seconds it is still there, to shout about")
	near(trial.slid(), 0.55, "and has crept back", 0.35)
	check(await until(func() -> bool: return trial.cage.ride == null, 7.0), "then it is off")
	check(trial.trailer.to_local(trial.cage.global_position).z < -1.5, "over the open back")


func test_on_one_strap_it_shifts_and_stays() -> void:
	var trial := await _on_the_climb(1)
	var most := 0.0
	for i in 120 * 14:
		await get_tree().physics_frame
		most = maxf(most, trial.cage.in_frame().origin.distance_to(trial.cage.stands().origin))
	near(most, 0.12, "it shifts as far as the strap gives", 0.06)
	check(trial.cage.ride == trial.trailer, "and stays aboard")


## The real road and rig, driving up it.
func _on_the_climb(straps: int) -> RoadTrial:
	yard.queue_free()
	await get_tree().physics_frame
	var trial := RoadTrial.new()
	trial.straps = straps
	add_child(trial)
	return trial


func test_unstrapped_a_hard_stop_slams_it_open() -> void:
	run.undo_strap()
	run.undo_strap()
	yard.track.place(1300.0, 18.0)
	var driver := yard.track.drive(1300.0)
	driver.top = 18.0
	await seconds(1.5)
	check(not cage.door_open and not cage.can_heave(), "driving straight on it stays")
	driver.stop_at = driver.gone
	check(await until(func() -> bool: return cage.door_open, 6.0), "it slides against the truck, and its door flies open")
	await until(func() -> bool: return truck.velocity.length() < 0.1, 6.0)
	check(cage.ride == trailer and run.tiger.cage == RunTiger.Cage.ABOARD, "and it is jammed there, still on the trailer")
	check(cage.heave(), "somebody heaves it back")
	check(await until(func() -> bool: return cage.can_strap() and not cage.solid.freeze, 3.0), "into its place")


func test_unstrapped_a_stop_from_top_speed_lands_it_on_the_truck() -> void:
	run.undo_strap()
	run.undo_strap()
	yard.track.place(1300.0, 24.0)
	var driver := yard.track.drive(1300.0)
	driver.top = 24.0
	await seconds(1.5)
	driver.stop_at = driver.gone
	check(await until(func() -> bool: return cage.ride == truck, 6.0), "over the edge")
	await until(func() -> bool: return truck.velocity.length() < 0.1, 6.0)
	check(cage.ride == truck and cage.door_open, "and there it stays, open")


func test_he_undoes_the_strap_he_looks_at() -> void:
	(cage.belts[0].get_node("Solid/Interactable") as Interactable).use(me)
	check(not cage.belts[0].is_tight() and cage.belts[1].is_tight(), "the first, not the last")
	eq(run.tiger.straps, 1, "the rules count one")
	(cage.belts[1].get_node("Solid/Interactable") as Interactable).use(me)
	check(not cage.is_held(), "and the other")
	(cage.belts[1].get_node("Solid/Interactable") as Interactable).use(me)
	check(cage.belts[1].is_tight() and not cage.belts[0].is_tight(), "that one again")


func test_somebody_shut_in_there_stays_until_the_bolt_is_drawn() -> void:
	tiger.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height, 0.0)))
	tiger.hunts = func(_who: Player) -> bool: return false
	wants.crouch = true
	me.set_crouching(true)
	me.move_to(trailer, cage.in_frame().origin + Vector3(0.0, TigerCage.FLOOR, 0.0), 0.0)
	await seconds(0.3)
	wants.crouch = false
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		wants.move = way
		wants.jump = true
		await seconds(0.7)
		check(cage.holds(me.global_position), "the bars hold him: %s" % (cage.global_transform.affine_inverse() * me.global_position))
	check(me.crouching, "too low to stand in")
	wants.move = Vector2.ZERO
	wants.jump = false
	var to := (cage.get_node("BoltPlace") as Node3D).global_position - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await steps(6)
	check(me.local.reach.usable() != null, "he reaches it from inside")
	wants.use = true
	await steps(4)
	check(not cage.latched, "and draws it")


func test_fallen_off_it_is_heaved_back_up() -> void:
	run.undo_strap()
	run.undo_strap()
	cage.put_at(Transform3D(Basis(Vector3.UP, 0.5), trailer.global_transform * Vector3(2.4, 0.7, -0.5)))
	await seconds(1.5)
	eq(run.tiger.cage, RunTiger.Cage.OFF, "the rules know")
	check(tiger.inside, "with it in there")
	check(cage.can_heave(), "it lies near")
	check(cage.heave(), "up it goes")
	check(await until(func() -> bool: return cage.ride == trailer and not cage.solid.freeze, 4.0), "back on the trailer")
	await seconds(0.3)
	eq(run.tiger.cage, RunTiger.Cage.ABOARD, "the rules know that too")
	check(cage.can_strap(), "a strap reaches")
	cage.handled.emit(&"strap", me)
	check(cage.is_held(), "and holds it")


func test_somebody_can_push_it() -> void:
	run.undo_strap()
	run.undo_strap()
	yard.track.ride(me, 0.0, 0.7, 0.0, trailer)
	wants.move = Vector2(0, -1)                    # (yaw 0: to the back)
	var from := cage.in_frame().origin
	cage.put_on(trailer, Transform3D(Basis.IDENTITY, Vector3(0.0, trailer.deck_height + 0.01, -0.4)))
	from = cage.in_frame().origin
	await seconds(2.5)
	var moved := from.distance_to(cage.in_frame().origin)
	check(moved > 0.15, "it moves: %.2f m" % moved)


func test_door_and_hatch() -> void:
	cage.handled.emit(&"door", me)
	check(cage.door_open == false, "bolted it doesn't open")
	cage.handled.emit(&"bolt", me)
	check(not cage.latched, "unbolted")
	cage.handled.emit(&"door", me)
	check(cage.door_open, "open")
	check(await until(func() -> bool: return cage._door > 0.99, 2.0), "it swings")
	cage.handled.emit(&"door", me)
	check(not cage.door_open, "shut")
	check(not run.tiger.door_open, "for the rules too")
	(cage.get_node("Body/Hatch/Interactable") as Interactable).use(me)
	await steps(2)
	check(cage.hatch_open and (cage.get_node("Body/Hatch") as CollisionShape3D).disabled, "the hatch opens")


func test_somebody_on_the_trailer_can_reach_it() -> void:
	yard.track.ride(me, -0.38, 0.8, 0.0, trailer)
	await steps(5)
	var bolt := cage.get_node("Body/Bolt/Interactable") as Interactable
	var to := (cage.get_node("BoltPlace") as Node3D).global_position - me.eyes()
	me.yaw = atan2(-to.x, -to.z)
	me.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await steps(4)
	eq(me.local.reach.usable(), bolt, "he looks at the bolt")
	wants.use = true
	await steps(4)
	check(not cage.latched, "and draws it")


func test_a_friend_who_is_out_goes_in_at_the_door() -> void:
	tiger.put_on(truck, Transform3D(Basis.IDENTITY, Vector3(0.0, truck.deck_height, 0.0)))
	tiger.hunts = func(_who: Player) -> bool: return false
	run.set_latch(false)
	run.open_door()
	var other := Player.create(1)
	other.name = "Friend"
	add_child(other)
	Hands.give(other)
	other.local.input.script_intent = PlayerIntent.new()
	var at := cage.in_frame().origin
	other.move_to(trailer, at + Vector3(0.0, 0.05, 1.9), 0.0)
	me.move_to(trailer, at + Vector3(0.0, 0.05, 2.7), 0.0)
	await seconds(0.4)
	other.knock_down(8.0)
	await seconds(0.3)
	var hands := Hands.of(me)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	wants.move = Vector2.UP
	await seconds(2.0)
	wants.move = Vector2.ZERO
	wants.reach_held = false
	await seconds(0.5)
	check(cage.holds(other.global_position), "he lies in the cage: %s" % (cage.global_transform.affine_inverse() * other.global_position))


func test_thrown_from_right_behind_the_trailer_he_lands_on_it() -> void:
	tiger.hunts = func(_who: Player) -> bool: return false
	var other := Player.create(1)
	other.name = "Friend"
	add_child(other)
	Hands.give(other)
	other.local.input.script_intent = PlayerIntent.new()
	for pitch: float in [-0.3, 0.0, 0.35]:
		me.put_at(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, -4.0)))
		me.yaw = PI
		me.pitch = pitch
		other.put_at(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, -3.2)))
		await seconds(0.3)
		other.knock_down(8.0)
		await seconds(0.3)
		Net.tell_all(Hands.of(me), &"has_friend", [other])
		wants.reach_held = true
		wants.move = Vector2.UP
		await seconds(2.0)
		wants.punch_held = true
		await seconds(0.8)
		wants.move = Vector2.ZERO
		wants.punch_held = false
		wants.reach_held = false
		await seconds(1.5)
		var at := trailer.global_transform.affine_inverse() * other.global_position
		check(other.ride == trailer and at.y > trailer.deck_height - 0.05, "thrown at %.2f he lies on the trailer: %s" % [pitch, at])
		other.change_to(null)
