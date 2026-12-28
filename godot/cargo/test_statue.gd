extends TrackSuite
## The statue on the trailer: it stands, tips, breaks and is heaved back up.

var statue: Statue
var cargo: Cargo
var things: Things


func _tows() -> bool:
	return true


func _ready() -> void:
	things = Things.new()
	things.name = "Things"
	add_child(things)
	super()
	box_away()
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
	await seconds(1.0)
	Hits.strike(statue, trailer.global_basis * Vector3(60.0, 0.0, 0.0), me)
	check(statue.is_whole(), "a punch is nothing to marble")
	Hits.strike(statue, trailer.global_basis * Vector3(300.0, 0.0, 0.0), me)
	await steps(4)
	eq(statue.pieces_off, [&"statue_arm_point"] as Array[StringName], "the arm on that side")
	check((statue.solid.get_node("SolidArmPoint") as CollisionShape3D).disabled, "nothing solid is left of it")
	var lies := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == &"statue_arm_point")
	eq(lies.size(), 1, "and it lies there as a thing")


func test_a_fall_at_a_standstill_cracks_it() -> void:
	var cracks: Array[float] = []
	statue.cracked.connect(func(strength: float) -> void: cracks.append(strength))
	await seconds(0.5)
	await _lean_on(7.0, 1.2)
	await seconds(3.0)
	print("    off the standing trailer: a blow of %.1f m/s, cracks %s, off: %s" % [statue.last_blow, cracks, statue.pieces_off])
	check(statue.ride == null and not cracks.is_empty(), "it fell and cracked: %s" % [cracks])
	check(statue.pieces_off.size() <= 1, "and lost one piece at most, if it landed on it: %s" % [statue.pieces_off])


func test_a_fall_at_speed_snaps_a_piece_off() -> void:
	track.place(300.0, 12.0)
	track.drive(300.0).top = 12.0
	await seconds(1.0)
	await _lean_on(7.0, 1.2)
	check(await until(func() -> bool: return statue.ride == null, 4.0), "it fell off")
	await seconds(1.0)
	print("    fell off at %.1f m/s: %s came off" % [statue.last_blow, statue.pieces_off])
	eq(statue.pieces_off.size(), 1, "one piece came off")
	var lies := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == statue.pieces_off[0])
	check(lies.size() == 1 and (lies[0] as Thing).global_position.distance_to(statue.global_position) < 6.0, "and lies near it")


func test_one_alone_heaves_it_back_up() -> void:
	statue.put_at((trailer.global_transform * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(2.4, 0.45, -0.6))).orthonormalized())
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(2.6, 0.05, -2.0)))
	await seconds(1.5)
	check(statue.can_heave() and not statue.stands(), "it lies beside the trailer")
	var off := statue.pieces_off.size()
	check(statue.heave(me), "he heaves")
	check(await until(func() -> bool: return statue.ride == trailer and statue.stands() and not statue.is_heaved(), 8.0), "and it stands on the trailer again")
	await seconds(1.5)
	near(statue.in_frame().origin.distance_to(statue.place_on(trailer).origin), 0.0, "in its place", 0.05)
	eq(statue.pieces_off.size(), off, "nothing broke on the way")


func test_pieces_on_the_rig_are_counted() -> void:
	things.put_out(&"statue_head", Transform3D(Basis.IDENTITY, Vector3(0.6, trailer.deck_height + 0.05, 1.0)), Vector3.ZERO, trailer)
	things.put_out(&"statue_arm_hip", Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.3, 0.0)))
	await seconds(1.0)
	eq(cargo.pieces_on_rig(), [&"statue_head"] as Array[StringName], "only what lies on it")


