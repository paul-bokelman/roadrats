extends TigerSuite
## Nobody is safe by standing somewhere: every place on the rig that holds a pair of feet is within its paw's reach.


func test_there_is_no_safe_place_on_the_rig() -> void:
	await let_out()
	var ground := tiger.ground
	ground.finish()
	var from := ground.parts[ground.nearest(tiger.ride, tiger.in_frame().origin, 9.0)]
	var gets_to: Array[bool] = []
	for spot in ground.places.size():
		gets_to.append(ground.parts[spot] == from or ground.leap(from, ground.parts[spot]).x >= 0)
	var stands := 0
	var safe := PackedVector3Array()
	for ride: Ride in [truck, trailer]:
		var box := ride.deck.outline
		for ix in floori(box.size.x / 0.05):
			for iz in floori(box.size.z / 0.1):
				var feet := _top_of(ride, box.position.x + ix * 0.05, box.position.z + iz * 0.1)
				if feet == Vector3.INF:
					continue
				stands += 1
				if not _is_reached(ride, feet, gets_to):
					safe.append(feet.snappedf(0.1))
	check(stands > 2000, "places to stand: %d" % stands)
	eq(safe.size(), 0, "out of its reach: %s" % safe.slice(0, 12))


func _top_of(ride: Ride, x: float, z: float) -> Vector3:
	var up_there := Deck.origin_of(ride)
	var ray := PhysicsRayQueryParameters3D.create(up_there + Vector3(x, 5.0, z), up_there + Vector3(x, 0.0, z), Layers.DECK | Layers.THINGS)
	var hit := tiger.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3) - up_there if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.75 else Vector3.INF


func _is_reached(ride: Ride, feet: Vector3, gets_to: Array[bool]) -> bool:
	for spot in gets_to.size():
		var off := feet - tiger.ground.places[spot]
		if gets_to[spot] and tiger.ground.rides[spot] == ride and Vector2(off.x, off.z).length() < Tiger.TUNING.swipe_reach \
				and off.y > -Tiger.TUNING.swipe_low and off.y < Tiger.TUNING.swipe_high:
			return true
	return false
