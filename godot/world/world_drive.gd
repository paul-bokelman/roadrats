extends WorldView
## The road with the real truck on it, driven by itself. The options of world_view.gd, and:
##   --alone      without the trailer; --box  the stand-in truck
##   --careless wanders over the road and corners too fast, as people do
##   --view=deck  from its deck; --view=side  from beside it; otherwise from behind
##   --check  drives to the end, says how it went and quits: tools/godot.sh --headless --path godot
##            --fixed-fps 120 res://world/world_drive.tscn -- --check --seed=3

var _driver := RoadDriver.new()
var _truck: Truck
var _worst_step := 0.0
var _last_step := 0.0


func _begin() -> void:
	_truck = (load("res://truck/box_truck.tscn" if _args.has("box") else "res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	add_child(_truck)
	var trailer: Trailer = null
	if not _args.has("alone"):
		trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
		add_child(trailer)
	_driver.top = _number("speed", 22.0)
	if _args.has("careless"):
		_driver.top = 25.0
		_driver.sideways = 6.0
		_driver.wanders = 1.3
	add_child(_driver)
	_driver.setup(_truck, trailer, _desert.road, _metres)
	_desert.follow(_truck)


func _physics_process(_delta: float) -> void:
	if not _args.has("check"):
		return
	var step := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	if step > 8.0 and not is_equal_approx(step, _last_step):
		print("  slow: %.1f ms at %.0f m, frame %d, %s" % [step, _driver.along, Engine.get_physics_frames(), _desert.loaded()])
	_last_step = step
	_worst_step = maxf(_worst_step, step)
	if not (_driver.is_there() or _driver.tipped or _driver.stuck or _driver.strayed > 14.0 or Engine.get_physics_frames() > 120 * 60 * 20):
		return
	var seconds := 0.0
	var each := PackedStringArray()
	for kind: RoadStretch.Kind in _driver.times:
		seconds += _driver.times[kind]
		each.append("%s %.0f s" % [KINDS[kind], _driver.times[kind]])
	print("%s: %.0f m in %.0f s (%s); strayed %.1f m at %.0f m; lightest %.2f; slowest step %.1f ms" % [
			"arrived" if _driver.is_there() else "FAILED", _driver.along, seconds, ", ".join(each), _driver.strayed, _driver.strayed_at,
			_driver.lightest, _worst_step])
	for kind: RoadStretch.Kind in _driver.out_there:
		var out := _driver.out_there[kind]
		var fold: Vector2 = _driver.folded.get(kind, Vector2.ZERO)
		print("  %-7s trailer's wheels %.2f m from the centre line at %.0f m; folds %.1f degrees at %.0f m" % [KINDS[kind], out.x, out.y, fold.x, fold.y])
	if _driver.stuck or _driver.tipped:
		var trouble := _desert.road.trouble_at(_driver.along)
		print("  %s at %.0f m (%s, %s)" % ["stuck" if _driver.stuck else "tipped over", _driver.along, KINDS[_desert.road.kind_at(_driver.along)],
				trouble.kind if trouble != null else &"good road"])
	print("  troubles: ", _desert.road.troubles().map(func(one: RoadTrouble) -> String: return "%s %d" % [one.kind, one.from]))
	print("  hardest knocks: ", _driver.hardest)
	print("  touched: ", _driver.touched)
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
			_camera.look_at_from_position(frame.origin + level * (Vector3(1.0, 4.2, -11.0) if _args.has("alone") else Vector3(2.5, 5.4, -17.0)), frame.origin + level * Vector3(0.0, 1.2, 4.0))
