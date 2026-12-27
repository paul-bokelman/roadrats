extends ThingsSuite
## A loose thing against his legs stays where it is when he is suddenly elsewhere: on his own machine, and as a friend's copy.


func test_put_far_away_he_leaves_the_tyre_alone() -> void:
	var tyre := put(&"spare_tyre", Vector3(9, 0.02, 19.7))
	await stand(me, Vector3(9, 0.03, 19.05))
	await seconds(1.2)
	me.move_to(null, Vector3(12, 0.03, 19.6))
	check(await _most(tyre) < 1.0, "a few metres: the tyre stays")
	await stand(me, Vector3(tyre.global_position.x, 0.03, tyre.global_position.z - 0.65))
	await seconds(1.0)
	me.move_to(null, Vector3(9, 0.03, 69))
	check(await _most(tyre) < 1.0, "fifty metres: it stays")
	await seconds(0.1)
	eq(me.mover.collision_layer, Layers.PEOPLE, "and he can be touched again")


func test_a_friend_put_far_away_leaves_it_alone_here_too() -> void:
	var tyre := put(&"spare_tyre", Vector3(9, 0.02, 19.7))
	var him := friend(Vector3(9, 0.03, 19.05))
	await seconds(1.2)
	var news := him.net_state()
	news[1] = Vector3(12, 0.03, 19.6)
	news[-1] = 7
	him.puppet = PuppetPlayer.new(him)
	him.puppet.news = news
	him.puppet.step()
	check(await _most(tyre) < 1.0, "the tyre stays")


func _most(thing: Thing) -> float:
	var most := 0.0
	for i in 12:
		await steps(1)
		most = maxf(most, thing.solid.linear_velocity.length())
	print("    the thing moves at %.1f m/s at most" % most)
	return most
