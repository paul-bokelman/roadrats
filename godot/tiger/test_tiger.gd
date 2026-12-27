extends TigerSuite
## What the tiger does by its moods, out of its cage, and with meat.


func test_calm_it_stays_quiet() -> void:
	var acts: Array[Tiger.Act] = []
	for i in 16:
		await seconds(0.5)
		if tiger.act not in acts:
			acts.append(tiger.act)
	check(tiger.inside and tiger.in_frame().origin.length() < 0.5, "it is in there")
	check(Tiger.Act.LUNGE not in acts and Tiger.Act.RAM not in acts and Tiger.Act.ROAR not in acts, "and does nothing to anybody: %s" % [acts])


func test_restless_it_shows_it() -> void:
	yard.track.ride(me, 1.0, -0.9, 0.0, trailer)
	yard.make_hungry(0.5)
	var seen := {}
	for i in 100:
		await seconds(0.1)
		seen[tiger.act] = true
	check(seen.has(Tiger.Act.PAW) or seen.has(Tiger.Act.ROAR), "a paw or a growl")
	check(not seen.has(Tiger.Act.LUNGE), "but no lunge yet")
	check(tiger.temper > 0.4, "it looks it")


func test_angry_it_throws_itself_at_whoever_is_near() -> void:
	yard.track.ride(me, 1.0, -0.9, 0.0, trailer)
	yard.make_hungry(0.72)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.LUNGE, 8.0), "it lunges")
	var side := tiger.in_frame().basis.x.x * tiger.act_side
	check(side > 0.0, "to the side he stands on")
	check(await until(func() -> bool: return absf(cage._tip.x) > 0.3, 1.0), "and the cage rocks")
	check(tiger.temper > 0.8 or tiger.mood == RunTiger.Mood.ANGRY, "angry")


func test_it_breaks_out_and_says_so_first() -> void:
	yard.track.ride(me, 0.0, 1.5, 0.0, trailer)
	yard.rules.hunger_per_second = 0.004
	yard.make_hungry(0.98, false)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.RAM, 4.0), "it goes for the door")
	check(not cage.door_open, "which still holds")
	check(await until(func() -> bool: return cage.door_open, 8.0), "it bursts")
	check(await until(func() -> bool: return not tiger.inside, 5.0), "and out it is")
	eq(tiger.ride, trailer, "on the trailer")


func test_it_never_leaves_the_rig() -> void:
	await let_out()
	var spots: Array[Array] = [[trailer, 0.8, 1.7], [truck, 0.0, -2.8], [truck, 0.6, -0.4], [trailer, -0.9, -1.8], [trailer, 0.0, 1.9]]
	for round_ in 2:
		for spot: Array in spots:
			yard.track.ride(me, spot[1] as float, spot[2] as float, 0.0, spot[0] as Ride)
			for i in 25:
				await steps(12)
				if not (is_aboard() or tiger.moves.flies()):
					check(false, "off the rig at %s of %s, after %s" % [tiger.in_frame().origin, tiger.ride, spot])
					return
	me.put_at(Transform3D(Basis.IDENTITY, trailer.global_transform * Vector3(4.0, 0.1, 0.0)))
	await seconds(5.0)
	check(tiger.ride != null and is_aboard(), "nor for somebody beside it on the road")


func test_a_swipe_sends_the_near_one_flying() -> void:
	var other := yard.person(0.0, -2.8, truck)
	yard.track.ride(me, 0.0, 1.0, 0.0, trailer)
	await let_out()
	yard.track.ride(me, 0.3, 1.6, 0.0, trailer)
	check(await until(func() -> bool: return yard.swiped.size() > 0, 8.0), "it swipes")
	eq(yard.swiped.front(), me, "at the near one")
	await steps(3)
	check(me.down, "he is down")
	check(not other.down, "the other one isn't")
	check(me.true_velocity().length() > 2.0, "and he flies: %.1f m/s" % me.true_velocity().length())
	var lay := 0.0
	while me.down and lay < 8.0:
		await get_tree().physics_frame
		lay += 1.0 / 120.0
	near(lay, 2.5, "and is up again", 0.8)
	check(tiger.act != Tiger.Act.CROUCH and yard.killed.is_empty(), "before it leaps on him")


