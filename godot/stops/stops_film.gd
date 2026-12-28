extends Node3D
## Two things that happen at a stop by themselves, to look at: the truck driven into the gas pump, and the buyer's plane
## leaving. On flat ground under the game's air; the truck and its trailer are the real ones.
##   tools/film.sh /abs/out.mp4 res://stops/stops_film.tscn --what=pump [--speed=9] [--eye=13,3,11] [--people] --seconds=11
## --people: three stand about the pump and one rides the bed, to see them thrown.
##   tools/film.sh /abs/out.mp4 res://stops/stops_film.tscn --what=plane [--day=0.9] [--eye=3,2,20] --seconds=14
##   tools/film.sh /abs/out.mp4 res://stops/stops_film.tscn --what=wreck [--eye=6,2.2,3] --seconds=5      the scrapyard's wreck comes off its pole

const LOOSE: Array[StringName] = [&"traffic_cone", &"crate", &"spare_tyre", &"traffic_cone", &"crate"]
const STAND: Array[Vector3] = [Vector3(-2.6, 0.2, 1.4), Vector3(-4.6, 0.2, 3.4), Vector3(3.2, 0.2, 2.6)]     ## from the pump

var _stop: Stop
var _looks_at: Node3D

@onready var _camera := $Camera as Camera3D


func _ready() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var plane: bool = args.get("what", "pump") == "plane"
	var air := $Air as DesertAir
	air.day = args.get("day", "0.9" if plane else "0").to_float()
	var wreck: bool = args.get("what", "pump") == "wreck"
	var things := Things.new()              # (what lies loose in a stop belongs to one)
	things.name = "Things"
	add_child(things)
	_stop = (Content.find(&"stop", &"buyer" if plane else (&"scrapyard" if wreck else &"gas_station")) as StopDef).scene.instantiate() as Stop
	add_child(_stop)
	if wreck:                                # (shaken off by hand: the fall is what is looked at)
		var from: PackedFloat64Array = args.get("eye", "6,2.2,3").split_floats(",")
		_camera.position = Vector3(from[0], from[1], from[2])
		_looks_at = _stop.get_node(^"PoleCar") as Node3D
		get_tree().create_timer(1.5).timeout.connect((_stop.get_node(^"PoleWreck") as PoleWreck).knock_off)
		_process(0.0)
		return
	var eye: PackedFloat64Array = args.get("eye", "3,2,20" if plane else "13,3,11").split_floats(",")
	_camera.position = Vector3(eye[0], eye[1], eye[2])
	if plane:
		_looks_at = _stop.get_node(^"Plane") as Node3D
		get_tree().create_timer(1.0).timeout.connect(_stop.plane_leaves)
	else:
		_looks_at = _stop.get_node(^"Pump") as Node3D
		_drive_into(_looks_at.global_position, args.get("speed", "9").to_float(), args.has("people"))
	_process(0.0)


## The rig comes over the lot from the road, straight at the pump, and things lie about it.
func _drive_into(pump: Vector3, speed: float, with_people: bool) -> void:
	var truck := (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	var trailer := (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	add_child(truck)
	add_child(trailer)
	var controls := TruckControls.new()
	controls.go = 1.0
	truck.script_controls = controls
	truck.handbrake_on = false
	truck.put_at(Transform3D(Basis.looking_at(Vector3.BACK), Vector3(pump.x + 0.3, 0.15, pump.z + 15.0)))
	truck.handbrake_on = false
	truck.set_off(Vector3.FORWARD * speed)
	trailer.put_behind(truck)
	trailer.set_off(truck.velocity)
	var things := $Things as Things
	for i in LOOSE.size():
		things.put_out(LOOSE[i], Transform3D(Basis.IDENTITY, pump + Vector3(-2.6 + i * 1.3, 0.4, 1.3 + (i % 2) * 0.9)))
	if with_people:
		for i in STAND.size():
			_person(i, pump + STAND[i])
		_person(STAND.size(), truck.global_position + Vector3.UP * 3.0).move_to(truck, Vector3(0.0, 1.15, -1.2), NAN, Vector3.ZERO)        # (on the bed)


## Somebody played here by nobody: he stands where he is put, and falls as anybody does.
func _person(slot: int, at: Vector3) -> Player:
	var made := Player.create(slot)
	made.name = "Person%d" % slot
	made.position = at
	add_child(made)
	ThingsLab.dress(made)
	(made.look as PlayerFigure).figure.set_own(false)
	Hands.give(made)
	made.local.input.script_intent = PlayerIntent.new()
	made.put_at(Transform3D(Basis.IDENTITY, at))
	return made


func _process(_delta: float) -> void:
	_camera.make_current()               # (the people bring eyes of their own)
	if is_instance_valid(_looks_at):
		_camera.look_at(_looks_at.global_position + Vector3.UP * 1.6)
