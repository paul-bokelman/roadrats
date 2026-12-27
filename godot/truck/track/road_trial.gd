extends WorldView
## The rig on a run's real road at top speed, to see that no bend rolls it over. The options of world_view.gd, and:
##   --speed=25      as fast as this, braking for the bends as a good driver does
##   --hurry=7       and corners this hard (metres per second per second; 4.2 is calm, the tyres end at about 10)
##   --floor         the pedal down the whole way, whatever comes: at the first hairpin it leaves the road
##   --yank=<metres>   there somebody turns the wheel all the way and pulls the handbrake
##   --until=<metres>  only so far; --trace writes down every second how it leans
## With a picture (tools/film.sh) it is seen from behind. Headless: tools/godot.sh --headless --path godot --fixed-fps 120
## res://truck/track/road_trial.tscn -- --seed=3 --floor

const OFF := 5.3                     ## metres from the middle: past the shoulder it is on the sand

var _driver := RoadDriver.new()
var _truck: Truck
var _trailer: Trailer
var _rolls: Dictionary[String, Vector2] = {}      ## degrees, and where
var _lean := 0.0
var _off := 0.0                      ## seconds on the sand
var _time := 0.0
var _fastest := 0.0
var _stands := 0.0


func _begin() -> void:
	_truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	add_child(_truck)
	_trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	add_child(_trailer)
	_driver.top = _number("speed", 25.0)
	_driver.sideways = _number("hurry", 4.2)
	add_child(_driver)
	_driver.setup(_truck, _trailer, _desert.road, _metres)
	_desert.follow(_truck)
	process_physics_priority = -1            # (after the driver, before the truck)
	_driver.process_physics_priority = -2


func _physics_process(delta: float) -> void:
	if _truck == null:
		return
	_time += delta
	_stands = _stands + delta if _truck.velocity.length() < 0.3 else 0.0
	var controls := _driver._controls
	if _args.has("floor") and not _driver.is_there():
		controls.go = 1.0
	var yank := _number("yank", INF)
	if _driver.along > yank and _driver.along < yank + 40.0:
		controls.steer = 1.0
		controls.handbrake = true
	elif yank < INF:
		controls.handbrake = false
	_fastest = maxf(_fastest, _truck.forward_speed())
	var out := _driver._road.distance(_truck.global_position)
	_off += delta if out > OFF else 0.0
	for ride: Ride in [_truck, _trailer] as Array[Ride]:
		var rolls := rad_to_deg(asin(clampf(ride.global_basis.x.y, -1.0, 1.0)))
		var called := "%s %s" % [ride.name, "on the sand" if out > OFF else "on the road"]
		if absf(rolls) > _rolls.get(called, Vector2.ZERO).x:
			_rolls[called] = Vector2(absf(rolls), _driver.along)
		if ride == _truck:
			_lean = rolls
	if _args.has("trace") and Engine.get_physics_frames() % 60 == 0:
		print("  %.0f m  %.1f m/s  rolls %.1f, trailer %.1f  out %.1f  steer %.2f" % [_driver.along, _truck.forward_speed(), _lean, rad_to_deg(asin(_trailer.global_basis.x.y)), out, controls.steer])
	if DisplayServer.get_name() == "headless" and (_driver.is_there() or _driver.tipped or out > 60.0 or _stands > 4.0 or _time > 900.0 or _driver.along > _number("until", INF)):
		print("[trial] seed %s: %s at %.0f m after %.0f s, fastest %.1f, %.1f s on the sand, strayed %.1f m at %.0f; the most it rolls (degrees, where): %s; touched %s" % [
				_args.get("seed", "1"), "TIPPED" if _driver.tipped else "stopped", _driver.along, _time, _fastest, _off, _driver.strayed, _driver.strayed_at, _rolls, _driver.touched])
		get_tree().quit()


func _place() -> void:
	_metres = _driver.along
	var frame := _truck.shown_transform()
	var level := Basis(Vector3.UP, frame.basis.get_euler().y)
	_camera.look_at_from_position(frame.origin + level * Vector3(1.5, 3.4, -15.0), frame.origin + level * Vector3(0.0, 1.0, 2.0))
