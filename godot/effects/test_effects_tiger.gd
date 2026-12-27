extends TigerSuite
## Swapping places with the tiger: he is in its cage, and it is where he was.


func test_he_is_in_the_cage_and_the_tiger_is_not() -> void:
	var tuning := RunTuning.standard().duplicate() as RunTuning
	tuning.pills.assign([&"places"])
	run._tuning = tuning
	run.person("0")._tuning = tuning
	var players := Players.new()
	players.of_id = {1: me}
	var effects := Effects.create()
	add_child(effects)
	effects.setup(run, players, tuning)
	effects.voices.tiger_mouth = tiger
	me.put_at(Transform3D(Basis.IDENTITY, tiger.global_position + Vector3(5.0, 0.0, 0.0) - Vector3.UP * tiger.global_position.y))
	await seconds(0.3)
	var stood := me.global_position
	check(run.swallow_pill("0"), "down it goes")
	for i in 60:                            # (whatever it is doing in there)
		if not tiger.inside:
			break
		if tiger.act == Tiger.Act.NONE:
			tiger.does(Tiger.Act.YAWN)
		run.advance(0.1, 0.0, 100.0)
		await seconds(0.1)
	await seconds(0.2)
	check(cage.holds(me.global_position), "he is in the cage: %s" % (cage.global_transform.affine_inverse() * me.global_position))
	check(not run.tiger.in_cage, "and the rules know that it is out")
	check(tiger.global_position.distance_to(stood) < 2.5, "it is where he was: %.1f m" % tiger.global_position.distance_to(stood))
	players.free()