func test_beside_the_open_door_he_gets_up_too() -> void:
	yard.track.ride(me, 0.0, -2.4, 0.0, truck)
	await let_out()
	yard.track.ride(me, 0.86, 0.5, 0.0, trailer)
	me.fall(1.0)
	check(await until(func() -> bool: return not me.down, 2.0), "nothing wedges him between the door and the side")


func test_nobody_is_safe_on_a_wall() -> void:
	var wall := Vector3(truck.deck.outline.end.x - 0.1, 2.4, -2.4)
	yard.track.ride(me, 0.0, -2.4, 0.0, truck)
	await let_out()
	var hit := false
	for i in 120 * 20:
		if i % 20 == 0 and not me.down:
			me.put_on(truck, Transform3D(Basis.IDENTITY, wall))
		await get_tree().physics_frame
		if yard.swiped.size() > 0:
			hit = true
			break
	check(hit, "it rears up and swipes at him")


func test_who_lies_under_it_sees_its_face() -> void:
	yard.track.ride(me, 0.0, -2.4, 0.0, truck)
	await let_out()
	yard.track.ride(me, 0.0, -1.2, 0.0, truck)
	me.knock_down(20.0)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.MAUL, 14.0), "it has him")
	await seconds(0.6)
	eq(yard.killed.size(), 0, "not dead yet")
	var face := tiger.look.global_transform * tiger.look.bones.at[TigerBones.HEAD]
	var to := me.local.view.global_transform.affine_inverse() * face
	near(to.length(), 0.75, "its face is right before his eyes", 0.3)
	check(-to.z > to.length() * 0.8, "and he looks at it")
	check(await until(func() -> bool: return yard.killed.size() == 1, 2.0), "then he is")


func test_it_pounces_on_whoever_lies_there() -> void:
	yard.track.ride(me, 0.0, -2.4, 0.0, truck)
	await let_out()
	yard.track.ride(me, 0.0, -1.2, 0.0, truck)
	me.knock_down(20.0)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.CROUCH, 10.0), "it crouches first")
	check(await until(func() -> bool: return yard.killed.size() == 1, 3.0), "and kills")
	eq(yard.killed.front(), me, "him")
	eq(tiger.ride, truck, "it leapt over to the truck")
	await seconds(2.0)
	eq(yard.killed.size(), 1, "once")


func test_he_can_jump_away_from_a_pounce() -> void:
	yard.track.ride(me, 0.0, -2.4, 0.0, truck)
	await let_out()
	yard.track.ride(me, 0.0, -1.2, 0.0, truck)
	me.knock_down(20.0)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.LEAP and tiger.ride == truck, 10.0), "it leaps")
	yard.track.ride(me, 0.0, 1.9, 0.0, trailer)
	await seconds(1.0)
	eq(yard.killed.size(), 0, "he is gone")


func test_meat_brings_it_back_and_the_door_shuts_behind_it() -> void:
	yard.track.ride(me, 0.6, -2.0, 0.0, truck)
	await let_out()
	await seconds(3.0)
	var meat := yard.throw_meat(trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, trailer.deck_height + 0.3, -1.1)), Vector3.ZERO)
	await seconds(0.4)
	check(cage.holds(meat.global_position), "the meat lies in the cage")
	check(await until(func() -> bool: return tiger.inside, 12.0), "it goes in after it")
	check(run.tiger.in_cage, "and the rules know")
	check(await until(func() -> bool: return tiger.act == Tiger.Act.EAT, 3.0), "it eats")
	cage.handled.emit(&"door", me)
	check(not cage.door_open, "the door shuts behind it")
	cage.handled.emit(&"bolt", me)
	check(cage.latched, "and is bolted")
	check(await until(func() -> bool: return Thing.all.is_empty(), 8.0), "the meat is eaten")
	await seconds(3.0)
	check(tiger.inside, "it stays")


func test_whoever_hits_it_is_the_one_it_wants() -> void:
	var other := yard.person(0.0, -0.2, truck)
	yard.track.ride(me, 0.0, -2.6, 0.0, truck)
	await let_out()
	tiger.hit_by(other)
	await seconds(1.8)
	eq(tiger._hunter._prey, other, "though somebody else is nearer")


