extends TestSuite
## The people at the stops: the same guy in clothes that no player can choose.


func test_every_keeper_has_all_his_clothes() -> void:
	for who: StringName in Outfit.KEEPERS:
		var outfit := Outfit.for_keeper(who)
		var figure := Figure.create(outfit)
		add_child(figure)
		var shown: Array[StringName] = []
		var triangles := 0
		for part: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
			if part.visible:
				shown.append(StringName(part.name))
				for surface in part.mesh.get_surface_count():
					triangles += (part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		for place: WearDef.Place in WearDef.Place.values():
			var def := outfit.worn(place)
			check(def != null and def.place == place, "%s: something for place %d" % [who, place])
			check(def.mesh == &"" or def.mesh in shown, "%s wears %s" % [who, def.id])
		check(triangles <= 12000, "%s has %d triangles" % [who, triangles])
		figure.free()


func test_no_player_can_wear_them() -> void:
	for place: WearDef.Place in WearDef.Place.values():
		for def: WearDef in Outfit.choices(place):
			check(not def.keepers, "%s is not to be chosen" % def.id)
	var asked := Outfit.unpacked(Outfit.for_keeper(&"buyer").packed(), 2)
	eq(asked.packed(), Outfit.for_slot(2).packed(), "asked for from another machine, he keeps his own")


func test_his_hands_are_on_the_broom() -> void:
	var figure := Figure.create(Outfit.for_keeper(&"diner"))
	add_child(figure)
	figure.on_floor = true
	for swing: float in [-1.0, 0.0, 1.0]:
		var broom := Transform3D.IDENTITY
		for i in 40:
			broom = figure.hold_broom(1.0, swing)
			figure.pose(Vector3.ZERO, 0.0, Vector3.ZERO, 1.0 / 60.0)
		for side: Figure.Hand in Figure.Hand.values():
			var at := broom.affine_inverse() * figure.palm(side).origin
			check(Vector2(at.x, at.z).length() < 0.08 and absf(at.y) < 0.3, "swing %.0f, hand %d: %s" % [swing, side, at])
	figure.free()


func test_his_ankle_is_between_his_knee_and_his_foot() -> void:
	var figure := Figure.create(Outfit.for_slot(0))
	add_child(figure)
	figure.floating = true
	figure.on_floor = false
	for i in 60:
		figure.pose(Vector3(0, 1, 0), 0.0, Vector3.ZERO, 1.0 / 60.0)
		for side: Figure.Hand in Figure.Hand.values():
			var foot := figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.FOOT_L + side * FigureBones.LEG).origin
			check(figure.ankle(side).distance_to(foot) < 0.08, "by his foot")
	figure.free()
