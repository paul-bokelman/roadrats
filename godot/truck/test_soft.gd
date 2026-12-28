extends TrackSuite
## Soft ground: the rig with its trailer bogs down in it; planks under two wheels, or people who push, get it going again.

var _does := TruckControls.new()


func _tows() -> bool:
	return true


func _along() -> float:
	return (track.rough.global_transform.affine_inverse() * truck.global_position).z


## Driven slowly into the sand until it sticks.
func _bog() -> void:
	for plank: Node in get_tree().get_nodes_in_group(RideWheels.GROUND):
		plank.free()
	truck.push.add_up(0)
	truck.script_controls = _does
	track.place_rough(TrackRough.SOFT.x - 6.0, 2.0)
	_does.go = 1.0
	_does.steer = 0.0
	await seconds(3.0)
	await until(func() -> bool: return absf(truck.forward_speed()) < 0.05, 25.0)


## A plank as it lies when it was laid: a still body of the world in the wheels' group, under that wheel and ahead of it.
func _plank_under(wheel: int) -> void:
	var plank := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.07, 3.0)
	shape.shape = box
	plank.add_child(shape)
	plank.collision_layer = Layers.WORLD
	plank.collision_mask = 0
	plank.add_to_group(RideWheels.GROUND)
	track.add_child(plank)
	var under := truck.wheels.wheels[wheel].ground
	plank.global_transform = Transform3D(Basis(Vector3.UP, truck.global_rotation.y), under + truck.global_basis.z.slide(Vector3.UP).normalized() * 1.2 + Vector3.UP * 0.02)


func test_it_bogs_down_in_soft_sand() -> void:
	await _bog()
	print("    driven into soft sand at 2 m/s: it sticks %.1f m in, %.2f deep, %.2f m/s flat out" % [_along() - TrackRough.SOFT.x, truck.drive.bogged, truck.forward_speed()])
	check(_along() > TrackRough.SOFT.x and _along() < TrackRough.SOFT.y - 4.0, "it sticks in the sand")
	check(truck.drive.bogged >= truck.tuning.bogged_from, "and knows it is bogged")
	var was := _along()
	await seconds(6.0)
	check(_along() - was < 0.3, "flat out it stays there")
	check(not truck.pushed_as().is_empty(), "bogged, it can be pushed with the engine on")


func test_two_planks_get_it_going() -> void:
	await _bog()
	var was := _along()
	_plank_under(0)
	_plank_under(1)
	await seconds(8.0)
	print("    planks under the two front wheels: %.1f m in 8 s, %d wheels on planks at the end" % [_along() - was, truck.wheels.planked])
	check(_along() - was > 2.0, "with planks under the front wheels it drives on")


func test_two_who_push_get_it_going() -> void:
	await _bog()
	var was := _along()
	truck.push.add_up(1)
	await seconds(6.0)
	var one := _along() - was
	truck.push.add_up(2)
	await seconds(8.0)
	print("    pushed with the engine flat out: one %.1f m in 6 s, then two %.1f m in 8 s more" % [one, _along() - was - one])
	check(_along() - was > 2.0, "two who push get it going")
	truck.push.add_up(0)
