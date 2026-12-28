extends WorldView
## The roped statue on the real rig over the real road's bad stretches, to tune the ropes by (lashing_tuning.tres). The options of
## world_view.gd, and:
##   --kind=rocks --speed=14      over the first trouble of that kind at that speed, again and again, until it has had --for=90
##                                seconds of it, or the statue is off. --nth=1: the second of that kind
##   --runs=rocks:8,rocks:14:2,washout:20   several, one after the other, and a table at the end (:2 the third of that kind; a speed of 0: as fast as a careful driver takes it, RoadTrouble.speed())
##   --through   straight over what a careful driver steers round (a washout, the rocks)
##   --list      the troubles of seeds 1 to 8, and quits
##   --view=bed  from the truck's bed, back at it; --view=beside  from beside the trailer
##   --loose=0.4 the ropes begin that loose (to look at the sag); --each  a line for every second; --dump=/abs/folder  what the trailer felt in every step on the trouble, a file for each run
## tools/godot.sh --headless --path godot --fixed-fps 120 res://cargo/yard/road_trial.tscn -- --runs=... ; a film runs one.

const BEFORE := 30.0                ## metres before the trouble that it is put down
const PAST := 12.0                  ## and past its end that it is taken back

## Drives as fast as it is told whatever lies ahead: that is what is being tried.
class Careless extends RoadDriver:
	func _may_go() -> float:
		return top


var statue: Statue
var cargo: Cargo

var _driver := Careless.new()
var _truck: Truck
var _trailer: Trailer
var _runs: Array[Array] = []        ## [kind, speed]
var _run := -1
var _trouble: RoadTrouble
var _on := 0.0                      ## seconds on the trouble, this run
var _clock := 0.0                   ## seconds of this run
var _felt_worst := 0.0
var _felt_sum := 0.0
var _second_worst := 0.0
var _said := 0
var _off: Array[float] = []         ## when each rope went (seconds on the trouble)
var _fell := -1.0
var _after := 0.0                   ## seconds since it was over
var _hardest := 0.0                 ## the hardest crash the trailer told of
var _loosest := 0.0
var _passes := 0
var _results: Array[String] = []
var _level := INF
var _dump: FileAccess


