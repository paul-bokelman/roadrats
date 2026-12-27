extends WorldView
## The road with the real truck on it, driven by itself. The options of world_view.gd, and:
##   --view=deck  from its deck; --view=side  from beside it; otherwise from behind
##   --check  drives to the end, says how it went and quits: tools/godot.sh --headless --path godot
##            --fixed-fps 120 res://world/world_drive.tscn -- --check --seed=3

var _driver := RoadDriver.new()
var _truck: Truck
var _worst_step := 0.0


func _begin() -> void:
	_truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	add_child(_truck)
	_driver.top = _number("speed", 22.0)
	add_child(_driver)
	_driver.setup(_truck, _desert.road, _metres)
	_desert.follow(_truck)


func _physics_process(_delta: float) -> void:
	if not _args.has("check"):
		return
	_worst_step = maxf(_worst_step, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if not (_driver.is_there() or _driver.tipped or _driver.strayed > 14.0 or Engine.get_physics_frames() > 120 * 60 * 20):
		return
	var seconds := 0.0
	var each := PackedStringArray()
	for kind: RoadStretch.Kind in _driver.times:
		seconds += _driver.times[kind]
		each.append("%s %.0f s" % [KINDS[kind], _driver.times[kind]])
	print("%s: %.0f m in %.0f s (%s); strayed %.1f m at %.0f m; lightest %.2f; slowest step %.1f ms" % [
			"arrived" if _driver.is_there() else "FAILED", _driver.along, seconds, ", ".join(each), _driver.strayed, _driver.strayed_at,
			_driver.lightest, _worst_step])
	get_tree().quit()


func _place() -> void:
	_metres = _driver.along
	var frame := _truck.shown_transform()
	var level := Basis(Vector3.UP, frame.basis.get_euler().y)
	match _args.get("view", "behind"):
		"deck":
			_camera.position = frame * Vector3(0.3, 2.75, -1.6)
			_camera.basis = frame.basis.slerp(level, 0.6) * Basis(Vector3.UP, PI + deg_to_rad(_number("turn", 12.0))) * Basis(Vector3.RIGHT, -0.08)
		"side":
			_camera.look_at_from_position(frame.origin + level * Vector3(-9.0, 2.6, 5.0), frame.origin + Vector3.UP * 1.2)
		_:
			_camera.look_at_from_position(frame.origin + level * Vector3(1.0, 4.2, -11.0), frame.origin + level * Vector3(0.0, 1.8, 6.0))
