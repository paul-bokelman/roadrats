extends TrackSuite
## The statue on the trailer: it stands, tips, breaks and is heaved back up.

var statue: Statue
var cargo: Cargo
var things: Things


func _tows() -> bool:
	return true


func _ready() -> void:
	super()
	box_away()
	things = Things.new()
	things.name = "Things"
	track.add_child(things)
	statue = (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	track.add_child(statue)
	cargo = Cargo.new()
	track.add_child(cargo)
	cargo.setup(null, statue, trailer)
	cargo.place_roped(0)


## Metres a second squared, to its left, for so long: what a bend does to it.
func _lean_on(push: float, time: float) -> void:
	for i in roundi(time * 120.0):
		statue.solid.apply_central_force(Vector3(push * statue.def.mass, 0.0, 0.0))
		await steps(1)


func test_it_stands_still_and_sleeps() -> void:
	await seconds(2.5)
	check(statue.stands() and statue.ride == trailer, "it stands on the trailer")
	check(statue.is_resting(), "asleep")
	near(statue.in_frame().origin.distance_to(statue.place_on(trailer).origin), 0.0, "in its place", 0.03)
	check(not statue.can_heave(), "nothing to heave")


func test_a_gentle_bend_leaves_it_standing_and_a_hard_one_tips_it_off() -> void:
	await seconds(0.5)
	await _lean_on(2.5, 2.0)
	await seconds(1.0)
	check(statue.stands() and statue.ride == trailer, "a gentle bend: it stands")
	await _lean_on(6.5, 1.2)
	await seconds(3.0)
	check(not statue.stands(), "a hard one: it is over")
	check(statue.ride == null, "and off the trailer: %s" % statue.in_frame().origin)
	check(cargo.aboard == false, "the cargo knows")


func test_a_hard_blow_snaps_off_the_arm_it_meets() -> void:
	await seconds(0.5)
	Hits.strike(statue, trailer.global_basis * Vector3(60.0, 0.0, 0.0), me)
	check(statue.is_whole(), "a punch is nothing to marble")
	Hits.strike(statue, trailer.global_basis * Vector3(300.0, 0.0, 0.0), me)
	await steps(4)
	eq(statue.pieces_off, [&"statue_arm_point"] as Array[StringName], "the arm on that side")
	check((statue.solid.get_node("SolidArmPoint") as CollisionShape3D).disabled, "nothing solid is left of it")
	var lies := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == &"statue_arm_point")
	eq(lies.size(), 1, "and it lies there as a thing")


func test_a_fall_from_the_trailer_breaks_it() -> void:
	await seconds(0.5)
	await _lean_on(7.0, 1.2)
	await seconds(4.0)
	print("    fell off the trailer: %s came off" % [statue.pieces_off])
	check(not statue.is_whole(), "something came off")
	check(statue.pieces_off.size() < 3, "but not everything at once")


func test_one_alone_heaves_it_back_up() -> void:
	statue.put_at((trailer.global_transform * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(2.4, 0.45, -0.6))).orthonormalized())
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(2.6, 0.05, -2.0)))
	await seconds(1.5)
	check(statue.can_heave() and not statue.stands(), "it lies beside the trailer")
	var off := statue.pieces_off.size()
	check(statue.heave(me), "he heaves")
	check(await until(func() -> bool: return statue.ride == trailer and statue.stands() and not statue.can_heave(), 8.0), "and it stands on the trailer again")
	await seconds(1.5)
	near(statue.in_frame().origin.distance_to(statue.place_on(trailer).origin), 0.0, "in its place", 0.05)
	eq(statue.pieces_off.size(), off, "nothing broke on the way")


func test_pieces_on_the_rig_are_counted() -> void:
	things.put_out(&"statue_head", Transform3D(Basis.IDENTITY, Vector3(0.6, trailer.deck_height + 0.05, 1.0)), Vector3.ZERO, trailer)
	things.put_out(&"statue_arm_hip", Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.3, 0.0)))
	await seconds(1.0)
	eq(cargo.pieces_on_rig(), [&"statue_head"] as Array[StringName], "only what lies on it")