func test_coming_out_it_bowls_over_whoever_stands_before_the_door() -> void:
	yard.track.ride(me, 0.0, 0.75, 0.0, trailer)
	await steps(3)
	await let_out()
	check(await until(func() -> bool: return me.down, 1.0), "over he goes")
	await seconds(0.6)
	var off := tiger.global_position - me.place().origin
	check(Vector2(off.x, off.z).length() > 0.5, "and it doesn't stand in him: %.2f m" % Vector2(off.x, off.z).length())
	eq(yard.killed.size(), 0, "that alone kills nobody")


func test_beside_the_planks_it_never_sticks() -> void:
	await let_out()
	await until(func() -> bool: return tiger.ground.is_ready and not tiger.moves.flies(), 5.0)
	tiger.change_to(truck)
	tiger.set_physics_process(false)
	for i in 12:
		var from := Vector3(0.0, truck.deck_height, -0.3 - i * 0.12)
		while tiger.ground.off(truck, from) < TigerMoves.EDGE + 0.005:      # (just outside of where it may stand, by the rail)
			from.x -= 0.005
		tiger.moves.put(from, PI, 1.0 / 120.0)
		tiger.moves.speed = 0.0
		for n in 120:
			tiger.moves.go(from + Vector3(0.0, 0.0, -2.0), 1.0, 1.0 / 120.0)
		var gone := from.z - tiger.moves.at().z
		check(gone > 0.3, "along the rail from %s: %.2f m" % [from.snappedf(0.01), gone])
	tiger.set_physics_process(true)


func test_meat_taken_away_while_it_eats_is_no_trouble() -> void:
	var meat := yard.throw_meat(cage.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.3)), Vector3.ZERO)
	check(await until(func() -> bool: return tiger.act == Tiger.Act.EAT, 8.0), "it eats")
	meat.queue_free()
	check(await until(func() -> bool: return tiger.act != Tiger.Act.EAT, 1.0), "it stops")
	await seconds(1.0)
	check(not tiger.is_busy() or tiger.act != Tiger.Act.EAT, "and goes on with its life")


func test_put_somewhere_it_goes_on_from_there() -> void:
	var seen: Array[Tiger.Act] = []
	tiger.acts.connect(func(what: Tiger.Act) -> void: seen.append(what))
	yard.track.ride(me, 0.7, -1.8, 0.0, truck)
	var at := Vector3(0.0, truck.deck_height, 0.2)
	tiger.put_on(truck, Transform3D(Basis.IDENTITY, at))
	check(tiger.ride == truck and not tiger.inside and tiger.in_frame().origin.distance_to(at) < 0.01, "there at once")
	await steps(Cargo.LOOKS_EVERY + 1)
	check(not run.tiger.in_cage and not run.tiger.door_open, "the rules know, and the door is still shut")
	check(await until(func() -> bool: return me in yard.swiped or me in yard.killed, 15.0), "loose among them")
	check(Tiger.Act.ROAR in seen, "it roared first")
	tiger.put_in_cage()
	check(tiger.inside and tiger.act == Tiger.Act.NONE, "and back at once")
	await steps(Cargo.LOOKS_EVERY + 1)
	check(run.tiger.in_cage, "the rules know")


func test_shut_in_for_a_crew_that_starts_anew() -> void:
	await let_out()
	yard.make_hungry(1.0)
	yard.cargo.shut_in()
	check(tiger.inside and not cage.door_open and cage.latched, "in there, bolted")
	await seconds(2.0)
	check(tiger.inside and run.tiger.in_cage and run.tiger.mood() < RunTiger.Mood.ANGRY, "and there it stays")


func test_meat_through_the_hatch() -> void:
	yard.rules.meat_feeds = 0.2
	yard.make_hungry(0.6)
	cage.set_hatch(true)
	await steps(Cargo.LOOKS_EVERY + 1)
	yard.throw_meat(cage.global_transform * Transform3D(Basis.IDENTITY, TigerCage.HATCH_AT + Vector3.UP * 0.5), Vector3.ZERO)
	check(await until(func() -> bool: return run.tiger.hunger < 0.6, 3.0), "it falls in")
	near(run.tiger.hunger, 0.6 - yard.rules.meat_feeds, "and feeds it once", 0.02)
	check(await until(func() -> bool: return Thing.all.is_empty(), 15.0), "eaten")
	near(run.tiger.hunger, 0.6 - yard.rules.meat_feeds, "still once", 0.02)