func test_one_alone_drags_it_slowly() -> void:
	statue.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.05, 0.0)))
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.05, 1.1)))
	me.yaw = trailer.global_rotation.y
	await seconds(1.0)
	var hands := Hands.of(me)
	var was := statue.global_position
	Net.tell_all(hands, &"has_heavy", [statue])
	wants.reach_held = true
	await seconds(0.3)
	check(hands.heavy.thing == statue, "he has hold of it")
	wants.move = Vector2(0, 1)
	await seconds(4.0)
	var went := statue.global_position.distance_to(was)
	print("    one alone drags it %.2f m in 4 s; his strength is %.2f; it stands: %s; he holds it: %s" % [went, me.strength, statue.stands(), hands.heavy.thing == statue])
	check(went > 0.8 and went < 4.0, "it comes along, slowly: %.2f m" % went)
	check(statue.is_whole(), "and nothing breaks")


## A block of rock beside the trailer, so high, with the statue on its edge; it is shoved over, towards the trailer.
func _over_a_ledge(high: float) -> void:
	var ledge := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.0, 3.0)
	shape.shape = box
	ledge.add_child(shape)
	ledge.collision_layer = Layers.WORLD
	add_child(ledge)
	ledge.global_transform = trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(6.6, high - 1.0, -1.0))
	statue.put_at((trailer.global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(5.95, high + 0.02, -1.0))).orthonormalized())
	await seconds(0.5)
	statue.fly(trailer.global_basis * Vector3(-1.3, 0.0, 0.0), trailer.global_basis * Vector3(0.0, 0.0, 1.2), null)
	await seconds(3.5)


func test_a_ledge_of_two_metres_takes_a_piece_and_a_step_only_cracks_it() -> void:
	var cracks: Array[float] = []
	statue.cracked.connect(func(strength: float) -> void: cracks.append(strength))
	await _over_a_ledge(0.5)
	print("    off a step of 0.5 m: a blow of %.1f m/s, cracks %s, off: %s" % [statue.last_blow, cracks, statue.pieces_off])
	check(not cracks.is_empty() and statue.is_whole(), "a step: it cracks and stays whole")
	cracks.clear()
	await _over_a_ledge(2.0)
	print("    off a ledge of 2 m: a blow of %.1f m/s, cracks %s, off: %s; it lies %.1f m from its place" % [statue.last_blow, cracks, statue.pieces_off, statue.global_position.distance_to(trailer.global_transform * statue.place_on(trailer).origin)])
	check(statue.pieces_off.size() >= 1 and statue.pieces_off.size() <= 2, "a ledge: a piece or two")
	check(statue.heave(me), "and it can be heaved back up from there")
	check(await until(func() -> bool: return statue.ride == trailer and statue.stands() and not statue.is_heaved(), 8.0), "onto the trailer")


func _lies_beside() -> void:
	statue.put_at((trailer.global_transform * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(2.4, 0.45, -0.6))).orthonormalized())


## Seconds until it stands on the trailer again, and what it cost me.
func _heave_with(friends: Array[Player], near: int) -> Vector2:
	_lies_beside()
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(2.6, 0.05, -2.0)))
	for i in friends.size():
		friends[i].put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * (Vector3(3.3, 0.05, 0.6 - i) if i < near else Vector3(30.0 + i, 0.05, 0.0))))
	me.refresh(1.0)
	await seconds(1.0)
	var had := me.strength
	check(statue.heave(me), "they heave")
	var took := 0
	while took < 1200 and not (statue.ride == trailer and statue.stands() and not statue.is_heaved()):
		await steps(1)
		took += 1
	return Vector2(took / 120.0, had - me.strength)


func test_friends_heave_it_up_faster_and_each_pays_less() -> void:
	var friends: Array[Player] = [friend(Vector3(30, 0, 0), 1), friend(Vector3(31, 0, 0), 2)]
	var alone := await _heave_with(friends, 0)
	var two := await _heave_with(friends, 1)
	var three := await _heave_with(friends, 2)
	print("    heaved up: alone %.1f s for %.2f of his strength; two %.1f s for %.2f each; three %.1f s for %.2f each" % [alone.x, alone.y, two.x, two.y, three.x, three.y])
	near(alone.x, 6.0, "alone: six seconds", 0.3)
	near(two.x, 2.5, "two: two and a half", 0.3)
	check(three.x < two.x - 0.3, "three: quicker still")
	check(two.y < alone.y * 0.5 and three.y < two.y, "and each pays far less")