func _begin() -> void:
	_truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	add_child(_truck)
	_trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	add_child(_trailer)
	add_child(_driver)
	_driver.setup(_truck, _trailer, _desert.road, _metres)
	_desert.follow(_truck)
	RideWheels.softness = _desert.softness
	statue = (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	statue.name = "Statue"
	add_child(statue)
	cargo = Cargo.new()
	cargo.name = "Cargo"
	add_child(cargo)
	cargo.setup(null, statue, _trailer)
	cargo.place_roped(2)
	_trailer.crashed.connect(func(speed: float) -> void:
		_hardest = maxf(_hardest, speed)
		if _dump != null:
			_dump.store_line("crash %.2f" % speed))
	Lashing.of(statue).let_go.connect(func(_rope: int, _by: Node) -> void: _off.append(_on))
	if _args.has("list"):
		for seed_number: int in range(1, 9):
			print(seed_number, ": ", Road.make(seed_number).troubles().map(func(one: RoadTrouble) -> String: return "%s %.0f-%.0f (%.2f)" % [one.kind, one.from, one.to, one.hard]))
		get_tree().quit()
	if _args.has("dump"):                 # (only to measure the road: nothing works loose, so every run has its whole time)
		var numbers: LashingTuning = load("res://cargo/lashing_tuning.tres") as LashingTuning
		numbers.works_rate = 0.0
		numbers.jolt_slips = 0.0
		numbers.works_crash = 0.0
	if _args.has("runs"):
		for one: String in _args["runs"].split(","):
			_runs.append([StringName(one.get_slice(":", 0)), one.get_slice(":", 1).to_float(), one.get_slice(":", 2).to_int() if one.get_slice_count(":") > 2 else 0])
	else:
		_runs.append([StringName(_args.get("trouble", _args.get("kind", "rocks"))), _number("speed", 14.0), int(_number("nth", 0.0))])
	_speed = 0.0
	_next()


## The trouble is named --trouble here when a film gives --kind to WorldView (a kind of stretch); both are read.
func _kind_wanted() -> StringName:
	return _runs[_run][0]


func _next() -> void:
	_run += 1
	if _run >= _runs.size():
		print("\nkind        m/s  worst  mean  crash  first off  second off  loosest  fell   passes")
		for line: String in _results:
			print(line)
		if DisplayServer.get_name() == "headless":
			get_tree().quit()
		set_physics_process(false)
		return
	_trouble = null
	var nth: int = _runs[_run][2]
	for one: RoadTrouble in _desert.road.troubles():
		if one.kind == _kind_wanted():
			_trouble = one
			if nth == 0:
				break
			nth -= 1
	if _trouble == null:
		_results.append("%-11s no such trouble on this road (seed %d): %s" % [_kind_wanted(), int(_number("seed", 1.0)),
				_desert.road.troubles().map(func(one: RoadTrouble) -> String: return String(one.kind))])
		_next()
		return
	_on = 0.0
	_clock = 0.0
	_felt_worst = 0.0
	_felt_sum = 0.0
	_said = 0
	_off.clear()
	_fell = -1.0
	_after = 0.0
	_hardest = 0.0
	_loosest = 0.0
	_passes = 0
	_driver.top = _runs[_run][1] if _runs[_run][1] > 0.0 else _trouble.speed()
	if _args.has("through"):
		_trouble.way = PackedVector2Array()
	_dump = FileAccess.open("%s/%s%d_%d.txt" % [_args["dump"], _trouble.kind, _runs[_run][2], int(_driver.top)], FileAccess.WRITE) if _args.has("dump") else null
	_put_back()
	_rope_again()
	print("%s at %.0f m/s: %.0f to %.0f m, hard %.2f" % [_trouble.kind, _driver.top, _trouble.from, _trouble.to, _trouble.hard])


## The rig before the trouble, at speed.
func _put_back() -> void:
	_passes += 1
	if _dump != null:
		_dump.store_line("pass")
	var from := maxf(_trouble.from - BEFORE, 20.0)
	var place := _desert.road.at(from)
	_desert.prepare_solid(place.origin)
	_truck.put_at(Transform3D(Basis.looking_at(place.basis.z, Vector3.UP), place.origin + Vector3.UP * 0.1))
	_truck.set_off(_truck.global_basis.z * _driver.top)
	_trailer.put_behind(_truck)
	_trailer.set_off(_truck.velocity)


## In its place, both ropes tight.
func _rope_again() -> void:
	var lashing := Lashing.of(statue)
	for rope: int in lashing.room():
		lashing.undo(rope)
	statue.put_on(_trailer, statue.place_on(_trailer))
	statue.solid.linear_velocity = Vector3.ZERO
	statue.solid.angular_velocity = Vector3.ZERO
	lashing.tie()
	lashing.tie()
	lashing.jolt(_number("loose", 0.0))
	_off.clear()


func _physics_process(delta: float) -> void:
	if _trouble == null:
		return
	_clock += delta
	var lashing := Lashing.of(statue)
	var along := _driver.along
	var rough := _trailer.felt.length()
	if along > _trouble.from and along < _trouble.to:
		_on += delta
		_felt_worst = maxf(_felt_worst, rough)
		_second_worst = maxf(_second_worst, rough)
		_felt_sum += rough * delta
	if _dump != null:
		_dump.store_line("%.2f %.2f %.2f %d" % [_trailer.felt.x, _trailer.felt.y, _trailer.felt.z, 1 if along > _trouble.from and along < _trouble.to else 0])
	for rope: int in lashing.room():
		_loosest = maxf(_loosest, lashing.looseness(rope))
	if _fell < 0.0 and statue.ride == null:
		_fell = _on
	if int(_on) > _said:
		_said = int(_on)
		if _args.has("each") or _said % 10 == 0:
			print("  %3d s on it, at %.0f m, %.1f m/s: felt %.1f at most; ropes %.2f and %.2f" % [_said, along, _truck.forward_speed(), _second_worst,
					lashing.looseness(0), lashing.looseness(1)])
		_second_worst = 0.0
	var over := _fell >= 0.0 or not lashing.holds()
	_after = _after + delta if over else 0.0
	if _on >= _number("for", 90.0) or _after > (2.0 if _fell >= 0.0 else 6.0) or _driver.tipped or _driver.stuck or _clock > _number("for", 90.0) * 4.0:
		_results.append("%-11s %3.0f  %5.1f  %4.1f  %5.1f  %9s  %10s  %7.2f  %-5s  %d%s" % [_trouble.kind, _driver.top, _felt_worst, _felt_sum / maxf(_on, 0.01), _hardest,
				"%.0f s" % _off[0] if _off.size() > 0 else "-", "%.0f s" % _off[1] if _off.size() > 1 else "-", _loosest,
				"%.0f s" % _fell if _fell >= 0.0 else "no", _passes, "  (the rig tipped)" if _driver.tipped else "  (stuck)" if _driver.stuck else ""])
		_driver.tipped = false
		_driver.stuck = false
		_next()
	elif along > _trouble.to + PAST or along < _trouble.from - BEFORE - 20.0 or _driver.strayed > 14.0:
		_driver.strayed = 0.0
		_put_back()


func _place() -> void:
	if _truck == null:
		return
	var frame := _trailer.shown_transform()
	var heading := Basis(Vector3.UP, frame.basis.get_euler().y)
	_level = lerpf(_level if _level != INF else frame.origin.y, frame.origin.y, 0.12)
	frame.origin.y = _level
	if _args.get("view", "bed") == "bed":
		_camera.look_at_from_position(_truck.shown_transform() * Vector3(0.35, 2.75, -1.2), statue.shown_transform() * Vector3(0.0, 1.3, 0.0))
	else:
		_camera.look_at_from_position(frame.origin + heading * Vector3(5.2, 2.3, -0.9), frame.origin + heading * Vector3(0.0, 1.9, -0.2))
