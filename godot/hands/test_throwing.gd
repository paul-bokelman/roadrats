extends ThingsSuite
## How far and where to he throws.


func test_the_longer_he_winds_up_the_farther_it_flies() -> void:
	me.pitch = 0.2
	var far: Array[float] = []
	for time: float in [0.25, 1.4]:
		var rock := hold(me, &"rock")
		await seconds(0.3)
		await press("punch", time)
		await seconds(2.5)
		far.append(YARD.z - rock.global_position.z)
		check(hands.is_empty(), "it has left his hands")
	check(far[1] > far[0] + 3.0 and far[1] > 8.0, "how far: %s" % [far])
	print("    hands: a rock flies %.1f m tossed, %.1f m with all he has" % far)


func test_heavy_is_thrown_less_far_than_light() -> void:
	me.pitch = 0.2
	hold(me, &"beer")
	hands.wind = 1.0
	var beer := hands.acts.throw_velocity(0.7, 4.2, 16.0).length()
	var bale := hands.acts.throw_velocity(14.0, 4.2, 16.0).length()
	hands.wind = 0.0
	check(beer > bale * 2.0, "%.1f and %.1f" % [beer, bale])


func test_a_friend_flung_with_all_he_has_lands_on_the_truck() -> void:
	lab.track.trailer.coupling.use(me)
	lab.track.trailer.put_at(Transform3D(Basis.IDENTITY, Vector3(-40, 1, 0)))
	await seconds(0.3)
	var place := truck.global_transform
	stand(me, place * Vector3(0, 0.05, -6.1), place.basis.get_euler().y + PI, 0.7)
	var other := friend(place * Vector3(0, 0.05, -5.5))
	other.knock_down(6.0)
	Net.tell_all(hands, &"has_friend", [other])
	wants.reach_held = true
	await seconds(1.2)
	check(hands.haul.friend == other, "I have him")
	await press("punch", 1.8)
	wants.reach_held = false
	await seconds(1.8)
	print("    hands: flung from 2 m behind the tailgate he lies at %s of the truck" % (place.affine_inverse() * other.global_position).snappedf(0.1))
	check(other.ride == truck, "he lies on the truck")


func test_what_leaves_his_hands_against_a_wall_does_not_shove_him_away() -> void:
	var place := truck.global_transform
	lab.track.trailer.coupling.use(me)
	lab.track.trailer.put_at(Transform3D(Basis.IDENTITY, Vector3(-40, 1, 0)))
	await seconds(0.3)
	stand(me, place * Vector3(0, 0.05, -6.0), place.basis.get_euler().y + PI, 0.0)
	var melon := hold(me, &"melon")
	wants.move = Vector2(0, -1)
	await seconds(1.2)
	wants.move = Vector2.ZERO
	await seconds(0.3)
	var was := me.global_position
	hands.perform(&"put_down", melon)
	var most := 0.0
	for i in 30:
		await seconds(0.02)
		most = maxf(most, me.global_position.distance_to(was))
	check(hands.is_empty(), "it has left his hands")
	check(most < 0.05, "he moved %.2f m" % most)
	stand(me, place * Vector3(0, 0.05, -9.0), 0.0, 0.0)
	await seconds(0.2)
	check(melon.solid not in me.mover.get_collision_exceptions(), "it is solid to him again")