func test_two_carry_it_much_faster_than_one_drags_it() -> void:
	var other := friend(trailer.global_transform * Vector3(4.0, 0.05, -1.1), 1)
	Hands.give(other)
	var his := other.local.input.script_intent
	statue.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.05, 0.0)))
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.05, 1.1)))
	me.yaw = trailer.global_rotation.y
	other.yaw = trailer.global_rotation.y + PI
	await seconds(1.0)
	Net.tell_all(Hands.of(me), &"has_heavy", [statue])
	Net.tell_all(Hands.of(other), &"has_heavy", [statue])
	wants.reach_held = true
	his.reach_held = true
	await seconds(1.0)
	check(Hands.of(me).heavy.is_lifted() and statue.global_position.y > trailer.global_position.y + 0.2, "it hangs between them: %.2f" % statue.global_position.y)
	var was := statue.global_position
	var had := me.strength
	wants.move = Vector2(0, 1)
	his.move = Vector2(0, -1)
	await seconds(4.0)
	var went := statue.global_position.distance_to(was)
	print("    two carry it %.2f m in 4 s for %.2f of his strength each; both hold it: %s; whole: %s" % [went, had - me.strength, statue.holders.size() == 2, statue.is_whole()])
	check(went > 4.0, "far faster than one drags it (about 2 m): %.2f m" % went)
	check(statue.holders.size() == 2 and statue.is_whole(), "and it stays in their hands, whole")
	wants.move = Vector2.ZERO
	his.move = Vector2.ZERO
	wants.reach_held = false
	his.reach_held = false
	Net.tell_all(Hands.of(other), &"has_heavy", [null])     # (a friend played here has nobody to ask for him)
	await seconds(2.0)
	check(statue.holders.is_empty() and statue.is_whole(), "set down, nothing breaks: a blow of %.1f, held by %d, off %s" % [statue.last_blow, statue.holders.size(), statue.pieces_off])


func test_it_lies_on_the_trucks_bed() -> void:
	statue.put_on(truck, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, truck.deck_height + 0.5, 0.6)))
	statue.stir()
	await seconds(3.0)
	check(statue.ride == truck and not statue.stands() and statue.is_resting(), "it lies there and sleeps: on %s, at %s" % [statue.ride, statue.in_frame().origin])
	check(statue.is_whole() and cargo.aboard, "whole, and aboard")


## A place puts it down beside the trailer (2.6 m from the middle of the deck): whoever stands anywhere beside it reaches it, and it goes up.
func test_it_is_heaved_from_where_it_was_put_beside_the_trailer() -> void:
	await seconds(0.5)
	statue.put_at(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(2.6, 0.6, 0.0)))
	check(statue.can_heave(), "at once: ride %s, frozen %s" % [statue.ride, statue.solid.freeze])
	await seconds(1.5)
	check(statue.can_heave(), "and once it has landed: ride %s, stands %s" % [statue.ride, statue.stands()])
	var eyes := Vector3(0.0, 1.45, 0.0)
	var worst := 0.0
	for spot: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4), Vector3(2.4, 0, 0)]:
		worst = maxf(worst, Component.distance(statue.global_position + spot + eyes, statue._heave))
	check(worst <= statue._heave.reach, "reached from every side of it, and from 2.4 m: %.2f of %.2f m" % [worst, statue._heave.reach])
	check(statue.heave(), "it is heaved up")
	await until(func() -> bool: return not statue.is_heaved(), 8.0)
	await seconds(1.0)
	check(statue.ride == trailer and statue.stands(), "and stands on the trailer")
	print("    put 2.6 m beside the trailer: reached from %.2f m at most (reach %.2f); heaved up" % [worst, statue._heave.reach])
