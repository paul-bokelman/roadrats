class_name RoadTrial
extends Node3D
## The cage on the run's real road, on the rig that drives itself: what so many straps do on the climb, over a wash, pulling away.
##   tools/film.sh /abs/out.mp4 res://tiger/yard/road_trial.tscn --at=climb --straps=0 --view=bed

const VIEWS := {"bed": [Vector3(0.25, 2.7, -2.6), Vector3(0.0, 1.5, -8.2)], "side": [Vector3(6.5, 2.6, -6.0), Vector3(0.0, 1.2, -7.6)]}
const BEFORE := 25.0                        ## metres

var at := "climb"
var straps := 0
var seen := false
var desert := Desert.new()
var truck: Truck
var trailer: Trailer
var cage: TigerCage
var driver := RoadDriver.new()

var _view := "bed"
var _camera := Camera3D.new()


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--at": at = value
			"--straps": straps = value.to_int()
			"--view":
				_view = value
				seen = true
	if seen:
		add_child((load("res://look/desert_air.tscn") as PackedScene).instantiate())
	desert.name = "Desert"
	add_child(desert)
	desert.build(1)
	truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	cage = (load("res://tiger/tiger_cage.tscn") as PackedScene).instantiate() as TigerCage
	for thing: Node3D in [truck, trailer, cage]:
		add_child(thing)
		desert.follow(thing)
	var from := place_of(at)
	desert.prepare(desert.road.at(from).origin)
	add_child(driver)
	driver.setup(truck, trailer, desert.road, from)
	cage.load_on(trailer)
	cage.set_state(false, true, straps)
	if seen:
		var tiger := Tiger.create(cage)
		add_child(tiger)
		tiger.mood = RunTiger.Mood.RESTLESS
		add_child(_camera)
		_camera.far = Desert.SIGHT
		_camera.fov = 70.0
		_camera.make_current.call_deferred()


## Where to set off for it, along the road.
func place_of(what: String) -> float:
	var road := desert.road
	var best := 0.0
	var most := 0.0
	var metres := 60.0
	while metres < road.length - 100.0:
		var kind := road.kind_at(metres)
		var up := (road.at(metres + 10.0).origin.y - road.at(metres).origin.y) / 10.0
		if what == "climb" and kind == RoadStretch.Kind.CLIMB and up > 0.08:
			return metres
		if what == "wash" and kind == RoadStretch.Kind.HILLS:
			var dip := road.at(metres - 25.0).origin.y + road.at(metres + 25.0).origin.y - 2.0 * road.at(metres).origin.y
			if dip > most:
				most = dip
				best = metres - 140.0
		if what == "flat" and kind == RoadStretch.Kind.FLATS and absf(up) < 0.004:
			return metres
		metres += 5.0
	return best


## How far back from its place it is, on the trailer.
func slid() -> float:
	return cage.stands().origin.z - cage.in_frame().origin.z if cage.ride == trailer else INF


func _process(_delta: float) -> void:
	if seen:
		var from := truck.shown_transform()
		_camera.look_at_from_position(from * (VIEWS[_view][0] as Vector3), from * (VIEWS[_view][1] as Vector3))
