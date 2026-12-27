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


func test_unstrapped_it_slides_about_on_a_rough_road() -> void:
	run.undo_strap()
	run.undo_strap()
	check(not cage.is_held(), "loose")
	await seconds(0.5)
	near(cage.in_frame().origin.distance_to(cage.stands().origin), 0.0, "standing still it stays", 0.05)
	yard.track.place(940.0, 18.0)
	yard.track.drive(940.0)
	yard.make_hungry(0.72)
	var slid := await until(func() -> bool: return cage.ride == null or cage.in_frame().origin.distance_to(cage.stands().origin) > 0.35, 45.0)
	check(slid, "over bumps and round bends it goes: %s" % cage.in_frame().origin)
	await until(func() -> bool: return cage.ride == null, 60.0)
	print("[measured] unstrapped, it %s" % ("fell off" if cage.ride == null else "slid to %s" % cage.in_frame().origin))


func test_unstrapped_a_hard_stop_throws_it_onto_the_truck() -> void:
	run.undo_strap()
	run.undo_strap()
	yard.track.place(1300.0, 18.0)
	var driver := yard.track.drive(1300.0)
	driver.top = 18.0
	await seconds(1.5)
	eq(cage.ride, trailer, "driving straight on it stays")
	driver.stop_at = driver.gone
	check(await until(func() -> bool: return cage.ride == truck, 6.0), "over the hitch, onto the truck's back")
	check(tiger.inside, "with the tiger in it")
	await seconds(1.5)
	eq(run.tiger.cage, RunTiger.Cage.ABOARD, "for the rules it is still with them")
	check(cage.can_heave(), "it can be heaved back")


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
