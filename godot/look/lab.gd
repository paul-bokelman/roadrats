extends Node3D
## The place to judge the look in: a stretch of road, with the game's own gas station, rig and crew, and the worked examples of
## the crooked style (tools/look/wonk_examples.py: each straight piece beside the same piece made crooked), under the real air.
##   tools/shot.sh /abs/out.png res://look/lab.tscn [--time=0.8 | --golden] [--graphics=0|1|2] [--from=x,y,z --at=x,y,z]
## --time is DesertAir.day: 0 midday (the default), 0.6 golden hour, 0.8 sunset, 0.85 afterglow, 0.9 dusk, 1 night.
## `--day` runs through a whole day (for tools/film.sh). `--drive` moves the camera up the road.
## `--costs` prints what each graphics level and effect takes on the graphics card, in milliseconds.

const DRIVE_SPEED := 18.0                ## metres a second
const LAMPS_FROM := 0.85                 ## of the day: the truck's headlight is on after this
## Where the tour stands and what it looks at (`--tour=/abs/folder`): each at every time in TOUR_TIMES, in one run.
const TOUR: Dictionary[String, Array] = {
	"road": [Vector3(0, 1.7, 14), Vector3(0, 1.6, 0)],
	"crew": [Vector3(8, 2.0, 6), Vector3(3, 1.2, -3)],
	"truck": [Vector3(5.5, 1.8, -8.5), Vector3(2, 1.3, -5.5)],
	"lamp": [Vector3(-2.5, 2.2, 1.5), Vector3(1.5, 0.6, -14)],
	"statue": [Vector3(-1.2, 2.0, 7.2), Vector3(2.0, 1.7, 3.4)],
	"station": [Vector3(12, 1.8, 2), Vector3(21, 1.5, -4)],
	"things": [Vector3(-5.2, 1.1, 11.2), Vector3(-5.2, 0.5, 9)],
	"shack": [Vector3(-14.2, 1.8, 6.8), Vector3(-18.6, 1.2, -1)],
	"rock": [Vector3(-12, 2.5, 14), Vector3(-17, 2.0, 9)],
	"mesa": [Vector3(-20, 6, -10), Vector3(-30, 5, -22)],
	"west": [Vector3(4, 1.7, 16), Vector3(-30, 6, -10)],
	"sun": [Vector3(-6, 1.7, 10), Vector3(20, 5.5, 2)],
}
const TOUR_TIMES: Dictionary[String, float] = {"midday": 0.0, "golden": 0.6, "sunset": 0.8, "afterglow": 0.85, "dusk": 0.9, "night": 1.0}
const CREW_AT: Array[Vector3] = [Vector3(4.6, 0.04, 4.4), Vector3(5.5, 0.04, 3.6), Vector3(6.4, 0.04, 4.2), Vector3(7.3, 0.04, 5.2)]
const CREW_TURN: Array[float] = [3.58, 2.97, 2.62, 2.27]

@export var day_seconds := 6.0

@onready var _air := $Air as DesertAir
@onready var _crew := $Crew as Node3D

var _running := false
var _driving := false
var _figures: Array[Figure] = []


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--golden":
			_air.day = DesertAir.GOLDEN_AT
		elif arg == "--day":
			_running = true
		elif arg == "--drive":
			_driving = true
		elif arg == "--costs":
			_costs.call_deferred()
		elif arg.begins_with("--evening="):
			_air.evening = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--tour="):
			_tour.call_deferred(arg.get_slice("=", 1))
		elif arg.begins_with("--time="):
			_air.day = arg.get_slice("=", 1).to_float()
		elif arg.begins_with("--graphics="):
			Settings.graphics = arg.get_slice("=", 1).to_int() as Settings.Graphics
	for i in 4:
		var figure := Figure.create(Outfit.for_slot(i))
		_crew.add_child(figure)
		_figures.append(figure)
	_stand(0.0)
	_light_lamps()


func _process(delta: float) -> void:
	_stand(delta)
	if _running:
		_air.day += delta / day_seconds
		_light_lamps()
	if _driving:
		get_viewport().get_camera_3d().position.z -= DRIVE_SPEED * delta


func _stand(delta: float) -> void:
	for i: int in _figures.size():
		_figures[i].pose(CREW_AT[i], CREW_TURN[i], Vector3.ZERO, delta)


## The truck's one headlight comes on when it gets dark, as a crew would switch it.
func _light_lamps() -> void:
	($Truck as TruckLook).light(_air.day > LAMPS_FROM)


## Pictures of every view in TOUR at every time of day, into a folder: `--tour=/abs/folder`, with `--views=road,rock` and
## `--times=midday,night` for some of them only. One run for all of them.
func _tour(folder: String) -> void:
	var views := TOUR.keys()
	var times := TOUR_TIMES.keys()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--views="):
			views = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--times="):
			times = arg.get_slice("=", 1).split(",")
	var camera := get_viewport().get_camera_3d()
	DirAccess.make_dir_recursive_absolute(folder)
	for time: String in times:
		_air.day = TOUR_TIMES[time]
		_light_lamps()
		for i in 12:                             # (the fill light is redrawn over a few pictures)
			await get_tree().process_frame
		for view: String in views:
			camera.look_at_from_position(TOUR[view][0], TOUR[view][1])
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%s.png" % [view, time]))
	get_tree().quit()


func _costs() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var air := _air.environment
	var best: Dictionary[String, float] = {}
	for turn in 6:                              # (whatever else the card is doing disturbs some of them: the lowest counts)
		for level: String in Settings.Graphics:
			Settings.graphics = Settings.Graphics[level]
			await _measured(level, best)
		Settings.graphics = Settings.Graphics.MEDIUM
		air.ssao_enabled = false
		await _measured("medium without contact shade", best)
		air.ssao_enabled = true
		air.glow_enabled = false
		await _measured("medium without bloom", best)
		air.glow_enabled = true
		_air.sun.shadow_enabled = false
		await _measured("medium without shadows", best)
		_air.sun.shadow_enabled = true
	for what: String in best:
		print("COST %s: %.2f ms" % [what, best[what]])
	get_tree().quit()


func _measured(what: String, best: Dictionary[String, float]) -> void:
	for i in 70:
		await get_tree().process_frame
		if i >= 20:
			best[what] = minf(best.get(what, INF), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
