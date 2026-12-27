extends Node3D
## Truck and trailer drive through stops on the real road by themselves.
##   tools/godot.sh --headless --path godot --fixed-fps 120 res://stops/rig_trial.tscn -- --check --seeds=3,7,11
##       every stop on every seed, a line each, then it quits (code 1 when one went wrong)
##       and one more: turning round in front of it at three places (--turns)
##   tools/film.sh /abs/out.mp4 res://stops/rig_trial.tscn --stop=gas_station --view=above|seat [--seeds=3] [--evening=1] --seconds=40

const BETWEEN: Array[StringName] = [&"gas_station", &"scrapyard", &"diner", &"stall"]

var _args: Dictionary[String, String] = {}
var _desert: Desert
var _truck: Truck
var _trailer: Trailer
var _stop: Stop
var _driver: RigDriver

@onready var _camera := $Camera as Camera3D


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	($Air as DesertAir).evening = _args.get("evening", "0").to_float()
	_camera.far = Desert.SIGHT
	_truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	_trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	add_child(_truck)
	add_child(_trailer)
	var seeds: PackedStringArray = _args.get("seeds", "3").split(",")
	if not _args.has("check"):
		_lay(seeds[0].to_int())
		_go(StringName(_args.get("stop", "gas_station")), 0)
		return
	var wrong := 0
	for i: int in seeds.size():
		_lay(seeds[i].to_int())
		for id: StringName in [&"pit_stop", &"gas_station", &"scrapyard", &"diner", &"stall", &"buyer"]:
			for turn: float in [-8.0, 4.0, 14.0] if _args.has("turns") else []:
				_go(id, i, turn)
				await _drive()
				var clear: bool = _driver.leg == RigDriver.Leg.DONE and _driver.room.min() > 0.0
				wrong += 0 if clear else 1
				print("seed %s %-12s turns round at %3.0f: %s; room %.2f m (%s), %.2f m (%s); strayed %.2f m" % [seeds[i], id, turn, "ok" if clear else "WRONG",
						_driver.room[0], _driver.beside[0], _driver.room[1], _driver.beside[1], _driver.strayed])
			_go(id, i)
			var began := Engine.get_physics_frames()
			await _drive()
			var good: bool = _driver.leg == RigDriver.Leg.DONE and not _driver.reversed and _driver.room.min() > 0.0
			wrong += 0 if good else 1
			print("seed %s %-12s %s of the road, %-5s room: truck %.2f m (%s), trailer %.2f m (%s); nose %+.2f m past, %+.2f m beside its mark, trailer %.2f m off; hose %+.2f m from the gas cap; tilt %.1f at (%.0f, %.0f); strayed %.2f m; %.0f s" % [
					seeds[i], id, _side(), "ok" if good else "WRONG", _driver.room[0], _driver.beside[0], _driver.room[1], _driver.beside[1], _driver.past_mark, _driver.off_mark,
					_driver.trailer_off, _driver.gas_off, _driver.tilt, _driver.tilt_at.x, _driver.tilt_at.z, _driver.strayed, (Engine.get_physics_frames() - began) / 120.0])
	get_tree().quit(1 if wrong > 0 else 0)


func _drive() -> void:
	var began := Engine.get_physics_frames()
	while _driver.leg != RigDriver.Leg.DONE and not _driver.tipped and Engine.get_physics_frames() - began < 120 * 90:
		await get_tree().physics_frame


func _side() -> String:
	var ahead := -_desert.road.at(_desert.road.nearest(_stop.global_position)).basis.z
	return "right" if ahead.dot(-_stop.global_basis.x) > 0.0 else "LEFT "


func _lay(seed_to_use: int) -> void:
	if _desert != null:
		_desert.free()
	_desert = Desert.new()
	add_child(_desert)
	_desert.build(seed_to_use)


## (another of the four places between start and buyer for each seed)
func _go(id: StringName, nth: int, turn_at := INF) -> void:
	if _stop != null:
		_stop.free()
		_driver.free()
	var def := Content.find(&"stop", id) as StopDef
	var slot: StringName = {&"pit_stop": &"start", &"buyer": &"buyer"}.get(id, StringName("stop_%d" % ((BETWEEN.find(id) + nth) % 4 + 1)))
	_stop = def.scene.instantiate() as Stop
	_stop.transform = _desert.road.slot(slot).place
	add_child(_stop)
	for x: float in [70.0, 0.0, -70.0]:
		_desert.prepare_solid(_stop.transform * Vector3(x, 0.0, 15.0))
	_driver = RigDriver.new()
	add_child(_driver)
	_driver.setup(_truck, _trailer, _stop, turn_at)
	_desert.follow(_truck)
	_desert.follow(_trailer)
	if not _args.has("check"):
		_desert.prepare(_stop.global_position)


func _process(_delta: float) -> void:
	if _stop == null:
		return
	if _args.get("view", "above") == "seat":
		var frame := _truck.shown_transform()
		_camera.fov = 75.0
		_camera.global_transform = frame * Transform3D(Basis(Vector3.UP, PI + _driver_looks()), Vector3(0.42, 1.95, 1.5))
	else:
		_camera.fov = 50.0
		_camera.look_at_from_position(_stop.global_transform * Vector3(0, 46, 34), _stop.global_transform * Vector3(0, 0, 6))


## A driver looks into the bend.
func _driver_looks() -> float:
	return -_truck.drive.angle() * 0.7
